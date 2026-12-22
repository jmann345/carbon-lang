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

// --- todo_fail_target_feature.carbon
library "[[@TEST_NAME]]";

import Cpp;

// TODO: Diagnose this builtin, which needs a CPU feature that the target does
// not have. Code generation for a thunk that calls it would fail.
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
// CHECK:STDOUT:   %MoveAny.call = call i32 @_CMoveAny.Main.c1e78edb0fdb70ce(ptr %p), !dbg !45
// CHECK:STDOUT:   ret i32 %MoveAny.call, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CMoveAny.Main.c1e78edb0fdb70ce(ptr %p) #0 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %move__carbon_thunk.call = call ptr @_ZSt4moveIRiEONSt16remove_referenceIT_E4typeEOS2_.carbon_thunk.r(ptr %p), !dbg !56
// CHECK:STDOUT:   %.2f2 = load i32, ptr %move__carbon_thunk.call, align 4, !dbg !56
// CHECK:STDOUT:   ret i32 %.2f2, !dbg !57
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
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "MoveAny", linkageName: "_CMoveAny.Main.c1e78edb0fdb70ce", scope: null, file: !20, line: 20, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !58)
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
// CHECK:STDOUT: ; ModuleID = 'todo_fail_target_feature.carbon'
// CHECK:STDOUT: source_filename = "todo_fail_target_feature.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallTargetBuiltin.Main() #0 !dbg !90 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @__builtin_ia32_vzeroupper(), !dbg !91
// CHECK:STDOUT:   ret void, !dbg !92
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare void @__builtin_ia32_vzeroupper() #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!87}
// CHECK:STDOUT: !llvm.module.flags = !{!67, !68, !69, !70, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!72}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !59 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !60 = !{!"omnipotent char", !59, i64 0}
// CHECK:STDOUT: !61 = !{!"int", !60, i64 0}
// CHECK:STDOUT: !67 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !68 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !69 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !70 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !71 = !{!"__libc_errno", !61, i64 0}
// CHECK:STDOUT: !72 = !{!71, !61, i64 0}
// CHECK:STDOUT: !86 = !DIFile(filename: "todo_fail_target_feature.carbon", directory: "")
// CHECK:STDOUT: !87 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !86, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !88 = !{null}
// CHECK:STDOUT: !89 = !DISubroutineType(types: !88)
// CHECK:STDOUT: !90 = distinct !DISubprogram(name: "CallTargetBuiltin", linkageName: "_CCallTargetBuiltin.Main", scope: null, file: !86, line: 7, type: !89, spFlags: DISPFlagDefinition, unit: !87)
// CHECK:STDOUT: !91 = !DILocation(line: 8, column: 3, scope: !90)
// CHECK:STDOUT: !92 = !DILocation(line: 7, column: 1, scope: !90)
// CHECK:STDOUT:
