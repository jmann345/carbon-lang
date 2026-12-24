// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/tuple/one_entry_in_place.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/tuple/one_entry_in_place.carbon

// A tuple or struct with one element is initialized as this element is: in place
// for a class.

// --- class.carbon

library "[[@TEST_NAME]]";

class C { var a: i32; var b: i32; }

fn MakeC() -> C;

fn Return() -> (C,) {
  return (MakeC(),);
}

fn Variable() {
  var unused s: {.t: {.c: C, .n: i32}} = {.t = {.c = MakeC(), .n = 1}};
}

fn Call() {
  var unused t: (C,) = Return();
}

// --- generic.carbon

library "[[@TEST_NAME]]";

class C { var a: i32; var b: i32; }
impl C as Core.Copy {
  fn Op(self) -> C;
}

fn Wrap[T: Core.Copy](x: T) -> (T,) {
  return (x,);
}

// The specific for `i32` returns by copy, so it has local storage for `y`.
fn WrapReturned[T: Core.Copy](x: T) -> (T,) {
  returned var y: (T,) = (x,);
  return var;
}

fn Specifics(c: C) {
  var unused by_copy: (i32,) = Wrap(1 as i32);
  var unused in_place: (C,) = Wrap(c);
  var unused returned_by_copy: (i32,) = WrapReturned(1 as i32);
  var unused returned_in_place: (C,) = WrapReturned(c);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'class.carbon'
// CHECK:STDOUT: source_filename = "class.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakeC.Main(ptr sret({ i32, i32 }))
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CReturn.Main(ptr sret({ { i32, i32 } }) %return) #0 !dbg !12 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !15
// CHECK:STDOUT:   call void @_CMakeC.Main(ptr %tuple.elem0.tuple.elem), !dbg !16
// CHECK:STDOUT:   ret void, !dbg !17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CVariable.Main() #0 !dbg !18 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %s.var = alloca { { { i32, i32 }, i32 } }, align 4, !dbg !19
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %s.var), !dbg !19
// CHECK:STDOUT:   %.loc13_70.4.t = getelementptr inbounds nuw i8, ptr %s.var, i64 0, !dbg !21
// CHECK:STDOUT:   %.loc13_69.7.c = getelementptr inbounds nuw i8, ptr %.loc13_70.4.t, i64 0, !dbg !20
// CHECK:STDOUT:   call void @_CMakeC.Main(ptr %.loc13_69.7.c), !dbg !22
// CHECK:STDOUT:   %.loc13_69.4.n = getelementptr inbounds nuw i8, ptr %.loc13_70.4.t, i64 8, !dbg !20
// CHECK:STDOUT:   store i32 1, ptr %.loc13_69.4.n, align 4, !dbg !20
// CHECK:STDOUT:   ret void, !dbg !24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main() #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %t.var = alloca { { i32, i32 } }, align 4, !dbg !26
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %t.var), !dbg !26
// CHECK:STDOUT:   call void @_CReturn.Main(ptr %t.var), !dbg !27
// CHECK:STDOUT:   ret void, !dbg !29
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "class.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{null}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = distinct !DISubprogram(name: "Return", linkageName: "_CReturn.Main", scope: null, file: !4, line: 8, type: !9, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !15 = !DILocation(line: 9, column: 10, scope: !12)
// CHECK:STDOUT: !16 = !DILocation(line: 9, column: 11, scope: !12)
// CHECK:STDOUT: !17 = !DILocation(line: 9, column: 3, scope: !12)
// CHECK:STDOUT: !18 = distinct !DISubprogram(name: "Variable", linkageName: "_CVariable.Main", scope: null, file: !4, line: 12, type: !11, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !19 = !DILocation(line: 13, column: 3, scope: !18)
// CHECK:STDOUT: !20 = !DILocation(line: 13, column: 48, scope: !18)
// CHECK:STDOUT: !21 = !DILocation(line: 13, column: 42, scope: !18)
// CHECK:STDOUT: !22 = !DILocation(line: 13, column: 54, scope: !18)
// CHECK:STDOUT: !24 = !DILocation(line: 12, column: 1, scope: !18)
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !4, line: 16, type: !11, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !26 = !DILocation(line: 17, column: 3, scope: !25)
// CHECK:STDOUT: !27 = !DILocation(line: 17, column: 24, scope: !25)
// CHECK:STDOUT: !29 = !DILocation(line: 16, column: 1, scope: !25)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'generic.carbon'
// CHECK:STDOUT: source_filename = "generic.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.C.Main:Copy.Core"(ptr sret({ i32, i32 }), ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CSpecifics.Main(ptr %c) #0 !dbg !36 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %by_copy.var = alloca { i32 }, align 4, !dbg !39
// CHECK:STDOUT:   %in_place.var = alloca { { i32, i32 } }, align 4, !dbg !44
// CHECK:STDOUT:   %returned_by_copy.var = alloca { i32 }, align 4, !dbg !48
// CHECK:STDOUT:   %returned_in_place.var = alloca { { i32, i32 } }, align 4, !dbg !51
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %by_copy.var), !dbg !39
// CHECK:STDOUT:   %Wrap.call.loc20 = call { i32 } @_CWrap.Main.c1e78edb0fdb70ce(i32 1), !dbg !40
// CHECK:STDOUT:   store { i32 } %Wrap.call.loc20, ptr %by_copy.var, align 4, !dbg !39
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %in_place.var), !dbg !44
// CHECK:STDOUT:   call void @_CWrap.Main.dce95c4c09e95f0e(ptr %in_place.var, ptr %c), !dbg !46
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %returned_by_copy.var), !dbg !48
// CHECK:STDOUT:   %WrapReturned.call.loc22 = call { i32 } @_CWrapReturned.Main.c1e78edb0fdb70ce(i32 1), !dbg !49
// CHECK:STDOUT:   store { i32 } %WrapReturned.call.loc22, ptr %returned_by_copy.var, align 4, !dbg !48
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %returned_in_place.var), !dbg !51
// CHECK:STDOUT:   call void @_CWrapReturned.Main.dce95c4c09e95f0e(ptr %returned_in_place.var, ptr %c), !dbg !53
// CHECK:STDOUT:   ret void, !dbg !55
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr { i32 } @_CWrap.Main.c1e78edb0fdb70ce(i32 %x) #0 !dbg !57 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.return = alloca { i32 }, align 4, !dbg !63
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple.elem0.return), !dbg !63
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %tuple.elem0.return, i64 0, !dbg !63
// CHECK:STDOUT:   %.loc10_13.2.tuple.init = insertvalue { i32 } poison, i32 %x, 0, !dbg !63
// CHECK:STDOUT:   ret { i32 } %.loc10_13.2.tuple.init, !dbg !64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CWrap.Main.dce95c4c09e95f0e(ptr sret({ { i32, i32 } }) %return, ptr %x) #0 !dbg !66 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !72
// CHECK:STDOUT:   call void @"_COp.C.Main:Copy.Core"(ptr %tuple.elem0.tuple.elem, ptr %x), !dbg !71
// CHECK:STDOUT:   ret void, !dbg !73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr { i32 } @_CWrapReturned.Main.c1e78edb0fdb70ce(i32 %x) #0 !dbg !75 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.loc15_29.return = alloca { i32 }, align 4, !dbg !81
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple.elem0.loc15_29.return), !dbg !81
// CHECK:STDOUT:   %tuple.elem0.loc15_29.tuple.elem = getelementptr inbounds nuw i8, ptr %tuple.elem0.loc15_29.return, i64 0, !dbg !81
// CHECK:STDOUT:   %.loc15_29.2.tuple.init = insertvalue { i32 } poison, i32 %x, 0, !dbg !81
// CHECK:STDOUT:   store { i32 } %.loc15_29.2.tuple.init, ptr %tuple.elem0.loc15_29.return, align 4, !dbg !82
// CHECK:STDOUT:   %tuple.elem0.loc15_17.tuple.elem = getelementptr inbounds nuw i8, ptr %tuple.elem0.loc15_29.return, i64 0, !dbg !83
// CHECK:STDOUT:   %.loc15_17.1 = load i32, ptr %tuple.elem0.loc15_17.tuple.elem, align 4, !dbg !83
// CHECK:STDOUT:   %tuple.loc15 = insertvalue { i32 } poison, i32 %.loc15_17.1, 0, !dbg !83
// CHECK:STDOUT:   ret { i32 } %tuple.loc15, !dbg !85
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CWrapReturned.Main.dce95c4c09e95f0e(ptr sret({ { i32, i32 } }) %return, ptr %x) #0 !dbg !87 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.loc15_29.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !93
// CHECK:STDOUT:   call void @"_COp.C.Main:Copy.Core"(ptr %tuple.elem0.loc15_29.tuple.elem, ptr %x), !dbg !92
// CHECK:STDOUT:   %tuple.elem0.loc15_17.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !95
// CHECK:STDOUT:   %tuple.loc15 = insertvalue { ptr } poison, ptr %tuple.elem0.loc15_17.tuple.elem, 0, !dbg !95
// CHECK:STDOUT:   ret void, !dbg !97
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 5, 4, 3, 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!31}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !30 = !DIFile(filename: "generic.carbon", directory: "")
// CHECK:STDOUT: !31 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !30, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !32 = !{!7, !7}
// CHECK:STDOUT: !33 = !DISubroutineType(types: !32)
// CHECK:STDOUT: !34 = !{null, !7}
// CHECK:STDOUT: !35 = !DISubroutineType(types: !34)
// CHECK:STDOUT: !36 = distinct !DISubprogram(name: "Specifics", linkageName: "_CSpecifics.Main", scope: null, file: !30, line: 19, type: !35, spFlags: DISPFlagDefinition, unit: !31, retainedNodes: !56)
// CHECK:STDOUT: !37 = !DILocalVariable(arg: 1, scope: !36, type: !7)
// CHECK:STDOUT: !39 = !DILocation(line: 20, column: 3, scope: !36)
// CHECK:STDOUT: !40 = !DILocation(line: 20, column: 32, scope: !36)
// CHECK:STDOUT: !41 = !{!7, !6}
// CHECK:STDOUT: !42 = !DISubroutineType(types: !41)
// CHECK:STDOUT: !44 = !DILocation(line: 21, column: 3, scope: !36)
// CHECK:STDOUT: !46 = !DILocation(line: 21, column: 31, scope: !36)
// CHECK:STDOUT: !48 = !DILocation(line: 22, column: 3, scope: !36)
// CHECK:STDOUT: !49 = !DILocation(line: 22, column: 41, scope: !36)
// CHECK:STDOUT: !51 = !DILocation(line: 23, column: 3, scope: !36)
// CHECK:STDOUT: !53 = !DILocation(line: 23, column: 40, scope: !36)
// CHECK:STDOUT: !55 = !DILocation(line: 19, column: 1, scope: !36)
// CHECK:STDOUT: !56 = !{!37}
// CHECK:STDOUT: !57 = distinct !DISubprogram(name: "Wrap", linkageName: "_CWrap.Main.c1e78edb0fdb70ce", scope: null, file: !30, line: 9, type: !42, spFlags: DISPFlagDefinition, unit: !31, retainedNodes: !65)
// CHECK:STDOUT: !58 = !DILocalVariable(arg: 1, scope: !57, type: !6)
// CHECK:STDOUT: !63 = !DILocation(line: 10, column: 10, scope: !57)
// CHECK:STDOUT: !64 = !DILocation(line: 10, column: 3, scope: !57)
// CHECK:STDOUT: !65 = !{!58}
// CHECK:STDOUT: !66 = distinct !DISubprogram(name: "Wrap", linkageName: "_CWrap.Main.dce95c4c09e95f0e", scope: null, file: !30, line: 9, type: !33, spFlags: DISPFlagDefinition, unit: !31, retainedNodes: !74)
// CHECK:STDOUT: !67 = !DILocalVariable(arg: 1, scope: !66, type: !7)
// CHECK:STDOUT: !71 = !DILocation(line: 10, column: 11, scope: !66)
// CHECK:STDOUT: !72 = !DILocation(line: 10, column: 10, scope: !66)
// CHECK:STDOUT: !73 = !DILocation(line: 10, column: 3, scope: !66)
// CHECK:STDOUT: !74 = !{!67}
// CHECK:STDOUT: !75 = distinct !DISubprogram(name: "WrapReturned", linkageName: "_CWrapReturned.Main.c1e78edb0fdb70ce", scope: null, file: !30, line: 14, type: !42, spFlags: DISPFlagDefinition, unit: !31, retainedNodes: !86)
// CHECK:STDOUT: !76 = !DILocalVariable(arg: 1, scope: !75, type: !6)
// CHECK:STDOUT: !81 = !DILocation(line: 15, column: 26, scope: !75)
// CHECK:STDOUT: !82 = !DILocation(line: 15, column: 12, scope: !75)
// CHECK:STDOUT: !83 = !DILocation(line: 15, column: 16, scope: !75)
// CHECK:STDOUT: !85 = !DILocation(line: 16, column: 3, scope: !75)
// CHECK:STDOUT: !86 = !{!76}
// CHECK:STDOUT: !87 = distinct !DISubprogram(name: "WrapReturned", linkageName: "_CWrapReturned.Main.dce95c4c09e95f0e", scope: null, file: !30, line: 14, type: !33, spFlags: DISPFlagDefinition, unit: !31, retainedNodes: !98)
// CHECK:STDOUT: !88 = !DILocalVariable(arg: 1, scope: !87, type: !7)
// CHECK:STDOUT: !92 = !DILocation(line: 15, column: 27, scope: !87)
// CHECK:STDOUT: !93 = !DILocation(line: 15, column: 26, scope: !87)
// CHECK:STDOUT: !95 = !DILocation(line: 15, column: 16, scope: !87)
// CHECK:STDOUT: !97 = !DILocation(line: 16, column: 3, scope: !87)
// CHECK:STDOUT: !98 = !{!88}
// CHECK:STDOUT:
