// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/import/multiple_inheritance_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/import/multiple_inheritance_holdout.carbon

// --- bases.h

struct A { int a; };
struct B { int b; };
struct C : A, B {};
struct D : C {};

template <typename T> struct Holder { T v; };
struct TwoHolders : Holder<int>, Holder<short> {};

// --- ext.carbon

library "[[@TEST_NAME]]";

import Cpp library "bases.h";

base class Ext {
  extend base: Cpp.C;
}

// --- cross_file.carbon

library "[[@TEST_NAME]]";

import Cpp library "bases.h";
import library "ext";

fn ExtToB(p: Ext*) -> Cpp.B* {
  return p;
}

fn ReadExtB(e: Ext) -> i32 {
  return e.b;
}

// --- two_steps.carbon

library "[[@TEST_NAME]]";

import Cpp library "bases.h";

fn DToB(p: Cpp.D*) -> Cpp.B* {
  return p;
}

fn ConstCToB(p: const Cpp.C*) -> const Cpp.B* {
  return p;
}

fn CopyB(c: Cpp.C) -> Cpp.B {
  return c;
}

// --- template_bases.carbon

library "[[@TEST_NAME]]";

import Cpp library "bases.h";

fn ToIntHolder(p: Cpp.TwoHolders*) -> Cpp.Holder(i32)* {
  return p;
}

fn ToShortHolder(p: Cpp.TwoHolders*) -> Cpp.Holder(i16)* {
  return p;
}

fn ReadShort(t: Cpp.TwoHolders) -> i16 {
  return (t as Cpp.Holder(i16)).v;
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'ext.carbon'
// CHECK:STDOUT: source_filename = "ext.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!36}
// CHECK:STDOUT: !llvm.module.flags = !{!37, !38, !39, !40, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!45}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !35 = !DIFile(filename: "ext.carbon", directory: "")
// CHECK:STDOUT: !36 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !35, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !37 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !38 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !39 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !40 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !41 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !42 = !{!"omnipotent char", !41, i64 0}
// CHECK:STDOUT: !43 = !{!"int", !42, i64 0}
// CHECK:STDOUT: !44 = !{!"__libc_errno", !43, i64 0}
// CHECK:STDOUT: !45 = !{!44, !43, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'cross_file.carbon'
// CHECK:STDOUT: source_filename = "cross_file.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CExtToB.Main(ptr %p) #0 !dbg !53 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_11.2.base = getelementptr inbounds nuw i8, ptr %p, i64 0, !dbg !59
// CHECK:STDOUT:   %.loc8_11.3.base = getelementptr inbounds nuw i8, ptr %.loc8_11.2.base, i64 4, !dbg !59
// CHECK:STDOUT:   ret ptr %.loc8_11.3.base, !dbg !59
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadExtB.Main(ptr %e) #0 !dbg !61 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_11.1.base = getelementptr inbounds nuw i8, ptr %e, i64 0, !dbg !66
// CHECK:STDOUT:   %.loc12_11.2.base = getelementptr inbounds nuw i8, ptr %.loc12_11.1.base, i64 4, !dbg !66
// CHECK:STDOUT:   %.loc12_11.4.b = getelementptr inbounds nuw i8, ptr %.loc12_11.2.base, i64 0, !dbg !66
// CHECK:STDOUT:   %.loc12_11.5 = load i32, ptr %.loc12_11.4.b, align 4, !dbg !66
// CHECK:STDOUT:   ret i32 %.loc12_11.5, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!47}
// CHECK:STDOUT: !llvm.module.flags = !{!37, !38, !39, !40, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!45}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !37 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !38 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !39 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !40 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !41 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !42 = !{!"omnipotent char", !41, i64 0}
// CHECK:STDOUT: !43 = !{!"int", !42, i64 0}
// CHECK:STDOUT: !44 = !{!"__libc_errno", !43, i64 0}
// CHECK:STDOUT: !45 = !{!44, !43, i64 0}
// CHECK:STDOUT: !46 = !DIFile(filename: "cross_file.carbon", directory: "")
// CHECK:STDOUT: !47 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !46, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !48 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !49 = !{!48, !48}
// CHECK:STDOUT: !50 = !DISubroutineType(types: !49)
// CHECK:STDOUT: !51 = !{!6, !48}
// CHECK:STDOUT: !52 = !DISubroutineType(types: !51)
// CHECK:STDOUT: !53 = distinct !DISubprogram(name: "ExtToB", linkageName: "_CExtToB.Main", scope: null, file: !46, line: 7, type: !50, spFlags: DISPFlagDefinition, unit: !47, retainedNodes: !60)
// CHECK:STDOUT: !54 = !DILocalVariable(arg: 1, scope: !53, type: !48)
// CHECK:STDOUT: !59 = !DILocation(line: 8, column: 3, scope: !53)
// CHECK:STDOUT: !60 = !{!54}
// CHECK:STDOUT: !61 = distinct !DISubprogram(name: "ReadExtB", linkageName: "_CReadExtB.Main", scope: null, file: !46, line: 11, type: !52, spFlags: DISPFlagDefinition, unit: !47, retainedNodes: !68)
// CHECK:STDOUT: !62 = !DILocalVariable(arg: 1, scope: !61, type: !48)
// CHECK:STDOUT: !66 = !DILocation(line: 12, column: 10, scope: !61)
// CHECK:STDOUT: !67 = !DILocation(line: 12, column: 3, scope: !61)
// CHECK:STDOUT: !68 = !{!62}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'two_steps.carbon'
// CHECK:STDOUT: source_filename = "two_steps.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CDToB.Main(ptr %p) #0 !dbg !73 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_11.2.base = getelementptr inbounds nuw i8, ptr %p, i64 0, !dbg !79
// CHECK:STDOUT:   %.loc7_11.3.base = getelementptr inbounds nuw i8, ptr %.loc7_11.2.base, i64 4, !dbg !79
// CHECK:STDOUT:   ret ptr %.loc7_11.3.base, !dbg !79
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CConstCToB.Main(ptr %p) #0 !dbg !81 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_11.2.base = getelementptr inbounds nuw i8, ptr %p, i64 4, !dbg !87
// CHECK:STDOUT:   ret ptr %.loc11_11.2.base, !dbg !87
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCopyB.Main(ptr sret([4 x i8]) %return, ptr %c) #0 !dbg !89 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc15_11.4.temp = alloca [4 x i8], align 4, !dbg !95
// CHECK:STDOUT:   %.loc15_11.1.base = getelementptr inbounds nuw i8, ptr %c, i64 4, !dbg !95
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc15_11.4.temp), !dbg !95
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 1 %.loc15_11.1.base, i64 4, i1 false), !dbg !95
// CHECK:STDOUT:   ret void, !dbg !95
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN1BC1ERKS_.carbon_thunk._(ptr noundef %0, ptr noundef %return) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !104
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !104
// CHECK:STDOUT:   %1 = load ptr, ptr %return.addr, align 8, !tbaa !104
// CHECK:STDOUT:   %2 = load ptr, ptr %.addr, align 8, !tbaa !104
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %1, ptr align 4 %2, i64 4, i1 false), !tbaa.struct !107
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_COp:thunk:Copy.310a76c5d638d925.Core:B.Cpp"(ptr sret([4 x i8]) %return, ptr %self) #2 !dbg !98 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 1 %self, i64 4, i1 false), !dbg !100
// CHECK:STDOUT:   ret void, !dbg !100
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 2, 0, 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!70}
// CHECK:STDOUT: !llvm.module.flags = !{!37, !38, !39, !40, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!45}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !37 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !38 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !39 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !40 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !41 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !42 = !{!"omnipotent char", !41, i64 0}
// CHECK:STDOUT: !43 = !{!"int", !42, i64 0}
// CHECK:STDOUT: !44 = !{!"__libc_errno", !43, i64 0}
// CHECK:STDOUT: !45 = !{!44, !43, i64 0}
// CHECK:STDOUT: !48 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !49 = !{!48, !48}
// CHECK:STDOUT: !50 = !DISubroutineType(types: !49)
// CHECK:STDOUT: !69 = !DIFile(filename: "two_steps.carbon", directory: "")
// CHECK:STDOUT: !70 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !69, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !73 = distinct !DISubprogram(name: "DToB", linkageName: "_CDToB.Main", scope: null, file: !69, line: 6, type: !50, spFlags: DISPFlagDefinition, unit: !70, retainedNodes: !80)
// CHECK:STDOUT: !74 = !DILocalVariable(arg: 1, scope: !73, type: !48)
// CHECK:STDOUT: !79 = !DILocation(line: 7, column: 3, scope: !73)
// CHECK:STDOUT: !80 = !{!74}
// CHECK:STDOUT: !81 = distinct !DISubprogram(name: "ConstCToB", linkageName: "_CConstCToB.Main", scope: null, file: !69, line: 10, type: !50, spFlags: DISPFlagDefinition, unit: !70, retainedNodes: !88)
// CHECK:STDOUT: !82 = !DILocalVariable(arg: 1, scope: !81, type: !48)
// CHECK:STDOUT: !87 = !DILocation(line: 11, column: 3, scope: !81)
// CHECK:STDOUT: !88 = !{!82}
// CHECK:STDOUT: !89 = distinct !DISubprogram(name: "CopyB", linkageName: "_CCopyB.Main", scope: null, file: !69, line: 14, type: !50, spFlags: DISPFlagDefinition, unit: !70, retainedNodes: !96)
// CHECK:STDOUT: !90 = !DILocalVariable(arg: 1, scope: !89, type: !48)
// CHECK:STDOUT: !95 = !DILocation(line: 15, column: 3, scope: !89)
// CHECK:STDOUT: !96 = !{!90}
// CHECK:STDOUT: !97 = !DIFile(filename: "./bases.h", directory: "")
// CHECK:STDOUT: !98 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:Copy.310a76c5d638d925.Core:B.Cpp", scope: null, file: !97, line: 3, type: !50, spFlags: DISPFlagDefinition, unit: !70, retainedNodes: !101)
// CHECK:STDOUT: !99 = !DILocalVariable(arg: 1, scope: !98, type: !48)
// CHECK:STDOUT: !100 = !DILocation(line: 3, column: 8, scope: !98)
// CHECK:STDOUT: !101 = !{!99}
// CHECK:STDOUT: !102 = !{!"any pointer", !42, i64 0}
// CHECK:STDOUT: !103 = !{!"p1 _ZTS1B", !102, i64 0}
// CHECK:STDOUT: !104 = !{!103, !103, i64 0}
// CHECK:STDOUT: !106 = !{!43, !43, i64 0}
// CHECK:STDOUT: !107 = !{i64 0, i64 4, !106}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'template_bases.carbon'
// CHECK:STDOUT: source_filename = "template_bases.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CToIntHolder.Main(ptr %p) #0 !dbg !113 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_11.2.base = getelementptr inbounds nuw i8, ptr %p, i64 0, !dbg !119
// CHECK:STDOUT:   ret ptr %.loc7_11.2.base, !dbg !119
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CToShortHolder.Main(ptr %p) #0 !dbg !121 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_11.2.base = getelementptr inbounds nuw i8, ptr %p, i64 4, !dbg !127
// CHECK:STDOUT:   ret ptr %.loc11_11.2.base, !dbg !127
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i16 @_CReadShort.Main(ptr %t) #0 !dbg !129 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc15_13.1.base = getelementptr inbounds nuw i8, ptr %t, i64 4, !dbg !134
// CHECK:STDOUT:   %.loc15_32.1.v = getelementptr inbounds nuw i8, ptr %.loc15_13.1.base, i64 0, !dbg !135
// CHECK:STDOUT:   %.loc15_32.2 = load i16, ptr %.loc15_32.1.v, align 2, !dbg !135
// CHECK:STDOUT:   ret i16 %.loc15_32.2, !dbg !136
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!109}
// CHECK:STDOUT: !llvm.module.flags = !{!37, !38, !39, !40, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!45}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !37 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !38 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !39 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !40 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !41 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !42 = !{!"omnipotent char", !41, i64 0}
// CHECK:STDOUT: !43 = !{!"int", !42, i64 0}
// CHECK:STDOUT: !44 = !{!"__libc_errno", !43, i64 0}
// CHECK:STDOUT: !45 = !{!44, !43, i64 0}
// CHECK:STDOUT: !48 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !49 = !{!48, !48}
// CHECK:STDOUT: !50 = !DISubroutineType(types: !49)
// CHECK:STDOUT: !108 = !DIFile(filename: "template_bases.carbon", directory: "")
// CHECK:STDOUT: !109 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !108, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !110 = !DIBasicType(name: "int", size: 16, encoding: DW_ATE_signed)
// CHECK:STDOUT: !111 = !{!110, !48}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !113 = distinct !DISubprogram(name: "ToIntHolder", linkageName: "_CToIntHolder.Main", scope: null, file: !108, line: 6, type: !50, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !120)
// CHECK:STDOUT: !114 = !DILocalVariable(arg: 1, scope: !113, type: !48)
// CHECK:STDOUT: !119 = !DILocation(line: 7, column: 3, scope: !113)
// CHECK:STDOUT: !120 = !{!114}
// CHECK:STDOUT: !121 = distinct !DISubprogram(name: "ToShortHolder", linkageName: "_CToShortHolder.Main", scope: null, file: !108, line: 10, type: !50, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !128)
// CHECK:STDOUT: !122 = !DILocalVariable(arg: 1, scope: !121, type: !48)
// CHECK:STDOUT: !127 = !DILocation(line: 11, column: 3, scope: !121)
// CHECK:STDOUT: !128 = !{!122}
// CHECK:STDOUT: !129 = distinct !DISubprogram(name: "ReadShort", linkageName: "_CReadShort.Main", scope: null, file: !108, line: 14, type: !112, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !137)
// CHECK:STDOUT: !130 = !DILocalVariable(arg: 1, scope: !129, type: !48)
// CHECK:STDOUT: !134 = !DILocation(line: 15, column: 11, scope: !129)
// CHECK:STDOUT: !135 = !DILocation(line: 15, column: 10, scope: !129)
// CHECK:STDOUT: !136 = !DILocation(line: 15, column: 3, scope: !129)
// CHECK:STDOUT: !137 = !{!130}
// CHECK:STDOUT:
