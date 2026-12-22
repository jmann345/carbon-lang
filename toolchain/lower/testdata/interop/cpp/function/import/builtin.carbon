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
// CHECK:STDOUT: define i32 @_CMove.Main(ptr %p) #0 !dbg !26 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %move__carbon_thunk.call = call ptr @_ZSt4moveIRiEONSt16remove_referenceIT_E4typeEOS2_.carbon_thunk.r(ptr %p), !dbg !34
// CHECK:STDOUT:   %.loc16_29 = load i32, ptr %move__carbon_thunk.call, align 4, !dbg !34
// CHECK:STDOUT:   ret i32 %.loc16_29, !dbg !35
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef nonnull align 4 dereferenceable(4) ptr @_ZSt4moveIRiEONSt16remove_referenceIT_E4typeEOS2_.carbon_thunk.r(ptr noundef nonnull align 4 dereferenceable(4) %t) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %t.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %t, ptr %t.addr, align 8, !tbaa !62
// CHECK:STDOUT:   %0 = load ptr, ptr %t.addr, align 8, !tbaa !62, !nonnull !63, !align !64
// CHECK:STDOUT:   ret ptr %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CMoveInTemplate.Main(ptr %p) #0 !dbg !37 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %MoveAny.call = call i32 @_CMoveAny.Main.2fad9574e050607e(ptr %p), !dbg !43
// CHECK:STDOUT:   ret i32 %MoveAny.call, !dbg !44
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CMoveAny.Main.2fad9574e050607e(ptr %p) #0 !dbg !46 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %move__carbon_thunk.call = call ptr @_ZSt4moveIRiEONSt16remove_referenceIT_E4typeEOS2_.carbon_thunk.r(ptr %p), !dbg !54
// CHECK:STDOUT:   %.697 = load i32, ptr %move__carbon_thunk.call, align 4, !dbg !54
// CHECK:STDOUT:   ret i32 %.697, !dbg !55
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!19}
// CHECK:STDOUT: !llvm.module.flags = !{!65, !66, !67, !68, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!70}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !18 = !DIFile(filename: "std_move.carbon", directory: "")
// CHECK:STDOUT: !19 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !18, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !20 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !21 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !22 = !{!20, !21}
// CHECK:STDOUT: !23 = !DISubroutineType(types: !22)
// CHECK:STDOUT: !26 = distinct !DISubprogram(name: "Move", linkageName: "_CMove.Main", scope: null, file: !18, line: 15, type: !23, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !36)
// CHECK:STDOUT: !27 = !DILocalVariable(arg: 1, scope: !26, type: !21)
// CHECK:STDOUT: !34 = !DILocation(line: 16, column: 10, scope: !26)
// CHECK:STDOUT: !35 = !DILocation(line: 16, column: 3, scope: !26)
// CHECK:STDOUT: !36 = !{!27}
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "MoveInTemplate", linkageName: "_CMoveInTemplate.Main", scope: null, file: !18, line: 24, type: !23, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !45)
// CHECK:STDOUT: !38 = !DILocalVariable(arg: 1, scope: !37, type: !21)
// CHECK:STDOUT: !43 = !DILocation(line: 25, column: 10, scope: !37)
// CHECK:STDOUT: !44 = !DILocation(line: 25, column: 3, scope: !37)
// CHECK:STDOUT: !45 = !{!38}
// CHECK:STDOUT: !46 = distinct !DISubprogram(name: "MoveAny", linkageName: "_CMoveAny.Main.2fad9574e050607e", scope: null, file: !18, line: 20, type: !23, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !56)
// CHECK:STDOUT: !47 = !DILocalVariable(arg: 1, scope: !46, type: !21)
// CHECK:STDOUT: !54 = !DILocation(line: 21, column: 10, scope: !46)
// CHECK:STDOUT: !55 = !DILocation(line: 21, column: 3, scope: !46)
// CHECK:STDOUT: !56 = !{!47}
// CHECK:STDOUT: !57 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !58 = !{!"omnipotent char", !57, i64 0}
// CHECK:STDOUT: !59 = !{!"int", !58, i64 0}
// CHECK:STDOUT: !60 = !{!"any pointer", !58, i64 0}
// CHECK:STDOUT: !61 = !{!"p1 int", !60, i64 0}
// CHECK:STDOUT: !62 = !{!61, !61, i64 0}
// CHECK:STDOUT: !63 = !{}
// CHECK:STDOUT: !64 = !{i64 4}
// CHECK:STDOUT: !65 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !66 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !67 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !68 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !69 = !{!"__libc_errno", !59, i64 0}
// CHECK:STDOUT: !70 = !{!69, !59, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'library_function.carbon'
// CHECK:STDOUT: source_filename = "library_function.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallAbs.Main(i32 %n) #0 !dbg !75 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %abs.call = call i32 @abs(i32 %n), !dbg !81
// CHECK:STDOUT:   ret i32 %abs.call, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind willreturn memory(none)
// CHECK:STDOUT: declare i32 @abs(i32 noundef) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nounwind willreturn memory(none) "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!72}
// CHECK:STDOUT: !llvm.module.flags = !{!65, !66, !67, !68, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!70}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !57 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !58 = !{!"omnipotent char", !57, i64 0}
// CHECK:STDOUT: !59 = !{!"int", !58, i64 0}
// CHECK:STDOUT: !65 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !66 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !67 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !68 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !69 = !{!"__libc_errno", !59, i64 0}
// CHECK:STDOUT: !70 = !{!69, !59, i64 0}
// CHECK:STDOUT: !71 = !DIFile(filename: "library_function.carbon", directory: "")
// CHECK:STDOUT: !72 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !71, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !73 = !{!20, !20}
// CHECK:STDOUT: !74 = !DISubroutineType(types: !73)
// CHECK:STDOUT: !75 = distinct !DISubprogram(name: "CallAbs", linkageName: "_CCallAbs.Main", scope: null, file: !71, line: 8, type: !74, spFlags: DISPFlagDefinition, unit: !72, retainedNodes: !83)
// CHECK:STDOUT: !76 = !DILocalVariable(arg: 1, scope: !75, type: !20)
// CHECK:STDOUT: !81 = !DILocation(line: 9, column: 10, scope: !75)
// CHECK:STDOUT: !82 = !DILocation(line: 9, column: 3, scope: !75)
// CHECK:STDOUT: !83 = !{!76}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'todo_fail_target_feature.carbon'
// CHECK:STDOUT: source_filename = "todo_fail_target_feature.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallTargetBuiltin.Main() #0 !dbg !88 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @__builtin_ia32_vzeroupper(), !dbg !89
// CHECK:STDOUT:   ret void, !dbg !90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare void @__builtin_ia32_vzeroupper() #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!85}
// CHECK:STDOUT: !llvm.module.flags = !{!65, !66, !67, !68, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!70}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !57 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !58 = !{!"omnipotent char", !57, i64 0}
// CHECK:STDOUT: !59 = !{!"int", !58, i64 0}
// CHECK:STDOUT: !65 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !66 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !67 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !68 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !69 = !{!"__libc_errno", !59, i64 0}
// CHECK:STDOUT: !70 = !{!69, !59, i64 0}
// CHECK:STDOUT: !84 = !DIFile(filename: "todo_fail_target_feature.carbon", directory: "")
// CHECK:STDOUT: !85 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !84, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !86 = !{null}
// CHECK:STDOUT: !87 = !DISubroutineType(types: !86)
// CHECK:STDOUT: !88 = distinct !DISubprogram(name: "CallTargetBuiltin", linkageName: "_CCallTargetBuiltin.Main", scope: null, file: !84, line: 7, type: !87, spFlags: DISPFlagDefinition, unit: !85)
// CHECK:STDOUT: !89 = !DILocation(line: 8, column: 3, scope: !88)
// CHECK:STDOUT: !90 = !DILocation(line: 7, column: 1, scope: !88)
// CHECK:STDOUT:
