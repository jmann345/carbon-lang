// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/impl/import_indirect.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/impl/import_indirect.carbon

// --- impl.carbon

library "[[@TEST_NAME]]";

class Owner(T: type) {
  var t: T;
  impl as Core.DestroyImpl { fn Op(ref unused self) {} }
}

// --- imports_impl.carbon

library "[[@TEST_NAME]]";

import library "impl";

class HasOwner { var owner: Owner(i32); }
fn Make() -> HasOwner;

// --- indirectly_imports_impl.carbon

library "[[@TEST_NAME]]";

import library "imports_impl";

// This destroys an `Owner(i32)`. The debug info has the place of the `impl`, in a
// file that this file has no `import` for.
fn F() {
  var unused has_owner: HasOwner = Make();
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'impl.carbon'
// CHECK:STDOUT: source_filename = "impl.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "impl.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'imports_impl.carbon'
// CHECK:STDOUT: source_filename = "imports_impl.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMake.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!7}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIFile(filename: "imports_impl.carbon", directory: "")
// CHECK:STDOUT: !7 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !6, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'indirectly_imports_impl.carbon'
// CHECK:STDOUT: source_filename = "indirectly_imports_impl.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CF.Main() #0 !dbg !18 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %has_owner.var = alloca { { i32 } }, align 4, !dbg !19
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %has_owner.var), !dbg !19
// CHECK:STDOUT:   call void @_CMake.Main(ptr %has_owner.var), !dbg !20
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.57c2169b6dedd7dd(ptr %has_owner.var), !dbg !19
// CHECK:STDOUT:   ret void, !dbg !22
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMake.Main(ptr sret({ { i32 } }))
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f2bd574a8f25dc64:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !23 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.owner = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !25
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b2406c9c187ad137(ptr %.loc9_3.1.owner), !dbg !25
// CHECK:STDOUT:   ret void, !dbg !25
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.5b1a7651e0b3d0be:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !27 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.owner = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !29
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b2406c9c187ad137(ptr %.loc9_3.1.owner), !dbg !29
// CHECK:STDOUT:   ret void, !dbg !29
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.57c2169b6dedd7dd(ptr %t) #0 !dbg !32 {
// CHECK:STDOUT:   call void @"_COp.5b1a7651e0b3d0be:core.SubobjectDestroy.Core"(ptr %t), !dbg !36
// CHECK:STDOUT:   ret void, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.b2406c9c187ad137(ptr %t) #0 !dbg !39 {
// CHECK:STDOUT:   call void @"_COp.Owner.eb057aa32837c84e.Main:DestroyImpl.Core.55456748a8a2eb70"(ptr %t), !dbg !42
// CHECK:STDOUT:   ret void, !dbg !44
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.Owner.eb057aa32837c84e.Main:DestroyImpl.Core.55456748a8a2eb70"(ptr %self) #0 !dbg !46 {
// CHECK:STDOUT:   ret void, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.b2406c9c187ad137, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!12}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "impl.carbon", directory: "")
// CHECK:STDOUT: !9 = !{null}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = !DIFile(filename: "indirectly_imports_impl.carbon", directory: "")
// CHECK:STDOUT: !12 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !11, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !13 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !16 = !{null, !13}
// CHECK:STDOUT: !17 = !DISubroutineType(types: !16)
// CHECK:STDOUT: !18 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !11, line: 8, type: !10, spFlags: DISPFlagDefinition, unit: !12)
// CHECK:STDOUT: !19 = !DILocation(line: 9, column: 3, scope: !18)
// CHECK:STDOUT: !20 = !DILocation(line: 9, column: 36, scope: !18)
// CHECK:STDOUT: !22 = !DILocation(line: 8, column: 1, scope: !18)
// CHECK:STDOUT: !23 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f2bd574a8f25dc64:core.SubobjectDestroy.Core", scope: null, file: !11, line: 9, type: !17, spFlags: DISPFlagDefinition, unit: !12, retainedNodes: !26)
// CHECK:STDOUT: !24 = !DILocalVariable(arg: 1, scope: !23, type: !13)
// CHECK:STDOUT: !25 = !DILocation(line: 9, column: 3, scope: !23)
// CHECK:STDOUT: !26 = !{!24}
// CHECK:STDOUT: !27 = distinct !DISubprogram(name: "Op", linkageName: "_COp.5b1a7651e0b3d0be:core.SubobjectDestroy.Core", scope: null, file: !11, line: 9, type: !17, spFlags: DISPFlagDefinition, unit: !12, retainedNodes: !30)
// CHECK:STDOUT: !28 = !DILocalVariable(arg: 1, scope: !27, type: !13)
// CHECK:STDOUT: !29 = !DILocation(line: 9, column: 3, scope: !27)
// CHECK:STDOUT: !30 = !{!28}
// CHECK:STDOUT: !31 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.57c2169b6dedd7dd", scope: null, file: !31, line: 32, type: !17, spFlags: DISPFlagDefinition, unit: !12, retainedNodes: !38)
// CHECK:STDOUT: !33 = !DILocalVariable(arg: 1, scope: !32, type: !13)
// CHECK:STDOUT: !36 = !DILocation(line: 34, column: 5, scope: !32)
// CHECK:STDOUT: !37 = !DILocation(line: 32, column: 1, scope: !32)
// CHECK:STDOUT: !38 = !{!33}
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.b2406c9c187ad137", scope: null, file: !31, line: 32, type: !17, spFlags: DISPFlagDefinition, unit: !12, retainedNodes: !45)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !13)
// CHECK:STDOUT: !42 = !DILocation(line: 33, column: 5, scope: !39)
// CHECK:STDOUT: !44 = !DILocation(line: 32, column: 1, scope: !39)
// CHECK:STDOUT: !45 = !{!40}
// CHECK:STDOUT: !46 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Owner.eb057aa32837c84e.Main:DestroyImpl.Core.55456748a8a2eb70", scope: null, file: !4, line: 6, type: !17, spFlags: DISPFlagDefinition, unit: !12, retainedNodes: !50)
// CHECK:STDOUT: !47 = !DILocalVariable(arg: 1, scope: !46, type: !13)
// CHECK:STDOUT: !49 = !DILocation(line: 6, column: 30, scope: !46)
// CHECK:STDOUT: !50 = !{!47}
// CHECK:STDOUT:
