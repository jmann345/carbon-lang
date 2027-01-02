// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/function/import/builtin.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/function/import/builtin.carbon
// CHECK:STDERR: error: '__builtin_ia32_vzeroupper' needs target feature avx [CppInteropParseError]
// CHECK:STDERR:

// --- std_move.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''
namespace std {
template <typename T> struct remove_reference { using type = T; };
template <typename T> struct remove_reference<T&> { using type = T; };
template <typename T>
constexpr auto move(T&& t) noexcept ->
    typename remove_reference<T>::type&& {
  return static_cast<typename remove_reference<T>::type&&>(t);
}
}
''';

fn Move(p: i32*) -> i32 {
  return Cpp.std.move(ref *p);
}

// Here each specific forms the call.
fn MoveAny[template T: Core.Copy](p: T*) -> T {
  return Cpp.std.move(ref *p);
}

fn MoveInTemplate(p: i32*) -> i32 {
  return MoveAny(p);
}

// --- library_function.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''
extern "C" int abs(int);
''';

// `abs` is a builtin as well, and it has a symbol.
fn CallAbs(n: i32) -> i32 {
  return Cpp.abs(n);
}

// --- compiler_builtin.carbon
library "[[@TEST_NAME]]";

import Cpp;

// `__builtin_ffs` has no symbol: Clang expands a call to it in place, so the
// call goes through a thunk.
fn CallFfs(n: i32) -> i32 {
  return Cpp.__builtin_ffs(n);
}

// --- noexcept_returns_twice.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''
extern "C" int vfork() noexcept;
''';

// A `noexcept` library function is called directly, so returning twice is
// fine.
fn CallVfork() -> i32 {
  return Cpp.vfork();
}

// --- fail_target_feature.carbon
library "[[@TEST_NAME]]";

import Cpp;

// This builtin needs a CPU feature that the target does not have. Clang
// diagnoses the call in its thunk.
// TODO: Give the diagnostic the location of the Carbon call.
fn CallTargetBuiltin() {
  Cpp.__builtin_ia32_vzeroupper();
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'std_move.carbon'
// CHECK:STDOUT: source_filename = "std_move.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CMove.Main(ptr %p) #0 !dbg !28 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %move__carbon_thunk.call = call ptr @_ZSt4moveIRiEONSt16remove_referenceIT_E4typeEOS2_.carbon_thunk.r(ptr %p), !dbg !36
// CHECK:STDOUT:   %.loc16_29 = load i32, ptr %move__carbon_thunk.call, align 4, !dbg !36
// CHECK:STDOUT:   ret i32 %.loc16_29, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef nonnull align 4 dereferenceable(4) ptr @_ZSt4moveIRiEONSt16remove_referenceIT_E4typeEOS2_.carbon_thunk.r(ptr noundef nonnull align 4 dereferenceable(4) %t) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %t.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %t, ptr %t.addr, align 8, !tbaa !64
// CHECK:STDOUT:   %0 = load ptr, ptr %t.addr, align 8, !tbaa !64, !nonnull !65, !align !66
// CHECK:STDOUT:   ret ptr %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CMoveInTemplate.Main(ptr %p) #0 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %MoveAny.call = call i32 @_CMoveAny.Main.4c62b41e2276f61e(ptr %p), !dbg !45
// CHECK:STDOUT:   ret i32 %MoveAny.call, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CMoveAny.Main.4c62b41e2276f61e(ptr %p) #0 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %move__carbon_thunk.call = call ptr @_ZSt4moveIRiEONSt16remove_referenceIT_E4typeEOS2_.carbon_thunk.r(ptr %p), !dbg !56
// CHECK:STDOUT:   %.804 = load i32, ptr %move__carbon_thunk.call, align 4, !dbg !56
// CHECK:STDOUT:   ret i32 %.804, !dbg !57
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!67, !68, !69, !70, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!72}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "std_move.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !24 = !{!22, !23}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !28 = distinct !DISubprogram(name: "Move", linkageName: "_CMove.Main", scope: null, file: !20, line: 15, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !38)
// CHECK:STDOUT: !29 = !DILocalVariable(arg: 1, scope: !28, type: !23)
// CHECK:STDOUT: !36 = !DILocation(line: 16, column: 10, scope: !28)
// CHECK:STDOUT: !37 = !DILocation(line: 16, column: 3, scope: !28)
// CHECK:STDOUT: !38 = !{!29}
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "MoveInTemplate", linkageName: "_CMoveInTemplate.Main", scope: null, file: !20, line: 24, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !47)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !23)
// CHECK:STDOUT: !45 = !DILocation(line: 25, column: 10, scope: !39)
// CHECK:STDOUT: !46 = !DILocation(line: 25, column: 3, scope: !39)
// CHECK:STDOUT: !47 = !{!40}
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "MoveAny", linkageName: "_CMoveAny.Main.4c62b41e2276f61e", scope: null, file: !20, line: 20, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !58)
// CHECK:STDOUT: !49 = !DILocalVariable(arg: 1, scope: !48, type: !23)
// CHECK:STDOUT: !56 = !DILocation(line: 21, column: 10, scope: !48)
// CHECK:STDOUT: !57 = !DILocation(line: 21, column: 3, scope: !48)
// CHECK:STDOUT: !58 = !{!49}
// CHECK:STDOUT: !59 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !60 = !{!"omnipotent char", !59, i64 0}
// CHECK:STDOUT: !61 = !{!"int", !60, i64 0}
// CHECK:STDOUT: !62 = !{!"any pointer", !60, i64 0}
// CHECK:STDOUT: !63 = !{!"p1 int", !62, i64 0}
// CHECK:STDOUT: !64 = !{!63, !63, i64 0}
// CHECK:STDOUT: !65 = !{}
// CHECK:STDOUT: !66 = !{i64 4}
// CHECK:STDOUT: !67 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !68 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !69 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !70 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !71 = !{!"__libc_errno", !61, i64 0}
// CHECK:STDOUT: !72 = !{!71, !61, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'library_function.carbon'
// CHECK:STDOUT: source_filename = "library_function.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallAbs.Main(i32 %n) #0 !dbg !77 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %abs.call = call i32 @abs(i32 %n), !dbg !83
// CHECK:STDOUT:   ret i32 %abs.call, !dbg !84
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind willreturn memory(none)
// CHECK:STDOUT: declare i32 @abs(i32 noundef) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nounwind willreturn memory(none) "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!74}
// CHECK:STDOUT: !llvm.module.flags = !{!67, !68, !69, !70, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!72}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !59 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !60 = !{!"omnipotent char", !59, i64 0}
// CHECK:STDOUT: !61 = !{!"int", !60, i64 0}
// CHECK:STDOUT: !67 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !68 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !69 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !70 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !71 = !{!"__libc_errno", !61, i64 0}
// CHECK:STDOUT: !72 = !{!71, !61, i64 0}
// CHECK:STDOUT: !73 = !DIFile(filename: "library_function.carbon", directory: "")
// CHECK:STDOUT: !74 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !73, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !75 = !{!22, !22}
// CHECK:STDOUT: !76 = !DISubroutineType(types: !75)
// CHECK:STDOUT: !77 = distinct !DISubprogram(name: "CallAbs", linkageName: "_CCallAbs.Main", scope: null, file: !73, line: 8, type: !76, spFlags: DISPFlagDefinition, unit: !74, retainedNodes: !85)
// CHECK:STDOUT: !78 = !DILocalVariable(arg: 1, scope: !77, type: !22)
// CHECK:STDOUT: !83 = !DILocation(line: 9, column: 10, scope: !77)
// CHECK:STDOUT: !84 = !DILocation(line: 9, column: 3, scope: !77)
// CHECK:STDOUT: !85 = !{!78}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'compiler_builtin.carbon'
// CHECK:STDOUT: source_filename = "compiler_builtin.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallFfs.Main(i32 %n) #0 !dbg !88 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %__builtin_ffs__carbon_thunk.call = call i32 @_Z13__builtin_ffs.carbon_thunk._(i32 %n), !dbg !94
// CHECK:STDOUT:   ret i32 %__builtin_ffs__carbon_thunk.call, !dbg !95
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_Z13__builtin_ffs.carbon_thunk._(i32 noundef %0) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.addr = alloca i32, align 4
// CHECK:STDOUT:   store i32 %0, ptr %.addr, align 4, !tbaa !97
// CHECK:STDOUT:   %1 = load i32, ptr %.addr, align 4, !tbaa !97
// CHECK:STDOUT:   %2 = call i32 @llvm.cttz.i32(i32 %1, i1 true)
// CHECK:STDOUT:   %3 = add i32 %2, 1
// CHECK:STDOUT:   %iszero = icmp eq i32 %1, 0
// CHECK:STDOUT:   %ffs = select i1 %iszero, i32 0, i32 %3
// CHECK:STDOUT:   ret i32 %ffs
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
// CHECK:STDOUT: declare i32 @llvm.cttz.i32(i32, i1 immarg) #2
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!87}
// CHECK:STDOUT: !llvm.module.flags = !{!67, !68, !69, !70, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!72}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !59 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !60 = !{!"omnipotent char", !59, i64 0}
// CHECK:STDOUT: !61 = !{!"int", !60, i64 0}
// CHECK:STDOUT: !67 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !68 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !69 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !70 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !71 = !{!"__libc_errno", !61, i64 0}
// CHECK:STDOUT: !72 = !{!71, !61, i64 0}
// CHECK:STDOUT: !75 = !{!22, !22}
// CHECK:STDOUT: !76 = !DISubroutineType(types: !75)
// CHECK:STDOUT: !86 = !DIFile(filename: "compiler_builtin.carbon", directory: "")
// CHECK:STDOUT: !87 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !86, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !88 = distinct !DISubprogram(name: "CallFfs", linkageName: "_CCallFfs.Main", scope: null, file: !86, line: 7, type: !76, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !96)
// CHECK:STDOUT: !89 = !DILocalVariable(arg: 1, scope: !88, type: !22)
// CHECK:STDOUT: !94 = !DILocation(line: 8, column: 10, scope: !88)
// CHECK:STDOUT: !95 = !DILocation(line: 8, column: 3, scope: !88)
// CHECK:STDOUT: !96 = !{!89}
// CHECK:STDOUT: !97 = !{!61, !61, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'noexcept_returns_twice.carbon'
// CHECK:STDOUT: source_filename = "noexcept_returns_twice.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallVfork.Main() #0 !dbg !102 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %vfork.call = call i32 @vfork(), !dbg !105
// CHECK:STDOUT:   ret i32 %vfork.call, !dbg !106
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind returns_twice
// CHECK:STDOUT: declare i32 @vfork() #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nounwind returns_twice "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!99}
// CHECK:STDOUT: !llvm.module.flags = !{!67, !68, !69, !70, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!72}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !59 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !60 = !{!"omnipotent char", !59, i64 0}
// CHECK:STDOUT: !61 = !{!"int", !60, i64 0}
// CHECK:STDOUT: !67 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !68 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !69 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !70 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !71 = !{!"__libc_errno", !61, i64 0}
// CHECK:STDOUT: !72 = !{!71, !61, i64 0}
// CHECK:STDOUT: !98 = !DIFile(filename: "noexcept_returns_twice.carbon", directory: "")
// CHECK:STDOUT: !99 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !98, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !100 = !{!22}
// CHECK:STDOUT: !101 = !DISubroutineType(types: !100)
// CHECK:STDOUT: !102 = distinct !DISubprogram(name: "CallVfork", linkageName: "_CCallVfork.Main", scope: null, file: !98, line: 9, type: !101, spFlags: DISPFlagDefinition, unit: !99)
// CHECK:STDOUT: !105 = !DILocation(line: 10, column: 10, scope: !102)
// CHECK:STDOUT: !106 = !DILocation(line: 10, column: 3, scope: !102)
// CHECK:STDOUT:
