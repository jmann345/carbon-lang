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
// CHECK:STDOUT:
// CHECK:STDOUT: @tuple.380.loc4_40.5 = internal constant { i32, i32 } { i32 1, i32 2 }
// CHECK:STDOUT: @tuple.0b5.loc4_40.5 = internal constant <{ ptr, i32 }> <{ ptr @tuple.380.loc4_40.5, i32 3 }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CRead.Main() #0 !dbg !23 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem.load = load ptr, ptr @tuple.0b5.loc4_40.5, align 8, !dbg !28
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.elem0.tuple.elem.load, i32 0, i32 1, !dbg !28
// CHECK:STDOUT:   %tuple.elem1.tuple.elem.load = load i32, ptr %tuple.elem1.tuple.elem, align 4, !dbg !28
// CHECK:STDOUT:   ret i32 %tuple.elem1.tuple.elem.load, !dbg !29
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!19}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !18 = !DIFile(filename: "tuple.carbon", directory: "")
// CHECK:STDOUT: !19 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !18, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !20 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !21 = !{!20}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !23 = distinct !DISubprogram(name: "Read", linkageName: "_CRead.Main", scope: null, file: !18, line: 3, type: !22, spFlags: DISPFlagDefinition, unit: !19)
// CHECK:STDOUT: !28 = !DILocation(line: 5, column: 10, scope: !23)
// CHECK:STDOUT: !29 = !DILocation(line: 5, column: 3, scope: !23)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'pass.carbon'
// CHECK:STDOUT: source_filename = "pass.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @tuple.380.loc6_40.5 = internal constant { i32, i32 } { i32 1, i32 2 }
// CHECK:STDOUT: @tuple.0b5.loc6_40.5 = internal constant <{ ptr, i32 }> <{ ptr @tuple.380.loc6_40.5, i32 3 }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CTake.Main(ptr %t) #0 !dbg !37 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !40
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main() #0 !dbg !42 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CTake.Main(ptr @tuple.0b5.loc6_40.5), !dbg !46
// CHECK:STDOUT:   ret void, !dbg !47
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!31}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !30 = !DIFile(filename: "pass.carbon", directory: "")
// CHECK:STDOUT: !31 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !30, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !32 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !33 = !{null, !32}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !35 = !{null}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "Take", linkageName: "_CTake.Main", scope: null, file: !30, line: 3, type: !34, spFlags: DISPFlagDefinition, unit: !31, retainedNodes: !41)
// CHECK:STDOUT: !38 = !DILocalVariable(arg: 1, scope: !37, type: !32)
// CHECK:STDOUT: !40 = !DILocation(line: 3, column: 1, scope: !37)
// CHECK:STDOUT: !41 = !{!38}
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !30, line: 5, type: !36, spFlags: DISPFlagDefinition, unit: !31)
// CHECK:STDOUT: !46 = !DILocation(line: 7, column: 3, scope: !42)
// CHECK:STDOUT: !47 = !DILocation(line: 5, column: 1, scope: !42)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var.carbon'
// CHECK:STDOUT: source_filename = "var.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @tuple.a84.loc4_3.1 = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT: @tuple.839.loc4_3.1 = internal constant <{ ptr, i32 }> <{ ptr @tuple.a84.loc4_3.1, i32 6 }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CRead.Main() #0 !dbg !50 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.var = alloca { { i32, i32 }, i32 }, align 4, !dbg !53
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %v.var), !dbg !53
// CHECK:STDOUT:   %tuple.elem0.loc4_40.tuple.elem = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %v.var, i32 0, i32 0, !dbg !54
// CHECK:STDOUT:   %tuple.elem0.loc4_36.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.elem0.loc4_40.tuple.elem, i32 0, i32 0, !dbg !55
// CHECK:STDOUT:   %tuple.elem1.loc4_36.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.elem0.loc4_40.tuple.elem, i32 0, i32 1, !dbg !55
// CHECK:STDOUT:   %tuple.elem1.loc4_40.tuple.elem = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %v.var, i32 0, i32 1, !dbg !54
// CHECK:STDOUT:   %0 = load ptr, ptr @tuple.839.loc4_3.1, align 8, !dbg !53
// CHECK:STDOUT:   %1 = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %v.var, i32 0, i32 0, !dbg !53
// CHECK:STDOUT:   %2 = load i32, ptr getelementptr inbounds nuw (i8, ptr @tuple.839.loc4_3.1, i64 8), align 4, !dbg !53
// CHECK:STDOUT:   %3 = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %v.var, i32 0, i32 1, !dbg !53
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %1, ptr align 4 %0, i64 8, i1 false), !dbg !53
// CHECK:STDOUT:   store i32 %2, ptr %3, align 4, !dbg !53
// CHECK:STDOUT:   %tuple.elem0.loc5_11.tuple.elem = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %v.var, i32 0, i32 0, !dbg !57
// CHECK:STDOUT:   %tuple.elem0.loc5_13.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.elem0.loc5_11.tuple.elem, i32 0, i32 0, !dbg !57
// CHECK:STDOUT:   %.loc5 = load i32, ptr %tuple.elem0.loc5_13.tuple.elem, align 4, !dbg !57
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.55bdfb59f1b77969(ptr %v.var), !dbg !53
// CHECK:STDOUT:   ret i32 %.loc5, !dbg !58
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !59 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !61
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem1.tuple.elem), !dbg !61
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !61
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !61
// CHECK:STDOUT:   ret void, !dbg !61
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.79aea3b5318c27bc:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !65 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %self, i32 0, i32 1, !dbg !67
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem1.tuple.elem), !dbg !67
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %self, i32 0, i32 0, !dbg !67
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %tuple.elem0.tuple.elem), !dbg !67
// CHECK:STDOUT:   ret void, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.55bdfb59f1b77969(ptr %t) #0 !dbg !69 {
// CHECK:STDOUT:   call void @"_COp.79aea3b5318c27bc:core.SubobjectDestroy.Core"(ptr %t), !dbg !73
// CHECK:STDOUT:   ret void, !dbg !74
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !76 {
// CHECK:STDOUT:   ret void, !dbg !81
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %t) #0 !dbg !83 {
// CHECK:STDOUT:   call void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %t), !dbg !87
// CHECK:STDOUT:   ret void, !dbg !88
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!49}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !10 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !20 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !21 = !{!20}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !32 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !33 = !{null, !32}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !48 = !DIFile(filename: "var.carbon", directory: "")
// CHECK:STDOUT: !49 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !48, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !50 = distinct !DISubprogram(name: "Read", linkageName: "_CRead.Main", scope: null, file: !48, line: 3, type: !22, spFlags: DISPFlagDefinition, unit: !49)
// CHECK:STDOUT: !53 = !DILocation(line: 4, column: 3, scope: !50)
// CHECK:STDOUT: !54 = !DILocation(line: 4, column: 30, scope: !50)
// CHECK:STDOUT: !55 = !DILocation(line: 4, column: 31, scope: !50)
// CHECK:STDOUT: !57 = !DILocation(line: 5, column: 10, scope: !50)
// CHECK:STDOUT: !58 = !DILocation(line: 5, column: 3, scope: !50)
// CHECK:STDOUT: !59 = distinct !DISubprogram(name: "Op", linkageName: "_COp.35f6012581c5aabb:core.SubobjectDestroy.Core", scope: null, file: !48, line: 4, type: !34, spFlags: DISPFlagDefinition, unit: !49, retainedNodes: !64)
// CHECK:STDOUT: !60 = !DILocalVariable(arg: 1, scope: !59, type: !32)
// CHECK:STDOUT: !61 = !DILocation(line: 4, column: 3, scope: !59)
// CHECK:STDOUT: !62 = !{null, !20}
// CHECK:STDOUT: !63 = !DISubroutineType(types: !62)
// CHECK:STDOUT: !64 = !{!60}
// CHECK:STDOUT: !65 = distinct !DISubprogram(name: "Op", linkageName: "_COp.79aea3b5318c27bc:core.SubobjectDestroy.Core", scope: null, file: !48, line: 4, type: !34, spFlags: DISPFlagDefinition, unit: !49, retainedNodes: !68)
// CHECK:STDOUT: !66 = !DILocalVariable(arg: 1, scope: !65, type: !32)
// CHECK:STDOUT: !67 = !DILocation(line: 4, column: 3, scope: !65)
// CHECK:STDOUT: !68 = !{!66}
// CHECK:STDOUT: !69 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.55bdfb59f1b77969", scope: null, file: !10, line: 32, type: !34, spFlags: DISPFlagDefinition, unit: !49, retainedNodes: !75)
// CHECK:STDOUT: !70 = !DILocalVariable(arg: 1, scope: !69, type: !32)
// CHECK:STDOUT: !73 = !DILocation(line: 34, column: 5, scope: !69)
// CHECK:STDOUT: !74 = !DILocation(line: 32, column: 1, scope: !69)
// CHECK:STDOUT: !75 = !{!70}
// CHECK:STDOUT: !76 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !10, line: 32, type: !63, spFlags: DISPFlagDefinition, unit: !49, retainedNodes: !82)
// CHECK:STDOUT: !77 = !DILocalVariable(arg: 1, scope: !76, type: !20)
// CHECK:STDOUT: !81 = !DILocation(line: 32, column: 1, scope: !76)
// CHECK:STDOUT: !82 = !{!77}
// CHECK:STDOUT: !83 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ffbc82e0019b7bf2", scope: null, file: !10, line: 32, type: !34, spFlags: DISPFlagDefinition, unit: !49, retainedNodes: !89)
// CHECK:STDOUT: !84 = !DILocalVariable(arg: 1, scope: !83, type: !32)
// CHECK:STDOUT: !87 = !DILocation(line: 34, column: 5, scope: !83)
// CHECK:STDOUT: !88 = !DILocation(line: 32, column: 1, scope: !83)
// CHECK:STDOUT: !89 = !{!84}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'struct.carbon'
// CHECK:STDOUT: source_filename = "struct.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @struct.2f4.loc4_76.5 = internal constant { i32, i32 } { i32 1, i32 2 }
// CHECK:STDOUT: @struct.f6d.loc4_76.5 = internal constant <{ ptr, i32 }> <{ ptr @struct.2f4.loc4_76.5, i32 3 }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CRead.Main() #0 !dbg !92 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_11.a.load = load ptr, ptr @struct.f6d.loc4_76.5, align 8, !dbg !97
// CHECK:STDOUT:   %.loc5_13.c = getelementptr inbounds nuw { i32, i32 }, ptr %.loc5_11.a.load, i32 0, i32 1, !dbg !97
// CHECK:STDOUT:   %.loc5_13.c.load = load i32, ptr %.loc5_13.c, align 4, !dbg !97
// CHECK:STDOUT:   ret i32 %.loc5_13.c.load, !dbg !98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!91}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !21 = !{!20}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !90 = !DIFile(filename: "struct.carbon", directory: "")
// CHECK:STDOUT: !91 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !90, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !92 = distinct !DISubprogram(name: "Read", linkageName: "_CRead.Main", scope: null, file: !90, line: 3, type: !22, spFlags: DISPFlagDefinition, unit: !91)
// CHECK:STDOUT: !97 = !DILocation(line: 5, column: 10, scope: !92)
// CHECK:STDOUT: !98 = !DILocation(line: 5, column: 3, scope: !92)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'struct_of_tuple.carbon'
// CHECK:STDOUT: source_filename = "struct_of_tuple.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @tuple.a84.loc4_58.5 = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT: @struct.ba0.loc4_58.5 = internal constant <{ ptr, i32 }> <{ ptr @tuple.a84.loc4_58.5, i32 6 }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CRead.Main() #0 !dbg !101 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5.t.load = load ptr, ptr @struct.ba0.loc4_58.5, align 8, !dbg !106
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.loc5.t.load, i32 0, i32 1, !dbg !106
// CHECK:STDOUT:   %tuple.elem1.tuple.elem.load = load i32, ptr %tuple.elem1.tuple.elem, align 4, !dbg !106
// CHECK:STDOUT:   ret i32 %tuple.elem1.tuple.elem.load, !dbg !107
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!100}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !21 = !{!20}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !99 = !DIFile(filename: "struct_of_tuple.carbon", directory: "")
// CHECK:STDOUT: !100 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !99, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !101 = distinct !DISubprogram(name: "Read", linkageName: "_CRead.Main", scope: null, file: !99, line: 3, type: !22, spFlags: DISPFlagDefinition, unit: !100)
// CHECK:STDOUT: !106 = !DILocation(line: 5, column: 10, scope: !101)
// CHECK:STDOUT: !107 = !DILocation(line: 5, column: 3, scope: !101)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'return.carbon'
// CHECK:STDOUT: source_filename = "return.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @tuple.a84.loc4_21 = internal constant { i32, i32 } { i32 4, i32 5 }
// CHECK:STDOUT: @tuple.839.loc4_21 = internal constant <{ ptr, i32 }> <{ ptr @tuple.a84.loc4_21, i32 6 }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Main(ptr sret({ { i32, i32 }, i32 }) %return) #0 !dbg !112 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.loc4_20.tuple.elem = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %return, i32 0, i32 0, !dbg !115
// CHECK:STDOUT:   %tuple.elem0.loc4_16.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.elem0.loc4_20.tuple.elem, i32 0, i32 0, !dbg !116
// CHECK:STDOUT:   %tuple.elem1.loc4_16.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.elem0.loc4_20.tuple.elem, i32 0, i32 1, !dbg !116
// CHECK:STDOUT:   %tuple.elem1.loc4_20.tuple.elem = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %return, i32 0, i32 1, !dbg !115
// CHECK:STDOUT:   %0 = load ptr, ptr @tuple.839.loc4_21, align 8, !dbg !117
// CHECK:STDOUT:   %1 = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %return, i32 0, i32 0, !dbg !117
// CHECK:STDOUT:   %2 = load i32, ptr getelementptr inbounds nuw (i8, ptr @tuple.839.loc4_21, i64 8), align 4, !dbg !117
// CHECK:STDOUT:   %3 = getelementptr inbounds nuw { { i32, i32 }, i32 }, ptr %return, i32 0, i32 1, !dbg !117
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %1, ptr align 4 %0, i64 8, i1 false), !dbg !117
// CHECK:STDOUT:   store i32 %2, ptr %3, align 4, !dbg !117
// CHECK:STDOUT:   ret void, !dbg !117
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!109}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !32 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !108 = !DIFile(filename: "return.carbon", directory: "")
// CHECK:STDOUT: !109 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !108, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !110 = !{!32}
// CHECK:STDOUT: !111 = !DISubroutineType(types: !110)
// CHECK:STDOUT: !112 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main", scope: null, file: !108, line: 3, type: !111, spFlags: DISPFlagDefinition, unit: !109)
// CHECK:STDOUT: !115 = !DILocation(line: 4, column: 10, scope: !112)
// CHECK:STDOUT: !116 = !DILocation(line: 4, column: 11, scope: !112)
// CHECK:STDOUT: !117 = !DILocation(line: 4, column: 3, scope: !112)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'one_element.carbon'
// CHECK:STDOUT: source_filename = "one_element.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @tuple.380.loc4_3.1 = internal constant { i32, i32 } { i32 1, i32 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CRead.Main() #0 !dbg !120 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.var = alloca { { i32, i32 } }, align 4, !dbg !123
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %v.var), !dbg !123
// CHECK:STDOUT:   %tuple.elem0.loc4_34.tuple.elem = getelementptr inbounds nuw { { i32, i32 } }, ptr %v.var, i32 0, i32 0, !dbg !124
// CHECK:STDOUT:   %tuple.elem0.loc4_32.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.elem0.loc4_34.tuple.elem, i32 0, i32 0, !dbg !125
// CHECK:STDOUT:   %tuple.elem1.loc4.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.elem0.loc4_34.tuple.elem, i32 0, i32 1, !dbg !125
// CHECK:STDOUT:   %0 = getelementptr inbounds nuw { { i32, i32 } }, ptr %v.var, i32 0, i32 0, !dbg !123
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %0, ptr align 4 @tuple.380.loc4_3.1, i64 8, i1 false), !dbg !123
// CHECK:STDOUT:   %tuple.elem0.loc5.tuple.elem = getelementptr inbounds nuw { { i32, i32 } }, ptr %v.var, i32 0, i32 0, !dbg !127
// CHECK:STDOUT:   %tuple.elem1.loc5.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %tuple.elem0.loc5.tuple.elem, i32 0, i32 1, !dbg !127
// CHECK:STDOUT:   %.loc5 = load i32, ptr %tuple.elem1.loc5.tuple.elem, align 4, !dbg !127
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.daac59a8a50b3fe4(ptr %v.var), !dbg !123
// CHECK:STDOUT:   ret i32 %.loc5, !dbg !128
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !129 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !131
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem1.tuple.elem), !dbg !131
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !131
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !131
// CHECK:STDOUT:   ret void, !dbg !131
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6249d86ad62b0edf:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !133 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { { i32, i32 } }, ptr %self, i32 0, i32 0, !dbg !135
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %tuple.elem0.tuple.elem), !dbg !135
// CHECK:STDOUT:   ret void, !dbg !135
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.daac59a8a50b3fe4(ptr %t) #0 !dbg !137 {
// CHECK:STDOUT:   call void @"_COp.6249d86ad62b0edf:core.SubobjectDestroy.Core"(ptr %t), !dbg !141
// CHECK:STDOUT:   ret void, !dbg !142
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !144 {
// CHECK:STDOUT:   ret void, !dbg !149
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ffbc82e0019b7bf2(ptr %t) #0 !dbg !151 {
// CHECK:STDOUT:   call void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %t), !dbg !155
// CHECK:STDOUT:   ret void, !dbg !156
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!119}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !10 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !20 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !21 = !{!20}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !32 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !33 = !{null, !32}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !62 = !{null, !20}
// CHECK:STDOUT: !63 = !DISubroutineType(types: !62)
// CHECK:STDOUT: !118 = !DIFile(filename: "one_element.carbon", directory: "")
// CHECK:STDOUT: !119 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !118, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !120 = distinct !DISubprogram(name: "Read", linkageName: "_CRead.Main", scope: null, file: !118, line: 3, type: !22, spFlags: DISPFlagDefinition, unit: !119)
// CHECK:STDOUT: !123 = !DILocation(line: 4, column: 3, scope: !120)
// CHECK:STDOUT: !124 = !DILocation(line: 4, column: 26, scope: !120)
// CHECK:STDOUT: !125 = !DILocation(line: 4, column: 27, scope: !120)
// CHECK:STDOUT: !127 = !DILocation(line: 5, column: 10, scope: !120)
// CHECK:STDOUT: !128 = !DILocation(line: 5, column: 3, scope: !120)
// CHECK:STDOUT: !129 = distinct !DISubprogram(name: "Op", linkageName: "_COp.35f6012581c5aabb:core.SubobjectDestroy.Core", scope: null, file: !118, line: 4, type: !34, spFlags: DISPFlagDefinition, unit: !119, retainedNodes: !132)
// CHECK:STDOUT: !130 = !DILocalVariable(arg: 1, scope: !129, type: !32)
// CHECK:STDOUT: !131 = !DILocation(line: 4, column: 3, scope: !129)
// CHECK:STDOUT: !132 = !{!130}
// CHECK:STDOUT: !133 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6249d86ad62b0edf:core.SubobjectDestroy.Core", scope: null, file: !118, line: 4, type: !34, spFlags: DISPFlagDefinition, unit: !119, retainedNodes: !136)
// CHECK:STDOUT: !134 = !DILocalVariable(arg: 1, scope: !133, type: !32)
// CHECK:STDOUT: !135 = !DILocation(line: 4, column: 3, scope: !133)
// CHECK:STDOUT: !136 = !{!134}
// CHECK:STDOUT: !137 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.daac59a8a50b3fe4", scope: null, file: !10, line: 32, type: !34, spFlags: DISPFlagDefinition, unit: !119, retainedNodes: !143)
// CHECK:STDOUT: !138 = !DILocalVariable(arg: 1, scope: !137, type: !32)
// CHECK:STDOUT: !141 = !DILocation(line: 34, column: 5, scope: !137)
// CHECK:STDOUT: !142 = !DILocation(line: 32, column: 1, scope: !137)
// CHECK:STDOUT: !143 = !{!138}
// CHECK:STDOUT: !144 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !10, line: 32, type: !63, spFlags: DISPFlagDefinition, unit: !119, retainedNodes: !150)
// CHECK:STDOUT: !145 = !DILocalVariable(arg: 1, scope: !144, type: !20)
// CHECK:STDOUT: !149 = !DILocation(line: 32, column: 1, scope: !144)
// CHECK:STDOUT: !150 = !{!145}
// CHECK:STDOUT: !151 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ffbc82e0019b7bf2", scope: null, file: !10, line: 32, type: !34, spFlags: DISPFlagDefinition, unit: !119, retainedNodes: !157)
// CHECK:STDOUT: !152 = !DILocalVariable(arg: 1, scope: !151, type: !32)
// CHECK:STDOUT: !155 = !DILocation(line: 34, column: 5, scope: !151)
// CHECK:STDOUT: !156 = !DILocation(line: 32, column: 1, scope: !151)
// CHECK:STDOUT: !157 = !{!152}
// CHECK:STDOUT:
