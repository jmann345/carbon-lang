// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/variadics/tuple_segment_destroy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/variadics/tuple_segment_destroy.carbon

// --- var.carbon
library "[[@TEST_NAME]]";

fn Sink(n: i32);

class C {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n}; }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Sink(self.n); }
  }
}

fn F[... each T: Core.Copy & Core.Destroy](t: (... each T)) {
  var unused u: (... each T) = t;
}

fn Call(c: C) {
  F((c, 1 as i32, c));
}

// --- let_from_call.carbon
library "[[@TEST_NAME]]";

fn Sink(n: i32);

class C {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n}; }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Sink(self.n); }
  }
}

fn G[... each T: Core.Copy & Core.Destroy](t: (... each T)) -> (... each T) {
  return t;
}

fn F[... each T: Core.Copy & Core.Destroy](t: (... each T)) {
  let unused u: (... each T) = G(t);
}

fn Call(c: C) {
  F((c, 1 as i32));
}

// --- discarded_result.carbon
library "[[@TEST_NAME]]";

fn Sink(n: i32);

class C {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n}; }
  }
  impl as Core.DestroyImpl {
    fn Op(ref self) { Sink(self.n); }
  }
}

fn G[... each T: Core.Copy & Core.Destroy](t: (... each T)) -> (... each T) {
  return t;
}

fn F[... each T: Core.Copy & Core.Destroy](t: (... each T)) {
  G(t);
}

fn Call(c: C) {
  F((1 as i32, c));
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var.carbon'
// CHECK:STDOUT: source_filename = "var.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CSink.Main(i32)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.C.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !14 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_44.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !19
// CHECK:STDOUT:   %.loc8_44.2 = load i32, ptr %.loc8_44.1.n, align 4, !dbg !19
// CHECK:STDOUT:   %.loc8_46.2.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !20
// CHECK:STDOUT:   store i32 %.loc8_44.2, ptr %.loc8_46.2.n, align 4, !dbg !20
// CHECK:STDOUT:   ret void, !dbg !21
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.C.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !23 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_32.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !26
// CHECK:STDOUT:   %.loc11_32.2 = load i32, ptr %.loc11_32.1.n, align 4, !dbg !26
// CHECK:STDOUT:   call void @_CSink.Main(i32 %.loc11_32.2), !dbg !27
// CHECK:STDOUT:   ret void, !dbg !28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr %c) #0 !dbg !30 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple = alloca { ptr, i32, ptr }, align 8, !dbg !35
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple), !dbg !35
// CHECK:STDOUT:   %tuple1 = getelementptr inbounds nuw i8, ptr %tuple, i64 0, !dbg !35
// CHECK:STDOUT:   store ptr %c, ptr %tuple1, align 8, !dbg !35
// CHECK:STDOUT:   %tuple2 = getelementptr inbounds nuw i8, ptr %tuple, i64 8, !dbg !35
// CHECK:STDOUT:   store i32 1, ptr %tuple2, align 4, !dbg !35
// CHECK:STDOUT:   %tuple3 = getelementptr inbounds nuw i8, ptr %tuple, i64 16, !dbg !35
// CHECK:STDOUT:   store ptr %c, ptr %tuple3, align 8, !dbg !35
// CHECK:STDOUT:   call void @_CF.Main.8314094391f87488(ptr %tuple), !dbg !36
// CHECK:STDOUT:   ret void, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.110e9bf3d4971f45:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem2.tuple.elem = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !41
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %tuple.elem2.tuple.elem), !dbg !41
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !41
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !41
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %tuple.elem0.tuple.elem), !dbg !41
// CHECK:STDOUT:   ret void, !dbg !41
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.8314094391f87488(ptr %t) #0 !dbg !43 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %u.var = alloca { { i32 }, i32, { i32 } }, align 4, !dbg !46
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %u.var), !dbg !46
// CHECK:STDOUT:   call void @"_COp.e95eea6de6dc681a:Copy.Core.f15bd2783d50c9ca"(ptr %u.var, ptr %t), !dbg !47
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.384ca70c5d99782c(ptr %u.var), !dbg !46
// CHECK:STDOUT:   ret void, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %t) #0 !dbg !52 {
// CHECK:STDOUT:   call void @"_COp.C.Main:DestroyImpl.Core"(ptr %t), !dbg !55
// CHECK:STDOUT:   ret void, !dbg !57
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.e95eea6de6dc681a:Copy.Core.f15bd2783d50c9ca"(ptr sret({ { i32 }, i32, { i32 } }) %return, ptr %self) #0 !dbg !60 {
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds i8, ptr %self, i64 0, !dbg !70
// CHECK:STDOUT:   %pack.elem.load = load ptr, ptr %pack.elem, align 8, !dbg !70
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !70
// CHECK:STDOUT:   call void @"_COp.C.Main:Copy.Core"(ptr %tuple.elem, ptr %pack.elem.load), !dbg !70
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds i8, ptr %self, i64 8, !dbg !70
// CHECK:STDOUT:   %pack.elem.load2 = load i32, ptr %pack.elem1, align 4, !dbg !70
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !70
// CHECK:STDOUT:   store i32 %pack.elem.load2, ptr %tuple.elem3, align 4, !dbg !70
// CHECK:STDOUT:   %pack.elem4 = getelementptr inbounds i8, ptr %self, i64 16, !dbg !70
// CHECK:STDOUT:   %pack.elem.load5 = load ptr, ptr %pack.elem4, align 8, !dbg !70
// CHECK:STDOUT:   %tuple.elem6 = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !70
// CHECK:STDOUT:   call void @"_COp.C.Main:Copy.Core"(ptr %tuple.elem6, ptr %pack.elem.load5), !dbg !70
// CHECK:STDOUT:   ret void, !dbg !71
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.384ca70c5d99782c(ptr %t) #0 !dbg !73 {
// CHECK:STDOUT:   call void @"_COp.110e9bf3d4971f45:core.SubobjectDestroy.Core"(ptr %t), !dbg !77
// CHECK:STDOUT:   ret void, !dbg !78
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.ac643b3a15d2eb86, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "var.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!9, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !9}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = distinct !DISubprogram(name: "Op", linkageName: "_COp.C.Main:Copy.Core", scope: null, file: !4, line: 8, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !22)
// CHECK:STDOUT: !15 = !DILocalVariable(arg: 1, scope: !14, type: !9)
// CHECK:STDOUT: !19 = !DILocation(line: 8, column: 40, scope: !14)
// CHECK:STDOUT: !20 = !DILocation(line: 8, column: 34, scope: !14)
// CHECK:STDOUT: !21 = !DILocation(line: 8, column: 27, scope: !14)
// CHECK:STDOUT: !22 = !{!15}
// CHECK:STDOUT: !23 = distinct !DISubprogram(name: "Op", linkageName: "_COp.C.Main:DestroyImpl.Core", scope: null, file: !4, line: 11, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !29)
// CHECK:STDOUT: !24 = !DILocalVariable(arg: 1, scope: !23, type: !9)
// CHECK:STDOUT: !26 = !DILocation(line: 11, column: 28, scope: !23)
// CHECK:STDOUT: !27 = !DILocation(line: 11, column: 23, scope: !23)
// CHECK:STDOUT: !28 = !DILocation(line: 11, column: 5, scope: !23)
// CHECK:STDOUT: !29 = !{!24}
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !4, line: 19, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !38)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 1, scope: !30, type: !9)
// CHECK:STDOUT: !35 = !DILocation(line: 20, column: 5, scope: !30)
// CHECK:STDOUT: !36 = !DILocation(line: 20, column: 3, scope: !30)
// CHECK:STDOUT: !37 = !DILocation(line: 19, column: 1, scope: !30)
// CHECK:STDOUT: !38 = !{!31}
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "Op", linkageName: "_COp.110e9bf3d4971f45:core.SubobjectDestroy.Core", scope: null, file: !4, line: 16, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !42)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !9)
// CHECK:STDOUT: !41 = !DILocation(line: 16, column: 3, scope: !39)
// CHECK:STDOUT: !42 = !{!40}
// CHECK:STDOUT: !43 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.8314094391f87488", scope: null, file: !4, line: 15, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !50)
// CHECK:STDOUT: !44 = !DILocalVariable(arg: 1, scope: !43, type: !9)
// CHECK:STDOUT: !46 = !DILocation(line: 16, column: 3, scope: !43)
// CHECK:STDOUT: !47 = !DILocation(line: 16, column: 32, scope: !43)
// CHECK:STDOUT: !49 = !DILocation(line: 15, column: 1, scope: !43)
// CHECK:STDOUT: !50 = !{!44}
// CHECK:STDOUT: !51 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !52 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ac643b3a15d2eb86", scope: null, file: !51, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !58)
// CHECK:STDOUT: !53 = !DILocalVariable(arg: 1, scope: !52, type: !9)
// CHECK:STDOUT: !55 = !DILocation(line: 33, column: 5, scope: !52)
// CHECK:STDOUT: !57 = !DILocation(line: 32, column: 1, scope: !52)
// CHECK:STDOUT: !58 = !{!53}
// CHECK:STDOUT: !59 = !DIFile(filename: "{{.*}}/prelude/copy.carbon", directory: "")
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e95eea6de6dc681a:Copy.Core.f15bd2783d50c9ca", scope: null, file: !59, line: 51, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !72)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !9)
// CHECK:STDOUT: !70 = !DILocation(line: 53, column: 12, scope: !60)
// CHECK:STDOUT: !71 = !DILocation(line: 53, column: 5, scope: !60)
// CHECK:STDOUT: !72 = !{!61}
// CHECK:STDOUT: !73 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.384ca70c5d99782c", scope: null, file: !51, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !79)
// CHECK:STDOUT: !74 = !DILocalVariable(arg: 1, scope: !73, type: !9)
// CHECK:STDOUT: !77 = !DILocation(line: 34, column: 5, scope: !73)
// CHECK:STDOUT: !78 = !DILocation(line: 32, column: 1, scope: !73)
// CHECK:STDOUT: !79 = !{!74}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_from_call.carbon'
// CHECK:STDOUT: source_filename = "let_from_call.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CSink.Main(i32)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.C.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !82 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_44.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !87
// CHECK:STDOUT:   %.loc8_44.2 = load i32, ptr %.loc8_44.1.n, align 4, !dbg !87
// CHECK:STDOUT:   %.loc8_46.2.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !88
// CHECK:STDOUT:   store i32 %.loc8_44.2, ptr %.loc8_46.2.n, align 4, !dbg !88
// CHECK:STDOUT:   ret void, !dbg !89
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.C.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !91 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_32.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !94
// CHECK:STDOUT:   %.loc11_32.2 = load i32, ptr %.loc11_32.1.n, align 4, !dbg !94
// CHECK:STDOUT:   call void @_CSink.Main(i32 %.loc11_32.2), !dbg !95
// CHECK:STDOUT:   ret void, !dbg !96
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr %c) #0 !dbg !98 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple = alloca { ptr, i32 }, align 8, !dbg !102
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple), !dbg !102
// CHECK:STDOUT:   %tuple1 = getelementptr inbounds nuw i8, ptr %tuple, i64 0, !dbg !102
// CHECK:STDOUT:   store ptr %c, ptr %tuple1, align 8, !dbg !102
// CHECK:STDOUT:   %tuple2 = getelementptr inbounds nuw i8, ptr %tuple, i64 8, !dbg !102
// CHECK:STDOUT:   store i32 1, ptr %tuple2, align 4, !dbg !102
// CHECK:STDOUT:   call void @_CF.Main.540021a4b4f2ed99(ptr %tuple), !dbg !103
// CHECK:STDOUT:   ret void, !dbg !104
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.2538e5ba59226c77:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !106 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !108
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !108
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %tuple.elem0.tuple.elem), !dbg !108
// CHECK:STDOUT:   ret void, !dbg !108
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.540021a4b4f2ed99(ptr %t) #0 !dbg !110 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_35.1.temp = alloca { { i32 }, i32 }, align 4, !dbg !114
// CHECK:STDOUT:   %.loc20_35.4.value = alloca { ptr, i32 }, align 8, !dbg !114
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_35.1.temp), !dbg !114
// CHECK:STDOUT:   call void @_CG.Main.540021a4b4f2ed99(ptr %.loc20_35.1.temp, ptr %t), !dbg !114
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_35.4.value), !dbg !114
// CHECK:STDOUT:   %.loc20_35.4 = getelementptr inbounds nuw i8, ptr %.loc20_35.1.temp, i64 0, !dbg !114
// CHECK:STDOUT:   %.loc20_35.41 = getelementptr inbounds nuw i8, ptr %.loc20_35.4.value, i64 0, !dbg !114
// CHECK:STDOUT:   store ptr %.loc20_35.4, ptr %.loc20_35.41, align 8, !dbg !114
// CHECK:STDOUT:   %.loc20_35.42 = getelementptr inbounds nuw i8, ptr %.loc20_35.1.temp, i64 4, !dbg !114
// CHECK:STDOUT:   %.loc20_35.43 = getelementptr inbounds nuw i8, ptr %.loc20_35.4.value, i64 8, !dbg !114
// CHECK:STDOUT:   %.loc20_35.44 = load i32, ptr %.loc20_35.42, align 4, !dbg !114
// CHECK:STDOUT:   store i32 %.loc20_35.44, ptr %.loc20_35.43, align 4, !dbg !114
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9216f27fbf4d4c21(ptr %.loc20_35.1.temp), !dbg !114
// CHECK:STDOUT:   ret void, !dbg !117
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %t) #0 !dbg !119 {
// CHECK:STDOUT:   call void @"_COp.C.Main:DestroyImpl.Core"(ptr %t), !dbg !122
// CHECK:STDOUT:   ret void, !dbg !124
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CG.Main.540021a4b4f2ed99(ptr sret({ { i32 }, i32 }) %return, ptr %t) #0 !dbg !126 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.e95eea6de6dc681a:Copy.Core.6bb2693f177927b1"(ptr %return, ptr %t), !dbg !131
// CHECK:STDOUT:   ret void, !dbg !132
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.9216f27fbf4d4c21(ptr %t) #0 !dbg !134 {
// CHECK:STDOUT:   call void @"_COp.2538e5ba59226c77:core.SubobjectDestroy.Core"(ptr %t), !dbg !138
// CHECK:STDOUT:   ret void, !dbg !139
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.e95eea6de6dc681a:Copy.Core.6bb2693f177927b1"(ptr sret({ { i32 }, i32 }) %return, ptr %self) #0 !dbg !141 {
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds i8, ptr %self, i64 0, !dbg !151
// CHECK:STDOUT:   %pack.elem.load = load ptr, ptr %pack.elem, align 8, !dbg !151
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !151
// CHECK:STDOUT:   call void @"_COp.C.Main:Copy.Core"(ptr %tuple.elem, ptr %pack.elem.load), !dbg !151
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds i8, ptr %self, i64 8, !dbg !151
// CHECK:STDOUT:   %pack.elem.load2 = load i32, ptr %pack.elem1, align 4, !dbg !151
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !151
// CHECK:STDOUT:   store i32 %pack.elem.load2, ptr %tuple.elem3, align 4, !dbg !151
// CHECK:STDOUT:   ret void, !dbg !152
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!81}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!9, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !9}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !51 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !59 = !DIFile(filename: "{{.*}}/prelude/copy.carbon", directory: "")
// CHECK:STDOUT: !80 = !DIFile(filename: "let_from_call.carbon", directory: "")
// CHECK:STDOUT: !81 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !80, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !82 = distinct !DISubprogram(name: "Op", linkageName: "_COp.C.Main:Copy.Core", scope: null, file: !80, line: 8, type: !11, spFlags: DISPFlagDefinition, unit: !81, retainedNodes: !90)
// CHECK:STDOUT: !83 = !DILocalVariable(arg: 1, scope: !82, type: !9)
// CHECK:STDOUT: !87 = !DILocation(line: 8, column: 40, scope: !82)
// CHECK:STDOUT: !88 = !DILocation(line: 8, column: 34, scope: !82)
// CHECK:STDOUT: !89 = !DILocation(line: 8, column: 27, scope: !82)
// CHECK:STDOUT: !90 = !{!83}
// CHECK:STDOUT: !91 = distinct !DISubprogram(name: "Op", linkageName: "_COp.C.Main:DestroyImpl.Core", scope: null, file: !80, line: 11, type: !13, spFlags: DISPFlagDefinition, unit: !81, retainedNodes: !97)
// CHECK:STDOUT: !92 = !DILocalVariable(arg: 1, scope: !91, type: !9)
// CHECK:STDOUT: !94 = !DILocation(line: 11, column: 28, scope: !91)
// CHECK:STDOUT: !95 = !DILocation(line: 11, column: 23, scope: !91)
// CHECK:STDOUT: !96 = !DILocation(line: 11, column: 5, scope: !91)
// CHECK:STDOUT: !97 = !{!92}
// CHECK:STDOUT: !98 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !80, line: 23, type: !13, spFlags: DISPFlagDefinition, unit: !81, retainedNodes: !105)
// CHECK:STDOUT: !99 = !DILocalVariable(arg: 1, scope: !98, type: !9)
// CHECK:STDOUT: !102 = !DILocation(line: 24, column: 5, scope: !98)
// CHECK:STDOUT: !103 = !DILocation(line: 24, column: 3, scope: !98)
// CHECK:STDOUT: !104 = !DILocation(line: 23, column: 1, scope: !98)
// CHECK:STDOUT: !105 = !{!99}
// CHECK:STDOUT: !106 = distinct !DISubprogram(name: "Op", linkageName: "_COp.2538e5ba59226c77:core.SubobjectDestroy.Core", scope: null, file: !80, line: 20, type: !13, spFlags: DISPFlagDefinition, unit: !81, retainedNodes: !109)
// CHECK:STDOUT: !107 = !DILocalVariable(arg: 1, scope: !106, type: !9)
// CHECK:STDOUT: !108 = !DILocation(line: 20, column: 32, scope: !106)
// CHECK:STDOUT: !109 = !{!107}
// CHECK:STDOUT: !110 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.540021a4b4f2ed99", scope: null, file: !80, line: 19, type: !13, spFlags: DISPFlagDefinition, unit: !81, retainedNodes: !118)
// CHECK:STDOUT: !111 = !DILocalVariable(arg: 1, scope: !110, type: !9)
// CHECK:STDOUT: !114 = !DILocation(line: 20, column: 32, scope: !110)
// CHECK:STDOUT: !117 = !DILocation(line: 19, column: 1, scope: !110)
// CHECK:STDOUT: !118 = !{!111}
// CHECK:STDOUT: !119 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ac643b3a15d2eb86", scope: null, file: !51, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !81, retainedNodes: !125)
// CHECK:STDOUT: !120 = !DILocalVariable(arg: 1, scope: !119, type: !9)
// CHECK:STDOUT: !122 = !DILocation(line: 33, column: 5, scope: !119)
// CHECK:STDOUT: !124 = !DILocation(line: 32, column: 1, scope: !119)
// CHECK:STDOUT: !125 = !{!120}
// CHECK:STDOUT: !126 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.540021a4b4f2ed99", scope: null, file: !80, line: 15, type: !11, spFlags: DISPFlagDefinition, unit: !81, retainedNodes: !133)
// CHECK:STDOUT: !127 = !DILocalVariable(arg: 1, scope: !126, type: !9)
// CHECK:STDOUT: !131 = !DILocation(line: 16, column: 10, scope: !126)
// CHECK:STDOUT: !132 = !DILocation(line: 16, column: 3, scope: !126)
// CHECK:STDOUT: !133 = !{!127}
// CHECK:STDOUT: !134 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.9216f27fbf4d4c21", scope: null, file: !51, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !81, retainedNodes: !140)
// CHECK:STDOUT: !135 = !DILocalVariable(arg: 1, scope: !134, type: !9)
// CHECK:STDOUT: !138 = !DILocation(line: 34, column: 5, scope: !134)
// CHECK:STDOUT: !139 = !DILocation(line: 32, column: 1, scope: !134)
// CHECK:STDOUT: !140 = !{!135}
// CHECK:STDOUT: !141 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e95eea6de6dc681a:Copy.Core.6bb2693f177927b1", scope: null, file: !59, line: 51, type: !11, spFlags: DISPFlagDefinition, unit: !81, retainedNodes: !153)
// CHECK:STDOUT: !142 = !DILocalVariable(arg: 1, scope: !141, type: !9)
// CHECK:STDOUT: !151 = !DILocation(line: 53, column: 12, scope: !141)
// CHECK:STDOUT: !152 = !DILocation(line: 53, column: 5, scope: !141)
// CHECK:STDOUT: !153 = !{!142}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'discarded_result.carbon'
// CHECK:STDOUT: source_filename = "discarded_result.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CSink.Main(i32)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.C.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !156 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_44.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !161
// CHECK:STDOUT:   %.loc8_44.2 = load i32, ptr %.loc8_44.1.n, align 4, !dbg !161
// CHECK:STDOUT:   %.loc8_46.2.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !162
// CHECK:STDOUT:   store i32 %.loc8_44.2, ptr %.loc8_46.2.n, align 4, !dbg !162
// CHECK:STDOUT:   ret void, !dbg !163
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.C.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !165 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_32.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !168
// CHECK:STDOUT:   %.loc11_32.2 = load i32, ptr %.loc11_32.1.n, align 4, !dbg !168
// CHECK:STDOUT:   call void @_CSink.Main(i32 %.loc11_32.2), !dbg !169
// CHECK:STDOUT:   ret void, !dbg !170
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr %c) #0 !dbg !172 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple = alloca { i32, ptr }, align 8, !dbg !176
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple), !dbg !176
// CHECK:STDOUT:   %tuple1 = getelementptr inbounds nuw i8, ptr %tuple, i64 0, !dbg !176
// CHECK:STDOUT:   store i32 1, ptr %tuple1, align 4, !dbg !176
// CHECK:STDOUT:   %tuple2 = getelementptr inbounds nuw i8, ptr %tuple, i64 8, !dbg !176
// CHECK:STDOUT:   store ptr %c, ptr %tuple2, align 8, !dbg !176
// CHECK:STDOUT:   call void @_CF.Main.8c108758c5d8e30a(ptr %tuple), !dbg !177
// CHECK:STDOUT:   ret void, !dbg !178
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.467ae9c599cb6fcc:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !180 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !182
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %tuple.elem1.tuple.elem), !dbg !182
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !182
// CHECK:STDOUT:   ret void, !dbg !182
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.8c108758c5d8e30a(ptr %t) #0 !dbg !184 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_6.1.temp = alloca { i32, { i32 } }, align 4, !dbg !188
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_6.1.temp), !dbg !188
// CHECK:STDOUT:   call void @_CG.Main.8c108758c5d8e30a(ptr %.loc20_6.1.temp, ptr %t), !dbg !188
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e4bfcc05308c5a47(ptr %.loc20_6.1.temp), !dbg !188
// CHECK:STDOUT:   ret void, !dbg !189
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %t) #0 !dbg !191 {
// CHECK:STDOUT:   call void @"_COp.C.Main:DestroyImpl.Core"(ptr %t), !dbg !194
// CHECK:STDOUT:   ret void, !dbg !196
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CG.Main.8c108758c5d8e30a(ptr sret({ i32, { i32 } }) %return, ptr %t) #0 !dbg !198 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.e95eea6de6dc681a:Copy.Core.391451b5125d3d60"(ptr %return, ptr %t), !dbg !203
// CHECK:STDOUT:   ret void, !dbg !204
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.e4bfcc05308c5a47(ptr %t) #0 !dbg !206 {
// CHECK:STDOUT:   call void @"_COp.467ae9c599cb6fcc:core.SubobjectDestroy.Core"(ptr %t), !dbg !210
// CHECK:STDOUT:   ret void, !dbg !211
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.e95eea6de6dc681a:Copy.Core.391451b5125d3d60"(ptr sret({ i32, { i32 } }) %return, ptr %self) #0 !dbg !213 {
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds i8, ptr %self, i64 0, !dbg !223
// CHECK:STDOUT:   %pack.elem.load = load i32, ptr %pack.elem, align 4, !dbg !223
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !223
// CHECK:STDOUT:   store i32 %pack.elem.load, ptr %tuple.elem, align 4, !dbg !223
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds i8, ptr %self, i64 8, !dbg !223
// CHECK:STDOUT:   %pack.elem.load2 = load ptr, ptr %pack.elem1, align 8, !dbg !223
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !223
// CHECK:STDOUT:   call void @"_COp.C.Main:Copy.Core"(ptr %tuple.elem3, ptr %pack.elem.load2), !dbg !223
// CHECK:STDOUT:   ret void, !dbg !224
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!155}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!9, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !9}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !51 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !59 = !DIFile(filename: "{{.*}}/prelude/copy.carbon", directory: "")
// CHECK:STDOUT: !154 = !DIFile(filename: "discarded_result.carbon", directory: "")
// CHECK:STDOUT: !155 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !154, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !156 = distinct !DISubprogram(name: "Op", linkageName: "_COp.C.Main:Copy.Core", scope: null, file: !154, line: 8, type: !11, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !164)
// CHECK:STDOUT: !157 = !DILocalVariable(arg: 1, scope: !156, type: !9)
// CHECK:STDOUT: !161 = !DILocation(line: 8, column: 40, scope: !156)
// CHECK:STDOUT: !162 = !DILocation(line: 8, column: 34, scope: !156)
// CHECK:STDOUT: !163 = !DILocation(line: 8, column: 27, scope: !156)
// CHECK:STDOUT: !164 = !{!157}
// CHECK:STDOUT: !165 = distinct !DISubprogram(name: "Op", linkageName: "_COp.C.Main:DestroyImpl.Core", scope: null, file: !154, line: 11, type: !13, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !171)
// CHECK:STDOUT: !166 = !DILocalVariable(arg: 1, scope: !165, type: !9)
// CHECK:STDOUT: !168 = !DILocation(line: 11, column: 28, scope: !165)
// CHECK:STDOUT: !169 = !DILocation(line: 11, column: 23, scope: !165)
// CHECK:STDOUT: !170 = !DILocation(line: 11, column: 5, scope: !165)
// CHECK:STDOUT: !171 = !{!166}
// CHECK:STDOUT: !172 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !154, line: 23, type: !13, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !179)
// CHECK:STDOUT: !173 = !DILocalVariable(arg: 1, scope: !172, type: !9)
// CHECK:STDOUT: !176 = !DILocation(line: 24, column: 5, scope: !172)
// CHECK:STDOUT: !177 = !DILocation(line: 24, column: 3, scope: !172)
// CHECK:STDOUT: !178 = !DILocation(line: 23, column: 1, scope: !172)
// CHECK:STDOUT: !179 = !{!173}
// CHECK:STDOUT: !180 = distinct !DISubprogram(name: "Op", linkageName: "_COp.467ae9c599cb6fcc:core.SubobjectDestroy.Core", scope: null, file: !154, line: 20, type: !13, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !183)
// CHECK:STDOUT: !181 = !DILocalVariable(arg: 1, scope: !180, type: !9)
// CHECK:STDOUT: !182 = !DILocation(line: 20, column: 3, scope: !180)
// CHECK:STDOUT: !183 = !{!181}
// CHECK:STDOUT: !184 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.8c108758c5d8e30a", scope: null, file: !154, line: 19, type: !13, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !190)
// CHECK:STDOUT: !185 = !DILocalVariable(arg: 1, scope: !184, type: !9)
// CHECK:STDOUT: !188 = !DILocation(line: 20, column: 3, scope: !184)
// CHECK:STDOUT: !189 = !DILocation(line: 19, column: 1, scope: !184)
// CHECK:STDOUT: !190 = !{!185}
// CHECK:STDOUT: !191 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ac643b3a15d2eb86", scope: null, file: !51, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !197)
// CHECK:STDOUT: !192 = !DILocalVariable(arg: 1, scope: !191, type: !9)
// CHECK:STDOUT: !194 = !DILocation(line: 33, column: 5, scope: !191)
// CHECK:STDOUT: !196 = !DILocation(line: 32, column: 1, scope: !191)
// CHECK:STDOUT: !197 = !{!192}
// CHECK:STDOUT: !198 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.8c108758c5d8e30a", scope: null, file: !154, line: 15, type: !11, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !205)
// CHECK:STDOUT: !199 = !DILocalVariable(arg: 1, scope: !198, type: !9)
// CHECK:STDOUT: !203 = !DILocation(line: 16, column: 10, scope: !198)
// CHECK:STDOUT: !204 = !DILocation(line: 16, column: 3, scope: !198)
// CHECK:STDOUT: !205 = !{!199}
// CHECK:STDOUT: !206 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.e4bfcc05308c5a47", scope: null, file: !51, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !212)
// CHECK:STDOUT: !207 = !DILocalVariable(arg: 1, scope: !206, type: !9)
// CHECK:STDOUT: !210 = !DILocation(line: 34, column: 5, scope: !206)
// CHECK:STDOUT: !211 = !DILocation(line: 32, column: 1, scope: !206)
// CHECK:STDOUT: !212 = !{!207}
// CHECK:STDOUT: !213 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e95eea6de6dc681a:Copy.Core.391451b5125d3d60", scope: null, file: !59, line: 51, type: !11, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !225)
// CHECK:STDOUT: !214 = !DILocalVariable(arg: 1, scope: !213, type: !9)
// CHECK:STDOUT: !223 = !DILocation(line: 53, column: 12, scope: !213)
// CHECK:STDOUT: !224 = !DILocation(line: 53, column: 5, scope: !213)
// CHECK:STDOUT: !225 = !{!214}
// CHECK:STDOUT:
