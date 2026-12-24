// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/function/generic/call_deref_ptr.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/function/generic/call_deref_ptr.carbon

// Builds on call_basic.carbon and call_impl_function.carbon.
// Test that when equivalence is found for the specific fingerprint, we don't
// conclude "equivalent" for all the call graph. This is to account for
// switching to a work-queue from recursion.

fn A[U: Core.Copy](x: U) -> U {
  return x;
}

fn D[U: Core.Copy](x: U) -> U {
  return x;
}

fn B[U: Core.Copy & Core.Destroy](x: U*) {
  D(*x);
}

fn F[T: Core.Copy & Core.Destroy](x: T*) {
  A(i32);
  B(x);
}

fn M() {
  var ptr_i32 : i32*;
  var ptr_f64 : f64*;

  F(ptr_i32);
  F(ptr_f64);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'call_deref_ptr.carbon'
// CHECK:STDOUT: source_filename = "call_deref_ptr.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %type.28 = type {}
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CM.Main() #0 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %ptr_i32.var = alloca ptr, align 8, !dbg !40
// CHECK:STDOUT:   %ptr_f64.var = alloca ptr, align 8, !dbg !42
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ptr_i32.var), !dbg !40
// CHECK:STDOUT:   store ptr poison, ptr %ptr_i32.var, align 8, !dbg !40
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ptr_f64.var), !dbg !42
// CHECK:STDOUT:   store ptr poison, ptr %ptr_f64.var, align 8, !dbg !42
// CHECK:STDOUT:   %.loc39_5 = load ptr, ptr %ptr_i32.var, align 8, !dbg !44
// CHECK:STDOUT:   call void @_CF.Main.772bfcb3c68a801a(ptr %.loc39_5), !dbg !45
// CHECK:STDOUT:   %.loc40_5 = load ptr, ptr %ptr_f64.var, align 8, !dbg !49
// CHECK:STDOUT:   call void @_CF.Main.e9725eafa4e9fc91(ptr %.loc40_5), !dbg !50
// CHECK:STDOUT:   ret void, !dbg !51
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.772bfcb3c68a801a(ptr %x) #0 !dbg !52 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %A.call = call %type.28 @_CA.Main.42749e446ad0e500(%type.28 zeroinitializer), !dbg !55
// CHECK:STDOUT:   call void @_CB.Main.772bfcb3c68a801a(ptr %x), !dbg !59
// CHECK:STDOUT:   ret void, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.e9725eafa4e9fc91(ptr %x) #0 !dbg !62 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %A.call = call %type.28 @_CA.Main.42749e446ad0e500(%type.28 zeroinitializer), !dbg !65
// CHECK:STDOUT:   call void @_CB.Main.e9725eafa4e9fc91(ptr %x), !dbg !67
// CHECK:STDOUT:   ret void, !dbg !68
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr %type.28 @_CA.Main.42749e446ad0e500(%type.28 %x) #0 !dbg !70 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret %type.28 %x, !dbg !76
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CB.Main.772bfcb3c68a801a(ptr %x) #0 !dbg !78 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc27_7.3.temp = alloca i32, align 4, !dbg !83
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc27_7.3.temp), !dbg !83
// CHECK:STDOUT:   %.loc27_5.2 = load i32, ptr %x, align 4, !dbg !82
// CHECK:STDOUT:   %D.call = call i32 @_CD.Main.c1e78edb0fdb70ce(i32 %.loc27_5.2), !dbg !83
// CHECK:STDOUT:   store i32 %D.call, ptr %.loc27_7.3.temp, align 4, !dbg !83
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5ed3a285c2bdf56f(ptr %.loc27_7.3.temp), !dbg !83
// CHECK:STDOUT:   ret void, !dbg !88
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CB.Main.e9725eafa4e9fc91(ptr %x) #0 !dbg !90 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc27_7.3.temp = alloca double, align 8, !dbg !95
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc27_7.3.temp), !dbg !95
// CHECK:STDOUT:   %.loc27_5.2 = load double, ptr %x, align 8, !dbg !94
// CHECK:STDOUT:   %D.call = call double @_CD.Main.cbc454b0d16ff0bd(double %.loc27_5.2), !dbg !95
// CHECK:STDOUT:   store double %D.call, ptr %.loc27_7.3.temp, align 8, !dbg !95
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e07b084006b91772(ptr %.loc27_7.3.temp), !dbg !95
// CHECK:STDOUT:   ret void, !dbg !96
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CD.Main.c1e78edb0fdb70ce(i32 %x) #0 !dbg !98 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 %x, !dbg !104
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.5ed3a285c2bdf56f(ptr %t) #0 !dbg !106 {
// CHECK:STDOUT:   ret void, !dbg !111
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr double @_CD.Main.cbc454b0d16ff0bd(double %x) #0 !dbg !113 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret double %x, !dbg !119
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.e07b084006b91772(ptr %t) #0 !dbg !121 {
// CHECK:STDOUT:   ret void, !dbg !126
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @_CA.Main.42749e446ad0e500, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!36}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !25 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !35 = !DIFile(filename: "call_deref_ptr.carbon", directory: "")
// CHECK:STDOUT: !36 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !35, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !37 = !{null}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main", scope: null, file: !35, line: 35, type: !38, spFlags: DISPFlagDefinition, unit: !36)
// CHECK:STDOUT: !40 = !DILocation(line: 36, column: 3, scope: !39)
// CHECK:STDOUT: !42 = !DILocation(line: 37, column: 3, scope: !39)
// CHECK:STDOUT: !44 = !DILocation(line: 39, column: 5, scope: !39)
// CHECK:STDOUT: !45 = !DILocation(line: 39, column: 3, scope: !39)
// CHECK:STDOUT: !46 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !47 = !{null, !46}
// CHECK:STDOUT: !48 = !DISubroutineType(types: !47)
// CHECK:STDOUT: !49 = !DILocation(line: 40, column: 5, scope: !39)
// CHECK:STDOUT: !50 = !DILocation(line: 40, column: 3, scope: !39)
// CHECK:STDOUT: !51 = !DILocation(line: 35, column: 1, scope: !39)
// CHECK:STDOUT: !52 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.772bfcb3c68a801a", scope: null, file: !35, line: 30, type: !48, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !61)
// CHECK:STDOUT: !53 = !DILocalVariable(arg: 1, scope: !52, type: !46)
// CHECK:STDOUT: !55 = !DILocation(line: 31, column: 3, scope: !52)
// CHECK:STDOUT: !56 = !{!46, !46}
// CHECK:STDOUT: !57 = !DISubroutineType(types: !56)
// CHECK:STDOUT: !59 = !DILocation(line: 32, column: 3, scope: !52)
// CHECK:STDOUT: !60 = !DILocation(line: 30, column: 1, scope: !52)
// CHECK:STDOUT: !61 = !{!53}
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.e9725eafa4e9fc91", scope: null, file: !35, line: 30, type: !48, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !69)
// CHECK:STDOUT: !63 = !DILocalVariable(arg: 1, scope: !62, type: !46)
// CHECK:STDOUT: !65 = !DILocation(line: 31, column: 3, scope: !62)
// CHECK:STDOUT: !67 = !DILocation(line: 32, column: 3, scope: !62)
// CHECK:STDOUT: !68 = !DILocation(line: 30, column: 1, scope: !62)
// CHECK:STDOUT: !69 = !{!63}
// CHECK:STDOUT: !70 = distinct !DISubprogram(name: "A", linkageName: "_CA.Main.42749e446ad0e500", scope: null, file: !35, line: 18, type: !57, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !77)
// CHECK:STDOUT: !71 = !DILocalVariable(arg: 1, scope: !70, type: !46)
// CHECK:STDOUT: !76 = !DILocation(line: 19, column: 3, scope: !70)
// CHECK:STDOUT: !77 = !{!71}
// CHECK:STDOUT: !78 = distinct !DISubprogram(name: "B", linkageName: "_CB.Main.772bfcb3c68a801a", scope: null, file: !35, line: 26, type: !48, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !89)
// CHECK:STDOUT: !79 = !DILocalVariable(arg: 1, scope: !78, type: !46)
// CHECK:STDOUT: !82 = !DILocation(line: 27, column: 5, scope: !78)
// CHECK:STDOUT: !83 = !DILocation(line: 27, column: 3, scope: !78)
// CHECK:STDOUT: !84 = !{!6, !6}
// CHECK:STDOUT: !85 = !DISubroutineType(types: !84)
// CHECK:STDOUT: !86 = !{null, !6}
// CHECK:STDOUT: !87 = !DISubroutineType(types: !86)
// CHECK:STDOUT: !88 = !DILocation(line: 26, column: 1, scope: !78)
// CHECK:STDOUT: !89 = !{!79}
// CHECK:STDOUT: !90 = distinct !DISubprogram(name: "B", linkageName: "_CB.Main.e9725eafa4e9fc91", scope: null, file: !35, line: 26, type: !48, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !97)
// CHECK:STDOUT: !91 = !DILocalVariable(arg: 1, scope: !90, type: !46)
// CHECK:STDOUT: !94 = !DILocation(line: 27, column: 5, scope: !90)
// CHECK:STDOUT: !95 = !DILocation(line: 27, column: 3, scope: !90)
// CHECK:STDOUT: !96 = !DILocation(line: 26, column: 1, scope: !90)
// CHECK:STDOUT: !97 = !{!91}
// CHECK:STDOUT: !98 = distinct !DISubprogram(name: "D", linkageName: "_CD.Main.c1e78edb0fdb70ce", scope: null, file: !35, line: 22, type: !85, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !105)
// CHECK:STDOUT: !99 = !DILocalVariable(arg: 1, scope: !98, type: !6)
// CHECK:STDOUT: !104 = !DILocation(line: 23, column: 3, scope: !98)
// CHECK:STDOUT: !105 = !{!99}
// CHECK:STDOUT: !106 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.5ed3a285c2bdf56f", scope: null, file: !25, line: 28, type: !87, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !112)
// CHECK:STDOUT: !107 = !DILocalVariable(arg: 1, scope: !106, type: !6)
// CHECK:STDOUT: !111 = !DILocation(line: 28, column: 1, scope: !106)
// CHECK:STDOUT: !112 = !{!107}
// CHECK:STDOUT: !113 = distinct !DISubprogram(name: "D", linkageName: "_CD.Main.cbc454b0d16ff0bd", scope: null, file: !35, line: 22, type: !57, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !120)
// CHECK:STDOUT: !114 = !DILocalVariable(arg: 1, scope: !113, type: !46)
// CHECK:STDOUT: !119 = !DILocation(line: 23, column: 3, scope: !113)
// CHECK:STDOUT: !120 = !{!114}
// CHECK:STDOUT: !121 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.e07b084006b91772", scope: null, file: !25, line: 28, type: !48, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !127)
// CHECK:STDOUT: !122 = !DILocalVariable(arg: 1, scope: !121, type: !46)
// CHECK:STDOUT: !126 = !DILocation(line: 28, column: 1, scope: !121)
// CHECK:STDOUT: !127 = !{!122}
// CHECK:STDOUT:
