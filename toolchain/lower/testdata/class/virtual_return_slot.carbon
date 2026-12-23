// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/class/virtual_return_slot.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/class/virtual_return_slot.carbon

// --- call.carbon

library "[[@TEST_NAME]]";

class Result { var a: i32; var b: i32; }

base class Base {
  virtual fn Get(self, n: i32) -> Result;
}

// The return slot is passed before `self`, and the vtable is that of `self`.
fn Call(object: Base*) -> i32 {
  return object->Get(1).a;
}

// --- inexact_declaration.carbon

library "[[@TEST_NAME]]";

class Generic(T: type) { var a: T; }

base class Base {
  virtual fn Get(self) -> Generic(i32);
}

fn MentionBase[T: type](unused p: T*) {}

// --- call_in_generic.carbon

library "[[@TEST_NAME]]";

import library "inexact_declaration";

fn Call[T: type](p: Base*, unused q: T*) -> i32 {
  return p->Get().a;
}

// --- use_inexact_declaration.carbon

library "[[@TEST_NAME]]";

import library "inexact_declaration";
import library "call_in_generic";

// The first call declares `Base.Get` while its result type is incomplete. The
// call in the second one still has `sret`.
fn Use(p: Base*, n: i32*) -> i32 {
  MentionBase(n);
  return Call(p, n);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'call.carbon'
// CHECK:STDOUT: source_filename = "call.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CBase.Main.$vtable" = unnamed_addr constant [1 x i32] [i32 trunc (i64 sub (i64 ptrtoint (ptr @_CGet.Base.Main to i64), i64 ptrtoint (ptr @"_CBase.Main.$vtable" to i64)) to i32)]
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CGet.Base.Main(ptr sret({ i32, i32 }), ptr, i32)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCall.Main(ptr %object) #0 !dbg !28 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_23.1.temp = alloca { i32, i32 }, align 4, !dbg !33
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc12_23.1.temp), !dbg !33
// CHECK:STDOUT:   %Base.Get.call.vtable = load ptr, ptr %object, align 8, !dbg !33
// CHECK:STDOUT:   %Base.Get.call = call ptr @llvm.load.relative.i32(ptr %Base.Get.call.vtable, i32 0), !dbg !33
// CHECK:STDOUT:   call void %Base.Get.call(ptr sret({ i32, i32 }) %.loc12_23.1.temp, ptr %object, i32 1), !dbg !33
// CHECK:STDOUT:   %.loc12_24.1.a = getelementptr inbounds nuw i8, ptr %.loc12_23.1.temp, i64 0, !dbg !33
// CHECK:STDOUT:   %.loc12_24.2 = load i32, ptr %.loc12_24.1.a, align 4, !dbg !33
// CHECK:STDOUT:   ret i32 %.loc12_24.2, !dbg !34
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: read)
// CHECK:STDOUT: declare ptr @llvm.load.relative.i32(ptr, i32) #2
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: read) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "call.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !26 = !{!22, !23}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !20, line: 11, type: !27, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !35)
// CHECK:STDOUT: !29 = !DILocalVariable(arg: 1, scope: !28, type: !23)
// CHECK:STDOUT: !33 = !DILocation(line: 12, column: 10, scope: !28)
// CHECK:STDOUT: !34 = !DILocation(line: 12, column: 3, scope: !28)
// CHECK:STDOUT: !35 = !{!29}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'inexact_declaration.carbon'
// CHECK:STDOUT: source_filename = "inexact_declaration.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CBase.Main.$vtable" = unnamed_addr constant [1 x i32] [i32 trunc (i64 sub (i64 ptrtoint (ptr @_CGet.Base.Main to i64), i64 ptrtoint (ptr @"_CBase.Main.$vtable" to i64)) to i32)]
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CGet.Base.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!37}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !36 = !DIFile(filename: "inexact_declaration.carbon", directory: "")
// CHECK:STDOUT: !37 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !36, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'call_in_generic.carbon'
// CHECK:STDOUT: source_filename = "call_in_generic.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CGet.Base.Main(ptr sret({ i32 }), ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!41}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !40 = !DIFile(filename: "call_in_generic.carbon", directory: "")
// CHECK:STDOUT: !41 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !40, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use_inexact_declaration.carbon'
// CHECK:STDOUT: source_filename = "use_inexact_declaration.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CBase.Main.$vtable" = unnamed_addr constant [1 x i32] [i32 trunc (i64 sub (i64 ptrtoint (ptr @_CGet.Base.Main to i64), i64 ptrtoint (ptr @"_CBase.Main.$vtable" to i64)) to i32)]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %p, ptr %n) #0 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMentionBase.Main.55456748a8a2eb70(ptr %n), !dbg !56
// CHECK:STDOUT:   %Call.call = call i32 @_CCall.Main.55456748a8a2eb70(ptr %p, ptr %n), !dbg !61
// CHECK:STDOUT:   ret i32 %Call.call, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMentionBase.Main.55456748a8a2eb70(ptr %p) #0 !dbg !64 {
// CHECK:STDOUT:   ret void, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CCall.Main.55456748a8a2eb70(ptr %p, ptr %q) #0 !dbg !69 {
// CHECK:STDOUT:   %temp = alloca { i32 }, align 4, !dbg !76
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !76
// CHECK:STDOUT:   %vtable = load ptr, ptr %p, align 8, !dbg !76
// CHECK:STDOUT:   %1 = call ptr @llvm.load.relative.i32(ptr %vtable, i32 0), !dbg !76
// CHECK:STDOUT:   call void %1(ptr sret({ i32 }) %temp, ptr %p), !dbg !76
// CHECK:STDOUT:   %a = getelementptr inbounds nuw i8, ptr %temp, i64 0, !dbg !76
// CHECK:STDOUT:   %2 = load i32, ptr %a, align 4, !dbg !76
// CHECK:STDOUT:   ret i32 %2, !dbg !77
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CGet.Base.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: read)
// CHECK:STDOUT: declare ptr @llvm.load.relative.i32(ptr, i32) #2
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: read) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!45}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !36 = !DIFile(filename: "inexact_declaration.carbon", directory: "")
// CHECK:STDOUT: !40 = !DIFile(filename: "call_in_generic.carbon", directory: "")
// CHECK:STDOUT: !44 = !DIFile(filename: "use_inexact_declaration.carbon", directory: "")
// CHECK:STDOUT: !45 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !44, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !46 = !{!22, !23, !23}
// CHECK:STDOUT: !47 = !DISubroutineType(types: !46)
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !44, line: 9, type: !47, spFlags: DISPFlagDefinition, unit: !45, retainedNodes: !63)
// CHECK:STDOUT: !49 = !DILocalVariable(arg: 1, scope: !48, type: !23)
// CHECK:STDOUT: !50 = !DILocalVariable(arg: 2, scope: !48, type: !23)
// CHECK:STDOUT: !56 = !DILocation(line: 10, column: 3, scope: !48)
// CHECK:STDOUT: !57 = !{null, !23}
// CHECK:STDOUT: !58 = !DISubroutineType(types: !57)
// CHECK:STDOUT: !61 = !DILocation(line: 11, column: 10, scope: !48)
// CHECK:STDOUT: !62 = !DILocation(line: 11, column: 3, scope: !48)
// CHECK:STDOUT: !63 = !{!49, !50}
// CHECK:STDOUT: !64 = distinct !DISubprogram(name: "MentionBase", linkageName: "_CMentionBase.Main.55456748a8a2eb70", scope: null, file: !36, line: 10, type: !58, spFlags: DISPFlagDefinition, unit: !45, retainedNodes: !68)
// CHECK:STDOUT: !65 = !DILocalVariable(arg: 1, scope: !64, type: !23)
// CHECK:STDOUT: !67 = !DILocation(line: 10, column: 1, scope: !64)
// CHECK:STDOUT: !68 = !{!65}
// CHECK:STDOUT: !69 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main.55456748a8a2eb70", scope: null, file: !40, line: 6, type: !47, spFlags: DISPFlagDefinition, unit: !45, retainedNodes: !78)
// CHECK:STDOUT: !70 = !DILocalVariable(arg: 1, scope: !69, type: !23)
// CHECK:STDOUT: !71 = !DILocalVariable(arg: 2, scope: !69, type: !23)
// CHECK:STDOUT: !76 = !DILocation(line: 7, column: 10, scope: !69)
// CHECK:STDOUT: !77 = !DILocation(line: 7, column: 3, scope: !69)
// CHECK:STDOUT: !78 = !{!70, !71}
// CHECK:STDOUT:
