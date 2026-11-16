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
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CSink.Main(i32)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.C.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !14 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_44.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !19
// CHECK:STDOUT:   %.loc8_44.2 = load i32, ptr %.loc8_44.1.n, align 4, !dbg !19
// CHECK:STDOUT:   %.loc8_46.2.n = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !20
// CHECK:STDOUT:   store i32 %.loc8_44.2, ptr %.loc8_46.2.n, align 4, !dbg !20
// CHECK:STDOUT:   ret void, !dbg !21
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.C.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !23 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_32.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !26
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
// CHECK:STDOUT:   %tuple1 = getelementptr inbounds nuw { ptr, i32, ptr }, ptr %tuple, i32 0, i32 0, !dbg !35
// CHECK:STDOUT:   store ptr %c, ptr %tuple1, align 8, !dbg !35
// CHECK:STDOUT:   %tuple2 = getelementptr inbounds nuw { ptr, i32, ptr }, ptr %tuple, i32 0, i32 1, !dbg !35
// CHECK:STDOUT:   store i32 1, ptr %tuple2, align 4, !dbg !35
// CHECK:STDOUT:   %tuple3 = getelementptr inbounds nuw { ptr, i32, ptr }, ptr %tuple, i32 0, i32 2, !dbg !35
// CHECK:STDOUT:   store ptr %c, ptr %tuple3, align 8, !dbg !35
// CHECK:STDOUT:   call void @_CF.Main.5847d45881325d40(ptr %tuple), !dbg !36
// CHECK:STDOUT:   ret void, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.4d465ab19434f81c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_21.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !41
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc20_21.1.n), !dbg !41
// CHECK:STDOUT:   ret void, !dbg !41
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.08d9e38b928ba575:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !43 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_21.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !45
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc20_21.1.n), !dbg !45
// CHECK:STDOUT:   ret void, !dbg !45
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.110e9bf3d4971f45:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !47 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem2.tuple.elem = getelementptr inbounds nuw { { i32 }, i32, { i32 } }, ptr %self, i32 0, i32 2, !dbg !49
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5d59e052b8dad42e(ptr %tuple.elem2.tuple.elem), !dbg !49
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { { i32 }, i32, { i32 } }, ptr %self, i32 0, i32 1, !dbg !49
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem1.tuple.elem), !dbg !49
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { { i32 }, i32, { i32 } }, ptr %self, i32 0, i32 0, !dbg !49
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5d59e052b8dad42e(ptr %tuple.elem0.tuple.elem), !dbg !49
// CHECK:STDOUT:   ret void, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.5847d45881325d40(ptr %t) #0 !dbg !51 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %u.var = alloca { { i32 }, i32, { i32 } }, align 4, !dbg !54
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %u.var), !dbg !54
// CHECK:STDOUT:   %.loc16_32.6.tuple.elem = getelementptr inbounds nuw { ptr, i32, ptr }, ptr %t, i32 0, i32 0, !dbg !55
// CHECK:STDOUT:   %.loc16_32.6.tuple.elem.load = load ptr, ptr %.loc16_32.6.tuple.elem, align 8, !dbg !55
// CHECK:STDOUT:   %.loc16_32.12.tuple.elem = getelementptr inbounds nuw { { i32 }, i32, { i32 } }, ptr %u.var, i32 0, i32 0, !dbg !55
// CHECK:STDOUT:   call void @"_COp.C.Main:Copy.Core"(ptr %.loc16_32.12.tuple.elem, ptr %.loc16_32.6.tuple.elem.load), !dbg !55
// CHECK:STDOUT:   %.loc16_32.6.tuple.elem1 = getelementptr inbounds nuw { ptr, i32, ptr }, ptr %t, i32 0, i32 1, !dbg !55
// CHECK:STDOUT:   %.loc16_32.6.tuple.elem.load2 = load i32, ptr %.loc16_32.6.tuple.elem1, align 4, !dbg !55
// CHECK:STDOUT:   %.loc16_32.12.tuple.elem3 = getelementptr inbounds nuw { { i32 }, i32, { i32 } }, ptr %u.var, i32 0, i32 1, !dbg !55
// CHECK:STDOUT:   store i32 %.loc16_32.6.tuple.elem.load2, ptr %.loc16_32.12.tuple.elem3, align 4, !dbg !55
// CHECK:STDOUT:   %.loc16_32.6.tuple.elem4 = getelementptr inbounds nuw { ptr, i32, ptr }, ptr %t, i32 0, i32 2, !dbg !55
// CHECK:STDOUT:   %.loc16_32.6.tuple.elem.load5 = load ptr, ptr %.loc16_32.6.tuple.elem4, align 8, !dbg !55
// CHECK:STDOUT:   %.loc16_32.12.tuple.elem6 = getelementptr inbounds nuw { { i32 }, i32, { i32 } }, ptr %u.var, i32 0, i32 2, !dbg !55
// CHECK:STDOUT:   call void @"_COp.C.Main:Copy.Core"(ptr %.loc16_32.12.tuple.elem6, ptr %.loc16_32.6.tuple.elem.load5), !dbg !55
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3c103fc95b29d9a2(ptr %u.var), !dbg !54
// CHECK:STDOUT:   ret void, !dbg !57
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !60 {
// CHECK:STDOUT:   ret void, !dbg !65
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.5d59e052b8dad42e(ptr %t) #0 !dbg !67 {
// CHECK:STDOUT:   call void @"_COp.C.Main:DestroyImpl.Core"(ptr %t), !dbg !70
// CHECK:STDOUT:   call void @"_COp.08d9e38b928ba575:core.SubobjectDestroy.Core"(ptr %t), !dbg !71
// CHECK:STDOUT:   ret void, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.3c103fc95b29d9a2(ptr %t) #0 !dbg !74 {
// CHECK:STDOUT:   call void @"_COp.110e9bf3d4971f45:core.SubobjectDestroy.Core"(ptr %t), !dbg !78
// CHECK:STDOUT:   ret void, !dbg !79
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.5d59e052b8dad42e, { 1, 0 }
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
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{null, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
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
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "Op", linkageName: "_COp.4d465ab19434f81c:core.SubobjectDestroy.Core", scope: null, file: !4, line: 20, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !42)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !9)
// CHECK:STDOUT: !41 = !DILocation(line: 20, column: 3, scope: !39)
// CHECK:STDOUT: !42 = !{!40}
// CHECK:STDOUT: !43 = distinct !DISubprogram(name: "Op", linkageName: "_COp.08d9e38b928ba575:core.SubobjectDestroy.Core", scope: null, file: !4, line: 20, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !46)
// CHECK:STDOUT: !44 = !DILocalVariable(arg: 1, scope: !43, type: !9)
// CHECK:STDOUT: !45 = !DILocation(line: 20, column: 3, scope: !43)
// CHECK:STDOUT: !46 = !{!44}
// CHECK:STDOUT: !47 = distinct !DISubprogram(name: "Op", linkageName: "_COp.110e9bf3d4971f45:core.SubobjectDestroy.Core", scope: null, file: !4, line: 16, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !50)
// CHECK:STDOUT: !48 = !DILocalVariable(arg: 1, scope: !47, type: !9)
// CHECK:STDOUT: !49 = !DILocation(line: 16, column: 3, scope: !47)
// CHECK:STDOUT: !50 = !{!48}
// CHECK:STDOUT: !51 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.5847d45881325d40", scope: null, file: !4, line: 15, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !58)
// CHECK:STDOUT: !52 = !DILocalVariable(arg: 1, scope: !51, type: !9)
// CHECK:STDOUT: !54 = !DILocation(line: 16, column: 3, scope: !51)
// CHECK:STDOUT: !55 = !DILocation(line: 16, column: 32, scope: !51)
// CHECK:STDOUT: !57 = !DILocation(line: 15, column: 1, scope: !51)
// CHECK:STDOUT: !58 = !{!52}
// CHECK:STDOUT: !59 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !59, line: 36, type: !8, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !66)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !6)
// CHECK:STDOUT: !65 = !DILocation(line: 36, column: 1, scope: !60)
// CHECK:STDOUT: !66 = !{!61}
// CHECK:STDOUT: !67 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.5d59e052b8dad42e", scope: null, file: !59, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !73)
// CHECK:STDOUT: !68 = !DILocalVariable(arg: 1, scope: !67, type: !9)
// CHECK:STDOUT: !70 = !DILocation(line: 37, column: 5, scope: !67)
// CHECK:STDOUT: !71 = !DILocation(line: 38, column: 5, scope: !67)
// CHECK:STDOUT: !72 = !DILocation(line: 36, column: 1, scope: !67)
// CHECK:STDOUT: !73 = !{!68}
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.3c103fc95b29d9a2", scope: null, file: !59, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !80)
// CHECK:STDOUT: !75 = !DILocalVariable(arg: 1, scope: !74, type: !9)
// CHECK:STDOUT: !78 = !DILocation(line: 38, column: 5, scope: !74)
// CHECK:STDOUT: !79 = !DILocation(line: 36, column: 1, scope: !74)
// CHECK:STDOUT: !80 = !{!75}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_from_call.carbon'
// CHECK:STDOUT: source_filename = "let_from_call.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CSink.Main(i32)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.C.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !83 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_44.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !88
// CHECK:STDOUT:   %.loc8_44.2 = load i32, ptr %.loc8_44.1.n, align 4, !dbg !88
// CHECK:STDOUT:   %.loc8_46.2.n = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !89
// CHECK:STDOUT:   store i32 %.loc8_44.2, ptr %.loc8_46.2.n, align 4, !dbg !89
// CHECK:STDOUT:   ret void, !dbg !90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.C.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !92 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_32.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !95
// CHECK:STDOUT:   %.loc11_32.2 = load i32, ptr %.loc11_32.1.n, align 4, !dbg !95
// CHECK:STDOUT:   call void @_CSink.Main(i32 %.loc11_32.2), !dbg !96
// CHECK:STDOUT:   ret void, !dbg !97
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr %c) #0 !dbg !99 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple = alloca <{ ptr, i32 }>, align 8, !dbg !103
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple), !dbg !103
// CHECK:STDOUT:   %tuple1 = getelementptr inbounds nuw <{ ptr, i32 }>, ptr %tuple, i32 0, i32 0, !dbg !103
// CHECK:STDOUT:   store ptr %c, ptr %tuple1, align 8, !dbg !103
// CHECK:STDOUT:   %tuple2 = getelementptr inbounds nuw <{ ptr, i32 }>, ptr %tuple, i32 0, i32 1, !dbg !103
// CHECK:STDOUT:   store i32 1, ptr %tuple2, align 4, !dbg !103
// CHECK:STDOUT:   call void @_CF.Main.5b332b7b98092ef8(ptr %tuple), !dbg !104
// CHECK:STDOUT:   ret void, !dbg !105
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.4d465ab19434f81c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !107 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_18.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !109
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc24_18.1.n), !dbg !109
// CHECK:STDOUT:   ret void, !dbg !109
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.08d9e38b928ba575:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !111 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_18.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !113
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc24_18.1.n), !dbg !113
// CHECK:STDOUT:   ret void, !dbg !113
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.2538e5ba59226c77:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !115 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { { i32 }, i32 }, ptr %self, i32 0, i32 1, !dbg !117
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem1.tuple.elem), !dbg !117
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { { i32 }, i32 }, ptr %self, i32 0, i32 0, !dbg !117
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5d59e052b8dad42e(ptr %tuple.elem0.tuple.elem), !dbg !117
// CHECK:STDOUT:   ret void, !dbg !117
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.5b332b7b98092ef8(ptr %t) #0 !dbg !119 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_35.1.temp = alloca { { i32 }, i32 }, align 4, !dbg !123
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_35.1.temp), !dbg !123
// CHECK:STDOUT:   call void @_CG.Main.5b332b7b98092ef8(ptr %.loc20_35.1.temp, ptr %t), !dbg !123
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.48b19088f2488b37(ptr %.loc20_35.1.temp), !dbg !123
// CHECK:STDOUT:   ret void, !dbg !126
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !128 {
// CHECK:STDOUT:   ret void, !dbg !133
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.5d59e052b8dad42e(ptr %t) #0 !dbg !135 {
// CHECK:STDOUT:   call void @"_COp.C.Main:DestroyImpl.Core"(ptr %t), !dbg !138
// CHECK:STDOUT:   call void @"_COp.08d9e38b928ba575:core.SubobjectDestroy.Core"(ptr %t), !dbg !139
// CHECK:STDOUT:   ret void, !dbg !140
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CG.Main.5b332b7b98092ef8(ptr sret({ { i32 }, i32 }) %return, ptr %t) #0 !dbg !142 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_10.6.tuple.elem = getelementptr inbounds nuw <{ ptr, i32 }>, ptr %t, i32 0, i32 0, !dbg !147
// CHECK:STDOUT:   %.loc16_10.6.tuple.elem.load = load ptr, ptr %.loc16_10.6.tuple.elem, align 8, !dbg !147
// CHECK:STDOUT:   %.loc16_10.12.tuple.elem = getelementptr inbounds nuw { { i32 }, i32 }, ptr %return, i32 0, i32 0, !dbg !147
// CHECK:STDOUT:   call void @"_COp.C.Main:Copy.Core"(ptr %.loc16_10.12.tuple.elem, ptr %.loc16_10.6.tuple.elem.load), !dbg !147
// CHECK:STDOUT:   %.loc16_10.6.tuple.elem1 = getelementptr inbounds nuw <{ ptr, i32 }>, ptr %t, i32 0, i32 1, !dbg !147
// CHECK:STDOUT:   %.loc16_10.6.tuple.elem.load2 = load i32, ptr %.loc16_10.6.tuple.elem1, align 4, !dbg !147
// CHECK:STDOUT:   %.loc16_10.12.tuple.elem3 = getelementptr inbounds nuw { { i32 }, i32 }, ptr %return, i32 0, i32 1, !dbg !147
// CHECK:STDOUT:   store i32 %.loc16_10.6.tuple.elem.load2, ptr %.loc16_10.12.tuple.elem3, align 4, !dbg !147
// CHECK:STDOUT:   ret void, !dbg !148
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.48b19088f2488b37(ptr %t) #0 !dbg !150 {
// CHECK:STDOUT:   call void @"_COp.2538e5ba59226c77:core.SubobjectDestroy.Core"(ptr %t), !dbg !154
// CHECK:STDOUT:   ret void, !dbg !155
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!82}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{null, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!9, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !9}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !59 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !81 = !DIFile(filename: "let_from_call.carbon", directory: "")
// CHECK:STDOUT: !82 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !81, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !83 = distinct !DISubprogram(name: "Op", linkageName: "_COp.C.Main:Copy.Core", scope: null, file: !81, line: 8, type: !11, spFlags: DISPFlagDefinition, unit: !82, retainedNodes: !91)
// CHECK:STDOUT: !84 = !DILocalVariable(arg: 1, scope: !83, type: !9)
// CHECK:STDOUT: !88 = !DILocation(line: 8, column: 40, scope: !83)
// CHECK:STDOUT: !89 = !DILocation(line: 8, column: 34, scope: !83)
// CHECK:STDOUT: !90 = !DILocation(line: 8, column: 27, scope: !83)
// CHECK:STDOUT: !91 = !{!84}
// CHECK:STDOUT: !92 = distinct !DISubprogram(name: "Op", linkageName: "_COp.C.Main:DestroyImpl.Core", scope: null, file: !81, line: 11, type: !13, spFlags: DISPFlagDefinition, unit: !82, retainedNodes: !98)
// CHECK:STDOUT: !93 = !DILocalVariable(arg: 1, scope: !92, type: !9)
// CHECK:STDOUT: !95 = !DILocation(line: 11, column: 28, scope: !92)
// CHECK:STDOUT: !96 = !DILocation(line: 11, column: 23, scope: !92)
// CHECK:STDOUT: !97 = !DILocation(line: 11, column: 5, scope: !92)
// CHECK:STDOUT: !98 = !{!93}
// CHECK:STDOUT: !99 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !81, line: 23, type: !13, spFlags: DISPFlagDefinition, unit: !82, retainedNodes: !106)
// CHECK:STDOUT: !100 = !DILocalVariable(arg: 1, scope: !99, type: !9)
// CHECK:STDOUT: !103 = !DILocation(line: 24, column: 5, scope: !99)
// CHECK:STDOUT: !104 = !DILocation(line: 24, column: 3, scope: !99)
// CHECK:STDOUT: !105 = !DILocation(line: 23, column: 1, scope: !99)
// CHECK:STDOUT: !106 = !{!100}
// CHECK:STDOUT: !107 = distinct !DISubprogram(name: "Op", linkageName: "_COp.4d465ab19434f81c:core.SubobjectDestroy.Core", scope: null, file: !81, line: 24, type: !13, spFlags: DISPFlagDefinition, unit: !82, retainedNodes: !110)
// CHECK:STDOUT: !108 = !DILocalVariable(arg: 1, scope: !107, type: !9)
// CHECK:STDOUT: !109 = !DILocation(line: 24, column: 3, scope: !107)
// CHECK:STDOUT: !110 = !{!108}
// CHECK:STDOUT: !111 = distinct !DISubprogram(name: "Op", linkageName: "_COp.08d9e38b928ba575:core.SubobjectDestroy.Core", scope: null, file: !81, line: 24, type: !13, spFlags: DISPFlagDefinition, unit: !82, retainedNodes: !114)
// CHECK:STDOUT: !112 = !DILocalVariable(arg: 1, scope: !111, type: !9)
// CHECK:STDOUT: !113 = !DILocation(line: 24, column: 3, scope: !111)
// CHECK:STDOUT: !114 = !{!112}
// CHECK:STDOUT: !115 = distinct !DISubprogram(name: "Op", linkageName: "_COp.2538e5ba59226c77:core.SubobjectDestroy.Core", scope: null, file: !81, line: 20, type: !13, spFlags: DISPFlagDefinition, unit: !82, retainedNodes: !118)
// CHECK:STDOUT: !116 = !DILocalVariable(arg: 1, scope: !115, type: !9)
// CHECK:STDOUT: !117 = !DILocation(line: 20, column: 32, scope: !115)
// CHECK:STDOUT: !118 = !{!116}
// CHECK:STDOUT: !119 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.5b332b7b98092ef8", scope: null, file: !81, line: 19, type: !13, spFlags: DISPFlagDefinition, unit: !82, retainedNodes: !127)
// CHECK:STDOUT: !120 = !DILocalVariable(arg: 1, scope: !119, type: !9)
// CHECK:STDOUT: !123 = !DILocation(line: 20, column: 32, scope: !119)
// CHECK:STDOUT: !126 = !DILocation(line: 19, column: 1, scope: !119)
// CHECK:STDOUT: !127 = !{!120}
// CHECK:STDOUT: !128 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !59, line: 36, type: !8, spFlags: DISPFlagDefinition, unit: !82, retainedNodes: !134)
// CHECK:STDOUT: !129 = !DILocalVariable(arg: 1, scope: !128, type: !6)
// CHECK:STDOUT: !133 = !DILocation(line: 36, column: 1, scope: !128)
// CHECK:STDOUT: !134 = !{!129}
// CHECK:STDOUT: !135 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.5d59e052b8dad42e", scope: null, file: !59, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !82, retainedNodes: !141)
// CHECK:STDOUT: !136 = !DILocalVariable(arg: 1, scope: !135, type: !9)
// CHECK:STDOUT: !138 = !DILocation(line: 37, column: 5, scope: !135)
// CHECK:STDOUT: !139 = !DILocation(line: 38, column: 5, scope: !135)
// CHECK:STDOUT: !140 = !DILocation(line: 36, column: 1, scope: !135)
// CHECK:STDOUT: !141 = !{!136}
// CHECK:STDOUT: !142 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.5b332b7b98092ef8", scope: null, file: !81, line: 15, type: !11, spFlags: DISPFlagDefinition, unit: !82, retainedNodes: !149)
// CHECK:STDOUT: !143 = !DILocalVariable(arg: 1, scope: !142, type: !9)
// CHECK:STDOUT: !147 = !DILocation(line: 16, column: 10, scope: !142)
// CHECK:STDOUT: !148 = !DILocation(line: 16, column: 3, scope: !142)
// CHECK:STDOUT: !149 = !{!143}
// CHECK:STDOUT: !150 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.48b19088f2488b37", scope: null, file: !59, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !82, retainedNodes: !156)
// CHECK:STDOUT: !151 = !DILocalVariable(arg: 1, scope: !150, type: !9)
// CHECK:STDOUT: !154 = !DILocation(line: 38, column: 5, scope: !150)
// CHECK:STDOUT: !155 = !DILocation(line: 36, column: 1, scope: !150)
// CHECK:STDOUT: !156 = !{!151}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'discarded_result.carbon'
// CHECK:STDOUT: source_filename = "discarded_result.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CSink.Main(i32)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.C.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !159 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_44.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !164
// CHECK:STDOUT:   %.loc8_44.2 = load i32, ptr %.loc8_44.1.n, align 4, !dbg !164
// CHECK:STDOUT:   %.loc8_46.2.n = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !165
// CHECK:STDOUT:   store i32 %.loc8_44.2, ptr %.loc8_46.2.n, align 4, !dbg !165
// CHECK:STDOUT:   ret void, !dbg !166
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.C.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !168 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_32.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !171
// CHECK:STDOUT:   %.loc11_32.2 = load i32, ptr %.loc11_32.1.n, align 4, !dbg !171
// CHECK:STDOUT:   call void @_CSink.Main(i32 %.loc11_32.2), !dbg !172
// CHECK:STDOUT:   ret void, !dbg !173
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr %c) #0 !dbg !175 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple = alloca { i32, ptr }, align 8, !dbg !179
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple), !dbg !179
// CHECK:STDOUT:   %tuple1 = getelementptr inbounds nuw { i32, ptr }, ptr %tuple, i32 0, i32 0, !dbg !179
// CHECK:STDOUT:   store i32 1, ptr %tuple1, align 4, !dbg !179
// CHECK:STDOUT:   %tuple2 = getelementptr inbounds nuw { i32, ptr }, ptr %tuple, i32 0, i32 1, !dbg !179
// CHECK:STDOUT:   store ptr %c, ptr %tuple2, align 8, !dbg !179
// CHECK:STDOUT:   call void @_CF.Main.b251b9a27b2202c1(ptr %tuple), !dbg !180
// CHECK:STDOUT:   ret void, !dbg !181
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.4d465ab19434f81c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !183 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_18.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !185
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc24_18.1.n), !dbg !185
// CHECK:STDOUT:   ret void, !dbg !185
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.08d9e38b928ba575:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !187 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_18.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !189
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc24_18.1.n), !dbg !189
// CHECK:STDOUT:   ret void, !dbg !189
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.467ae9c599cb6fcc:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !191 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, { i32 } }, ptr %self, i32 0, i32 1, !dbg !193
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5d59e052b8dad42e(ptr %tuple.elem1.tuple.elem), !dbg !193
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, { i32 } }, ptr %self, i32 0, i32 0, !dbg !193
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !193
// CHECK:STDOUT:   ret void, !dbg !193
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.b251b9a27b2202c1(ptr %t) #0 !dbg !195 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_6.1.temp = alloca { i32, { i32 } }, align 4, !dbg !199
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_6.1.temp), !dbg !199
// CHECK:STDOUT:   call void @_CG.Main.b251b9a27b2202c1(ptr %.loc20_6.1.temp, ptr %t), !dbg !199
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.136fe7f2a638fd04(ptr %.loc20_6.1.temp), !dbg !199
// CHECK:STDOUT:   ret void, !dbg !200
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !202 {
// CHECK:STDOUT:   ret void, !dbg !207
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.5d59e052b8dad42e(ptr %t) #0 !dbg !209 {
// CHECK:STDOUT:   call void @"_COp.C.Main:DestroyImpl.Core"(ptr %t), !dbg !212
// CHECK:STDOUT:   call void @"_COp.08d9e38b928ba575:core.SubobjectDestroy.Core"(ptr %t), !dbg !213
// CHECK:STDOUT:   ret void, !dbg !214
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CG.Main.b251b9a27b2202c1(ptr sret({ i32, { i32 } }) %return, ptr %t) #0 !dbg !216 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_10.6.tuple.elem = getelementptr inbounds nuw { i32, ptr }, ptr %t, i32 0, i32 0, !dbg !221
// CHECK:STDOUT:   %.loc16_10.6.tuple.elem.load = load i32, ptr %.loc16_10.6.tuple.elem, align 4, !dbg !221
// CHECK:STDOUT:   %.loc16_10.12.tuple.elem = getelementptr inbounds nuw { i32, { i32 } }, ptr %return, i32 0, i32 0, !dbg !221
// CHECK:STDOUT:   store i32 %.loc16_10.6.tuple.elem.load, ptr %.loc16_10.12.tuple.elem, align 4, !dbg !221
// CHECK:STDOUT:   %.loc16_10.6.tuple.elem1 = getelementptr inbounds nuw { i32, ptr }, ptr %t, i32 0, i32 1, !dbg !221
// CHECK:STDOUT:   %.loc16_10.6.tuple.elem.load2 = load ptr, ptr %.loc16_10.6.tuple.elem1, align 8, !dbg !221
// CHECK:STDOUT:   %.loc16_10.12.tuple.elem3 = getelementptr inbounds nuw { i32, { i32 } }, ptr %return, i32 0, i32 1, !dbg !221
// CHECK:STDOUT:   call void @"_COp.C.Main:Copy.Core"(ptr %.loc16_10.12.tuple.elem3, ptr %.loc16_10.6.tuple.elem.load2), !dbg !221
// CHECK:STDOUT:   ret void, !dbg !222
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.136fe7f2a638fd04(ptr %t) #0 !dbg !224 {
// CHECK:STDOUT:   call void @"_COp.467ae9c599cb6fcc:core.SubobjectDestroy.Core"(ptr %t), !dbg !228
// CHECK:STDOUT:   ret void, !dbg !229
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!158}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{null, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!9, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !9}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !59 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !157 = !DIFile(filename: "discarded_result.carbon", directory: "")
// CHECK:STDOUT: !158 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !157, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !159 = distinct !DISubprogram(name: "Op", linkageName: "_COp.C.Main:Copy.Core", scope: null, file: !157, line: 8, type: !11, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !167)
// CHECK:STDOUT: !160 = !DILocalVariable(arg: 1, scope: !159, type: !9)
// CHECK:STDOUT: !164 = !DILocation(line: 8, column: 40, scope: !159)
// CHECK:STDOUT: !165 = !DILocation(line: 8, column: 34, scope: !159)
// CHECK:STDOUT: !166 = !DILocation(line: 8, column: 27, scope: !159)
// CHECK:STDOUT: !167 = !{!160}
// CHECK:STDOUT: !168 = distinct !DISubprogram(name: "Op", linkageName: "_COp.C.Main:DestroyImpl.Core", scope: null, file: !157, line: 11, type: !13, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !174)
// CHECK:STDOUT: !169 = !DILocalVariable(arg: 1, scope: !168, type: !9)
// CHECK:STDOUT: !171 = !DILocation(line: 11, column: 28, scope: !168)
// CHECK:STDOUT: !172 = !DILocation(line: 11, column: 23, scope: !168)
// CHECK:STDOUT: !173 = !DILocation(line: 11, column: 5, scope: !168)
// CHECK:STDOUT: !174 = !{!169}
// CHECK:STDOUT: !175 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !157, line: 23, type: !13, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !182)
// CHECK:STDOUT: !176 = !DILocalVariable(arg: 1, scope: !175, type: !9)
// CHECK:STDOUT: !179 = !DILocation(line: 24, column: 5, scope: !175)
// CHECK:STDOUT: !180 = !DILocation(line: 24, column: 3, scope: !175)
// CHECK:STDOUT: !181 = !DILocation(line: 23, column: 1, scope: !175)
// CHECK:STDOUT: !182 = !{!176}
// CHECK:STDOUT: !183 = distinct !DISubprogram(name: "Op", linkageName: "_COp.4d465ab19434f81c:core.SubobjectDestroy.Core", scope: null, file: !157, line: 24, type: !13, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !186)
// CHECK:STDOUT: !184 = !DILocalVariable(arg: 1, scope: !183, type: !9)
// CHECK:STDOUT: !185 = !DILocation(line: 24, column: 3, scope: !183)
// CHECK:STDOUT: !186 = !{!184}
// CHECK:STDOUT: !187 = distinct !DISubprogram(name: "Op", linkageName: "_COp.08d9e38b928ba575:core.SubobjectDestroy.Core", scope: null, file: !157, line: 24, type: !13, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !190)
// CHECK:STDOUT: !188 = !DILocalVariable(arg: 1, scope: !187, type: !9)
// CHECK:STDOUT: !189 = !DILocation(line: 24, column: 3, scope: !187)
// CHECK:STDOUT: !190 = !{!188}
// CHECK:STDOUT: !191 = distinct !DISubprogram(name: "Op", linkageName: "_COp.467ae9c599cb6fcc:core.SubobjectDestroy.Core", scope: null, file: !157, line: 20, type: !13, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !194)
// CHECK:STDOUT: !192 = !DILocalVariable(arg: 1, scope: !191, type: !9)
// CHECK:STDOUT: !193 = !DILocation(line: 20, column: 3, scope: !191)
// CHECK:STDOUT: !194 = !{!192}
// CHECK:STDOUT: !195 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.b251b9a27b2202c1", scope: null, file: !157, line: 19, type: !13, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !201)
// CHECK:STDOUT: !196 = !DILocalVariable(arg: 1, scope: !195, type: !9)
// CHECK:STDOUT: !199 = !DILocation(line: 20, column: 3, scope: !195)
// CHECK:STDOUT: !200 = !DILocation(line: 19, column: 1, scope: !195)
// CHECK:STDOUT: !201 = !{!196}
// CHECK:STDOUT: !202 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !59, line: 36, type: !8, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !208)
// CHECK:STDOUT: !203 = !DILocalVariable(arg: 1, scope: !202, type: !6)
// CHECK:STDOUT: !207 = !DILocation(line: 36, column: 1, scope: !202)
// CHECK:STDOUT: !208 = !{!203}
// CHECK:STDOUT: !209 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.5d59e052b8dad42e", scope: null, file: !59, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !215)
// CHECK:STDOUT: !210 = !DILocalVariable(arg: 1, scope: !209, type: !9)
// CHECK:STDOUT: !212 = !DILocation(line: 37, column: 5, scope: !209)
// CHECK:STDOUT: !213 = !DILocation(line: 38, column: 5, scope: !209)
// CHECK:STDOUT: !214 = !DILocation(line: 36, column: 1, scope: !209)
// CHECK:STDOUT: !215 = !{!210}
// CHECK:STDOUT: !216 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.b251b9a27b2202c1", scope: null, file: !157, line: 15, type: !11, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !223)
// CHECK:STDOUT: !217 = !DILocalVariable(arg: 1, scope: !216, type: !9)
// CHECK:STDOUT: !221 = !DILocation(line: 16, column: 10, scope: !216)
// CHECK:STDOUT: !222 = !DILocation(line: 16, column: 3, scope: !216)
// CHECK:STDOUT: !223 = !{!217}
// CHECK:STDOUT: !224 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.136fe7f2a638fd04", scope: null, file: !59, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !230)
// CHECK:STDOUT: !225 = !DILocalVariable(arg: 1, scope: !224, type: !9)
// CHECK:STDOUT: !228 = !DILocation(line: 38, column: 5, scope: !224)
// CHECK:STDOUT: !229 = !DILocation(line: 36, column: 1, scope: !224)
// CHECK:STDOUT: !230 = !{!225}
// CHECK:STDOUT:
