// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/let/global.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/let/global.carbon

// --- empty_class.carbon
library "[[@TEST_NAME]]";

class C {}

let c: C = {};

fn Sink(_: C);

fn F() {
  Sink(c);
}

// --- copy_and_runtime_init.carbon
library "[[@TEST_NAME]]";

fn MakeInt() -> i32;

let a: i32 = 0;
let b: i32 = MakeInt();

fn ReadA() -> i32 { return a; }
fn ReadPackageA() -> i32 { return package.a; }
fn ReadB() -> i32 { return b; }

// --- pointer_and_empty_repr.carbon
library "[[@TEST_NAME]]";

class Pair {
  var x: i32;
  var y: i32;
}

fn MakePair() -> Pair;

let p: Pair = MakePair();
let u: () = ();

fn ReadPairX() -> i32 { return p.x; }
fn ReadUnit() -> () { return u; }

// --- ref_and_class_scope.carbon
library "[[@TEST_NAME]]";

var backing: i32 = 10;
fn GetPtr() -> i32*;

let ref r_const: i32 = backing;
let ref r_runtime: i32 = *GetPtr();

class Holder {
  let k: i32 = 42;
  fn Inside() -> i32 { return k; }
}

fn ReadRefs() -> i32 {
  let _: i32 = r_const;
  return r_runtime;
}

fn ReadHolderOutside() -> i32 {
  return Holder.k;
}

// --- for_in_local_fn.carbon
library "[[@TEST_NAME]]";

let n: i32 = fn () -> i32 {
  var a: array(i32, 3) = (1, 2, 3);
  var j: i32 = 0;
  // `i` is not a global `let`.
  for (i: i32 in a) {
    j += i;
  }
  return j;
}();

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'empty_class.carbon'
// CHECK:STDOUT: source_filename = "empty_class.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val = internal constant <{ [1 x i8] }> zeroinitializer
// CHECK:STDOUT: @_Cc.Main = constant ptr @C.val.c
// CHECK:STDOUT: @C.val.c = internal constant <{ [1 x i8] }> zeroinitializer
// CHECK:STDOUT: @global_init.loc5_13.2.temp = internal global <{ [1 x i8] }> zeroinitializer, align 1
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CSink.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CF.Main() #0 !dbg !11 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %c.global_ref = load ptr, ptr @_Cc.Main, align 8, !dbg !12
// CHECK:STDOUT:   call void @_CSink.Main(ptr %c.global_ref), !dbg !13
// CHECK:STDOUT:   ret void, !dbg !14
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !15 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 @global_init.loc5_13.2.temp, ptr align 1 @C.val.c, i64 0, i1 false), !dbg !16
// CHECK:STDOUT:   ret void, !dbg !17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "empty_class.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !9 = !{null}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !4, line: 9, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !12 = !DILocation(line: 10, column: 8, scope: !11)
// CHECK:STDOUT: !13 = !DILocation(line: 10, column: 3, scope: !11)
// CHECK:STDOUT: !14 = !DILocation(line: 9, column: 1, scope: !11)
// CHECK:STDOUT: !15 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !4, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !16 = !DILocation(line: 5, column: 12, scope: !15)
// CHECK:STDOUT: !17 = !DILocation(line: 0, scope: !15)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'copy_and_runtime_init.carbon'
// CHECK:STDOUT: source_filename = "copy_and_runtime_init.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Ca.Main = constant i32 0
// CHECK:STDOUT: @_Cb.Main = global i32 0
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CMakeInt.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadA.Main() #0 !dbg !23 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.global_ref = load i32, ptr @_Ca.Main, align 4, !dbg !26
// CHECK:STDOUT:   ret i32 %a.global_ref, !dbg !27
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadPackageA.Main() #0 !dbg !28 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.global_ref = load i32, ptr @_Ca.Main, align 4, !dbg !31
// CHECK:STDOUT:   ret i32 %a.global_ref, !dbg !32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadB.Main() #0 !dbg !33 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.global_ref = load i32, ptr @_Cb.Main, align 4, !dbg !36
// CHECK:STDOUT:   ret i32 %b.global_ref, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !38 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %MakeInt.call = call i32 @_CMakeInt.Main(), !dbg !39
// CHECK:STDOUT:   store i32 %MakeInt.call, ptr @_Cb.Main, align 4, !dbg !40
// CHECK:STDOUT:   ret void, !dbg !41
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!19}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !9 = !{null}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !18 = !DIFile(filename: "copy_and_runtime_init.carbon", directory: "")
// CHECK:STDOUT: !19 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !18, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !20 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !21 = !{!20}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !23 = distinct !DISubprogram(name: "ReadA", linkageName: "_CReadA.Main", scope: null, file: !18, line: 8, type: !22, spFlags: DISPFlagDefinition, unit: !19)
// CHECK:STDOUT: !26 = !DILocation(line: 8, column: 28, scope: !23)
// CHECK:STDOUT: !27 = !DILocation(line: 8, column: 21, scope: !23)
// CHECK:STDOUT: !28 = distinct !DISubprogram(name: "ReadPackageA", linkageName: "_CReadPackageA.Main", scope: null, file: !18, line: 9, type: !22, spFlags: DISPFlagDefinition, unit: !19)
// CHECK:STDOUT: !31 = !DILocation(line: 9, column: 35, scope: !28)
// CHECK:STDOUT: !32 = !DILocation(line: 9, column: 28, scope: !28)
// CHECK:STDOUT: !33 = distinct !DISubprogram(name: "ReadB", linkageName: "_CReadB.Main", scope: null, file: !18, line: 10, type: !22, spFlags: DISPFlagDefinition, unit: !19)
// CHECK:STDOUT: !36 = !DILocation(line: 10, column: 28, scope: !33)
// CHECK:STDOUT: !37 = !DILocation(line: 10, column: 21, scope: !33)
// CHECK:STDOUT: !38 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !18, type: !10, spFlags: DISPFlagDefinition, unit: !19)
// CHECK:STDOUT: !39 = !DILocation(line: 6, column: 14, scope: !38)
// CHECK:STDOUT: !40 = !DILocation(line: 6, column: 5, scope: !38)
// CHECK:STDOUT: !41 = !DILocation(line: 0, scope: !38)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'pointer_and_empty_repr.carbon'
// CHECK:STDOUT: source_filename = "pointer_and_empty_repr.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Cp.Main = constant ptr @global_init.loc10_24.1.temp
// CHECK:STDOUT: @global_init.loc10_24.1.temp = internal global { i32, i32 } zeroinitializer, align 4
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakePair.Main(ptr sret({ i32, i32 }))
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadPairX.Main() #0 !dbg !46 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %p.global_ref = load ptr, ptr @_Cp.Main, align 8, !dbg !49
// CHECK:STDOUT:   %.loc13_33.1.x = getelementptr inbounds nuw i8, ptr %p.global_ref, i64 0, !dbg !49
// CHECK:STDOUT:   %.loc13_33.2 = load i32, ptr %.loc13_33.1.x, align 4, !dbg !49
// CHECK:STDOUT:   ret i32 %.loc13_33.2, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CReadUnit.Main() #0 !dbg !51 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !55
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !56 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMakePair.Main(ptr @global_init.loc10_24.1.temp), !dbg !57
// CHECK:STDOUT:   ret void, !dbg !59
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @global_init.loc10_24.1.temp, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!43}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !9 = !{null}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !20 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !21 = !{!20}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !42 = !DIFile(filename: "pointer_and_empty_repr.carbon", directory: "")
// CHECK:STDOUT: !43 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !42, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !46 = distinct !DISubprogram(name: "ReadPairX", linkageName: "_CReadPairX.Main", scope: null, file: !42, line: 13, type: !22, spFlags: DISPFlagDefinition, unit: !43)
// CHECK:STDOUT: !49 = !DILocation(line: 13, column: 32, scope: !46)
// CHECK:STDOUT: !50 = !DILocation(line: 13, column: 25, scope: !46)
// CHECK:STDOUT: !51 = distinct !DISubprogram(name: "ReadUnit", linkageName: "_CReadUnit.Main", scope: null, file: !42, line: 14, type: !10, spFlags: DISPFlagDefinition, unit: !43)
// CHECK:STDOUT: !55 = !DILocation(line: 14, column: 23, scope: !51)
// CHECK:STDOUT: !56 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !42, type: !10, spFlags: DISPFlagDefinition, unit: !43)
// CHECK:STDOUT: !57 = !DILocation(line: 10, column: 15, scope: !56)
// CHECK:STDOUT: !59 = !DILocation(line: 0, scope: !56)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'ref_and_class_scope.carbon'
// CHECK:STDOUT: source_filename = "ref_and_class_scope.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Cbacking.Main = global i32 0
// CHECK:STDOUT: @_Ck.Holder.Main = constant i32 42
// CHECK:STDOUT: @_Cr_runtime.Main = global ptr null
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @_CGetPtr.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CInside.Holder.Main() #0 !dbg !62 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %k.global_ref = load i32, ptr @_Ck.Holder.Main, align 4, !dbg !65
// CHECK:STDOUT:   ret i32 %k.global_ref, !dbg !66
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadRefs.Main() #0 !dbg !67 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc15 = load i32, ptr @_Cbacking.Main, align 4, !dbg !70
// CHECK:STDOUT:   %r_runtime.global_ref = load ptr, ptr @_Cr_runtime.Main, align 8, !dbg !73
// CHECK:STDOUT:   %.loc16 = load i32, ptr %r_runtime.global_ref, align 4, !dbg !73
// CHECK:STDOUT:   ret i32 %.loc16, !dbg !74
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadHolderOutside.Main() #0 !dbg !75 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %k.global_ref = load i32, ptr @_Ck.Holder.Main, align 4, !dbg !78
// CHECK:STDOUT:   ret i32 %k.global_ref, !dbg !79
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !80 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store i32 10, ptr @_Cbacking.Main, align 4, !dbg !81
// CHECK:STDOUT:   %GetPtr.call = call ptr @_CGetPtr.Main(), !dbg !82
// CHECK:STDOUT:   store ptr %GetPtr.call, ptr @_Cr_runtime.Main, align 8, !dbg !84
// CHECK:STDOUT:   ret void, !dbg !85
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!61}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !9 = !{null}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !20 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !21 = !{!20}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !60 = !DIFile(filename: "ref_and_class_scope.carbon", directory: "")
// CHECK:STDOUT: !61 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !60, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "Inside", linkageName: "_CInside.Holder.Main", scope: null, file: !60, line: 11, type: !22, spFlags: DISPFlagDefinition, unit: !61)
// CHECK:STDOUT: !65 = !DILocation(line: 11, column: 31, scope: !62)
// CHECK:STDOUT: !66 = !DILocation(line: 11, column: 24, scope: !62)
// CHECK:STDOUT: !67 = distinct !DISubprogram(name: "ReadRefs", linkageName: "_CReadRefs.Main", scope: null, file: !60, line: 14, type: !22, spFlags: DISPFlagDefinition, unit: !61)
// CHECK:STDOUT: !70 = !DILocation(line: 15, column: 16, scope: !67)
// CHECK:STDOUT: !73 = !DILocation(line: 16, column: 10, scope: !67)
// CHECK:STDOUT: !74 = !DILocation(line: 16, column: 3, scope: !67)
// CHECK:STDOUT: !75 = distinct !DISubprogram(name: "ReadHolderOutside", linkageName: "_CReadHolderOutside.Main", scope: null, file: !60, line: 19, type: !22, spFlags: DISPFlagDefinition, unit: !61)
// CHECK:STDOUT: !78 = !DILocation(line: 20, column: 10, scope: !75)
// CHECK:STDOUT: !79 = !DILocation(line: 20, column: 3, scope: !75)
// CHECK:STDOUT: !80 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !60, type: !10, spFlags: DISPFlagDefinition, unit: !61)
// CHECK:STDOUT: !81 = !DILocation(line: 3, column: 1, scope: !80)
// CHECK:STDOUT: !82 = !DILocation(line: 7, column: 27, scope: !80)
// CHECK:STDOUT: !84 = !DILocation(line: 7, column: 5, scope: !80)
// CHECK:STDOUT: !85 = !DILocation(line: 0, scope: !80)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'for_in_local_fn.carbon'
// CHECK:STDOUT: source_filename = "for_in_local_fn.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @array.loc4_3 = internal constant [3 x i32] [i32 1, i32 2, i32 3]
// CHECK:STDOUT: @_Cn.Main = global i32 0
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT: @const.anon = internal constant { ptr, i64 } { ptr @0, i64 57 }
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_Cfn:enclosed.ff6da5ab3ca8ad07"() #0 !dbg !88 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.var = alloca [3 x i32], align 4, !dbg !91
// CHECK:STDOUT:   %j.var = alloca i32, align 4, !dbg !94
// CHECK:STDOUT:   %var = alloca i32, align 4, !dbg !98
// CHECK:STDOUT:   %.loc7_19.1.temp = alloca { i32, i1 }, align 4, !dbg !98
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %a.var), !dbg !91
// CHECK:STDOUT:   %.loc4_34.3.array.index = getelementptr inbounds i8, ptr %a.var, i64 0, !dbg !92
// CHECK:STDOUT:   %.loc4_34.6.array.index = getelementptr inbounds i8, ptr %a.var, i64 4, !dbg !92
// CHECK:STDOUT:   %.loc4_34.9.array.index = getelementptr inbounds i8, ptr %a.var, i64 8, !dbg !92
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %a.var, ptr align 4 @array.loc4_3, i64 12, i1 false), !dbg !91
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %j.var), !dbg !94
// CHECK:STDOUT:   store i32 0, ptr %j.var, align 4, !dbg !94
// CHECK:STDOUT:   %Array.as.Iterate.impl.NewCursor.call = call i32 @"_CNewCursor.Array.bf8e1a1b849f0170.Core:Iterate.Core.5cda63495e73f9de"(ptr %a.var), !dbg !98
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %var), !dbg !98
// CHECK:STDOUT:   store i32 %Array.as.Iterate.impl.NewCursor.call, ptr %var, align 4, !dbg !98
// CHECK:STDOUT:   br label %for.next, !dbg !98
// CHECK:STDOUT:
// CHECK:STDOUT: for.next:                                         ; preds = %for.body, %entry
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc7_19.1.temp), !dbg !98
// CHECK:STDOUT:   call void @"_CNext.Array.bf8e1a1b849f0170.Core:Iterate.Core.5cda63495e73f9de"(ptr %.loc7_19.1.temp, ptr %a.var, ptr %var), !dbg !98
// CHECK:STDOUT:   %Optional.HasValue.call = call i1 @_CHasValue.Optional.Core.f8563adcc774905b(ptr %.loc7_19.1.temp), !dbg !98
// CHECK:STDOUT:   br i1 %Optional.HasValue.call, label %for.body, label %for.done, !dbg !98
// CHECK:STDOUT:
// CHECK:STDOUT: for.body:                                         ; preds = %for.next
// CHECK:STDOUT:   %Optional.Get.call = call i32 @_CGet.Optional.Core.f8563adcc774905b(ptr %.loc7_19.1.temp), !dbg !98
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.call = load i32, ptr %j.var, align 4, !dbg !105
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.call1 = add i32 %Int.as.AddAssignWith.impl.Op.call, %Optional.Get.call, !dbg !105
// CHECK:STDOUT:   store i32 %Int.as.AddAssignWith.impl.Op.call1, ptr %j.var, align 4, !dbg !105
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.79572ae6f5b35458(ptr %.loc7_19.1.temp), !dbg !98
// CHECK:STDOUT:   br label %for.next, !dbg !107
// CHECK:STDOUT:
// CHECK:STDOUT: for.done:                                         ; preds = %for.next
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.79572ae6f5b35458(ptr %.loc7_19.1.temp), !dbg !98
// CHECK:STDOUT:   %.loc10 = load i32, ptr %j.var, align 4, !dbg !108
// CHECK:STDOUT:   ret i32 %.loc10, !dbg !109
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.2701ac3aa487fd1a:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !110 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.42be89d9c04ada4f(ptr %self), !dbg !112
// CHECK:STDOUT:   ret void, !dbg !112
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CNewCursor.Array.bf8e1a1b849f0170.Core:Iterate.Core.5cda63495e73f9de"(ptr %self) #0 !dbg !120 {
// CHECK:STDOUT:   ret i32 0, !dbg !125
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CNext.Array.bf8e1a1b849f0170.Core:Iterate.Core.5cda63495e73f9de"(ptr sret({ i32, i1 }) %return, ptr %self, ptr %cursor) #0 !dbg !127 {
// CHECK:STDOUT:   %1 = load i32, ptr %cursor, align 4, !dbg !134
// CHECK:STDOUT:   %2 = icmp slt i32 %1, 3, !dbg !134
// CHECK:STDOUT:   br i1 %2, label %3, label %8, !dbg !135
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   call void @"_COp.Int.e1be0ef58f3b95bf.Core:Inc.Core.be1e879c1ad406d8"(ptr %cursor), !dbg !137
// CHECK:STDOUT:   %4 = load i32, ptr %cursor, align 4, !dbg !141
// CHECK:STDOUT:   %5 = sub i32 %4, 1, !dbg !141
// CHECK:STDOUT:   %6 = sext i32 %5 to i64, !dbg !140
// CHECK:STDOUT:   %array.index = getelementptr inbounds [4 x i8], ptr %self, i64 %6, !dbg !140
// CHECK:STDOUT:   %7 = load i32, ptr %array.index, align 4, !dbg !140
// CHECK:STDOUT:   call void @_CSome.Optional.Core.f8563adcc774905b(ptr %return, i32 %7), !dbg !142
// CHECK:STDOUT:   ret void, !dbg !145
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %0
// CHECK:STDOUT:   call void @_CNone.Optional.Core.f8563adcc774905b(ptr %return), !dbg !146
// CHECK:STDOUT:   ret void, !dbg !147
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CHasValue.Optional.Core.f8563adcc774905b(ptr %self) #0 !dbg !152 {
// CHECK:STDOUT:   %1 = call i1 @"_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.7b5eb80c7fea177d"(ptr %self), !dbg !158
// CHECK:STDOUT:   ret i1 %1, !dbg !159
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Optional.Core.f8563adcc774905b(ptr %self) #0 !dbg !161 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.f8563adcc774905b(ptr %self), !dbg !166
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !167
// CHECK:STDOUT:   br i1 %2, label %3, label %5, !dbg !168
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !169
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !169
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !169
// CHECK:STDOUT:   %4 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !169
// CHECK:STDOUT:   call void @abort(), !dbg !169
// CHECK:STDOUT:   br label %5, !dbg !170
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %3, %0
// CHECK:STDOUT:   %6 = call i32 @"_CGet.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.7b5eb80c7fea177d"(ptr %self), !dbg !172
// CHECK:STDOUT:   ret i32 %6, !dbg !173
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.79572ae6f5b35458(ptr %t) #0 !dbg !176 {
// CHECK:STDOUT:   call void @"_COp.2701ac3aa487fd1a:core.SubobjectDestroy.Core"(ptr %t), !dbg !180
// CHECK:STDOUT:   ret void, !dbg !181
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.42be89d9c04ada4f(ptr %t) #0 !dbg !183 {
// CHECK:STDOUT:   call void @"_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.7b5eb80c7fea177d"(ptr %t), !dbg !186
// CHECK:STDOUT:   ret void, !dbg !188
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !114 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %fn.call = call i32 @"_Cfn:enclosed.ff6da5ab3ca8ad07"(), !dbg !115
// CHECK:STDOUT:   store i32 %fn.call, ptr @_Cn.Main, align 4, !dbg !116
// CHECK:STDOUT:   ret void, !dbg !117
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.Int.e1be0ef58f3b95bf.Core:Inc.Core.be1e879c1ad406d8"(ptr %self) #0 !dbg !191 {
// CHECK:STDOUT:   call void @"_COp:thunk:AddAssignWith.be8923d8bf94dd2c.Core:Int.e1be0ef58f3b95bf.Core:AddAssignWith.c0162510fe42c563.Core.0c3b49f69866960a"(ptr %self, i32 1), !dbg !194
// CHECK:STDOUT:   ret void, !dbg !197
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSome.Optional.Core.f8563adcc774905b(ptr sret({ i32, i1 }) %return, i32 %value) #0 !dbg !199 {
// CHECK:STDOUT:   call void @"_CSome.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.7b5eb80c7fea177d"(ptr %return, i32 %value), !dbg !204
// CHECK:STDOUT:   ret void, !dbg !205
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CNone.Optional.Core.f8563adcc774905b(ptr sret({ i32, i1 }) %return) #0 !dbg !207 {
// CHECK:STDOUT:   call void @"_CNone.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.7b5eb80c7fea177d"(ptr %return), !dbg !210
// CHECK:STDOUT:   ret void, !dbg !211
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.7b5eb80c7fea177d"(ptr %value) #0 !dbg !212 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %value, i64 4, !dbg !217
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !217
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !217
// CHECK:STDOUT:   ret i1 %2, !dbg !218
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noreturn
// CHECK:STDOUT: declare void @abort() #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CGet.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.7b5eb80c7fea177d"(ptr %value) #0 !dbg !220 {
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw i8, ptr %value, i64 0, !dbg !225
// CHECK:STDOUT:   %1 = load i32, ptr %value1, align 4, !dbg !225
// CHECK:STDOUT:   ret i32 %1, !dbg !226
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.7b5eb80c7fea177d"(ptr %self) #0 !dbg !228 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !231
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !231
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !231
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !232
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !233
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %value), !dbg !235
// CHECK:STDOUT:   br label %4, !dbg !236
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %3, %0
// CHECK:STDOUT:   ret void, !dbg !237
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp:thunk:AddAssignWith.be8923d8bf94dd2c.Core:Int.e1be0ef58f3b95bf.Core:AddAssignWith.c0162510fe42c563.Core.0c3b49f69866960a"(ptr %self, i32 %other) #3 !dbg !239 {
// CHECK:STDOUT:   %1 = call i32 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.63bd6fc28158f701"(i32 %other), !dbg !243
// CHECK:STDOUT:   %2 = load i32, ptr %self, align 4, !dbg !243
// CHECK:STDOUT:   %3 = add i32 %2, %1, !dbg !243
// CHECK:STDOUT:   store i32 %3, ptr %self, align 4, !dbg !243
// CHECK:STDOUT:   ret void, !dbg !243
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CSome.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.7b5eb80c7fea177d"(ptr sret({ i32, i1 }) %return, i32 %self) #0 !dbg !247 {
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !256
// CHECK:STDOUT:   store i32 %self, ptr %value, align 4, !dbg !256
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !258
// CHECK:STDOUT:   store i8 1, ptr %has_value, align 1, !dbg !258
// CHECK:STDOUT:   ret void, !dbg !259
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CNone.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.7b5eb80c7fea177d"(ptr sret({ i32, i1 }) %return) #0 !dbg !261 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !268
// CHECK:STDOUT:   store i8 0, ptr %has_value, align 1, !dbg !268
// CHECK:STDOUT:   ret void, !dbg !269
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %t) #0 !dbg !270 {
// CHECK:STDOUT:   ret void, !dbg !275
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.63bd6fc28158f701"(i32 %self) #0 !dbg !277 {
// CHECK:STDOUT:   %1 = call i32 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self), !dbg !282
// CHECK:STDOUT:   ret i32 %1, !dbg !284
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self) #0 !dbg !286 {
// CHECK:STDOUT:   ret i32 %self, !dbg !292
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.79572ae6f5b35458, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #2 = { noreturn }
// CHECK:STDOUT: attributes #3 = { alwaysinline nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!87}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !7 = !{null, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = !{null}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !20 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !21 = !{!20}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !44 = !{!6}
// CHECK:STDOUT: !45 = !DISubroutineType(types: !44)
// CHECK:STDOUT: !86 = !DIFile(filename: "for_in_local_fn.carbon", directory: "")
// CHECK:STDOUT: !87 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !86, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !88 = distinct !DISubprogram(linkageName: "_Cfn:enclosed.ff6da5ab3ca8ad07", scope: null, file: !86, line: 3, type: !22, spFlags: DISPFlagDefinition, unit: !87)
// CHECK:STDOUT: !91 = !DILocation(line: 4, column: 3, scope: !88)
// CHECK:STDOUT: !92 = !DILocation(line: 4, column: 26, scope: !88)
// CHECK:STDOUT: !94 = !DILocation(line: 5, column: 3, scope: !88)
// CHECK:STDOUT: !98 = !DILocation(line: 7, column: 7, scope: !88)
// CHECK:STDOUT: !99 = !{!20, !6}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !101 = !{!6, !6, !20}
// CHECK:STDOUT: !102 = !DISubroutineType(types: !101)
// CHECK:STDOUT: !103 = !{!6, !6}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !105 = !DILocation(line: 8, column: 5, scope: !88)
// CHECK:STDOUT: !107 = !DILocation(line: 7, column: 3, scope: !88)
// CHECK:STDOUT: !108 = !DILocation(line: 10, column: 10, scope: !88)
// CHECK:STDOUT: !109 = !DILocation(line: 10, column: 3, scope: !88)
// CHECK:STDOUT: !110 = distinct !DISubprogram(name: "Op", linkageName: "_COp.2701ac3aa487fd1a:core.SubobjectDestroy.Core", scope: null, file: !86, line: 7, type: !8, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !113)
// CHECK:STDOUT: !111 = !DILocalVariable(arg: 1, scope: !110, type: !6)
// CHECK:STDOUT: !112 = !DILocation(line: 7, column: 7, scope: !110)
// CHECK:STDOUT: !113 = !{!111}
// CHECK:STDOUT: !114 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !86, type: !10, spFlags: DISPFlagDefinition, unit: !87)
// CHECK:STDOUT: !115 = !DILocation(line: 3, column: 14, scope: !114)
// CHECK:STDOUT: !116 = !DILocation(line: 3, column: 5, scope: !114)
// CHECK:STDOUT: !117 = !DILocation(line: 0, scope: !114)
// CHECK:STDOUT: !119 = !DIFile(filename: "{{.*}}/prelude/iterate.carbon", directory: "")
// CHECK:STDOUT: !120 = distinct !DISubprogram(name: "NewCursor", linkageName: "_CNewCursor.Array.bf8e1a1b849f0170.Core:Iterate.Core.5cda63495e73f9de", scope: null, file: !119, line: 29, type: !100, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !126)
// CHECK:STDOUT: !121 = !DILocalVariable(arg: 1, scope: !120, type: !6)
// CHECK:STDOUT: !125 = !DILocation(line: 29, column: 38, scope: !120)
// CHECK:STDOUT: !126 = !{!121}
// CHECK:STDOUT: !127 = distinct !DISubprogram(name: "Next", linkageName: "_CNext.Array.bf8e1a1b849f0170.Core:Iterate.Core.5cda63495e73f9de", scope: null, file: !119, line: 30, type: !102, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !148)
// CHECK:STDOUT: !128 = !DILocalVariable(arg: 1, scope: !127, type: !6)
// CHECK:STDOUT: !129 = !DILocalVariable(arg: 2, scope: !127, type: !20)
// CHECK:STDOUT: !134 = !DILocation(line: 31, column: 9, scope: !127)
// CHECK:STDOUT: !135 = !DILocation(line: 31, column: 8, scope: !127)
// CHECK:STDOUT: !137 = !DILocation(line: 32, column: 7, scope: !127)
// CHECK:STDOUT: !138 = !{null, !20}
// CHECK:STDOUT: !139 = !DISubroutineType(types: !138)
// CHECK:STDOUT: !140 = !DILocation(line: 33, column: 31, scope: !127)
// CHECK:STDOUT: !141 = !DILocation(line: 33, column: 36, scope: !127)
// CHECK:STDOUT: !142 = !DILocation(line: 33, column: 14, scope: !127)
// CHECK:STDOUT: !143 = !{!6, !20}
// CHECK:STDOUT: !144 = !DISubroutineType(types: !143)
// CHECK:STDOUT: !145 = !DILocation(line: 33, column: 7, scope: !127)
// CHECK:STDOUT: !146 = !DILocation(line: 35, column: 14, scope: !127)
// CHECK:STDOUT: !147 = !DILocation(line: 35, column: 7, scope: !127)
// CHECK:STDOUT: !148 = !{!128, !129}
// CHECK:STDOUT: !151 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !152 = distinct !DISubprogram(name: "HasValue", linkageName: "_CHasValue.Optional.Core.f8563adcc774905b", scope: null, file: !151, line: 37, type: !104, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !160)
// CHECK:STDOUT: !153 = !DILocalVariable(arg: 1, scope: !152, type: !6)
// CHECK:STDOUT: !158 = !DILocation(line: 38, column: 12, scope: !152)
// CHECK:STDOUT: !159 = !DILocation(line: 38, column: 5, scope: !152)
// CHECK:STDOUT: !160 = !{!153}
// CHECK:STDOUT: !161 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Optional.Core.f8563adcc774905b", scope: null, file: !151, line: 40, type: !100, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !174)
// CHECK:STDOUT: !162 = !DILocalVariable(arg: 1, scope: !161, type: !6)
// CHECK:STDOUT: !166 = !DILocation(line: 370, column: 11, scope: !161)
// CHECK:STDOUT: !167 = !DILocation(line: 370, column: 7, scope: !161)
// CHECK:STDOUT: !168 = !DILocation(line: 370, column: 6, scope: !161)
// CHECK:STDOUT: !169 = !DILocation(line: 371, column: 5, scope: !161)
// CHECK:STDOUT: !170 = !DILocation(line: 370, column: 3, scope: !161)
// CHECK:STDOUT: !172 = !DILocation(line: 373, column: 10, scope: !161)
// CHECK:STDOUT: !173 = !DILocation(line: 373, column: 3, scope: !161)
// CHECK:STDOUT: !174 = !{!162}
// CHECK:STDOUT: !175 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !176 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.79572ae6f5b35458", scope: null, file: !175, line: 32, type: !8, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !182)
// CHECK:STDOUT: !177 = !DILocalVariable(arg: 1, scope: !176, type: !6)
// CHECK:STDOUT: !180 = !DILocation(line: 34, column: 5, scope: !176)
// CHECK:STDOUT: !181 = !DILocation(line: 32, column: 1, scope: !176)
// CHECK:STDOUT: !182 = !{!177}
// CHECK:STDOUT: !183 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.42be89d9c04ada4f", scope: null, file: !175, line: 32, type: !8, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !189)
// CHECK:STDOUT: !184 = !DILocalVariable(arg: 1, scope: !183, type: !6)
// CHECK:STDOUT: !186 = !DILocation(line: 33, column: 5, scope: !183)
// CHECK:STDOUT: !188 = !DILocation(line: 32, column: 1, scope: !183)
// CHECK:STDOUT: !189 = !{!184}
// CHECK:STDOUT: !190 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !191 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Int.e1be0ef58f3b95bf.Core:Inc.Core.be1e879c1ad406d8", scope: null, file: !190, line: 396, type: !139, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !198)
// CHECK:STDOUT: !192 = !DILocalVariable(arg: 1, scope: !191, type: !20)
// CHECK:STDOUT: !194 = !DILocation(line: 398, column: 5, scope: !191)
// CHECK:STDOUT: !195 = !{null, !20, !20}
// CHECK:STDOUT: !196 = !DISubroutineType(types: !195)
// CHECK:STDOUT: !197 = !DILocation(line: 396, column: 3, scope: !191)
// CHECK:STDOUT: !198 = !{!192}
// CHECK:STDOUT: !199 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.Optional.Core.f8563adcc774905b", scope: null, file: !151, line: 34, type: !144, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !206)
// CHECK:STDOUT: !200 = !DILocalVariable(arg: 1, scope: !199, type: !20)
// CHECK:STDOUT: !204 = !DILocation(line: 35, column: 12, scope: !199)
// CHECK:STDOUT: !205 = !DILocation(line: 35, column: 5, scope: !199)
// CHECK:STDOUT: !206 = !{!200}
// CHECK:STDOUT: !207 = distinct !DISubprogram(name: "None", linkageName: "_CNone.Optional.Core.f8563adcc774905b", scope: null, file: !151, line: 31, type: !45, spFlags: DISPFlagDefinition, unit: !87)
// CHECK:STDOUT: !210 = !DILocation(line: 32, column: 12, scope: !207)
// CHECK:STDOUT: !211 = !DILocation(line: 32, column: 5, scope: !207)
// CHECK:STDOUT: !212 = distinct !DISubprogram(name: "Has", linkageName: "_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.7b5eb80c7fea177d", scope: null, file: !151, line: 164, type: !104, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !219)
// CHECK:STDOUT: !213 = !DILocalVariable(arg: 1, scope: !212, type: !6)
// CHECK:STDOUT: !217 = !DILocation(line: 165, column: 12, scope: !212)
// CHECK:STDOUT: !218 = !DILocation(line: 165, column: 5, scope: !212)
// CHECK:STDOUT: !219 = !{!213}
// CHECK:STDOUT: !220 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.7b5eb80c7fea177d", scope: null, file: !151, line: 167, type: !100, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !227)
// CHECK:STDOUT: !221 = !DILocalVariable(arg: 1, scope: !220, type: !6)
// CHECK:STDOUT: !225 = !DILocation(line: 168, column: 12, scope: !220)
// CHECK:STDOUT: !226 = !DILocation(line: 168, column: 5, scope: !220)
// CHECK:STDOUT: !227 = !{!221}
// CHECK:STDOUT: !228 = distinct !DISubprogram(name: "Op", linkageName: "_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.7b5eb80c7fea177d", scope: null, file: !151, line: 352, type: !8, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !238)
// CHECK:STDOUT: !229 = !DILocalVariable(arg: 1, scope: !228, type: !6)
// CHECK:STDOUT: !231 = !DILocation(line: 353, column: 9, scope: !228)
// CHECK:STDOUT: !232 = !DILocation(line: 353, column: 8, scope: !228)
// CHECK:STDOUT: !233 = !DILocation(line: 354, column: 25, scope: !228)
// CHECK:STDOUT: !235 = !DILocation(line: 354, column: 7, scope: !228)
// CHECK:STDOUT: !236 = !DILocation(line: 353, column: 5, scope: !228)
// CHECK:STDOUT: !237 = !DILocation(line: 352, column: 3, scope: !228)
// CHECK:STDOUT: !238 = !{!229}
// CHECK:STDOUT: !239 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:AddAssignWith.be8923d8bf94dd2c.Core:Int.e1be0ef58f3b95bf.Core:AddAssignWith.c0162510fe42c563.Core.0c3b49f69866960a", scope: null, file: !190, line: 331, type: !196, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !246)
// CHECK:STDOUT: !240 = !DILocalVariable(arg: 1, scope: !239, type: !20)
// CHECK:STDOUT: !241 = !DILocalVariable(arg: 2, scope: !239, type: !20)
// CHECK:STDOUT: !243 = !DILocation(line: 331, column: 3, scope: !239)
// CHECK:STDOUT: !244 = !{!20, !20}
// CHECK:STDOUT: !245 = !DISubroutineType(types: !244)
// CHECK:STDOUT: !246 = !{!240, !241}
// CHECK:STDOUT: !247 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.7b5eb80c7fea177d", scope: null, file: !151, line: 154, type: !144, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !260)
// CHECK:STDOUT: !248 = !DILocalVariable(arg: 1, scope: !247, type: !20)
// CHECK:STDOUT: !256 = !DILocation(line: 160, column: 5, scope: !247)
// CHECK:STDOUT: !258 = !DILocation(line: 161, column: 5, scope: !247)
// CHECK:STDOUT: !259 = !DILocation(line: 162, column: 5, scope: !247)
// CHECK:STDOUT: !260 = !{!248}
// CHECK:STDOUT: !261 = distinct !DISubprogram(name: "None", linkageName: "_CNone.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.7b5eb80c7fea177d", scope: null, file: !151, line: 148, type: !45, spFlags: DISPFlagDefinition, unit: !87)
// CHECK:STDOUT: !268 = !DILocation(line: 151, column: 5, scope: !261)
// CHECK:STDOUT: !269 = !DILocation(line: 152, column: 5, scope: !261)
// CHECK:STDOUT: !270 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ff96e1fc24ffe9c2", scope: null, file: !175, line: 32, type: !139, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !276)
// CHECK:STDOUT: !271 = !DILocalVariable(arg: 1, scope: !270, type: !20)
// CHECK:STDOUT: !275 = !DILocation(line: 32, column: 1, scope: !270)
// CHECK:STDOUT: !276 = !{!271}
// CHECK:STDOUT: !277 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.63bd6fc28158f701", scope: null, file: !190, line: 64, type: !245, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !285)
// CHECK:STDOUT: !278 = !DILocalVariable(arg: 1, scope: !277, type: !20)
// CHECK:STDOUT: !282 = !DILocation(line: 66, column: 17, scope: !277)
// CHECK:STDOUT: !284 = !DILocation(line: 66, column: 5, scope: !277)
// CHECK:STDOUT: !285 = !{!278}
// CHECK:STDOUT: !286 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8", scope: null, file: !190, line: 59, type: !245, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !293)
// CHECK:STDOUT: !287 = !DILocalVariable(arg: 1, scope: !286, type: !20)
// CHECK:STDOUT: !292 = !DILocation(line: 59, column: 28, scope: !286)
// CHECK:STDOUT: !293 = !{!287}
// CHECK:STDOUT:
