// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/let/import_choice.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/let/import_choice.carbon

// `let`s at file scope whose types have a pointer value representation: choices,
// classes, and tuples of several elements. The value is the address of a global
// variable with the object, or with the values of the elements of a tuple. The
// global variable of the binding, such as `_Cg.Main`, holds this address, and a
// use loads it, in the same file and in another one.
//
// If the initializer is a constant, the object is a constant too, and
// `__global_init` does nothing for it. A file that imports such a binding uses a
// copy of the constant. A `match` on it then has a discriminant that is a
// constant value and not a reference, so nothing must be loaded for it.

// --- plib.carbon

library "[[@TEST_NAME]]";

choice P(T: type) {
  Both(x: T, y: T),
  Neither
}

fn MakeRuntime() -> P(i64) { return P(i64).Both(1, 2); }

// `__global_init` initializes the object, but the binding is a constant.
let g: P(i64) = MakeRuntime();

// The object is a constant as well.
let gc: P(i64) = P(i64).Neither;

// The scrutinee is the address that is loaded from the binding.
fn SameFile() -> i32 {
  match (g) {
    case .Neither => { return 0; }
    default => { return 1; }
  }
}

// A use in the same file loads the address of the constant in the same way.
fn SameFileConst() -> i32 {
  match (gc) {
    case .Neither => { return 0; }
    default => { return 1; }
  }
}

// --- imported_global.carbon

library "[[@TEST_NAME]]";

import library "plib";

// Loads the address of the object from the binding in the other file.
fn F() -> i32 {
  match (g) {
    case .Neither => { return 0; }
    default => { return 1; }
  }
}

// --- imported_global_constant.carbon

library "[[@TEST_NAME]]";

import library "plib";

// `gc` is imported as a constant, so there is no external `_Cgc.Main`.
fn G() -> i32 {
  match (gc) {
    case .Neither => { return 0; }
    default => { return 1; }
  }
}

// --- pt.carbon

library "[[@TEST_NAME]]";

class Pt {
  var x: i32;
  var y: i32;
}

fn MakePt() -> Pt { return {.x = 30, .y = 40}; }

// The same for a class that is not a choice.
let origin: Pt = MakePt();

fn SameFileX() -> i32 { return origin.x; }

// --- import_pt.carbon

library "[[@TEST_NAME]]";

import library "pt";

fn ReadX() -> i32 { return origin.x; }

// --- pair.carbon

library "[[@TEST_NAME]]";

fn MakePair() -> (i32, i32) { return (50, 60); }

// The value of a tuple holds the values of its elements and not the object, but
// it is stored in the same way.
let t: (i32, i32) = MakePair();

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'plib.carbon'
// CHECK:STDOUT: source_filename = "plib.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @P.val.859 = internal constant <{ <{ i1, [7 x i8] }>, [16 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [16 x i8] zeroinitializer }>
// CHECK:STDOUT: @_Cgc.Main = constant ptr @P.val.859.gc
// CHECK:STDOUT: @P.val.859.gc = internal constant <{ <{ i1, [7 x i8] }>, [16 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [16 x i8] zeroinitializer }>
// CHECK:STDOUT: @_Cg.Main = constant ptr @global_init.loc12_29.1.temp
// CHECK:STDOUT: @global_init.loc12_29.1.temp = internal global <{ <{ i1, [7 x i8] }>, [16 x i8] }> zeroinitializer, align 8
// CHECK:STDOUT: @P.val.e27.loc4_19.7 = internal constant <{ <{ i1, [7 x i8] }>, [16 x i8] }> zeroinitializer
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeRuntime.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [16 x i8] }>) %return) #0 !dbg !14 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CBoth.P.Main.91c23f20d9f8e694(ptr %return, i64 1, i64 2), !dbg !17
// CHECK:STDOUT:   ret void, !dbg !20
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CSameFile.Main() #0 !dbg !21 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %g.global_ref = load ptr, ptr @_Cg.Main, align 8, !dbg !24
// CHECK:STDOUT:   %.loc20_19.3.discriminant = getelementptr inbounds nuw i8, ptr %g.global_ref, i64 0, !dbg !25
// CHECK:STDOUT:   %.loc20_19.4 = load i8, ptr %.loc20_19.3.discriminant, align 1, !dbg !25
// CHECK:STDOUT:   %.loc20_19.41 = trunc i8 %.loc20_19.4 to i1, !dbg !25
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc20_19.41, !dbg !25
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %match.case.then, label %match.case.else, !dbg !25
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 0, !dbg !26
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 1, !dbg !27
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CSameFileConst.Main() #0 !dbg !28 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %gc.global_ref = load ptr, ptr @_Cgc.Main, align 8, !dbg !31
// CHECK:STDOUT:   %.loc28_19.3.discriminant = getelementptr inbounds nuw i8, ptr %gc.global_ref, i64 0, !dbg !32
// CHECK:STDOUT:   %.loc28_19.4 = load i8, ptr %.loc28_19.3.discriminant, align 1, !dbg !32
// CHECK:STDOUT:   %.loc28_19.41 = trunc i8 %.loc28_19.4 to i1, !dbg !32
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc28_19.41, !dbg !32
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %match.case.then, label %match.case.else, !dbg !32
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 0, !dbg !33
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 1, !dbg !34
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBoth.P.Main.91c23f20d9f8e694(ptr sret(<{ <{ i1, [7 x i8] }>, [16 x i8] }>) %return, i64 %_, i64 %_1) #0 !dbg !41 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc4_19.1.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !44
// CHECK:STDOUT:   %.loc4_19.4.payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !44
// CHECK:STDOUT:   %.loc4_19.5.Both = getelementptr inbounds nuw i8, ptr %.loc4_19.4.payload, i64 0, !dbg !44
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @P.val.e27.loc4_19.7, i64 24, i1 false), !dbg !44
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc4_19.5.Both, i64 0, !dbg !45
// CHECK:STDOUT:   store i64 %_, ptr %tuple.elem0.tuple.elem, align 8, !dbg !45
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc4_19.5.Both, i64 8, !dbg !45
// CHECK:STDOUT:   store i64 %_1, ptr %tuple.elem1.tuple.elem, align 8, !dbg !45
// CHECK:STDOUT:   ret void, !dbg !44
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !37 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMakeRuntime.Main(ptr @global_init.loc12_29.1.temp), !dbg !38
// CHECK:STDOUT:   ret void, !dbg !40
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @global_init.loc12_29.1.temp, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "plib.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!8}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = distinct !DISubprogram(name: "MakeRuntime", linkageName: "_CMakeRuntime.Main", scope: null, file: !4, line: 9, type: !11, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !17 = !DILocation(line: 9, column: 37, scope: !14)
// CHECK:STDOUT: !18 = !{!9, !7, !7}
// CHECK:STDOUT: !19 = !DISubroutineType(types: !18)
// CHECK:STDOUT: !20 = !DILocation(line: 9, column: 30, scope: !14)
// CHECK:STDOUT: !21 = distinct !DISubprogram(name: "SameFile", linkageName: "_CSameFile.Main", scope: null, file: !4, line: 18, type: !13, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !24 = !DILocation(line: 19, column: 10, scope: !21)
// CHECK:STDOUT: !25 = !DILocation(line: 20, column: 5, scope: !21)
// CHECK:STDOUT: !26 = !DILocation(line: 20, column: 24, scope: !21)
// CHECK:STDOUT: !27 = !DILocation(line: 21, column: 18, scope: !21)
// CHECK:STDOUT: !28 = distinct !DISubprogram(name: "SameFileConst", linkageName: "_CSameFileConst.Main", scope: null, file: !4, line: 26, type: !13, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !31 = !DILocation(line: 27, column: 10, scope: !28)
// CHECK:STDOUT: !32 = !DILocation(line: 28, column: 5, scope: !28)
// CHECK:STDOUT: !33 = !DILocation(line: 28, column: 24, scope: !28)
// CHECK:STDOUT: !34 = !DILocation(line: 29, column: 18, scope: !28)
// CHECK:STDOUT: !35 = !{null}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !4, type: !36, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !38 = !DILocation(line: 12, column: 17, scope: !37)
// CHECK:STDOUT: !40 = !DILocation(line: 0, scope: !37)
// CHECK:STDOUT: !41 = distinct !DISubprogram(name: "Both", linkageName: "_CBoth.P.Main.91c23f20d9f8e694", scope: null, file: !4, line: 4, type: !19, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !46)
// CHECK:STDOUT: !42 = !DILocalVariable(arg: 1, scope: !41, type: !7)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 2, scope: !41, type: !7)
// CHECK:STDOUT: !44 = !DILocation(line: 4, column: 1, scope: !41)
// CHECK:STDOUT: !45 = !DILocation(line: 5, column: 19, scope: !41)
// CHECK:STDOUT: !46 = !{!42, !43}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'imported_global.carbon'
// CHECK:STDOUT: source_filename = "imported_global.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @P.val.859 = internal constant <{ <{ i1, [7 x i8] }>, [16 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [16 x i8] zeroinitializer }>
// CHECK:STDOUT: @const = internal constant <{ <{ i1, [7 x i8] }>, [16 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [16 x i8] zeroinitializer }>
// CHECK:STDOUT: @_Cg.Main = external global ptr
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CF.Main() #0 !dbg !49 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %g.global_ref = load ptr, ptr @_Cg.Main, align 8, !dbg !52
// CHECK:STDOUT:   %.loc9_19.3.discriminant = getelementptr inbounds nuw i8, ptr %g.global_ref, i64 0, !dbg !53
// CHECK:STDOUT:   %.loc9_19.4 = load i8, ptr %.loc9_19.3.discriminant, align 1, !dbg !53
// CHECK:STDOUT:   %.loc9_19.41 = trunc i8 %.loc9_19.4 to i1, !dbg !53
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc9_19.41, !dbg !53
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %match.case.then, label %match.case.else, !dbg !53
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 0, !dbg !54
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 1, !dbg !55
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakeRuntime.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [16 x i8] }>))
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CSameFile.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CSameFileConst.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!48}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !8 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !12 = !{!8}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !47 = !DIFile(filename: "imported_global.carbon", directory: "")
// CHECK:STDOUT: !48 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !47, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !49 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !47, line: 7, type: !13, spFlags: DISPFlagDefinition, unit: !48)
// CHECK:STDOUT: !52 = !DILocation(line: 8, column: 10, scope: !49)
// CHECK:STDOUT: !53 = !DILocation(line: 9, column: 5, scope: !49)
// CHECK:STDOUT: !54 = !DILocation(line: 9, column: 24, scope: !49)
// CHECK:STDOUT: !55 = !DILocation(line: 10, column: 18, scope: !49)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'imported_global_constant.carbon'
// CHECK:STDOUT: source_filename = "imported_global_constant.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @P.val.859 = internal constant <{ <{ i1, [7 x i8] }>, [16 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [16 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CG.Main() #0 !dbg !58 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   br i1 true, label %match.case.then, label %match.case.else, !dbg !61
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 0, !dbg !62
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 1, !dbg !63
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!57}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !8 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !12 = !{!8}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !56 = !DIFile(filename: "imported_global_constant.carbon", directory: "")
// CHECK:STDOUT: !57 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !56, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main", scope: null, file: !56, line: 7, type: !13, spFlags: DISPFlagDefinition, unit: !57)
// CHECK:STDOUT: !61 = !DILocation(line: 9, column: 5, scope: !58)
// CHECK:STDOUT: !62 = !DILocation(line: 9, column: 24, scope: !58)
// CHECK:STDOUT: !63 = !DILocation(line: 10, column: 18, scope: !58)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'pt.carbon'
// CHECK:STDOUT: source_filename = "pt.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Pt.val.loc9_46 = internal constant { i32, i32 } { i32 30, i32 40 }
// CHECK:STDOUT: @_Corigin.Main = constant ptr @global_init.loc12_25.1.temp
// CHECK:STDOUT: @global_init.loc12_25.1.temp = internal global { i32, i32 } zeroinitializer, align 4
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakePt.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !66 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_45.3.x = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !69
// CHECK:STDOUT:   %.loc9_45.6.y = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !69
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Pt.val.loc9_46, i64 8, i1 false), !dbg !70
// CHECK:STDOUT:   ret void, !dbg !70
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CSameFileX.Main() #0 !dbg !71 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %origin.global_ref = load ptr, ptr @_Corigin.Main, align 8, !dbg !74
// CHECK:STDOUT:   %.loc14_38.1.x = getelementptr inbounds nuw i8, ptr %origin.global_ref, i64 0, !dbg !74
// CHECK:STDOUT:   %.loc14_38.2 = load i32, ptr %.loc14_38.1.x, align 4, !dbg !74
// CHECK:STDOUT:   ret i32 %.loc14_38.2, !dbg !75
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !76 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMakePt.Main(ptr @global_init.loc12_25.1.temp), !dbg !77
// CHECK:STDOUT:   ret void, !dbg !79
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @global_init.loc12_25.1.temp, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!65}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !8 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!8}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !35 = !{null}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !64 = !DIFile(filename: "pt.carbon", directory: "")
// CHECK:STDOUT: !65 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !64, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !66 = distinct !DISubprogram(name: "MakePt", linkageName: "_CMakePt.Main", scope: null, file: !64, line: 9, type: !11, spFlags: DISPFlagDefinition, unit: !65)
// CHECK:STDOUT: !69 = !DILocation(line: 9, column: 28, scope: !66)
// CHECK:STDOUT: !70 = !DILocation(line: 9, column: 21, scope: !66)
// CHECK:STDOUT: !71 = distinct !DISubprogram(name: "SameFileX", linkageName: "_CSameFileX.Main", scope: null, file: !64, line: 14, type: !13, spFlags: DISPFlagDefinition, unit: !65)
// CHECK:STDOUT: !74 = !DILocation(line: 14, column: 32, scope: !71)
// CHECK:STDOUT: !75 = !DILocation(line: 14, column: 25, scope: !71)
// CHECK:STDOUT: !76 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !64, type: !36, spFlags: DISPFlagDefinition, unit: !65)
// CHECK:STDOUT: !77 = !DILocation(line: 12, column: 18, scope: !76)
// CHECK:STDOUT: !79 = !DILocation(line: 0, scope: !76)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'import_pt.carbon'
// CHECK:STDOUT: source_filename = "import_pt.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Corigin.Main = external global ptr
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadX.Main() #0 !dbg !82 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %origin.global_ref = load ptr, ptr @_Corigin.Main, align 8, !dbg !85
// CHECK:STDOUT:   %.loc6_34.1.x = getelementptr inbounds nuw i8, ptr %origin.global_ref, i64 0, !dbg !85
// CHECK:STDOUT:   %.loc6_34.2 = load i32, ptr %.loc6_34.1.x, align 4, !dbg !85
// CHECK:STDOUT:   ret i32 %.loc6_34.2, !dbg !86
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakePt.Main(ptr sret({ i32, i32 }))
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CSameFileX.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!81}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !8 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !12 = !{!8}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !80 = !DIFile(filename: "import_pt.carbon", directory: "")
// CHECK:STDOUT: !81 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !80, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !82 = distinct !DISubprogram(name: "ReadX", linkageName: "_CReadX.Main", scope: null, file: !80, line: 6, type: !13, spFlags: DISPFlagDefinition, unit: !81)
// CHECK:STDOUT: !85 = !DILocation(line: 6, column: 28, scope: !82)
// CHECK:STDOUT: !86 = !DILocation(line: 6, column: 21, scope: !82)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'pair.carbon'
// CHECK:STDOUT: source_filename = "pair.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @tuple.30c.loc4_46 = internal constant { i32, i32 } { i32 50, i32 60 }
// CHECK:STDOUT: @global_init.loc8_30.1.temp = internal global { i32, i32 } zeroinitializer, align 4
// CHECK:STDOUT: @global_init.tuple = internal global { i32, i32 } zeroinitializer, align 4
// CHECK:STDOUT: @_Ct.Main = constant ptr @global_init.tuple
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakePair.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !89 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !92
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !92
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @tuple.30c.loc4_46, i64 8, i1 false), !dbg !93
// CHECK:STDOUT:   ret void, !dbg !93
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !94 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMakePair.Main(ptr @global_init.loc8_30.1.temp), !dbg !95
// CHECK:STDOUT:   %.loc8_30.3 = load i32, ptr @global_init.loc8_30.1.temp, align 4, !dbg !95
// CHECK:STDOUT:   %.loc8_30.4 = load i32, ptr getelementptr inbounds nuw (i8, ptr @global_init.loc8_30.1.temp, i64 4), align 4, !dbg !95
// CHECK:STDOUT:   store i32 %.loc8_30.3, ptr @global_init.tuple, align 4, !dbg !95
// CHECK:STDOUT:   store i32 %.loc8_30.4, ptr getelementptr inbounds nuw (i8, ptr @global_init.tuple, i64 4), align 4, !dbg !95
// CHECK:STDOUT:   ret void, !dbg !97
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @global_init.tuple, { 1, 2, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!88}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !35 = !{null}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !87 = !DIFile(filename: "pair.carbon", directory: "")
// CHECK:STDOUT: !88 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !87, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !89 = distinct !DISubprogram(name: "MakePair", linkageName: "_CMakePair.Main", scope: null, file: !87, line: 4, type: !11, spFlags: DISPFlagDefinition, unit: !88)
// CHECK:STDOUT: !92 = !DILocation(line: 4, column: 38, scope: !89)
// CHECK:STDOUT: !93 = !DILocation(line: 4, column: 31, scope: !89)
// CHECK:STDOUT: !94 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !87, type: !36, spFlags: DISPFlagDefinition, unit: !88)
// CHECK:STDOUT: !95 = !DILocation(line: 8, column: 21, scope: !94)
// CHECK:STDOUT: !97 = !DILocation(line: 0, scope: !94)
// CHECK:STDOUT:
