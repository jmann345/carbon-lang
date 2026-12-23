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
// CHECK:STDOUT:   %.loc16_32.6.tuple.elem = getelementptr inbounds nuw i8, ptr %t, i64 0, !dbg !47
// CHECK:STDOUT:   %.loc16_32.6.tuple.elem.load = load ptr, ptr %.loc16_32.6.tuple.elem, align 8, !dbg !47
// CHECK:STDOUT:   %.loc16_32.10.tuple.elem = getelementptr inbounds nuw i8, ptr %u.var, i64 0, !dbg !47
// CHECK:STDOUT:   call void @"_COp.C.Main:Copy.Core"(ptr %.loc16_32.10.tuple.elem, ptr %.loc16_32.6.tuple.elem.load), !dbg !47
// CHECK:STDOUT:   %.loc16_32.6.tuple.elem1 = getelementptr inbounds nuw i8, ptr %t, i64 8, !dbg !47
// CHECK:STDOUT:   %.loc16_32.6.tuple.elem.load2 = load i32, ptr %.loc16_32.6.tuple.elem1, align 4, !dbg !47
// CHECK:STDOUT:   %.loc16_32.10.tuple.elem3 = getelementptr inbounds nuw i8, ptr %u.var, i64 4, !dbg !47
// CHECK:STDOUT:   store i32 %.loc16_32.6.tuple.elem.load2, ptr %.loc16_32.10.tuple.elem3, align 4, !dbg !47
// CHECK:STDOUT:   %.loc16_32.6.tuple.elem4 = getelementptr inbounds nuw i8, ptr %t, i64 16, !dbg !47
// CHECK:STDOUT:   %.loc16_32.6.tuple.elem.load5 = load ptr, ptr %.loc16_32.6.tuple.elem4, align 8, !dbg !47
// CHECK:STDOUT:   %.loc16_32.10.tuple.elem6 = getelementptr inbounds nuw i8, ptr %u.var, i64 8, !dbg !47
// CHECK:STDOUT:   call void @"_COp.C.Main:Copy.Core"(ptr %.loc16_32.10.tuple.elem6, ptr %.loc16_32.6.tuple.elem.load5), !dbg !47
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
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.384ca70c5d99782c(ptr %t) #0 !dbg !59 {
// CHECK:STDOUT:   call void @"_COp.110e9bf3d4971f45:core.SubobjectDestroy.Core"(ptr %t), !dbg !63
// CHECK:STDOUT:   ret void, !dbg !64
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
// CHECK:STDOUT: !59 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.384ca70c5d99782c", scope: null, file: !51, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !65)
// CHECK:STDOUT: !60 = !DILocalVariable(arg: 1, scope: !59, type: !9)
// CHECK:STDOUT: !63 = !DILocation(line: 34, column: 5, scope: !59)
// CHECK:STDOUT: !64 = !DILocation(line: 32, column: 1, scope: !59)
// CHECK:STDOUT: !65 = !{!60}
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
// CHECK:STDOUT: define void @"_COp.C.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !68 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_44.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !73
// CHECK:STDOUT:   %.loc8_44.2 = load i32, ptr %.loc8_44.1.n, align 4, !dbg !73
// CHECK:STDOUT:   %.loc8_46.2.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !74
// CHECK:STDOUT:   store i32 %.loc8_44.2, ptr %.loc8_46.2.n, align 4, !dbg !74
// CHECK:STDOUT:   ret void, !dbg !75
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.C.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !77 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_32.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !80
// CHECK:STDOUT:   %.loc11_32.2 = load i32, ptr %.loc11_32.1.n, align 4, !dbg !80
// CHECK:STDOUT:   call void @_CSink.Main(i32 %.loc11_32.2), !dbg !81
// CHECK:STDOUT:   ret void, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr %c) #0 !dbg !84 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple = alloca <{ ptr, i32 }>, align 8, !dbg !88
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple), !dbg !88
// CHECK:STDOUT:   %tuple1 = getelementptr inbounds nuw i8, ptr %tuple, i64 0, !dbg !88
// CHECK:STDOUT:   store ptr %c, ptr %tuple1, align 8, !dbg !88
// CHECK:STDOUT:   %tuple2 = getelementptr inbounds nuw i8, ptr %tuple, i64 8, !dbg !88
// CHECK:STDOUT:   store i32 1, ptr %tuple2, align 4, !dbg !88
// CHECK:STDOUT:   call void @_CF.Main.540021a4b4f2ed99(ptr %tuple), !dbg !89
// CHECK:STDOUT:   ret void, !dbg !90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.2538e5ba59226c77:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !92 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !94
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !94
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %tuple.elem0.tuple.elem), !dbg !94
// CHECK:STDOUT:   ret void, !dbg !94
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.540021a4b4f2ed99(ptr %t) #0 !dbg !96 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_35.1.temp = alloca { { i32 }, i32 }, align 4, !dbg !100
// CHECK:STDOUT:   %.loc20_35.4.value = alloca <{ ptr, i32 }>, align 8, !dbg !100
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_35.1.temp), !dbg !100
// CHECK:STDOUT:   call void @_CG.Main.540021a4b4f2ed99(ptr %.loc20_35.1.temp, ptr %t), !dbg !100
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_35.4.value), !dbg !100
// CHECK:STDOUT:   %.loc20_35.4 = getelementptr inbounds nuw i8, ptr %.loc20_35.1.temp, i64 0, !dbg !100
// CHECK:STDOUT:   %.loc20_35.41 = getelementptr inbounds nuw i8, ptr %.loc20_35.4.value, i64 0, !dbg !100
// CHECK:STDOUT:   store ptr %.loc20_35.4, ptr %.loc20_35.41, align 8, !dbg !100
// CHECK:STDOUT:   %.loc20_35.42 = getelementptr inbounds nuw i8, ptr %.loc20_35.1.temp, i64 4, !dbg !100
// CHECK:STDOUT:   %.loc20_35.43 = getelementptr inbounds nuw i8, ptr %.loc20_35.4.value, i64 8, !dbg !100
// CHECK:STDOUT:   %.loc20_35.44 = load i32, ptr %.loc20_35.42, align 4, !dbg !100
// CHECK:STDOUT:   store i32 %.loc20_35.44, ptr %.loc20_35.43, align 4, !dbg !100
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9216f27fbf4d4c21(ptr %.loc20_35.1.temp), !dbg !100
// CHECK:STDOUT:   ret void, !dbg !103
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %t) #0 !dbg !105 {
// CHECK:STDOUT:   call void @"_COp.C.Main:DestroyImpl.Core"(ptr %t), !dbg !108
// CHECK:STDOUT:   ret void, !dbg !110
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CG.Main.540021a4b4f2ed99(ptr sret({ { i32 }, i32 }) %return, ptr %t) #0 !dbg !112 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_10.6.tuple.elem = getelementptr inbounds nuw i8, ptr %t, i64 0, !dbg !117
// CHECK:STDOUT:   %.loc16_10.6.tuple.elem.load = load ptr, ptr %.loc16_10.6.tuple.elem, align 8, !dbg !117
// CHECK:STDOUT:   %.loc16_10.10.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !117
// CHECK:STDOUT:   call void @"_COp.C.Main:Copy.Core"(ptr %.loc16_10.10.tuple.elem, ptr %.loc16_10.6.tuple.elem.load), !dbg !117
// CHECK:STDOUT:   %.loc16_10.6.tuple.elem1 = getelementptr inbounds nuw i8, ptr %t, i64 8, !dbg !117
// CHECK:STDOUT:   %.loc16_10.6.tuple.elem.load2 = load i32, ptr %.loc16_10.6.tuple.elem1, align 4, !dbg !117
// CHECK:STDOUT:   %.loc16_10.10.tuple.elem3 = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !117
// CHECK:STDOUT:   store i32 %.loc16_10.6.tuple.elem.load2, ptr %.loc16_10.10.tuple.elem3, align 4, !dbg !117
// CHECK:STDOUT:   ret void, !dbg !118
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.9216f27fbf4d4c21(ptr %t) #0 !dbg !120 {
// CHECK:STDOUT:   call void @"_COp.2538e5ba59226c77:core.SubobjectDestroy.Core"(ptr %t), !dbg !124
// CHECK:STDOUT:   ret void, !dbg !125
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!67}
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
// CHECK:STDOUT: !66 = !DIFile(filename: "let_from_call.carbon", directory: "")
// CHECK:STDOUT: !67 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !66, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !68 = distinct !DISubprogram(name: "Op", linkageName: "_COp.C.Main:Copy.Core", scope: null, file: !66, line: 8, type: !11, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !76)
// CHECK:STDOUT: !69 = !DILocalVariable(arg: 1, scope: !68, type: !9)
// CHECK:STDOUT: !73 = !DILocation(line: 8, column: 40, scope: !68)
// CHECK:STDOUT: !74 = !DILocation(line: 8, column: 34, scope: !68)
// CHECK:STDOUT: !75 = !DILocation(line: 8, column: 27, scope: !68)
// CHECK:STDOUT: !76 = !{!69}
// CHECK:STDOUT: !77 = distinct !DISubprogram(name: "Op", linkageName: "_COp.C.Main:DestroyImpl.Core", scope: null, file: !66, line: 11, type: !13, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !83)
// CHECK:STDOUT: !78 = !DILocalVariable(arg: 1, scope: !77, type: !9)
// CHECK:STDOUT: !80 = !DILocation(line: 11, column: 28, scope: !77)
// CHECK:STDOUT: !81 = !DILocation(line: 11, column: 23, scope: !77)
// CHECK:STDOUT: !82 = !DILocation(line: 11, column: 5, scope: !77)
// CHECK:STDOUT: !83 = !{!78}
// CHECK:STDOUT: !84 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !66, line: 23, type: !13, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !91)
// CHECK:STDOUT: !85 = !DILocalVariable(arg: 1, scope: !84, type: !9)
// CHECK:STDOUT: !88 = !DILocation(line: 24, column: 5, scope: !84)
// CHECK:STDOUT: !89 = !DILocation(line: 24, column: 3, scope: !84)
// CHECK:STDOUT: !90 = !DILocation(line: 23, column: 1, scope: !84)
// CHECK:STDOUT: !91 = !{!85}
// CHECK:STDOUT: !92 = distinct !DISubprogram(name: "Op", linkageName: "_COp.2538e5ba59226c77:core.SubobjectDestroy.Core", scope: null, file: !66, line: 20, type: !13, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !95)
// CHECK:STDOUT: !93 = !DILocalVariable(arg: 1, scope: !92, type: !9)
// CHECK:STDOUT: !94 = !DILocation(line: 20, column: 32, scope: !92)
// CHECK:STDOUT: !95 = !{!93}
// CHECK:STDOUT: !96 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.540021a4b4f2ed99", scope: null, file: !66, line: 19, type: !13, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !104)
// CHECK:STDOUT: !97 = !DILocalVariable(arg: 1, scope: !96, type: !9)
// CHECK:STDOUT: !100 = !DILocation(line: 20, column: 32, scope: !96)
// CHECK:STDOUT: !103 = !DILocation(line: 19, column: 1, scope: !96)
// CHECK:STDOUT: !104 = !{!97}
// CHECK:STDOUT: !105 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ac643b3a15d2eb86", scope: null, file: !51, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !111)
// CHECK:STDOUT: !106 = !DILocalVariable(arg: 1, scope: !105, type: !9)
// CHECK:STDOUT: !108 = !DILocation(line: 33, column: 5, scope: !105)
// CHECK:STDOUT: !110 = !DILocation(line: 32, column: 1, scope: !105)
// CHECK:STDOUT: !111 = !{!106}
// CHECK:STDOUT: !112 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.540021a4b4f2ed99", scope: null, file: !66, line: 15, type: !11, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !119)
// CHECK:STDOUT: !113 = !DILocalVariable(arg: 1, scope: !112, type: !9)
// CHECK:STDOUT: !117 = !DILocation(line: 16, column: 10, scope: !112)
// CHECK:STDOUT: !118 = !DILocation(line: 16, column: 3, scope: !112)
// CHECK:STDOUT: !119 = !{!113}
// CHECK:STDOUT: !120 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.9216f27fbf4d4c21", scope: null, file: !51, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !126)
// CHECK:STDOUT: !121 = !DILocalVariable(arg: 1, scope: !120, type: !9)
// CHECK:STDOUT: !124 = !DILocation(line: 34, column: 5, scope: !120)
// CHECK:STDOUT: !125 = !DILocation(line: 32, column: 1, scope: !120)
// CHECK:STDOUT: !126 = !{!121}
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
// CHECK:STDOUT: define void @"_COp.C.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !129 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_44.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !134
// CHECK:STDOUT:   %.loc8_44.2 = load i32, ptr %.loc8_44.1.n, align 4, !dbg !134
// CHECK:STDOUT:   %.loc8_46.2.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !135
// CHECK:STDOUT:   store i32 %.loc8_44.2, ptr %.loc8_46.2.n, align 4, !dbg !135
// CHECK:STDOUT:   ret void, !dbg !136
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.C.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !138 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_32.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !141
// CHECK:STDOUT:   %.loc11_32.2 = load i32, ptr %.loc11_32.1.n, align 4, !dbg !141
// CHECK:STDOUT:   call void @_CSink.Main(i32 %.loc11_32.2), !dbg !142
// CHECK:STDOUT:   ret void, !dbg !143
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr %c) #0 !dbg !145 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple = alloca { i32, ptr }, align 8, !dbg !149
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple), !dbg !149
// CHECK:STDOUT:   %tuple1 = getelementptr inbounds nuw i8, ptr %tuple, i64 0, !dbg !149
// CHECK:STDOUT:   store i32 1, ptr %tuple1, align 4, !dbg !149
// CHECK:STDOUT:   %tuple2 = getelementptr inbounds nuw i8, ptr %tuple, i64 8, !dbg !149
// CHECK:STDOUT:   store ptr %c, ptr %tuple2, align 8, !dbg !149
// CHECK:STDOUT:   call void @_CF.Main.8c108758c5d8e30a(ptr %tuple), !dbg !150
// CHECK:STDOUT:   ret void, !dbg !151
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.467ae9c599cb6fcc:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !153 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !155
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %tuple.elem1.tuple.elem), !dbg !155
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !155
// CHECK:STDOUT:   ret void, !dbg !155
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.8c108758c5d8e30a(ptr %t) #0 !dbg !157 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_6.1.temp = alloca { i32, { i32 } }, align 4, !dbg !161
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_6.1.temp), !dbg !161
// CHECK:STDOUT:   call void @_CG.Main.8c108758c5d8e30a(ptr %.loc20_6.1.temp, ptr %t), !dbg !161
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e4bfcc05308c5a47(ptr %.loc20_6.1.temp), !dbg !161
// CHECK:STDOUT:   ret void, !dbg !162
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %t) #0 !dbg !164 {
// CHECK:STDOUT:   call void @"_COp.C.Main:DestroyImpl.Core"(ptr %t), !dbg !167
// CHECK:STDOUT:   ret void, !dbg !169
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CG.Main.8c108758c5d8e30a(ptr sret({ i32, { i32 } }) %return, ptr %t) #0 !dbg !171 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_10.6.tuple.elem = getelementptr inbounds nuw i8, ptr %t, i64 0, !dbg !176
// CHECK:STDOUT:   %.loc16_10.6.tuple.elem.load = load i32, ptr %.loc16_10.6.tuple.elem, align 4, !dbg !176
// CHECK:STDOUT:   %.loc16_10.10.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !176
// CHECK:STDOUT:   store i32 %.loc16_10.6.tuple.elem.load, ptr %.loc16_10.10.tuple.elem, align 4, !dbg !176
// CHECK:STDOUT:   %.loc16_10.6.tuple.elem1 = getelementptr inbounds nuw i8, ptr %t, i64 8, !dbg !176
// CHECK:STDOUT:   %.loc16_10.6.tuple.elem.load2 = load ptr, ptr %.loc16_10.6.tuple.elem1, align 8, !dbg !176
// CHECK:STDOUT:   %.loc16_10.10.tuple.elem3 = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !176
// CHECK:STDOUT:   call void @"_COp.C.Main:Copy.Core"(ptr %.loc16_10.10.tuple.elem3, ptr %.loc16_10.6.tuple.elem.load2), !dbg !176
// CHECK:STDOUT:   ret void, !dbg !177
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.e4bfcc05308c5a47(ptr %t) #0 !dbg !179 {
// CHECK:STDOUT:   call void @"_COp.467ae9c599cb6fcc:core.SubobjectDestroy.Core"(ptr %t), !dbg !183
// CHECK:STDOUT:   ret void, !dbg !184
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!128}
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
// CHECK:STDOUT: !127 = !DIFile(filename: "discarded_result.carbon", directory: "")
// CHECK:STDOUT: !128 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !127, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !129 = distinct !DISubprogram(name: "Op", linkageName: "_COp.C.Main:Copy.Core", scope: null, file: !127, line: 8, type: !11, spFlags: DISPFlagDefinition, unit: !128, retainedNodes: !137)
// CHECK:STDOUT: !130 = !DILocalVariable(arg: 1, scope: !129, type: !9)
// CHECK:STDOUT: !134 = !DILocation(line: 8, column: 40, scope: !129)
// CHECK:STDOUT: !135 = !DILocation(line: 8, column: 34, scope: !129)
// CHECK:STDOUT: !136 = !DILocation(line: 8, column: 27, scope: !129)
// CHECK:STDOUT: !137 = !{!130}
// CHECK:STDOUT: !138 = distinct !DISubprogram(name: "Op", linkageName: "_COp.C.Main:DestroyImpl.Core", scope: null, file: !127, line: 11, type: !13, spFlags: DISPFlagDefinition, unit: !128, retainedNodes: !144)
// CHECK:STDOUT: !139 = !DILocalVariable(arg: 1, scope: !138, type: !9)
// CHECK:STDOUT: !141 = !DILocation(line: 11, column: 28, scope: !138)
// CHECK:STDOUT: !142 = !DILocation(line: 11, column: 23, scope: !138)
// CHECK:STDOUT: !143 = !DILocation(line: 11, column: 5, scope: !138)
// CHECK:STDOUT: !144 = !{!139}
// CHECK:STDOUT: !145 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !127, line: 23, type: !13, spFlags: DISPFlagDefinition, unit: !128, retainedNodes: !152)
// CHECK:STDOUT: !146 = !DILocalVariable(arg: 1, scope: !145, type: !9)
// CHECK:STDOUT: !149 = !DILocation(line: 24, column: 5, scope: !145)
// CHECK:STDOUT: !150 = !DILocation(line: 24, column: 3, scope: !145)
// CHECK:STDOUT: !151 = !DILocation(line: 23, column: 1, scope: !145)
// CHECK:STDOUT: !152 = !{!146}
// CHECK:STDOUT: !153 = distinct !DISubprogram(name: "Op", linkageName: "_COp.467ae9c599cb6fcc:core.SubobjectDestroy.Core", scope: null, file: !127, line: 20, type: !13, spFlags: DISPFlagDefinition, unit: !128, retainedNodes: !156)
// CHECK:STDOUT: !154 = !DILocalVariable(arg: 1, scope: !153, type: !9)
// CHECK:STDOUT: !155 = !DILocation(line: 20, column: 3, scope: !153)
// CHECK:STDOUT: !156 = !{!154}
// CHECK:STDOUT: !157 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.8c108758c5d8e30a", scope: null, file: !127, line: 19, type: !13, spFlags: DISPFlagDefinition, unit: !128, retainedNodes: !163)
// CHECK:STDOUT: !158 = !DILocalVariable(arg: 1, scope: !157, type: !9)
// CHECK:STDOUT: !161 = !DILocation(line: 20, column: 3, scope: !157)
// CHECK:STDOUT: !162 = !DILocation(line: 19, column: 1, scope: !157)
// CHECK:STDOUT: !163 = !{!158}
// CHECK:STDOUT: !164 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ac643b3a15d2eb86", scope: null, file: !51, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !128, retainedNodes: !170)
// CHECK:STDOUT: !165 = !DILocalVariable(arg: 1, scope: !164, type: !9)
// CHECK:STDOUT: !167 = !DILocation(line: 33, column: 5, scope: !164)
// CHECK:STDOUT: !169 = !DILocation(line: 32, column: 1, scope: !164)
// CHECK:STDOUT: !170 = !{!165}
// CHECK:STDOUT: !171 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.8c108758c5d8e30a", scope: null, file: !127, line: 15, type: !11, spFlags: DISPFlagDefinition, unit: !128, retainedNodes: !178)
// CHECK:STDOUT: !172 = !DILocalVariable(arg: 1, scope: !171, type: !9)
// CHECK:STDOUT: !176 = !DILocation(line: 16, column: 10, scope: !171)
// CHECK:STDOUT: !177 = !DILocation(line: 16, column: 3, scope: !171)
// CHECK:STDOUT: !178 = !{!172}
// CHECK:STDOUT: !179 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.e4bfcc05308c5a47", scope: null, file: !51, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !128, retainedNodes: !185)
// CHECK:STDOUT: !180 = !DILocalVariable(arg: 1, scope: !179, type: !9)
// CHECK:STDOUT: !183 = !DILocation(line: 34, column: 5, scope: !179)
// CHECK:STDOUT: !184 = !DILocation(line: 32, column: 1, scope: !179)
// CHECK:STDOUT: !185 = !{!180}
// CHECK:STDOUT:
