// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/function/generic/value_of_tuple.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/function/generic/value_of_tuple.carbon

// The value of a `T` that is a tuple in the specific holds the values of the
// elements: the address of a class, and a copy of an `i32`. If the value of each
// element is a copy, the value is the object or its address.

class C {
  var n: i32;
}

fn Use[T: type](unused x: T) {}

fn Value[T: type](p: T*) {
  Use(*p);
}

fn Call(p: (C, i32)*, one: (C,)*, nested: ((C, i32), C)*,
        scalars: (i32, i32)*) {
  Value(p);
  Value(one);
  Value(nested);
  Value(scalars);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'value_of_tuple.carbon'
// CHECK:STDOUT: source_filename = "value_of_tuple.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr %p, ptr %one, ptr %nested, ptr %scalars) #0 !dbg !10 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CValue.Main.cceffefb5dabfce7(ptr %p), !dbg !20
// CHECK:STDOUT:   call void @_CValue.Main.083f23eea2f1e540(ptr %one), !dbg !24
// CHECK:STDOUT:   call void @_CValue.Main.eec9effa5718522a(ptr %nested), !dbg !26
// CHECK:STDOUT:   call void @_CValue.Main.21463f880400c67f(ptr %scalars), !dbg !28
// CHECK:STDOUT:   ret void, !dbg !29
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CValue.Main.cceffefb5dabfce7(ptr %p) #0 !dbg !31 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_7.2.value = alloca <{ ptr, i32 }>, align 8, !dbg !35
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc24_7.2.value), !dbg !35
// CHECK:STDOUT:   %.loc24_7.2 = getelementptr inbounds nuw i8, ptr %p, i64 0, !dbg !35
// CHECK:STDOUT:   %.loc24_7.21 = getelementptr inbounds nuw i8, ptr %.loc24_7.2.value, i64 0, !dbg !35
// CHECK:STDOUT:   store ptr %.loc24_7.2, ptr %.loc24_7.21, align 8, !dbg !35
// CHECK:STDOUT:   %.loc24_7.22 = getelementptr inbounds nuw i8, ptr %p, i64 4, !dbg !35
// CHECK:STDOUT:   %.loc24_7.23 = getelementptr inbounds nuw i8, ptr %.loc24_7.2.value, i64 8, !dbg !35
// CHECK:STDOUT:   %.loc24_7.24 = load i32, ptr %.loc24_7.22, align 4, !dbg !35
// CHECK:STDOUT:   store i32 %.loc24_7.24, ptr %.loc24_7.23, align 4, !dbg !35
// CHECK:STDOUT:   call void @_CUse.Main.cceffefb5dabfce7(ptr %.loc24_7.2.value), !dbg !36
// CHECK:STDOUT:   ret void, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CValue.Main.083f23eea2f1e540(ptr %p) #0 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_7.2.value = alloca { ptr }, align 8, !dbg !43
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc24_7.2.value), !dbg !43
// CHECK:STDOUT:   %.loc24_7.2 = getelementptr inbounds nuw i8, ptr %p, i64 0, !dbg !43
// CHECK:STDOUT:   %.loc24_7.21 = getelementptr inbounds nuw i8, ptr %.loc24_7.2.value, i64 0, !dbg !43
// CHECK:STDOUT:   store ptr %.loc24_7.2, ptr %.loc24_7.21, align 8, !dbg !43
// CHECK:STDOUT:   %.loc24_7.22 = load { ptr }, ptr %.loc24_7.2.value, align 8, !dbg !43
// CHECK:STDOUT:   call void @_CUse.Main.083f23eea2f1e540({ ptr } %.loc24_7.22), !dbg !44
// CHECK:STDOUT:   ret void, !dbg !45
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CValue.Main.eec9effa5718522a(ptr %p) #0 !dbg !47 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_7.2.value = alloca { ptr, ptr }, align 8, !dbg !51
// CHECK:STDOUT:   %.loc24_7.2.value2 = alloca <{ ptr, i32 }>, align 8, !dbg !51
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc24_7.2.value), !dbg !51
// CHECK:STDOUT:   %.loc24_7.2 = getelementptr inbounds nuw i8, ptr %p, i64 0, !dbg !51
// CHECK:STDOUT:   %.loc24_7.21 = getelementptr inbounds nuw i8, ptr %.loc24_7.2.value, i64 0, !dbg !51
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc24_7.2.value2), !dbg !51
// CHECK:STDOUT:   store ptr %.loc24_7.2.value2, ptr %.loc24_7.21, align 8, !dbg !51
// CHECK:STDOUT:   %.loc24_7.23 = getelementptr inbounds nuw i8, ptr %p, i64 8, !dbg !51
// CHECK:STDOUT:   %.loc24_7.24 = getelementptr inbounds nuw i8, ptr %.loc24_7.2.value, i64 8, !dbg !51
// CHECK:STDOUT:   store ptr %.loc24_7.23, ptr %.loc24_7.24, align 8, !dbg !51
// CHECK:STDOUT:   %.loc24_7.25 = getelementptr inbounds nuw i8, ptr %.loc24_7.2, i64 0, !dbg !51
// CHECK:STDOUT:   %.loc24_7.26 = getelementptr inbounds nuw i8, ptr %.loc24_7.2.value2, i64 0, !dbg !51
// CHECK:STDOUT:   store ptr %.loc24_7.25, ptr %.loc24_7.26, align 8, !dbg !51
// CHECK:STDOUT:   %.loc24_7.27 = getelementptr inbounds nuw i8, ptr %.loc24_7.2, i64 4, !dbg !51
// CHECK:STDOUT:   %.loc24_7.28 = getelementptr inbounds nuw i8, ptr %.loc24_7.2.value2, i64 8, !dbg !51
// CHECK:STDOUT:   %.loc24_7.29 = load i32, ptr %.loc24_7.27, align 4, !dbg !51
// CHECK:STDOUT:   store i32 %.loc24_7.29, ptr %.loc24_7.28, align 4, !dbg !51
// CHECK:STDOUT:   call void @_CUse.Main.cceffefb5dabfce7(ptr %.loc24_7.2.value), !dbg !52
// CHECK:STDOUT:   ret void, !dbg !53
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CValue.Main.21463f880400c67f(ptr %p) #0 !dbg !55 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CUse.Main.cceffefb5dabfce7(ptr %p), !dbg !60
// CHECK:STDOUT:   ret void, !dbg !61
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CUse.Main.cceffefb5dabfce7(ptr %x) #0 !dbg !63 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !66
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CUse.Main.083f23eea2f1e540({ ptr } %x) #0 !dbg !68 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !71
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CUse.Main.cceffefb5dabfce7, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "value_of_tuple.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{null, !7, !7, !7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !4, line: 27, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !30)
// CHECK:STDOUT: !11 = !DILocalVariable(arg: 1, scope: !10, type: !7)
// CHECK:STDOUT: !12 = !DILocalVariable(arg: 2, scope: !10, type: !7)
// CHECK:STDOUT: !13 = !DILocalVariable(arg: 3, scope: !10, type: !7)
// CHECK:STDOUT: !14 = !DILocalVariable(arg: 4, scope: !10, type: !7)
// CHECK:STDOUT: !20 = !DILocation(line: 29, column: 3, scope: !10)
// CHECK:STDOUT: !21 = !{null, !7}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !24 = !DILocation(line: 30, column: 3, scope: !10)
// CHECK:STDOUT: !26 = !DILocation(line: 31, column: 3, scope: !10)
// CHECK:STDOUT: !28 = !DILocation(line: 32, column: 3, scope: !10)
// CHECK:STDOUT: !29 = !DILocation(line: 27, column: 1, scope: !10)
// CHECK:STDOUT: !30 = !{!11, !12, !13, !14}
// CHECK:STDOUT: !31 = distinct !DISubprogram(name: "Value", linkageName: "_CValue.Main.cceffefb5dabfce7", scope: null, file: !4, line: 23, type: !22, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !38)
// CHECK:STDOUT: !32 = !DILocalVariable(arg: 1, scope: !31, type: !7)
// CHECK:STDOUT: !35 = !DILocation(line: 24, column: 7, scope: !31)
// CHECK:STDOUT: !36 = !DILocation(line: 24, column: 3, scope: !31)
// CHECK:STDOUT: !37 = !DILocation(line: 23, column: 1, scope: !31)
// CHECK:STDOUT: !38 = !{!32}
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "Value", linkageName: "_CValue.Main.083f23eea2f1e540", scope: null, file: !4, line: 23, type: !22, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !46)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !7)
// CHECK:STDOUT: !43 = !DILocation(line: 24, column: 7, scope: !39)
// CHECK:STDOUT: !44 = !DILocation(line: 24, column: 3, scope: !39)
// CHECK:STDOUT: !45 = !DILocation(line: 23, column: 1, scope: !39)
// CHECK:STDOUT: !46 = !{!40}
// CHECK:STDOUT: !47 = distinct !DISubprogram(name: "Value", linkageName: "_CValue.Main.eec9effa5718522a", scope: null, file: !4, line: 23, type: !22, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !54)
// CHECK:STDOUT: !48 = !DILocalVariable(arg: 1, scope: !47, type: !7)
// CHECK:STDOUT: !51 = !DILocation(line: 24, column: 7, scope: !47)
// CHECK:STDOUT: !52 = !DILocation(line: 24, column: 3, scope: !47)
// CHECK:STDOUT: !53 = !DILocation(line: 23, column: 1, scope: !47)
// CHECK:STDOUT: !54 = !{!48}
// CHECK:STDOUT: !55 = distinct !DISubprogram(name: "Value", linkageName: "_CValue.Main.21463f880400c67f", scope: null, file: !4, line: 23, type: !22, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !62)
// CHECK:STDOUT: !56 = !DILocalVariable(arg: 1, scope: !55, type: !7)
// CHECK:STDOUT: !60 = !DILocation(line: 24, column: 3, scope: !55)
// CHECK:STDOUT: !61 = !DILocation(line: 23, column: 1, scope: !55)
// CHECK:STDOUT: !62 = !{!56}
// CHECK:STDOUT: !63 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main.cceffefb5dabfce7", scope: null, file: !4, line: 21, type: !22, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !67)
// CHECK:STDOUT: !64 = !DILocalVariable(arg: 1, scope: !63, type: !7)
// CHECK:STDOUT: !66 = !DILocation(line: 21, column: 1, scope: !63)
// CHECK:STDOUT: !67 = !{!64}
// CHECK:STDOUT: !68 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main.083f23eea2f1e540", scope: null, file: !4, line: 21, type: !22, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !72)
// CHECK:STDOUT: !69 = !DILocalVariable(arg: 1, scope: !68, type: !7)
// CHECK:STDOUT: !71 = !DILocation(line: 21, column: 1, scope: !68)
// CHECK:STDOUT: !72 = !{!69}
// CHECK:STDOUT:
