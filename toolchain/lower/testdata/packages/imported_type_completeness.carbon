// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/packages/imported_type_completeness.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/packages/imported_type_completeness.carbon

// --- require_completion_in_call.carbon

library "[[@TEST_NAME]]";

class C(T: type) {
  // Core.Int(123) is required to be complete here.
  fn F() -> Core.Int(123) {
    return 123;
  }

  // Core.Int(456) is required to be complete here.
  fn G(unused t: T) -> Core.Int(456) {
    return 456;
  }
}

fn G(generic T: type, t: T) {
  // Core.Int(123) is also required to be complete here. But because it's not
  // dependent, we don't require it to be complete when forming a specific for G.
  ({} as C(T)).F();

  // Same for Core.Int(456).
  ({} as C(T)).G(t);
}

// --- use_without_completion_in_call.carbon

library "[[@TEST_NAME]]";

import library "require_completion_in_call";

fn I() {
  // OK, even though nothing in the compilation of this file requires i123 or
  // i456 to be complete.
  G((), ());
}

// --- require_completion_in_vtable.carbon

library "[[@TEST_NAME]]";

base class C(T: type) {
  // Require Core.Int(11) and Core.Int(12) to be complete.
  virtual fn F(unused self) -> Core.Int(11) { return 11; }
  virtual fn G(unused self, unused t: T) -> Core.Int(12) { return 12; }
}

// --- use_without_completion_in_vtable.carbon

library "[[@TEST_NAME]]";

import library "require_completion_in_vtable";

// Trigger emission of C({})'s vtable without requiring Core.Int(N) to be
// complete in this file.
var v: C({}) = {};

// --- require_completion_in_virtual_call.carbon

library "[[@TEST_NAME]]";

import library "require_completion_in_vtable";

fn F(generic T: type, t: T) {
  var c: C(T) = {};
  c.F();
  c.G(t);
}

// --- use_without_completion_in_virtual_call.carbon

library "[[@TEST_NAME]]";

import library "require_completion_in_virtual_call";

class C {}

fn CallF() {
  F(C, {} as C);
}

// --- require_dependent_completion_in_vtable.carbon

library "[[@TEST_NAME]]";

class D(T: type) {
  var n: Core.Int(32);
  var t: T*;
}

base class C(T: type) {
  // Require D(T) to be complete, both for the signature and for the body.
  virtual fn F(unused self, d: D(T)) -> D(T) {
    var copy: D(T) = {.n = d.n, .t = d.t};
    return {.n = copy.n, .t = copy.t};
  }
}

// Form and resolve C({}) here, so that it is imported with its definition.
fn Make() -> C({}) {
  return {};
}

fn Take(unused c: C({})) {}

// --- use_imported_specific_in_vtable.carbon

library "[[@TEST_NAME]]";

import library "require_dependent_completion_in_vtable";

// Trigger emission of C({})'s vtable. This requires D({}) to be complete in
// this file, which has imported C({}) and never names D({}).
fn CallTake() {
  Take(Make());
  Take({});
}

// --- vtable_in_specific.carbon

library "[[@TEST_NAME]]";

import library "require_dependent_completion_in_vtable";

base class E(T: type) {
  virtual fn G(unused self) {
    var unused c: C(T) = {};
  }
}

fn GetE() -> E({})*;

fn CallG(e: E({})*) {
  e->G();
}

// --- use_vtable_in_specific.carbon

library "[[@TEST_NAME]]";

import library "vtable_in_specific";

// This imports E({}) with the constants of E({}).G, and one of them is the
// vtable of C({}). Nothing in this file uses it, so it is not emitted.
fn CallGetE() {
  CallG(GetE());
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'require_completion_in_call.carbon'
// CHECK:STDOUT: source_filename = "require_completion_in_call.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "require_completion_in_call.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use_without_completion_in_call.carbon'
// CHECK:STDOUT: source_filename = "use_without_completion_in_call.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val.c84 = internal constant {} zeroinitializer
// CHECK:STDOUT: @C.val.c84.anon = internal constant {} zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CI.Main() #0 !dbg !28 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CG.Main.e43630e9a6c38c3f(), !dbg !29
// CHECK:STDOUT:   ret void, !dbg !30
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CG.Main.e43630e9a6c38c3f() #0 !dbg !31 {
// CHECK:STDOUT:   %temp = alloca {}, align 1, !dbg !33
// CHECK:STDOUT:   %temp1 = alloca {}, align 1, !dbg !40
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !33
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %temp, ptr align 1 @C.val.c84.anon, i64 0, i1 false), !dbg !33
// CHECK:STDOUT:   %1 = call i123 @_CF.C.Main.e43630e9a6c38c3f(), !dbg !34
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5b487b1d341b37d7(ptr %temp), !dbg !33
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp1), !dbg !40
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %temp1, ptr align 1 @C.val.c84.anon, i64 0, i1 false), !dbg !40
// CHECK:STDOUT:   %2 = call i456 @_CG.C.Main.e43630e9a6c38c3f(), !dbg !42
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5b487b1d341b37d7(ptr %temp1), !dbg !40
// CHECK:STDOUT:   ret void, !dbg !45
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i123 @_CF.C.Main.e43630e9a6c38c3f() #0 !dbg !46 {
// CHECK:STDOUT:   ret i123 123, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.5b487b1d341b37d7(ptr %t) #0 !dbg !50 {
// CHECK:STDOUT:   ret void, !dbg !55
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i456 @_CG.C.Main.e43630e9a6c38c3f() #0 !dbg !57 {
// CHECK:STDOUT:   ret i456 456, !dbg !61
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.5b487b1d341b37d7, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!25}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !12 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !20 = !DIFile(filename: "require_completion_in_call.carbon", directory: "")
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 123, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !DIBasicType(name: "int", size: 456, encoding: DW_ATE_signed)
// CHECK:STDOUT: !24 = !DIFile(filename: "use_without_completion_in_call.carbon", directory: "")
// CHECK:STDOUT: !25 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !24, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !26 = !{null}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = distinct !DISubprogram(name: "I", linkageName: "_CI.Main", scope: null, file: !24, line: 6, type: !27, spFlags: DISPFlagDefinition, unit: !25)
// CHECK:STDOUT: !29 = !DILocation(line: 9, column: 3, scope: !28)
// CHECK:STDOUT: !30 = !DILocation(line: 6, column: 1, scope: !28)
// CHECK:STDOUT: !31 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.e43630e9a6c38c3f", scope: null, file: !20, line: 16, type: !27, spFlags: DISPFlagDefinition, unit: !25)
// CHECK:STDOUT: !33 = !DILocation(line: 19, column: 4, scope: !31)
// CHECK:STDOUT: !34 = !DILocation(line: 19, column: 3, scope: !31)
// CHECK:STDOUT: !35 = !{!22}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !37 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !38 = !{null, !37}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !40 = !DILocation(line: 22, column: 4, scope: !31)
// CHECK:STDOUT: !42 = !DILocation(line: 22, column: 3, scope: !31)
// CHECK:STDOUT: !43 = !{!23}
// CHECK:STDOUT: !44 = !DISubroutineType(types: !43)
// CHECK:STDOUT: !45 = !DILocation(line: 16, column: 1, scope: !31)
// CHECK:STDOUT: !46 = distinct !DISubprogram(name: "F", linkageName: "_CF.C.Main.e43630e9a6c38c3f", scope: null, file: !20, line: 6, type: !36, spFlags: DISPFlagDefinition, unit: !25)
// CHECK:STDOUT: !49 = !DILocation(line: 7, column: 5, scope: !46)
// CHECK:STDOUT: !50 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.5b487b1d341b37d7", scope: null, file: !12, line: 28, type: !39, spFlags: DISPFlagDefinition, unit: !25, retainedNodes: !56)
// CHECK:STDOUT: !51 = !DILocalVariable(arg: 1, scope: !50, type: !37)
// CHECK:STDOUT: !55 = !DILocation(line: 28, column: 1, scope: !50)
// CHECK:STDOUT: !56 = !{!51}
// CHECK:STDOUT: !57 = distinct !DISubprogram(name: "G", linkageName: "_CG.C.Main.e43630e9a6c38c3f", scope: null, file: !20, line: 11, type: !44, spFlags: DISPFlagDefinition, unit: !25)
// CHECK:STDOUT: !61 = !DILocation(line: 12, column: 5, scope: !57)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'require_completion_in_vtable.carbon'
// CHECK:STDOUT: source_filename = "require_completion_in_vtable.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!63}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !62 = !DIFile(filename: "require_completion_in_vtable.carbon", directory: "")
// CHECK:STDOUT: !63 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !62, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use_without_completion_in_vtable.carbon'
// CHECK:STDOUT: source_filename = "use_without_completion_in_vtable.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Cv.Main = global { ptr } zeroinitializer
// CHECK:STDOUT: @"_CC.Main.$vtable.6944efcfbb6a8360" = linkonce_odr unnamed_addr constant [6 x ptr] [ptr null, ptr null, ptr @"_CF.C.Main.6944efcfbb6a8360:cpp_entry", ptr @_CF.C.Main.6944efcfbb6a8360, ptr @"_CG.C.Main.6944efcfbb6a8360:cpp_entry", ptr @_CG.C.Main.6944efcfbb6a8360]
// CHECK:STDOUT: @C.val.loc8_1 = internal constant { ptr } { ptr getelementptr inbounds (i8, ptr @"_CC.Main.$vtable.6944efcfbb6a8360", i64 16) }
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CF.C.Main.6944efcfbb6a8360:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i11 @_CF.C.Main.6944efcfbb6a8360(ptr %self) #0 !dbg !75 {
// CHECK:STDOUT:   ret i11 11, !dbg !80
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CG.C.Main.6944efcfbb6a8360:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i12 @_CG.C.Main.6944efcfbb6a8360(ptr %self) #0 !dbg !82 {
// CHECK:STDOUT:   ret i12 12, !dbg !88
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !72 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 @_Cv.Main, ptr align 8 @C.val.loc8_1, i64 8, i1 false), !dbg !73
// CHECK:STDOUT:   ret void, !dbg !74
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!67}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !26 = !{null}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !37 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !62 = !DIFile(filename: "require_completion_in_vtable.carbon", directory: "")
// CHECK:STDOUT: !64 = !DIBasicType(name: "int", size: 11, encoding: DW_ATE_signed)
// CHECK:STDOUT: !65 = !DIBasicType(name: "int", size: 12, encoding: DW_ATE_signed)
// CHECK:STDOUT: !66 = !DIFile(filename: "use_without_completion_in_vtable.carbon", directory: "")
// CHECK:STDOUT: !67 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !66, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !68 = !{!64, !37}
// CHECK:STDOUT: !69 = !DISubroutineType(types: !68)
// CHECK:STDOUT: !70 = !{!65, !37}
// CHECK:STDOUT: !71 = !DISubroutineType(types: !70)
// CHECK:STDOUT: !72 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !66, type: !27, spFlags: DISPFlagDefinition, unit: !67)
// CHECK:STDOUT: !73 = !DILocation(line: 8, column: 1, scope: !72)
// CHECK:STDOUT: !74 = !DILocation(line: 0, scope: !72)
// CHECK:STDOUT: !75 = distinct !DISubprogram(name: "F", linkageName: "_CF.C.Main.6944efcfbb6a8360", scope: null, file: !62, line: 6, type: !69, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !81)
// CHECK:STDOUT: !76 = !DILocalVariable(arg: 1, scope: !75, type: !37)
// CHECK:STDOUT: !80 = !DILocation(line: 6, column: 47, scope: !75)
// CHECK:STDOUT: !81 = !{!76}
// CHECK:STDOUT: !82 = distinct !DISubprogram(name: "G", linkageName: "_CG.C.Main.6944efcfbb6a8360", scope: null, file: !62, line: 7, type: !71, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !89)
// CHECK:STDOUT: !83 = !DILocalVariable(arg: 1, scope: !82, type: !37)
// CHECK:STDOUT: !88 = !DILocation(line: 7, column: 60, scope: !82)
// CHECK:STDOUT: !89 = !{!83}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'require_completion_in_virtual_call.carbon'
// CHECK:STDOUT: source_filename = "require_completion_in_virtual_call.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!91}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !90 = !DIFile(filename: "require_completion_in_virtual_call.carbon", directory: "")
// CHECK:STDOUT: !91 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !90, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use_without_completion_in_virtual_call.carbon'
// CHECK:STDOUT: source_filename = "use_without_completion_in_virtual_call.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val.d1d = internal constant {} zeroinitializer
// CHECK:STDOUT: @"_CC.Main.$vtable.9522ff908e97e267" = linkonce_odr unnamed_addr constant [6 x ptr] [ptr null, ptr null, ptr @"_CF.C.Main.9522ff908e97e267:cpp_entry", ptr @_CF.C.Main.9522ff908e97e267, ptr @"_CG.C.Main.9522ff908e97e267:cpp_entry", ptr @_CG.C.Main.9522ff908e97e267]
// CHECK:STDOUT: @C.val.d1d.loc9_11.1 = internal constant {} zeroinitializer
// CHECK:STDOUT: @C.val.8b7.anon = internal constant { ptr } { ptr getelementptr inbounds (i8, ptr @"_CC.Main.$vtable.9522ff908e97e267", i64 16) }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallF.Main() #0 !dbg !96 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_9.2.temp = alloca {}, align 1, !dbg !97
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc9_9.2.temp), !dbg !97
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %.loc9_9.2.temp, ptr align 1 @C.val.d1d.loc9_11.1, i64 0, i1 false), !dbg !97
// CHECK:STDOUT:   call void @_CF.Main.9522ff908e97e267(ptr @C.val.d1d.loc9_11.1), !dbg !98
// CHECK:STDOUT:   ret void, !dbg !99
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CF.C.Main.9522ff908e97e267:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i11 @_CF.C.Main.9522ff908e97e267(ptr %self) #0 !dbg !100 {
// CHECK:STDOUT:   ret i11 11, !dbg !105
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CG.C.Main.9522ff908e97e267:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i12 @_CG.C.Main.9522ff908e97e267(ptr %self, ptr %t) #0 !dbg !107 {
// CHECK:STDOUT:   ret i12 12, !dbg !114
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.9522ff908e97e267(ptr %t) #0 !dbg !116 {
// CHECK:STDOUT:   %1 = alloca { ptr }, align 8, !dbg !119
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !119
// CHECK:STDOUT:   %vptr = getelementptr inbounds nuw i8, ptr %1, i64 0, !dbg !120
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %1, ptr align 8 @C.val.8b7.anon, i64 8, i1 false), !dbg !119
// CHECK:STDOUT:   %vtable = load ptr, ptr %1, align 8, !dbg !122
// CHECK:STDOUT:   %2 = getelementptr i8, ptr %vtable, i64 8, !dbg !122
// CHECK:STDOUT:   %memptr.virtualfn = load ptr, ptr %2, align 8, !dbg !122
// CHECK:STDOUT:   %3 = call i11 %memptr.virtualfn(ptr %1), !dbg !122
// CHECK:STDOUT:   %vtable1 = load ptr, ptr %1, align 8, !dbg !123
// CHECK:STDOUT:   %4 = getelementptr i8, ptr %vtable1, i64 24, !dbg !123
// CHECK:STDOUT:   %memptr.virtualfn2 = load ptr, ptr %4, align 8, !dbg !123
// CHECK:STDOUT:   %5 = call i12 %memptr.virtualfn2(ptr %1, ptr %t), !dbg !123
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.d8d8a90855156e44(ptr %1), !dbg !119
// CHECK:STDOUT:   ret void, !dbg !125
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.d8d8a90855156e44(ptr %t) #0 !dbg !127 {
// CHECK:STDOUT:   ret void, !dbg !132
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!93}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !12 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !26 = !{null}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !37 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !38 = !{null, !37}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !62 = !DIFile(filename: "require_completion_in_vtable.carbon", directory: "")
// CHECK:STDOUT: !64 = !DIBasicType(name: "int", size: 11, encoding: DW_ATE_signed)
// CHECK:STDOUT: !65 = !DIBasicType(name: "int", size: 12, encoding: DW_ATE_signed)
// CHECK:STDOUT: !68 = !{!64, !37}
// CHECK:STDOUT: !69 = !DISubroutineType(types: !68)
// CHECK:STDOUT: !90 = !DIFile(filename: "require_completion_in_virtual_call.carbon", directory: "")
// CHECK:STDOUT: !92 = !DIFile(filename: "use_without_completion_in_virtual_call.carbon", directory: "")
// CHECK:STDOUT: !93 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !92, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !94 = !{!65, !37, !37}
// CHECK:STDOUT: !95 = !DISubroutineType(types: !94)
// CHECK:STDOUT: !96 = distinct !DISubprogram(name: "CallF", linkageName: "_CCallF.Main", scope: null, file: !92, line: 8, type: !27, spFlags: DISPFlagDefinition, unit: !93)
// CHECK:STDOUT: !97 = !DILocation(line: 9, column: 8, scope: !96)
// CHECK:STDOUT: !98 = !DILocation(line: 9, column: 3, scope: !96)
// CHECK:STDOUT: !99 = !DILocation(line: 8, column: 1, scope: !96)
// CHECK:STDOUT: !100 = distinct !DISubprogram(name: "F", linkageName: "_CF.C.Main.9522ff908e97e267", scope: null, file: !62, line: 6, type: !69, spFlags: DISPFlagDefinition, unit: !93, retainedNodes: !106)
// CHECK:STDOUT: !101 = !DILocalVariable(arg: 1, scope: !100, type: !37)
// CHECK:STDOUT: !105 = !DILocation(line: 6, column: 47, scope: !100)
// CHECK:STDOUT: !106 = !{!101}
// CHECK:STDOUT: !107 = distinct !DISubprogram(name: "G", linkageName: "_CG.C.Main.9522ff908e97e267", scope: null, file: !62, line: 7, type: !95, spFlags: DISPFlagDefinition, unit: !93, retainedNodes: !115)
// CHECK:STDOUT: !108 = !DILocalVariable(arg: 1, scope: !107, type: !37)
// CHECK:STDOUT: !109 = !DILocalVariable(arg: 2, scope: !107, type: !37)
// CHECK:STDOUT: !114 = !DILocation(line: 7, column: 60, scope: !107)
// CHECK:STDOUT: !115 = !{!108, !109}
// CHECK:STDOUT: !116 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.9522ff908e97e267", scope: null, file: !90, line: 6, type: !39, spFlags: DISPFlagDefinition, unit: !93, retainedNodes: !126)
// CHECK:STDOUT: !117 = !DILocalVariable(arg: 1, scope: !116, type: !37)
// CHECK:STDOUT: !119 = !DILocation(line: 7, column: 3, scope: !116)
// CHECK:STDOUT: !120 = !DILocation(line: 7, column: 17, scope: !116)
// CHECK:STDOUT: !122 = !DILocation(line: 8, column: 3, scope: !116)
// CHECK:STDOUT: !123 = !DILocation(line: 9, column: 3, scope: !116)
// CHECK:STDOUT: !125 = !DILocation(line: 6, column: 1, scope: !116)
// CHECK:STDOUT: !126 = !{!117}
// CHECK:STDOUT: !127 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.d8d8a90855156e44", scope: null, file: !12, line: 28, type: !39, spFlags: DISPFlagDefinition, unit: !93, retainedNodes: !133)
// CHECK:STDOUT: !128 = !DILocalVariable(arg: 1, scope: !127, type: !37)
// CHECK:STDOUT: !132 = !DILocation(line: 28, column: 1, scope: !127)
// CHECK:STDOUT: !133 = !{!128}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'require_dependent_completion_in_vtable.carbon'
// CHECK:STDOUT: source_filename = "require_dependent_completion_in_vtable.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CC.Main.$vtable.6944efcfbb6a8360" = linkonce_odr unnamed_addr constant [4 x ptr] [ptr null, ptr null, ptr @"_CF.C.Main.6944efcfbb6a8360:cpp_entry", ptr @_CF.C.Main.6944efcfbb6a8360]
// CHECK:STDOUT: @C.val.loc19_12 = internal constant { ptr } { ptr getelementptr inbounds (i8, ptr @"_CC.Main.$vtable.6944efcfbb6a8360", i64 16) }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Main(ptr sret({ ptr }) %return) #0 !dbg !141 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_11.2.vptr = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !144
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @C.val.loc19_12, i64 8, i1 false), !dbg !145
// CHECK:STDOUT:   ret void, !dbg !145
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CTake.Main(ptr %c) #0 !dbg !146 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !149
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CF.C.Main.6944efcfbb6a8360:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.C.Main.6944efcfbb6a8360(ptr sret({ i32, ptr }) %return, ptr %self, ptr %d) #0 !dbg !151 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %copy.var = alloca { i32, ptr }, align 8, !dbg !158
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %copy.var), !dbg !158
// CHECK:STDOUT:   %.loc12_29.1.n = getelementptr inbounds nuw i8, ptr %d, i64 0, !dbg !159
// CHECK:STDOUT:   %.loc12_29.2 = load i32, ptr %.loc12_29.1.n, align 4, !dbg !159
// CHECK:STDOUT:   %.loc12_39.1.t = getelementptr inbounds nuw i8, ptr %d, i64 8, !dbg !160
// CHECK:STDOUT:   %.loc12_39.2 = load ptr, ptr %.loc12_39.1.t, align 8, !dbg !160
// CHECK:STDOUT:   %.loc12_41.2.n = getelementptr inbounds nuw i8, ptr %copy.var, i64 0, !dbg !161
// CHECK:STDOUT:   store i32 %.loc12_29.2, ptr %.loc12_41.2.n, align 4, !dbg !161
// CHECK:STDOUT:   %.loc12_41.4.t = getelementptr inbounds nuw i8, ptr %copy.var, i64 8, !dbg !161
// CHECK:STDOUT:   store ptr %.loc12_39.2, ptr %.loc12_41.4.t, align 8, !dbg !161
// CHECK:STDOUT:   %.loc13_22.1.n = getelementptr inbounds nuw i8, ptr %copy.var, i64 0, !dbg !163
// CHECK:STDOUT:   %.loc13_35.1.t = getelementptr inbounds nuw i8, ptr %copy.var, i64 8, !dbg !164
// CHECK:STDOUT:   %.loc13_22.2 = load i32, ptr %.loc13_22.1.n, align 4, !dbg !163
// CHECK:STDOUT:   %.loc13_37.2.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !165
// CHECK:STDOUT:   store i32 %.loc13_22.2, ptr %.loc13_37.2.n, align 4, !dbg !165
// CHECK:STDOUT:   %.loc13_35.2 = load ptr, ptr %.loc13_35.1.t, align 8, !dbg !164
// CHECK:STDOUT:   %.loc13_37.4.t = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !165
// CHECK:STDOUT:   store ptr %.loc13_35.2, ptr %.loc13_37.4.t, align 8, !dbg !165
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5ea8d8c6d3056cde(ptr %copy.var), !dbg !158
// CHECK:STDOUT:   ret void, !dbg !166
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.5ea8d8c6d3056cde(ptr %t) #0 !dbg !168 {
// CHECK:STDOUT:   ret void, !dbg !173
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!135}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !12 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !37 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !38 = !{null, !37}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !134 = !DIFile(filename: "require_dependent_completion_in_vtable.carbon", directory: "")
// CHECK:STDOUT: !135 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !134, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !137 = !{!37}
// CHECK:STDOUT: !138 = !DISubroutineType(types: !137)
// CHECK:STDOUT: !139 = !{!37, !37, !37}
// CHECK:STDOUT: !140 = !DISubroutineType(types: !139)
// CHECK:STDOUT: !141 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main", scope: null, file: !134, line: 18, type: !138, spFlags: DISPFlagDefinition, unit: !135)
// CHECK:STDOUT: !144 = !DILocation(line: 19, column: 10, scope: !141)
// CHECK:STDOUT: !145 = !DILocation(line: 19, column: 3, scope: !141)
// CHECK:STDOUT: !146 = distinct !DISubprogram(name: "Take", linkageName: "_CTake.Main", scope: null, file: !134, line: 22, type: !39, spFlags: DISPFlagDefinition, unit: !135, retainedNodes: !150)
// CHECK:STDOUT: !147 = !DILocalVariable(arg: 1, scope: !146, type: !37)
// CHECK:STDOUT: !149 = !DILocation(line: 22, column: 1, scope: !146)
// CHECK:STDOUT: !150 = !{!147}
// CHECK:STDOUT: !151 = distinct !DISubprogram(name: "F", linkageName: "_CF.C.Main.6944efcfbb6a8360", scope: null, file: !134, line: 11, type: !140, spFlags: DISPFlagDefinition, unit: !135, retainedNodes: !167)
// CHECK:STDOUT: !152 = !DILocalVariable(arg: 1, scope: !151, type: !37)
// CHECK:STDOUT: !153 = !DILocalVariable(arg: 2, scope: !151, type: !37)
// CHECK:STDOUT: !158 = !DILocation(line: 12, column: 5, scope: !151)
// CHECK:STDOUT: !159 = !DILocation(line: 12, column: 28, scope: !151)
// CHECK:STDOUT: !160 = !DILocation(line: 12, column: 38, scope: !151)
// CHECK:STDOUT: !161 = !DILocation(line: 12, column: 22, scope: !151)
// CHECK:STDOUT: !163 = !DILocation(line: 13, column: 18, scope: !151)
// CHECK:STDOUT: !164 = !DILocation(line: 13, column: 31, scope: !151)
// CHECK:STDOUT: !165 = !DILocation(line: 13, column: 12, scope: !151)
// CHECK:STDOUT: !166 = !DILocation(line: 13, column: 5, scope: !151)
// CHECK:STDOUT: !167 = !{!152, !153}
// CHECK:STDOUT: !168 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.5ea8d8c6d3056cde", scope: null, file: !12, line: 28, type: !39, spFlags: DISPFlagDefinition, unit: !135, retainedNodes: !174)
// CHECK:STDOUT: !169 = !DILocalVariable(arg: 1, scope: !168, type: !37)
// CHECK:STDOUT: !173 = !DILocation(line: 28, column: 1, scope: !168)
// CHECK:STDOUT: !174 = !{!169}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use_imported_specific_in_vtable.carbon'
// CHECK:STDOUT: source_filename = "use_imported_specific_in_vtable.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CC.Main.$vtable.6944efcfbb6a8360" = linkonce_odr unnamed_addr constant [4 x ptr] [ptr null, ptr null, ptr @"_CF.C.Main.6944efcfbb6a8360:cpp_entry", ptr @_CF.C.Main.6944efcfbb6a8360]
// CHECK:STDOUT: @C.val = internal constant { ptr } { ptr getelementptr inbounds (i8, ptr @"_CC.Main.$vtable.6944efcfbb6a8360", i64 16) }
// CHECK:STDOUT: @C.val.loc10_9.6 = internal constant { ptr } { ptr getelementptr inbounds (i8, ptr @"_CC.Main.$vtable.6944efcfbb6a8360", i64 16) }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallTake.Main() #0 !dbg !177 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_13.1.temp = alloca { ptr }, align 8, !dbg !178
// CHECK:STDOUT:   %.loc10_9.2.temp = alloca { ptr }, align 8, !dbg !180
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc9_13.1.temp), !dbg !178
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.loc9_13.1.temp), !dbg !178
// CHECK:STDOUT:   call void @_CTake.Main(ptr %.loc9_13.1.temp), !dbg !179
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc10_9.2.temp), !dbg !180
// CHECK:STDOUT:   %.loc10_9.3.vptr = getelementptr inbounds nuw i8, ptr %.loc10_9.2.temp, i64 0, !dbg !180
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %.loc10_9.2.temp, ptr align 8 @C.val.loc10_9.6, i64 8, i1 false), !dbg !180
// CHECK:STDOUT:   call void @_CTake.Main(ptr @C.val.loc10_9.6), !dbg !181
// CHECK:STDOUT:   ret void, !dbg !182
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CTake.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMake.Main(ptr sret({ ptr }))
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CF.C.Main.6944efcfbb6a8360:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.C.Main.6944efcfbb6a8360(ptr sret({ i32, ptr }) %return, ptr %self, ptr %d) #0 !dbg !183 {
// CHECK:STDOUT:   %1 = alloca { i32, ptr }, align 8, !dbg !190
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !190
// CHECK:STDOUT:   %n = getelementptr inbounds nuw i8, ptr %d, i64 0, !dbg !191
// CHECK:STDOUT:   %2 = load i32, ptr %n, align 4, !dbg !191
// CHECK:STDOUT:   %t = getelementptr inbounds nuw i8, ptr %d, i64 8, !dbg !192
// CHECK:STDOUT:   %3 = load ptr, ptr %t, align 8, !dbg !192
// CHECK:STDOUT:   %n1 = getelementptr inbounds nuw i8, ptr %1, i64 0, !dbg !193
// CHECK:STDOUT:   store i32 %2, ptr %n1, align 4, !dbg !193
// CHECK:STDOUT:   %t2 = getelementptr inbounds nuw i8, ptr %1, i64 8, !dbg !193
// CHECK:STDOUT:   store ptr %3, ptr %t2, align 8, !dbg !193
// CHECK:STDOUT:   %n3 = getelementptr inbounds nuw i8, ptr %1, i64 0, !dbg !195
// CHECK:STDOUT:   %t4 = getelementptr inbounds nuw i8, ptr %1, i64 8, !dbg !196
// CHECK:STDOUT:   %4 = load i32, ptr %n3, align 4, !dbg !195
// CHECK:STDOUT:   %n5 = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !197
// CHECK:STDOUT:   store i32 %4, ptr %n5, align 4, !dbg !197
// CHECK:STDOUT:   %5 = load ptr, ptr %t4, align 8, !dbg !196
// CHECK:STDOUT:   %t6 = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !197
// CHECK:STDOUT:   store ptr %5, ptr %t6, align 8, !dbg !197
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5ea8d8c6d3056cde(ptr %1), !dbg !190
// CHECK:STDOUT:   ret void, !dbg !198
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.5ea8d8c6d3056cde(ptr %t) #0 !dbg !200 {
// CHECK:STDOUT:   ret void, !dbg !205
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CTake.Main, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!176}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !12 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !26 = !{null}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !37 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !38 = !{null, !37}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !134 = !DIFile(filename: "require_dependent_completion_in_vtable.carbon", directory: "")
// CHECK:STDOUT: !139 = !{!37, !37, !37}
// CHECK:STDOUT: !140 = !DISubroutineType(types: !139)
// CHECK:STDOUT: !175 = !DIFile(filename: "use_imported_specific_in_vtable.carbon", directory: "")
// CHECK:STDOUT: !176 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !175, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !177 = distinct !DISubprogram(name: "CallTake", linkageName: "_CCallTake.Main", scope: null, file: !175, line: 8, type: !27, spFlags: DISPFlagDefinition, unit: !176)
// CHECK:STDOUT: !178 = !DILocation(line: 9, column: 8, scope: !177)
// CHECK:STDOUT: !179 = !DILocation(line: 9, column: 3, scope: !177)
// CHECK:STDOUT: !180 = !DILocation(line: 10, column: 8, scope: !177)
// CHECK:STDOUT: !181 = !DILocation(line: 10, column: 3, scope: !177)
// CHECK:STDOUT: !182 = !DILocation(line: 8, column: 1, scope: !177)
// CHECK:STDOUT: !183 = distinct !DISubprogram(name: "F", linkageName: "_CF.C.Main.6944efcfbb6a8360", scope: null, file: !134, line: 11, type: !140, spFlags: DISPFlagDefinition, unit: !176, retainedNodes: !199)
// CHECK:STDOUT: !184 = !DILocalVariable(arg: 1, scope: !183, type: !37)
// CHECK:STDOUT: !185 = !DILocalVariable(arg: 2, scope: !183, type: !37)
// CHECK:STDOUT: !190 = !DILocation(line: 12, column: 5, scope: !183)
// CHECK:STDOUT: !191 = !DILocation(line: 12, column: 28, scope: !183)
// CHECK:STDOUT: !192 = !DILocation(line: 12, column: 38, scope: !183)
// CHECK:STDOUT: !193 = !DILocation(line: 12, column: 22, scope: !183)
// CHECK:STDOUT: !195 = !DILocation(line: 13, column: 18, scope: !183)
// CHECK:STDOUT: !196 = !DILocation(line: 13, column: 31, scope: !183)
// CHECK:STDOUT: !197 = !DILocation(line: 13, column: 12, scope: !183)
// CHECK:STDOUT: !198 = !DILocation(line: 13, column: 5, scope: !183)
// CHECK:STDOUT: !199 = !{!184, !185}
// CHECK:STDOUT: !200 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.5ea8d8c6d3056cde", scope: null, file: !12, line: 28, type: !39, spFlags: DISPFlagDefinition, unit: !176, retainedNodes: !206)
// CHECK:STDOUT: !201 = !DILocalVariable(arg: 1, scope: !200, type: !37)
// CHECK:STDOUT: !205 = !DILocation(line: 28, column: 1, scope: !200)
// CHECK:STDOUT: !206 = !{!201}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'vtable_in_specific.carbon'
// CHECK:STDOUT: source_filename = "vtable_in_specific.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CC.Main.$vtable.6944efcfbb6a8360" = linkonce_odr unnamed_addr constant [4 x ptr] [ptr null, ptr null, ptr @"_CF.C.Main.6944efcfbb6a8360:cpp_entry", ptr @_CF.C.Main.6944efcfbb6a8360]
// CHECK:STDOUT: @C.val.36f.loc8_5.1 = internal constant { ptr } { ptr getelementptr inbounds (i8, ptr @"_CC.Main.$vtable.6944efcfbb6a8360", i64 16) }
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @_CGetE.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallG.Main(ptr %e) #0 !dbg !209 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %E.G.call.vtable = load ptr, ptr %e, align 8, !dbg !212
// CHECK:STDOUT:   %E.G.call = getelementptr i8, ptr %E.G.call.vtable, i64 8, !dbg !212
// CHECK:STDOUT:   %E.G.call.memptr.virtualfn = load ptr, ptr %E.G.call, align 8, !dbg !212
// CHECK:STDOUT:   call void %E.G.call.memptr.virtualfn(ptr %e), !dbg !212
// CHECK:STDOUT:   ret void, !dbg !213
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CF.C.Main.6944efcfbb6a8360:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMake.Main(ptr sret({ ptr }))
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CTake.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.C.Main.6944efcfbb6a8360(ptr sret({ i32, ptr }) %return, ptr %self, ptr %d) #0 !dbg !215 {
// CHECK:STDOUT:   %1 = alloca { i32, ptr }, align 8, !dbg !222
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !222
// CHECK:STDOUT:   %n = getelementptr inbounds nuw i8, ptr %d, i64 0, !dbg !223
// CHECK:STDOUT:   %2 = load i32, ptr %n, align 4, !dbg !223
// CHECK:STDOUT:   %t = getelementptr inbounds nuw i8, ptr %d, i64 8, !dbg !224
// CHECK:STDOUT:   %3 = load ptr, ptr %t, align 8, !dbg !224
// CHECK:STDOUT:   %n1 = getelementptr inbounds nuw i8, ptr %1, i64 0, !dbg !225
// CHECK:STDOUT:   store i32 %2, ptr %n1, align 4, !dbg !225
// CHECK:STDOUT:   %t2 = getelementptr inbounds nuw i8, ptr %1, i64 8, !dbg !225
// CHECK:STDOUT:   store ptr %3, ptr %t2, align 8, !dbg !225
// CHECK:STDOUT:   %n3 = getelementptr inbounds nuw i8, ptr %1, i64 0, !dbg !227
// CHECK:STDOUT:   %t4 = getelementptr inbounds nuw i8, ptr %1, i64 8, !dbg !228
// CHECK:STDOUT:   %4 = load i32, ptr %n3, align 4, !dbg !227
// CHECK:STDOUT:   %n5 = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !229
// CHECK:STDOUT:   store i32 %4, ptr %n5, align 4, !dbg !229
// CHECK:STDOUT:   %5 = load ptr, ptr %t4, align 8, !dbg !228
// CHECK:STDOUT:   %t6 = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !229
// CHECK:STDOUT:   store ptr %5, ptr %t6, align 8, !dbg !229
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5ea8d8c6d3056cde(ptr %1), !dbg !222
// CHECK:STDOUT:   ret void, !dbg !230
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CG.E.Main.6944efcfbb6a8360(ptr %self) #0 !dbg !232 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %c.var = alloca { ptr }, align 8, !dbg !235
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %c.var), !dbg !235
// CHECK:STDOUT:   %.loc8_27.2.vptr = getelementptr inbounds nuw i8, ptr %c.var, i64 0, !dbg !236
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %c.var, ptr align 8 @C.val.36f.loc8_5.1, i64 8, i1 false), !dbg !235
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.086c72e96e22720f(ptr %c.var), !dbg !235
// CHECK:STDOUT:   ret void, !dbg !238
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.5ea8d8c6d3056cde(ptr %t) #0 !dbg !240 {
// CHECK:STDOUT:   ret void, !dbg !245
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.086c72e96e22720f(ptr %t) #0 !dbg !247 {
// CHECK:STDOUT:   ret void, !dbg !252
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!208}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !12 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !37 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !38 = !{null, !37}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !134 = !DIFile(filename: "require_dependent_completion_in_vtable.carbon", directory: "")
// CHECK:STDOUT: !139 = !{!37, !37, !37}
// CHECK:STDOUT: !140 = !DISubroutineType(types: !139)
// CHECK:STDOUT: !207 = !DIFile(filename: "vtable_in_specific.carbon", directory: "")
// CHECK:STDOUT: !208 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !207, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !209 = distinct !DISubprogram(name: "CallG", linkageName: "_CCallG.Main", scope: null, file: !207, line: 14, type: !39, spFlags: DISPFlagDefinition, unit: !208, retainedNodes: !214)
// CHECK:STDOUT: !210 = !DILocalVariable(arg: 1, scope: !209, type: !37)
// CHECK:STDOUT: !212 = !DILocation(line: 15, column: 3, scope: !209)
// CHECK:STDOUT: !213 = !DILocation(line: 14, column: 1, scope: !209)
// CHECK:STDOUT: !214 = !{!210}
// CHECK:STDOUT: !215 = distinct !DISubprogram(name: "F", linkageName: "_CF.C.Main.6944efcfbb6a8360", scope: null, file: !134, line: 11, type: !140, spFlags: DISPFlagDefinition, unit: !208, retainedNodes: !231)
// CHECK:STDOUT: !216 = !DILocalVariable(arg: 1, scope: !215, type: !37)
// CHECK:STDOUT: !217 = !DILocalVariable(arg: 2, scope: !215, type: !37)
// CHECK:STDOUT: !222 = !DILocation(line: 12, column: 5, scope: !215)
// CHECK:STDOUT: !223 = !DILocation(line: 12, column: 28, scope: !215)
// CHECK:STDOUT: !224 = !DILocation(line: 12, column: 38, scope: !215)
// CHECK:STDOUT: !225 = !DILocation(line: 12, column: 22, scope: !215)
// CHECK:STDOUT: !227 = !DILocation(line: 13, column: 18, scope: !215)
// CHECK:STDOUT: !228 = !DILocation(line: 13, column: 31, scope: !215)
// CHECK:STDOUT: !229 = !DILocation(line: 13, column: 12, scope: !215)
// CHECK:STDOUT: !230 = !DILocation(line: 13, column: 5, scope: !215)
// CHECK:STDOUT: !231 = !{!216, !217}
// CHECK:STDOUT: !232 = distinct !DISubprogram(name: "G", linkageName: "_CG.E.Main.6944efcfbb6a8360", scope: null, file: !207, line: 7, type: !39, spFlags: DISPFlagDefinition, unit: !208, retainedNodes: !239)
// CHECK:STDOUT: !233 = !DILocalVariable(arg: 1, scope: !232, type: !37)
// CHECK:STDOUT: !235 = !DILocation(line: 8, column: 5, scope: !232)
// CHECK:STDOUT: !236 = !DILocation(line: 8, column: 26, scope: !232)
// CHECK:STDOUT: !238 = !DILocation(line: 7, column: 3, scope: !232)
// CHECK:STDOUT: !239 = !{!233}
// CHECK:STDOUT: !240 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.5ea8d8c6d3056cde", scope: null, file: !12, line: 28, type: !39, spFlags: DISPFlagDefinition, unit: !208, retainedNodes: !246)
// CHECK:STDOUT: !241 = !DILocalVariable(arg: 1, scope: !240, type: !37)
// CHECK:STDOUT: !245 = !DILocation(line: 28, column: 1, scope: !240)
// CHECK:STDOUT: !246 = !{!241}
// CHECK:STDOUT: !247 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.086c72e96e22720f", scope: null, file: !12, line: 28, type: !39, spFlags: DISPFlagDefinition, unit: !208, retainedNodes: !253)
// CHECK:STDOUT: !248 = !DILocalVariable(arg: 1, scope: !247, type: !37)
// CHECK:STDOUT: !252 = !DILocation(line: 28, column: 1, scope: !247)
// CHECK:STDOUT: !253 = !{!248}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use_vtable_in_specific.carbon'
// CHECK:STDOUT: source_filename = "use_vtable_in_specific.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallGetE.Main() #0 !dbg !256 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %GetE.call = call ptr @_CGetE.Main(), !dbg !257
// CHECK:STDOUT:   call void @_CCallG.Main(ptr %GetE.call), !dbg !258
// CHECK:STDOUT:   ret void, !dbg !259
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CCallG.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @_CGetE.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!255}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !26 = !{null}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !254 = !DIFile(filename: "use_vtable_in_specific.carbon", directory: "")
// CHECK:STDOUT: !255 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !254, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !256 = distinct !DISubprogram(name: "CallGetE", linkageName: "_CCallGetE.Main", scope: null, file: !254, line: 8, type: !27, spFlags: DISPFlagDefinition, unit: !255)
// CHECK:STDOUT: !257 = !DILocation(line: 9, column: 9, scope: !256)
// CHECK:STDOUT: !258 = !DILocation(line: 9, column: 3, scope: !256)
// CHECK:STDOUT: !259 = !DILocation(line: 8, column: 1, scope: !256)
// CHECK:STDOUT:
