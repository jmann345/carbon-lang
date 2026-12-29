// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/destroy.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/var/const_destroy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/var/const_destroy.carbon

// --- types.carbon

library "[[@TEST_NAME]]";

class HasNonTrivialDestruction {
  impl as Core.DestroyImpl {
    fn Op(ref self);
  }
}

class HasTrivialDestruction {}

// --- const_class.carbon

library "[[@TEST_NAME]]";
import library "types";

fn MakeConst() -> const HasNonTrivialDestruction;

fn Test() {
  MakeConst();
}

// --- const_class_with_field.carbon

library "[[@TEST_NAME]]";
import library "types";

class Outer {
  var x: HasNonTrivialDestruction;

  impl as Core.DestroyImpl {
    fn Op(ref self);
  }
}

fn MakeConst() -> const Outer;

fn Test() {
  MakeConst();
}

// --- nontrivial_const_generic.carbon

library "[[@TEST_NAME]]";
import library "types";

fn DestroyGeneric[T: Core.Destroy](ref x: T) {
  // Explicitly call `Core.SelfDestruct` so destruction happens inside the
  // generic body through the `T: Core.Destroy` witness rather than at the
  // concrete call site (as happens for a `var` parameter).
  Core.SelfDestruct(ref x);
}

fn Test(ref x: const HasNonTrivialDestruction) {
  DestroyGeneric(ref x);
}

// --- trivial_const_generic.carbon

library "[[@TEST_NAME]]";
import library "types";

fn DestroyGeneric[T: Core.Destroy](ref x: T) {
  // Explicitly call `Core.SelfDestruct` so destruction happens inside the
  // generic body through the `T: Core.Destroy` witness rather than at the
  // concrete call site (as happens for a `var` parameter).
  Core.SelfDestruct(ref x);
}

fn Test(ref x: const HasTrivialDestruction) {
  DestroyGeneric(ref x);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'types.carbon'
// CHECK:STDOUT: source_filename = "types.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.HasNonTrivialDestruction.Main:DestroyImpl.Core"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!13}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !12 = !DIFile(filename: "types.carbon", directory: "")
// CHECK:STDOUT: !13 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !12, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'const_class.carbon'
// CHECK:STDOUT: source_filename = "const_class.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakeConst.Main(ptr sret({}))
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CTest.Main() #0 !dbg !23 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_13.1.temp = alloca {}, align 1, !dbg !24
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc8_13.1.temp), !dbg !24
// CHECK:STDOUT:   call void @_CMakeConst.Main(ptr %.loc8_13.1.temp), !dbg !24
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.02a6b2256080d979(ptr %.loc8_13.1.temp), !dbg !24
// CHECK:STDOUT:   ret void, !dbg !25
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.HasNonTrivialDestruction.Main:DestroyImpl.Core"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.85d9c11f02ff9acb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !26 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.02a6b2256080d979(ptr %t) #0 !dbg !30 {
// CHECK:STDOUT:   call void @"_COp.8ecb2d2ff013603b:DestroyImpl.Core.df756eac53840588"(ptr %t), !dbg !33
// CHECK:STDOUT:   call void @"_COp.85d9c11f02ff9acb:core.SubobjectDestroy.Core"(ptr %t), !dbg !34
// CHECK:STDOUT:   ret void, !dbg !35
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.8ecb2d2ff013603b:DestroyImpl.Core.df756eac53840588"(ptr %self) #0 !dbg !37 {
// CHECK:STDOUT:   call void @"_COp.HasNonTrivialDestruction.Main:DestroyImpl.Core"(ptr %self), !dbg !42
// CHECK:STDOUT:   ret void, !dbg !43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!18}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !14 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !15 = !{null, !14}
// CHECK:STDOUT: !16 = !DISubroutineType(types: !15)
// CHECK:STDOUT: !17 = !DIFile(filename: "const_class.carbon", directory: "")
// CHECK:STDOUT: !18 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !17, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !21 = !{null}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !23 = distinct !DISubprogram(name: "Test", linkageName: "_CTest.Main", scope: null, file: !17, line: 7, type: !22, spFlags: DISPFlagDefinition, unit: !18)
// CHECK:STDOUT: !24 = !DILocation(line: 8, column: 3, scope: !23)
// CHECK:STDOUT: !25 = !DILocation(line: 7, column: 1, scope: !23)
// CHECK:STDOUT: !26 = distinct !DISubprogram(name: "Op", linkageName: "_COp.85d9c11f02ff9acb:core.SubobjectDestroy.Core", scope: null, file: !17, line: 8, type: !16, spFlags: DISPFlagDefinition, unit: !18, retainedNodes: !29)
// CHECK:STDOUT: !27 = !DILocalVariable(arg: 1, scope: !26, type: !14)
// CHECK:STDOUT: !28 = !DILocation(line: 8, column: 3, scope: !26)
// CHECK:STDOUT: !29 = !{!27}
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.02a6b2256080d979", scope: null, file: !4, line: 28, type: !16, spFlags: DISPFlagDefinition, unit: !18, retainedNodes: !36)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 1, scope: !30, type: !14)
// CHECK:STDOUT: !33 = !DILocation(line: 29, column: 5, scope: !30)
// CHECK:STDOUT: !34 = !DILocation(line: 30, column: 5, scope: !30)
// CHECK:STDOUT: !35 = !DILocation(line: 28, column: 1, scope: !30)
// CHECK:STDOUT: !36 = !{!31}
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "Op", linkageName: "_COp.8ecb2d2ff013603b:DestroyImpl.Core.df756eac53840588", scope: null, file: !4, line: 47, type: !16, spFlags: DISPFlagDefinition, unit: !18, retainedNodes: !44)
// CHECK:STDOUT: !38 = !DILocalVariable(arg: 1, scope: !37, type: !14)
// CHECK:STDOUT: !42 = !DILocation(line: 48, column: 7, scope: !37)
// CHECK:STDOUT: !43 = !DILocation(line: 47, column: 5, scope: !37)
// CHECK:STDOUT: !44 = !{!38}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'const_class_with_field.carbon'
// CHECK:STDOUT: source_filename = "const_class_with_field.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.Outer.Main:DestroyImpl.Core"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakeConst.Main(ptr sret({ {} }))
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CTest.Main() #0 !dbg !47 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_13.1.temp = alloca { {} }, align 1, !dbg !48
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_13.1.temp), !dbg !48
// CHECK:STDOUT:   call void @_CMakeConst.Main(ptr %.loc16_13.1.temp), !dbg !48
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.67f6c23cec58e037(ptr %.loc16_13.1.temp), !dbg !48
// CHECK:STDOUT:   ret void, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.HasNonTrivialDestruction.Main:DestroyImpl.Core"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e396a6d79af5a9e1:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !50 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_13.1.x = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !52
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c4d738e853489409(ptr %.loc16_13.1.x), !dbg !52
// CHECK:STDOUT:   ret void, !dbg !52
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.cba4320f7981027b:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !54 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_13.1.x = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !56
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9f3b8ed284857eef(ptr %.loc16_13.1.x), !dbg !56
// CHECK:STDOUT:   ret void, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.85d9c11f02ff9acb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !58 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.67f6c23cec58e037(ptr %t) #0 !dbg !62 {
// CHECK:STDOUT:   call void @"_COp.8ecb2d2ff013603b:DestroyImpl.Core.d45bbb0fe6e9d240"(ptr %t), !dbg !65
// CHECK:STDOUT:   call void @"_COp.cba4320f7981027b:core.SubobjectDestroy.Core"(ptr %t), !dbg !66
// CHECK:STDOUT:   ret void, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.c4d738e853489409(ptr %t) #0 !dbg !69 {
// CHECK:STDOUT:   call void @"_COp.HasNonTrivialDestruction.Main:DestroyImpl.Core"(ptr %t), !dbg !72
// CHECK:STDOUT:   ret void, !dbg !74
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.9f3b8ed284857eef(ptr %t) #0 !dbg !76 {
// CHECK:STDOUT:   call void @"_COp.8ecb2d2ff013603b:DestroyImpl.Core.c4d738e853489409"(ptr %t), !dbg !79
// CHECK:STDOUT:   call void @"_COp.85d9c11f02ff9acb:core.SubobjectDestroy.Core"(ptr %t), !dbg !80
// CHECK:STDOUT:   ret void, !dbg !81
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.8ecb2d2ff013603b:DestroyImpl.Core.d45bbb0fe6e9d240"(ptr %self) #0 !dbg !83 {
// CHECK:STDOUT:   call void @"_COp.Outer.Main:DestroyImpl.Core"(ptr %self), !dbg !88
// CHECK:STDOUT:   ret void, !dbg !89
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.8ecb2d2ff013603b:DestroyImpl.Core.c4d738e853489409"(ptr %self) #0 !dbg !91 {
// CHECK:STDOUT:   call void @"_COp.HasNonTrivialDestruction.Main:DestroyImpl.Core"(ptr %self), !dbg !96
// CHECK:STDOUT:   ret void, !dbg !97
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!46}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !14 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !15 = !{null, !14}
// CHECK:STDOUT: !16 = !DISubroutineType(types: !15)
// CHECK:STDOUT: !21 = !{null}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !45 = !DIFile(filename: "const_class_with_field.carbon", directory: "")
// CHECK:STDOUT: !46 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !45, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !47 = distinct !DISubprogram(name: "Test", linkageName: "_CTest.Main", scope: null, file: !45, line: 15, type: !22, spFlags: DISPFlagDefinition, unit: !46)
// CHECK:STDOUT: !48 = !DILocation(line: 16, column: 3, scope: !47)
// CHECK:STDOUT: !49 = !DILocation(line: 15, column: 1, scope: !47)
// CHECK:STDOUT: !50 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e396a6d79af5a9e1:core.SubobjectDestroy.Core", scope: null, file: !45, line: 16, type: !16, spFlags: DISPFlagDefinition, unit: !46, retainedNodes: !53)
// CHECK:STDOUT: !51 = !DILocalVariable(arg: 1, scope: !50, type: !14)
// CHECK:STDOUT: !52 = !DILocation(line: 16, column: 3, scope: !50)
// CHECK:STDOUT: !53 = !{!51}
// CHECK:STDOUT: !54 = distinct !DISubprogram(name: "Op", linkageName: "_COp.cba4320f7981027b:core.SubobjectDestroy.Core", scope: null, file: !45, line: 16, type: !16, spFlags: DISPFlagDefinition, unit: !46, retainedNodes: !57)
// CHECK:STDOUT: !55 = !DILocalVariable(arg: 1, scope: !54, type: !14)
// CHECK:STDOUT: !56 = !DILocation(line: 16, column: 3, scope: !54)
// CHECK:STDOUT: !57 = !{!55}
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "Op", linkageName: "_COp.85d9c11f02ff9acb:core.SubobjectDestroy.Core", scope: null, file: !45, line: 16, type: !16, spFlags: DISPFlagDefinition, unit: !46, retainedNodes: !61)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 1, scope: !58, type: !14)
// CHECK:STDOUT: !60 = !DILocation(line: 16, column: 3, scope: !58)
// CHECK:STDOUT: !61 = !{!59}
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.67f6c23cec58e037", scope: null, file: !4, line: 28, type: !16, spFlags: DISPFlagDefinition, unit: !46, retainedNodes: !68)
// CHECK:STDOUT: !63 = !DILocalVariable(arg: 1, scope: !62, type: !14)
// CHECK:STDOUT: !65 = !DILocation(line: 29, column: 5, scope: !62)
// CHECK:STDOUT: !66 = !DILocation(line: 30, column: 5, scope: !62)
// CHECK:STDOUT: !67 = !DILocation(line: 28, column: 1, scope: !62)
// CHECK:STDOUT: !68 = !{!63}
// CHECK:STDOUT: !69 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.c4d738e853489409", scope: null, file: !4, line: 28, type: !16, spFlags: DISPFlagDefinition, unit: !46, retainedNodes: !75)
// CHECK:STDOUT: !70 = !DILocalVariable(arg: 1, scope: !69, type: !14)
// CHECK:STDOUT: !72 = !DILocation(line: 29, column: 5, scope: !69)
// CHECK:STDOUT: !74 = !DILocation(line: 28, column: 1, scope: !69)
// CHECK:STDOUT: !75 = !{!70}
// CHECK:STDOUT: !76 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.9f3b8ed284857eef", scope: null, file: !4, line: 28, type: !16, spFlags: DISPFlagDefinition, unit: !46, retainedNodes: !82)
// CHECK:STDOUT: !77 = !DILocalVariable(arg: 1, scope: !76, type: !14)
// CHECK:STDOUT: !79 = !DILocation(line: 29, column: 5, scope: !76)
// CHECK:STDOUT: !80 = !DILocation(line: 30, column: 5, scope: !76)
// CHECK:STDOUT: !81 = !DILocation(line: 28, column: 1, scope: !76)
// CHECK:STDOUT: !82 = !{!77}
// CHECK:STDOUT: !83 = distinct !DISubprogram(name: "Op", linkageName: "_COp.8ecb2d2ff013603b:DestroyImpl.Core.d45bbb0fe6e9d240", scope: null, file: !4, line: 47, type: !16, spFlags: DISPFlagDefinition, unit: !46, retainedNodes: !90)
// CHECK:STDOUT: !84 = !DILocalVariable(arg: 1, scope: !83, type: !14)
// CHECK:STDOUT: !88 = !DILocation(line: 48, column: 7, scope: !83)
// CHECK:STDOUT: !89 = !DILocation(line: 47, column: 5, scope: !83)
// CHECK:STDOUT: !90 = !{!84}
// CHECK:STDOUT: !91 = distinct !DISubprogram(name: "Op", linkageName: "_COp.8ecb2d2ff013603b:DestroyImpl.Core.c4d738e853489409", scope: null, file: !4, line: 47, type: !16, spFlags: DISPFlagDefinition, unit: !46, retainedNodes: !98)
// CHECK:STDOUT: !92 = !DILocalVariable(arg: 1, scope: !91, type: !14)
// CHECK:STDOUT: !96 = !DILocation(line: 48, column: 7, scope: !91)
// CHECK:STDOUT: !97 = !DILocation(line: 47, column: 5, scope: !91)
// CHECK:STDOUT: !98 = !{!92}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'nontrivial_const_generic.carbon'
// CHECK:STDOUT: source_filename = "nontrivial_const_generic.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CTest.Main(ptr %x) #0 !dbg !101 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDestroyGeneric.Main.9f3b8ed284857eef(ptr %x), !dbg !106
// CHECK:STDOUT:   ret void, !dbg !107
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.HasNonTrivialDestruction.Main:DestroyImpl.Core"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.85d9c11f02ff9acb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !109 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !111
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDestroyGeneric.Main.9f3b8ed284857eef(ptr %x) #0 !dbg !113 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9f3b8ed284857eef(ptr %x), !dbg !118
// CHECK:STDOUT:   ret void, !dbg !119
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.9f3b8ed284857eef(ptr %t) #0 !dbg !121 {
// CHECK:STDOUT:   call void @"_COp.8ecb2d2ff013603b:DestroyImpl.Core.c4d738e853489409"(ptr %t), !dbg !124
// CHECK:STDOUT:   call void @"_COp.85d9c11f02ff9acb:core.SubobjectDestroy.Core"(ptr %t), !dbg !125
// CHECK:STDOUT:   ret void, !dbg !126
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.8ecb2d2ff013603b:DestroyImpl.Core.c4d738e853489409"(ptr %self) #0 !dbg !128 {
// CHECK:STDOUT:   call void @"_COp.HasNonTrivialDestruction.Main:DestroyImpl.Core"(ptr %self), !dbg !133
// CHECK:STDOUT:   ret void, !dbg !134
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!100}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !14 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !15 = !{null, !14}
// CHECK:STDOUT: !16 = !DISubroutineType(types: !15)
// CHECK:STDOUT: !99 = !DIFile(filename: "nontrivial_const_generic.carbon", directory: "")
// CHECK:STDOUT: !100 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !99, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !101 = distinct !DISubprogram(name: "Test", linkageName: "_CTest.Main", scope: null, file: !99, line: 12, type: !16, spFlags: DISPFlagDefinition, unit: !100, retainedNodes: !108)
// CHECK:STDOUT: !102 = !DILocalVariable(arg: 1, scope: !101, type: !14)
// CHECK:STDOUT: !106 = !DILocation(line: 13, column: 3, scope: !101)
// CHECK:STDOUT: !107 = !DILocation(line: 12, column: 1, scope: !101)
// CHECK:STDOUT: !108 = !{!102}
// CHECK:STDOUT: !109 = distinct !DISubprogram(name: "Op", linkageName: "_COp.85d9c11f02ff9acb:core.SubobjectDestroy.Core", scope: null, file: !99, line: 13, type: !16, spFlags: DISPFlagDefinition, unit: !100, retainedNodes: !112)
// CHECK:STDOUT: !110 = !DILocalVariable(arg: 1, scope: !109, type: !14)
// CHECK:STDOUT: !111 = !DILocation(line: 13, column: 3, scope: !109)
// CHECK:STDOUT: !112 = !{!110}
// CHECK:STDOUT: !113 = distinct !DISubprogram(name: "DestroyGeneric", linkageName: "_CDestroyGeneric.Main.9f3b8ed284857eef", scope: null, file: !99, line: 5, type: !16, spFlags: DISPFlagDefinition, unit: !100, retainedNodes: !120)
// CHECK:STDOUT: !114 = !DILocalVariable(arg: 1, scope: !113, type: !14)
// CHECK:STDOUT: !118 = !DILocation(line: 9, column: 3, scope: !113)
// CHECK:STDOUT: !119 = !DILocation(line: 5, column: 1, scope: !113)
// CHECK:STDOUT: !120 = !{!114}
// CHECK:STDOUT: !121 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.9f3b8ed284857eef", scope: null, file: !4, line: 28, type: !16, spFlags: DISPFlagDefinition, unit: !100, retainedNodes: !127)
// CHECK:STDOUT: !122 = !DILocalVariable(arg: 1, scope: !121, type: !14)
// CHECK:STDOUT: !124 = !DILocation(line: 29, column: 5, scope: !121)
// CHECK:STDOUT: !125 = !DILocation(line: 30, column: 5, scope: !121)
// CHECK:STDOUT: !126 = !DILocation(line: 28, column: 1, scope: !121)
// CHECK:STDOUT: !127 = !{!122}
// CHECK:STDOUT: !128 = distinct !DISubprogram(name: "Op", linkageName: "_COp.8ecb2d2ff013603b:DestroyImpl.Core.c4d738e853489409", scope: null, file: !4, line: 47, type: !16, spFlags: DISPFlagDefinition, unit: !100, retainedNodes: !135)
// CHECK:STDOUT: !129 = !DILocalVariable(arg: 1, scope: !128, type: !14)
// CHECK:STDOUT: !133 = !DILocation(line: 48, column: 7, scope: !128)
// CHECK:STDOUT: !134 = !DILocation(line: 47, column: 5, scope: !128)
// CHECK:STDOUT: !135 = !{!129}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'trivial_const_generic.carbon'
// CHECK:STDOUT: source_filename = "trivial_const_generic.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CTest.Main(ptr %x) #0 !dbg !138 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDestroyGeneric.Main.624afce3e9eeba00(ptr %x), !dbg !143
// CHECK:STDOUT:   ret void, !dbg !144
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDestroyGeneric.Main.624afce3e9eeba00(ptr %x) #0 !dbg !146 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.624afce3e9eeba00(ptr %x), !dbg !151
// CHECK:STDOUT:   ret void, !dbg !152
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.624afce3e9eeba00(ptr %t) #0 !dbg !154 {
// CHECK:STDOUT:   ret void, !dbg !159
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!137}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !14 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !15 = !{null, !14}
// CHECK:STDOUT: !16 = !DISubroutineType(types: !15)
// CHECK:STDOUT: !136 = !DIFile(filename: "trivial_const_generic.carbon", directory: "")
// CHECK:STDOUT: !137 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !136, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !138 = distinct !DISubprogram(name: "Test", linkageName: "_CTest.Main", scope: null, file: !136, line: 12, type: !16, spFlags: DISPFlagDefinition, unit: !137, retainedNodes: !145)
// CHECK:STDOUT: !139 = !DILocalVariable(arg: 1, scope: !138, type: !14)
// CHECK:STDOUT: !143 = !DILocation(line: 13, column: 3, scope: !138)
// CHECK:STDOUT: !144 = !DILocation(line: 12, column: 1, scope: !138)
// CHECK:STDOUT: !145 = !{!139}
// CHECK:STDOUT: !146 = distinct !DISubprogram(name: "DestroyGeneric", linkageName: "_CDestroyGeneric.Main.624afce3e9eeba00", scope: null, file: !136, line: 5, type: !16, spFlags: DISPFlagDefinition, unit: !137, retainedNodes: !153)
// CHECK:STDOUT: !147 = !DILocalVariable(arg: 1, scope: !146, type: !14)
// CHECK:STDOUT: !151 = !DILocation(line: 9, column: 3, scope: !146)
// CHECK:STDOUT: !152 = !DILocation(line: 5, column: 1, scope: !146)
// CHECK:STDOUT: !153 = !{!147}
// CHECK:STDOUT: !154 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.624afce3e9eeba00", scope: null, file: !4, line: 28, type: !16, spFlags: DISPFlagDefinition, unit: !137, retainedNodes: !160)
// CHECK:STDOUT: !155 = !DILocalVariable(arg: 1, scope: !154, type: !14)
// CHECK:STDOUT: !159 = !DILocation(line: 28, column: 1, scope: !154)
// CHECK:STDOUT: !160 = !{!155}
// CHECK:STDOUT:
