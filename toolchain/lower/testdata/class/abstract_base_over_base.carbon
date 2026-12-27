// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/class/abstract_base_over_base.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/class/abstract_base_over_base.carbon

// `D` extends the abstract `C`, which extends `B`. `C` is destroyed as
// `partial C`, and inside it `C`'s base element has the type `partial B`: it
// is destroyed by calling `B`'s own `DestroyImpl`, then as `partial B`.

base class B {
  var b: i32;
}

impl B as Core.DestroyImpl {
  fn Op(unused ref self) {}
}

abstract class C {
  extend base: B;
  var c: i32;
}

class D {
  extend base: C;
  var d: i32;
}

fn Make() -> D;

fn Use() {
  Make();
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'abstract_base_over_base.carbon'
// CHECK:STDOUT: source_filename = "abstract_base_over_base.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.B.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !14 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMake.Main(ptr sret({ { { i32 }, i32 }, i32 }))
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main() #0 !dbg !19 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc38_8.1.temp = alloca { { { i32 }, i32 }, i32 }, align 4, !dbg !20
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc38_8.1.temp), !dbg !20
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.loc38_8.1.temp), !dbg !20
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b6837f845d4d15a9(ptr %.loc38_8.1.temp), !dbg !20
// CHECK:STDOUT:   ret void, !dbg !21
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.36a8ad8587ed5262:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !22 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc38_8.1.c = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !24
// CHECK:STDOUT:   %.loc38_8.2.base = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !24
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.fa3ec008e48035b5(ptr %.loc38_8.2.base), !dbg !24
// CHECK:STDOUT:   ret void, !dbg !24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.3313d939c553985c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !26 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc38_8.1.c = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !28
// CHECK:STDOUT:   %.loc38_8.2.base = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !28
// CHECK:STDOUT:   call void @"_COp.B.Main:DestroyImpl.Core"(ptr %.loc38_8.2.base), !dbg !28
// CHECK:STDOUT:   ret void, !dbg !28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a50fd899f969e609:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !30 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc38_8.1.d = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !32
// CHECK:STDOUT:   %.loc38_8.2.base = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !32
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7aa9d0bc0da25b49(ptr %.loc38_8.2.base), !dbg !32
// CHECK:STDOUT:   ret void, !dbg !32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.b6837f845d4d15a9(ptr %t) #0 !dbg !35 {
// CHECK:STDOUT:   call void @"_COp.a50fd899f969e609:core.SubobjectDestroy.Core"(ptr %t), !dbg !39
// CHECK:STDOUT:   ret void, !dbg !40
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.fa3ec008e48035b5(ptr %t) #0 !dbg !42 {
// CHECK:STDOUT:   call void @"_COp.B.Main:DestroyImpl.Core"(ptr %t), !dbg !45
// CHECK:STDOUT:   ret void, !dbg !47
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7aa9d0bc0da25b49(ptr %t) #0 !dbg !49 {
// CHECK:STDOUT:   call void @"_COp.3313d939c553985c:core.SubobjectDestroy.Core"(ptr %t), !dbg !53
// CHECK:STDOUT:   ret void, !dbg !54
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "abstract_base_over_base.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{null, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !12 = !{null}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = distinct !DISubprogram(name: "Op", linkageName: "_COp.B.Main:DestroyImpl.Core", scope: null, file: !4, line: 22, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !18)
// CHECK:STDOUT: !15 = !DILocalVariable(arg: 1, scope: !14, type: !7)
// CHECK:STDOUT: !17 = !DILocation(line: 22, column: 3, scope: !14)
// CHECK:STDOUT: !18 = !{!15}
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !4, line: 37, type: !13, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !20 = !DILocation(line: 38, column: 3, scope: !19)
// CHECK:STDOUT: !21 = !DILocation(line: 37, column: 1, scope: !19)
// CHECK:STDOUT: !22 = distinct !DISubprogram(name: "Op", linkageName: "_COp.36a8ad8587ed5262:core.SubobjectDestroy.Core", scope: null, file: !4, line: 38, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !25)
// CHECK:STDOUT: !23 = !DILocalVariable(arg: 1, scope: !22, type: !7)
// CHECK:STDOUT: !24 = !DILocation(line: 38, column: 3, scope: !22)
// CHECK:STDOUT: !25 = !{!23}
// CHECK:STDOUT: !26 = distinct !DISubprogram(name: "Op", linkageName: "_COp.3313d939c553985c:core.SubobjectDestroy.Core", scope: null, file: !4, line: 38, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !29)
// CHECK:STDOUT: !27 = !DILocalVariable(arg: 1, scope: !26, type: !7)
// CHECK:STDOUT: !28 = !DILocation(line: 38, column: 3, scope: !26)
// CHECK:STDOUT: !29 = !{!27}
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a50fd899f969e609:core.SubobjectDestroy.Core", scope: null, file: !4, line: 38, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !33)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 1, scope: !30, type: !7)
// CHECK:STDOUT: !32 = !DILocation(line: 38, column: 3, scope: !30)
// CHECK:STDOUT: !33 = !{!31}
// CHECK:STDOUT: !34 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !35 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.b6837f845d4d15a9", scope: null, file: !34, line: 32, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !41)
// CHECK:STDOUT: !36 = !DILocalVariable(arg: 1, scope: !35, type: !7)
// CHECK:STDOUT: !39 = !DILocation(line: 34, column: 5, scope: !35)
// CHECK:STDOUT: !40 = !DILocation(line: 32, column: 1, scope: !35)
// CHECK:STDOUT: !41 = !{!36}
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.fa3ec008e48035b5", scope: null, file: !34, line: 32, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !48)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 1, scope: !42, type: !7)
// CHECK:STDOUT: !45 = !DILocation(line: 33, column: 5, scope: !42)
// CHECK:STDOUT: !47 = !DILocation(line: 32, column: 1, scope: !42)
// CHECK:STDOUT: !48 = !{!43}
// CHECK:STDOUT: !49 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7aa9d0bc0da25b49", scope: null, file: !34, line: 32, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !55)
// CHECK:STDOUT: !50 = !DILocalVariable(arg: 1, scope: !49, type: !7)
// CHECK:STDOUT: !53 = !DILocation(line: 34, column: 5, scope: !49)
// CHECK:STDOUT: !54 = !DILocation(line: 32, column: 1, scope: !49)
// CHECK:STDOUT: !55 = !{!50}
// CHECK:STDOUT:
