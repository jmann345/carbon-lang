// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/union/layout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/union/layout.carbon

// The lowered storage and stores follow the layout rule: `Wide` is
// `[8 x i8]` aligned to 8 with both fields stored at offset 0; `Odd` is
// `[4 x i8]` aligned to 2.

// --- wide.carbon
library "[[@TEST_NAME]]";

union Wide {
  var lo: i32;
  var both: i64;
}

fn UseWide() -> i32 {
  var w: Wide;
  w.both = 5;
  w.lo = 7;
  return w.lo;
}

// --- odd.carbon
library "[[@TEST_NAME]]";

union Odd {
  var a: i8;
  var b: i16;
  var c: array(i8, 3);
}

fn UseOdd() -> i16 {
  var o: Odd;
  o.b = 3;
  return o.b;
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'wide.carbon'
// CHECK:STDOUT: source_filename = "wide.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseWide.Main() #0 !dbg !13 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %w.var = alloca [8 x i8], align 8, !dbg !16
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %w.var), !dbg !16
// CHECK:STDOUT:   %.loc10_4.both = getelementptr inbounds nuw [8 x i8], ptr %w.var, i32 0, i32 0, !dbg !18
// CHECK:STDOUT:   store i64 5, ptr %.loc10_4.both, align 8, !dbg !18
// CHECK:STDOUT:   %.loc11_4.lo = getelementptr inbounds nuw [8 x i8], ptr %w.var, i32 0, i32 0, !dbg !19
// CHECK:STDOUT:   store i32 7, ptr %.loc11_4.lo, align 4, !dbg !19
// CHECK:STDOUT:   %.loc12_11.1.lo = getelementptr inbounds nuw [8 x i8], ptr %w.var, i32 0, i32 0, !dbg !20
// CHECK:STDOUT:   %.loc12_11.2 = load i32, ptr %.loc12_11.1.lo, align 4, !dbg !20
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.78dbcfc72ff883d7(ptr %w.var), !dbg !16
// CHECK:STDOUT:   ret i32 %.loc12_11.2, !dbg !21
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.277fc9c21f5e7024:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !22 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.90d5c1783df5d1b7:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !26 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.both = getelementptr inbounds nuw [8 x i8], ptr %self, i32 0, i32 0, !dbg !28
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %.loc9_3.1.both), !dbg !28
// CHECK:STDOUT:   %.loc9_3.4.lo = getelementptr inbounds nuw [8 x i8], ptr %self, i32 0, i32 0, !dbg !28
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.4.lo), !dbg !28
// CHECK:STDOUT:   ret void, !dbg !28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.78dbcfc72ff883d7(ptr %t) #0 !dbg !35 {
// CHECK:STDOUT:   call void @"_COp.90d5c1783df5d1b7:core.SubobjectDestroy.Core"(ptr %t), !dbg !39
// CHECK:STDOUT:   ret void, !dbg !40
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !42 {
// CHECK:STDOUT:   ret void, !dbg !47
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !49 {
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
// CHECK:STDOUT: !4 = !DIFile(filename: "wide.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !{!6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !11 = !{null, !10}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = distinct !DISubprogram(name: "UseWide", linkageName: "_CUseWide.Main", scope: null, file: !4, line: 8, type: !9, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !16 = !DILocation(line: 9, column: 3, scope: !13)
// CHECK:STDOUT: !18 = !DILocation(line: 10, column: 3, scope: !13)
// CHECK:STDOUT: !19 = !DILocation(line: 11, column: 3, scope: !13)
// CHECK:STDOUT: !20 = !DILocation(line: 12, column: 10, scope: !13)
// CHECK:STDOUT: !21 = !DILocation(line: 12, column: 3, scope: !13)
// CHECK:STDOUT: !22 = distinct !DISubprogram(name: "Op", linkageName: "_COp.277fc9c21f5e7024:core.SubobjectDestroy.Core", scope: null, file: !4, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !25)
// CHECK:STDOUT: !23 = !DILocalVariable(arg: 1, scope: !22, type: !10)
// CHECK:STDOUT: !24 = !DILocation(line: 9, column: 3, scope: !22)
// CHECK:STDOUT: !25 = !{!23}
// CHECK:STDOUT: !26 = distinct !DISubprogram(name: "Op", linkageName: "_COp.90d5c1783df5d1b7:core.SubobjectDestroy.Core", scope: null, file: !4, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !33)
// CHECK:STDOUT: !27 = !DILocalVariable(arg: 1, scope: !26, type: !10)
// CHECK:STDOUT: !28 = !DILocation(line: 9, column: 3, scope: !26)
// CHECK:STDOUT: !29 = !{null, !7}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !31 = !{null, !6}
// CHECK:STDOUT: !32 = !DISubroutineType(types: !31)
// CHECK:STDOUT: !33 = !{!27}
// CHECK:STDOUT: !34 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !35 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.78dbcfc72ff883d7", scope: null, file: !34, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !41)
// CHECK:STDOUT: !36 = !DILocalVariable(arg: 1, scope: !35, type: !10)
// CHECK:STDOUT: !39 = !DILocation(line: 38, column: 5, scope: !35)
// CHECK:STDOUT: !40 = !DILocation(line: 36, column: 1, scope: !35)
// CHECK:STDOUT: !41 = !{!36}
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !34, line: 36, type: !30, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !48)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 1, scope: !42, type: !7)
// CHECK:STDOUT: !47 = !DILocation(line: 36, column: 1, scope: !42)
// CHECK:STDOUT: !48 = !{!43}
// CHECK:STDOUT: !49 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !34, line: 36, type: !32, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !55)
// CHECK:STDOUT: !50 = !DILocalVariable(arg: 1, scope: !49, type: !6)
// CHECK:STDOUT: !54 = !DILocation(line: 36, column: 1, scope: !49)
// CHECK:STDOUT: !55 = !{!50}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'odd.carbon'
// CHECK:STDOUT: source_filename = "odd.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i16 @_CUseOdd.Main() #0 !dbg !62 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca [4 x i8], align 2, !dbg !65
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !65
// CHECK:STDOUT:   %.loc11_4.b = getelementptr inbounds nuw [4 x i8], ptr %o.var, i32 0, i32 0, !dbg !67
// CHECK:STDOUT:   store i16 3, ptr %.loc11_4.b, align 2, !dbg !67
// CHECK:STDOUT:   %.loc12_11.1.b = getelementptr inbounds nuw [4 x i8], ptr %o.var, i32 0, i32 0, !dbg !68
// CHECK:STDOUT:   %.loc12_11.2 = load i16, ptr %.loc12_11.1.b, align 2, !dbg !68
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7965095f254e6522(ptr %o.var), !dbg !65
// CHECK:STDOUT:   ret i16 %.loc12_11.2, !dbg !69
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.ba86e8a505842c0a:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !70 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_3.1.array.index = getelementptr inbounds [3 x i8], ptr %self, i32 0, i64 2, !dbg !72
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %.loc10_3.1.array.index), !dbg !72
// CHECK:STDOUT:   %.loc10_3.4.array.index = getelementptr inbounds [3 x i8], ptr %self, i32 0, i64 1, !dbg !72
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %.loc10_3.4.array.index), !dbg !72
// CHECK:STDOUT:   %.loc10_3.7.array.index = getelementptr inbounds [3 x i8], ptr %self, i32 0, i64 0, !dbg !72
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %.loc10_3.7.array.index), !dbg !72
// CHECK:STDOUT:   ret void, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e95f5ad7bb95794b:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !76 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !78
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.fba220aae9645a8a:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !80 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_3.1.c = getelementptr inbounds nuw [4 x i8], ptr %self, i32 0, i32 0, !dbg !82
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ea095e776e18d751(ptr %.loc10_3.1.c), !dbg !82
// CHECK:STDOUT:   %.loc10_3.4.b = getelementptr inbounds nuw [4 x i8], ptr %self, i32 0, i32 0, !dbg !82
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e43967308dd20a9f(ptr %.loc10_3.4.b), !dbg !82
// CHECK:STDOUT:   %.loc10_3.7.a = getelementptr inbounds nuw [4 x i8], ptr %self, i32 0, i32 0, !dbg !82
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %.loc10_3.7.a), !dbg !82
// CHECK:STDOUT:   ret void, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7965095f254e6522(ptr %t) #0 !dbg !86 {
// CHECK:STDOUT:   call void @"_COp.fba220aae9645a8a:core.SubobjectDestroy.Core"(ptr %t), !dbg !90
// CHECK:STDOUT:   ret void, !dbg !91
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %t) #0 !dbg !93 {
// CHECK:STDOUT:   ret void, !dbg !98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ea095e776e18d751(ptr %t) #0 !dbg !100 {
// CHECK:STDOUT:   call void @"_COp.ba86e8a505842c0a:core.SubobjectDestroy.Core"(ptr %t), !dbg !104
// CHECK:STDOUT:   ret void, !dbg !105
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.e43967308dd20a9f(ptr %t) #0 !dbg !107 {
// CHECK:STDOUT:   ret void, !dbg !112
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.6fb12317fdf5c9b3, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!57}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !10 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !11 = !{null, !10}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !34 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !56 = !DIFile(filename: "odd.carbon", directory: "")
// CHECK:STDOUT: !57 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !56, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !58 = !DIBasicType(name: "int", size: 8, encoding: DW_ATE_signed)
// CHECK:STDOUT: !59 = !DIBasicType(name: "int", size: 16, encoding: DW_ATE_signed)
// CHECK:STDOUT: !60 = !{!59}
// CHECK:STDOUT: !61 = !DISubroutineType(types: !60)
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "UseOdd", linkageName: "_CUseOdd.Main", scope: null, file: !56, line: 9, type: !61, spFlags: DISPFlagDefinition, unit: !57)
// CHECK:STDOUT: !65 = !DILocation(line: 10, column: 3, scope: !62)
// CHECK:STDOUT: !67 = !DILocation(line: 11, column: 3, scope: !62)
// CHECK:STDOUT: !68 = !DILocation(line: 12, column: 10, scope: !62)
// CHECK:STDOUT: !69 = !DILocation(line: 12, column: 3, scope: !62)
// CHECK:STDOUT: !70 = distinct !DISubprogram(name: "Op", linkageName: "_COp.ba86e8a505842c0a:core.SubobjectDestroy.Core", scope: null, file: !56, line: 10, type: !12, spFlags: DISPFlagDefinition, unit: !57, retainedNodes: !75)
// CHECK:STDOUT: !71 = !DILocalVariable(arg: 1, scope: !70, type: !10)
// CHECK:STDOUT: !72 = !DILocation(line: 10, column: 3, scope: !70)
// CHECK:STDOUT: !73 = !{null, !58}
// CHECK:STDOUT: !74 = !DISubroutineType(types: !73)
// CHECK:STDOUT: !75 = !{!71}
// CHECK:STDOUT: !76 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e95f5ad7bb95794b:core.SubobjectDestroy.Core", scope: null, file: !56, line: 10, type: !12, spFlags: DISPFlagDefinition, unit: !57, retainedNodes: !79)
// CHECK:STDOUT: !77 = !DILocalVariable(arg: 1, scope: !76, type: !10)
// CHECK:STDOUT: !78 = !DILocation(line: 10, column: 3, scope: !76)
// CHECK:STDOUT: !79 = !{!77}
// CHECK:STDOUT: !80 = distinct !DISubprogram(name: "Op", linkageName: "_COp.fba220aae9645a8a:core.SubobjectDestroy.Core", scope: null, file: !56, line: 10, type: !12, spFlags: DISPFlagDefinition, unit: !57, retainedNodes: !85)
// CHECK:STDOUT: !81 = !DILocalVariable(arg: 1, scope: !80, type: !10)
// CHECK:STDOUT: !82 = !DILocation(line: 10, column: 3, scope: !80)
// CHECK:STDOUT: !83 = !{null, !59}
// CHECK:STDOUT: !84 = !DISubroutineType(types: !83)
// CHECK:STDOUT: !85 = !{!81}
// CHECK:STDOUT: !86 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7965095f254e6522", scope: null, file: !34, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !57, retainedNodes: !92)
// CHECK:STDOUT: !87 = !DILocalVariable(arg: 1, scope: !86, type: !10)
// CHECK:STDOUT: !90 = !DILocation(line: 38, column: 5, scope: !86)
// CHECK:STDOUT: !91 = !DILocation(line: 36, column: 1, scope: !86)
// CHECK:STDOUT: !92 = !{!87}
// CHECK:STDOUT: !93 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.6fb12317fdf5c9b3", scope: null, file: !34, line: 36, type: !74, spFlags: DISPFlagDefinition, unit: !57, retainedNodes: !99)
// CHECK:STDOUT: !94 = !DILocalVariable(arg: 1, scope: !93, type: !58)
// CHECK:STDOUT: !98 = !DILocation(line: 36, column: 1, scope: !93)
// CHECK:STDOUT: !99 = !{!94}
// CHECK:STDOUT: !100 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ea095e776e18d751", scope: null, file: !34, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !57, retainedNodes: !106)
// CHECK:STDOUT: !101 = !DILocalVariable(arg: 1, scope: !100, type: !10)
// CHECK:STDOUT: !104 = !DILocation(line: 38, column: 5, scope: !100)
// CHECK:STDOUT: !105 = !DILocation(line: 36, column: 1, scope: !100)
// CHECK:STDOUT: !106 = !{!101}
// CHECK:STDOUT: !107 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.e43967308dd20a9f", scope: null, file: !34, line: 36, type: !84, spFlags: DISPFlagDefinition, unit: !57, retainedNodes: !113)
// CHECK:STDOUT: !108 = !DILocalVariable(arg: 1, scope: !107, type: !59)
// CHECK:STDOUT: !112 = !DILocation(line: 36, column: 1, scope: !107)
// CHECK:STDOUT: !113 = !{!108}
// CHECK:STDOUT:
