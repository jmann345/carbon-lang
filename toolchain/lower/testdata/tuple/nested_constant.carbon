// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/tuple/nested_constant.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/tuple/nested_constant.carbon

// --- tuple.carbon
library "[[@TEST_NAME]]";

fn Read() -> i32 {
  let n: ((i32, i32), i32) = ((1, 2), 3);
  return n.0.1;
}

// --- pass.carbon
library "[[@TEST_NAME]]";

fn Take(unused t: ((i32, i32), i32)) {}

fn Call() {
  let n: ((i32, i32), i32) = ((1, 2), 3);
  Take(n);
}

// --- var.carbon
library "[[@TEST_NAME]]";

fn Read() -> i32 {
  var v: ((i32, i32), i32) = ((4, 5), 6);
  return v.0.0;
}

// --- struct.carbon
library "[[@TEST_NAME]]";

fn Read() -> i32 {
  let s: {.a: {.b: i32, .c: i32}, .d: i32} = {.a = {.b = 1, .c = 2}, .d = 3};
  return s.a.c;
}

// --- struct_of_tuple.carbon
library "[[@TEST_NAME]]";

fn Read() -> i32 {
  let m: {.t: (i32, i32), .u: i32} = {.t = (4, 5), .u = 6};
  return m.t.1;
}

// --- return.carbon
library "[[@TEST_NAME]]";

fn Make() -> ((i32, i32), i32) {
  return ((4, 5), 6);
}

// --- one_element.carbon
library "[[@TEST_NAME]]";

fn Read() -> i32 {
  var v: ((i32, i32),) = ((1, 2),);
  return v.0.1;
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'tuple.carbon'
// CHECK:STDOUT: source_filename = "tuple.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @tuple.380.loc4_40.5 = internal constant { i32, i32 } { i32 1, i32 2 }
// CHECK:STDOUT: @tuple.0b5.loc4_40.5 = internal constant <{ ptr, i32 }> <{ ptr @tuple.380.loc4_40.5, i32 3 }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CRead.Main() #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem.load = load ptr, ptr @tuple.0b5.loc4_40.5, align 8, !dbg !30
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %tuple.elem0.tuple.elem.load, i64 4, !dbg !30
// CHECK:STDOUT:   %tuple.elem1.tuple.elem.load = load i32, ptr %tuple.elem1.tuple.elem, align 4, !dbg !30
// CHECK:STDOUT:   ret i32 %tuple.elem1.tuple.elem.load, !dbg !31
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "tuple.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !{!22}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "Read", linkageName: "_CRead.Main", scope: null, file: !20, line: 3, type: !24, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !30 = !DILocation(line: 5, column: 10, scope: !25)
// CHECK:STDOUT: !31 = !DILocation(line: 5, column: 3, scope: !25)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'pass.carbon'
// CHECK:STDOUT: source_filename = "pass.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @tuple.380.loc6_40.5 = internal constant { i32, i32 } { i32 1, i32 2 }
// CHECK:STDOUT: @tuple.0b5.loc6_40.5 = internal constant <{ ptr, i32 }> <{ ptr @tuple.380.loc6_40.5, i32 3 }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CTake.Main(ptr %t) #0 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !42
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main() #0 !dbg !44 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CTake.Main(ptr @tuple.0b5.loc6_40.5), !dbg !48
// CHECK:STDOUT:   ret void, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!33}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !32 = !DIFile(filename: "pass.carbon", directory: "")
// CHECK:STDOUT: !33 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !32, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !34 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !35 = !{null, !34}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !37 = !{null}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "Take", linkageName: "_CTake.Main", scope: null, file: !32, line: 3, type: !36, spFlags: DISPFlagDefinition, unit: !33, retainedNodes: !43)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !34)
// CHECK:STDOUT: !42 = !DILocation(line: 3, column: 1, scope: !39)
// CHECK:STDOUT: !43 = !{!40}
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !32, line: 5, type: !38, spFlags: DISPFlagDefinition, unit: !33)
// CHECK:STDOUT: !48 = !DILocation(line: 7, column: 3, scope: !44)
// CHECK:STDOUT: !49 = !DILocation(line: 5, column: 1, scope: !44)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var.carbon'
// CHECK:STDOUT: source_filename = "var.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @tuple.a84.loc4_3 = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT: @tuple.839.loc4_3 = internal constant <{ ptr, i32 }> <{ ptr @tuple.a84.loc4_3, i32 6 }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CRead.Main() #0 !dbg !52 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.var = alloca { { i32, i32 }, i32 }, align 4, !dbg !55
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %v.var), !dbg !55
// CHECK:STDOUT:   %tuple.elem0.loc4_40.tuple.elem = getelementptr inbounds nuw i8, ptr %v.var, i64 0, !dbg !56
// CHECK:STDOUT:   %tuple.elem0.loc4_36.tuple.elem = getelementptr inbounds nuw i8, ptr %tuple.elem0.loc4_40.tuple.elem, i64 0, !dbg !57
// CHECK:STDOUT:   %tuple.elem1.loc4_36.tuple.elem = getelementptr inbounds nuw i8, ptr %tuple.elem0.loc4_40.tuple.elem, i64 4, !dbg !57
// CHECK:STDOUT:   %tuple.elem1.loc4_40.tuple.elem = getelementptr inbounds nuw i8, ptr %v.var, i64 8, !dbg !56
// CHECK:STDOUT:   %0 = load ptr, ptr @tuple.839.loc4_3, align 8, !dbg !55
// CHECK:STDOUT:   %1 = getelementptr inbounds nuw i8, ptr %v.var, i64 0, !dbg !55
// CHECK:STDOUT:   %2 = load i32, ptr getelementptr inbounds nuw (i8, ptr @tuple.839.loc4_3, i64 8), align 4, !dbg !55
// CHECK:STDOUT:   %3 = getelementptr inbounds nuw i8, ptr %v.var, i64 8, !dbg !55
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %1, ptr align 4 %0, i64 8, i1 false), !dbg !55
// CHECK:STDOUT:   store i32 %2, ptr %3, align 4, !dbg !55
// CHECK:STDOUT:   %tuple.elem0.loc5_11.tuple.elem = getelementptr inbounds nuw i8, ptr %v.var, i64 0, !dbg !59
// CHECK:STDOUT:   %tuple.elem0.loc5_13.tuple.elem = getelementptr inbounds nuw i8, ptr %tuple.elem0.loc5_11.tuple.elem, i64 0, !dbg !59
// CHECK:STDOUT:   %.loc5 = load i32, ptr %tuple.elem0.loc5_13.tuple.elem, align 4, !dbg !59
// CHECK:STDOUT:   ret i32 %.loc5, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!51}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !{!22}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !50 = !DIFile(filename: "var.carbon", directory: "")
// CHECK:STDOUT: !51 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !50, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !52 = distinct !DISubprogram(name: "Read", linkageName: "_CRead.Main", scope: null, file: !50, line: 3, type: !24, spFlags: DISPFlagDefinition, unit: !51)
// CHECK:STDOUT: !55 = !DILocation(line: 4, column: 3, scope: !52)
// CHECK:STDOUT: !56 = !DILocation(line: 4, column: 30, scope: !52)
// CHECK:STDOUT: !57 = !DILocation(line: 4, column: 31, scope: !52)
// CHECK:STDOUT: !59 = !DILocation(line: 5, column: 10, scope: !52)
// CHECK:STDOUT: !60 = !DILocation(line: 5, column: 3, scope: !52)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'struct.carbon'
// CHECK:STDOUT: source_filename = "struct.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @struct.2f4.loc4_76.5 = internal constant { i32, i32 } { i32 1, i32 2 }
// CHECK:STDOUT: @struct.f6d.loc4_76.5 = internal constant <{ ptr, i32 }> <{ ptr @struct.2f4.loc4_76.5, i32 3 }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CRead.Main() #0 !dbg !63 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_11.a.load = load ptr, ptr @struct.f6d.loc4_76.5, align 8, !dbg !68
// CHECK:STDOUT:   %.loc5_13.c = getelementptr inbounds nuw i8, ptr %.loc5_11.a.load, i64 4, !dbg !68
// CHECK:STDOUT:   %.loc5_13.c.load = load i32, ptr %.loc5_13.c, align 4, !dbg !68
// CHECK:STDOUT:   ret i32 %.loc5_13.c.load, !dbg !69
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!62}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !{!22}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !61 = !DIFile(filename: "struct.carbon", directory: "")
// CHECK:STDOUT: !62 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !61, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !63 = distinct !DISubprogram(name: "Read", linkageName: "_CRead.Main", scope: null, file: !61, line: 3, type: !24, spFlags: DISPFlagDefinition, unit: !62)
// CHECK:STDOUT: !68 = !DILocation(line: 5, column: 10, scope: !63)
// CHECK:STDOUT: !69 = !DILocation(line: 5, column: 3, scope: !63)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'struct_of_tuple.carbon'
// CHECK:STDOUT: source_filename = "struct_of_tuple.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @tuple.a84.loc4_58.5 = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT: @struct.ba0.loc4_58.5 = internal constant <{ ptr, i32 }> <{ ptr @tuple.a84.loc4_58.5, i32 6 }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CRead.Main() #0 !dbg !72 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5.t.load = load ptr, ptr @struct.ba0.loc4_58.5, align 8, !dbg !77
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc5.t.load, i64 4, !dbg !77
// CHECK:STDOUT:   %tuple.elem1.tuple.elem.load = load i32, ptr %tuple.elem1.tuple.elem, align 4, !dbg !77
// CHECK:STDOUT:   ret i32 %tuple.elem1.tuple.elem.load, !dbg !78
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!71}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !{!22}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !70 = !DIFile(filename: "struct_of_tuple.carbon", directory: "")
// CHECK:STDOUT: !71 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !70, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !72 = distinct !DISubprogram(name: "Read", linkageName: "_CRead.Main", scope: null, file: !70, line: 3, type: !24, spFlags: DISPFlagDefinition, unit: !71)
// CHECK:STDOUT: !77 = !DILocation(line: 5, column: 10, scope: !72)
// CHECK:STDOUT: !78 = !DILocation(line: 5, column: 3, scope: !72)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return.carbon'
// CHECK:STDOUT: source_filename = "return.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @tuple.a84.loc4_21 = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT: @tuple.839.loc4_21 = internal constant <{ ptr, i32 }> <{ ptr @tuple.a84.loc4_21, i32 6 }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Main(ptr sret({ { i32, i32 }, i32 }) %return) #0 !dbg !83 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.loc4_20.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !86
// CHECK:STDOUT:   %tuple.elem0.loc4_16.tuple.elem = getelementptr inbounds nuw i8, ptr %tuple.elem0.loc4_20.tuple.elem, i64 0, !dbg !87
// CHECK:STDOUT:   %tuple.elem1.loc4_16.tuple.elem = getelementptr inbounds nuw i8, ptr %tuple.elem0.loc4_20.tuple.elem, i64 4, !dbg !87
// CHECK:STDOUT:   %tuple.elem1.loc4_20.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !86
// CHECK:STDOUT:   %0 = load ptr, ptr @tuple.839.loc4_21, align 8, !dbg !88
// CHECK:STDOUT:   %1 = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !88
// CHECK:STDOUT:   %2 = load i32, ptr getelementptr inbounds nuw (i8, ptr @tuple.839.loc4_21, i64 8), align 4, !dbg !88
// CHECK:STDOUT:   %3 = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !88
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %1, ptr align 4 %0, i64 8, i1 false), !dbg !88
// CHECK:STDOUT:   store i32 %2, ptr %3, align 4, !dbg !88
// CHECK:STDOUT:   ret void, !dbg !88
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!80}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !34 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !79 = !DIFile(filename: "return.carbon", directory: "")
// CHECK:STDOUT: !80 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !79, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !81 = !{!34}
// CHECK:STDOUT: !82 = !DISubroutineType(types: !81)
// CHECK:STDOUT: !83 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main", scope: null, file: !79, line: 3, type: !82, spFlags: DISPFlagDefinition, unit: !80)
// CHECK:STDOUT: !86 = !DILocation(line: 4, column: 10, scope: !83)
// CHECK:STDOUT: !87 = !DILocation(line: 4, column: 11, scope: !83)
// CHECK:STDOUT: !88 = !DILocation(line: 4, column: 3, scope: !83)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'one_element.carbon'
// CHECK:STDOUT: source_filename = "one_element.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @tuple.380.loc4_3 = internal constant { i32, i32 } { i32 1, i32 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CRead.Main() #0 !dbg !91 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.var = alloca { { i32, i32 } }, align 4, !dbg !94
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %v.var), !dbg !94
// CHECK:STDOUT:   %tuple.elem0.loc4_34.tuple.elem = getelementptr inbounds nuw i8, ptr %v.var, i64 0, !dbg !95
// CHECK:STDOUT:   %tuple.elem0.loc4_32.tuple.elem = getelementptr inbounds nuw i8, ptr %tuple.elem0.loc4_34.tuple.elem, i64 0, !dbg !96
// CHECK:STDOUT:   %tuple.elem1.loc4.tuple.elem = getelementptr inbounds nuw i8, ptr %tuple.elem0.loc4_34.tuple.elem, i64 4, !dbg !96
// CHECK:STDOUT:   %0 = getelementptr inbounds nuw i8, ptr %v.var, i64 0, !dbg !94
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %0, ptr align 4 @tuple.380.loc4_3, i64 8, i1 false), !dbg !94
// CHECK:STDOUT:   %tuple.elem0.loc5.tuple.elem = getelementptr inbounds nuw i8, ptr %v.var, i64 0, !dbg !98
// CHECK:STDOUT:   %tuple.elem1.loc5.tuple.elem = getelementptr inbounds nuw i8, ptr %tuple.elem0.loc5.tuple.elem, i64 4, !dbg !98
// CHECK:STDOUT:   %.loc5 = load i32, ptr %tuple.elem1.loc5.tuple.elem, align 4, !dbg !98
// CHECK:STDOUT:   ret i32 %.loc5, !dbg !99
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!90}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !{!22}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !89 = !DIFile(filename: "one_element.carbon", directory: "")
// CHECK:STDOUT: !90 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !89, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !91 = distinct !DISubprogram(name: "Read", linkageName: "_CRead.Main", scope: null, file: !89, line: 3, type: !24, spFlags: DISPFlagDefinition, unit: !90)
// CHECK:STDOUT: !94 = !DILocation(line: 4, column: 3, scope: !91)
// CHECK:STDOUT: !95 = !DILocation(line: 4, column: 26, scope: !91)
// CHECK:STDOUT: !96 = !DILocation(line: 4, column: 27, scope: !91)
// CHECK:STDOUT: !98 = !DILocation(line: 5, column: 10, scope: !91)
// CHECK:STDOUT: !99 = !DILocation(line: 5, column: 3, scope: !91)
// CHECK:STDOUT:
