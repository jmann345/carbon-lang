// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/packages/private_import_mangle.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/packages/private_import_mangle.carbon

// The libraries `a` and `b` have the same private names, and `use` reaches the
// entities through aliases. Each entity needs a symbol of its own, and `use` has
// to call it what its library does.

// --- a.carbon

library "[[@TEST_NAME]]";

private var v: i32 = 1;
alias v_a = v;

private fn F() {}
alias F_a = F;

private class C {
  static var s: i32 = 1;
  fn G() {}
  class Inner {
    fn G() {}
  }
}
alias C_a = C;

private base class Base {
  virtual fn M(unused self) {}
}
alias Base_a = Base;

// --- b.carbon

library "[[@TEST_NAME]]";

private var v: i32 = 2;
alias v_b = v;

private fn F() {}
alias F_b = F;

private class C {
  static var s: i32 = 2;
  fn G() {}
  class Inner {
    fn G() {}
  }
}
alias C_b = C;

private base class Base {
  virtual fn M(unused self) {}
}
alias Base_b = Base;

// --- use.carbon

library "[[@TEST_NAME]]";

import library "a";
import library "b";

private var v: i32 = 3;

fn UseA() {
  v = v_a;
  v = C_a.s;
  F_a();
  C_a.G();
  C_a.Inner.G();
  var _: Base_a = {};
}

fn UseB() {
  v = v_b;
  v = C_b.s;
  F_b();
  C_b.G();
  C_b.Inner.G();
  var _: Base_b = {};
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'a.carbon'
// CHECK:STDOUT: source_filename = "a.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CBase.Main.3ae84b42c786b7e3.$vtable" = unnamed_addr constant [1 x i32] [i32 trunc (i64 sub (i64 ptrtoint (ptr @_CM.Base.Main.7d4d2a35c45795a5 to i64), i64 ptrtoint (ptr @"_CBase.Main.3ae84b42c786b7e3.$vtable" to i64)) to i32)]
// CHECK:STDOUT: @_Cv.Main.2447a9cd2b044588 = global i32 0
// CHECK:STDOUT: @_Cs.C.Main.62b549ae4e5fee06 = global i32 0
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CF.Main.4482a4d0796132e0() #0 !dbg !28 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !29
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CG.C.Main.5925f21d18a6830e() #0 !dbg !30 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !31
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CG.Inner.C.Main.7f8f99fa25ffaa81() #0 !dbg !32 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !33
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CM.Base.Main.7d4d2a35c45795a5(ptr %self) #0 !dbg !34 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store i32 1, ptr @_Cv.Main.2447a9cd2b044588, align 4, !dbg !40
// CHECK:STDOUT:   store i32 1, ptr @_Cs.C.Main.62b549ae4e5fee06, align 4, !dbg !41
// CHECK:STDOUT:   ret void, !dbg !42
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "a.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !23 = !{null}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !25 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !26 = !{null, !25}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.4482a4d0796132e0", scope: null, file: !20, line: 7, type: !24, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !29 = !DILocation(line: 7, column: 1, scope: !28)
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "G", linkageName: "_CG.C.Main.5925f21d18a6830e", scope: null, file: !20, line: 12, type: !24, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !31 = !DILocation(line: 12, column: 3, scope: !30)
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "G", linkageName: "_CG.Inner.C.Main.7f8f99fa25ffaa81", scope: null, file: !20, line: 14, type: !24, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !33 = !DILocation(line: 14, column: 5, scope: !32)
// CHECK:STDOUT: !34 = distinct !DISubprogram(name: "M", linkageName: "_CM.Base.Main.7d4d2a35c45795a5", scope: null, file: !20, line: 20, type: !27, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !38)
// CHECK:STDOUT: !35 = !DILocalVariable(arg: 1, scope: !34, type: !25)
// CHECK:STDOUT: !37 = !DILocation(line: 20, column: 3, scope: !34)
// CHECK:STDOUT: !38 = !{!35}
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !20, type: !24, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !40 = !DILocation(line: 4, column: 9, scope: !39)
// CHECK:STDOUT: !41 = !DILocation(line: 11, column: 10, scope: !39)
// CHECK:STDOUT: !42 = !DILocation(line: 0, scope: !39)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'b.carbon'
// CHECK:STDOUT: source_filename = "b.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CBase.Main.aa877af8d171478a.$vtable" = unnamed_addr constant [1 x i32] [i32 trunc (i64 sub (i64 ptrtoint (ptr @_CM.Base.Main.46540d917b09659f to i64), i64 ptrtoint (ptr @"_CBase.Main.aa877af8d171478a.$vtable" to i64)) to i32)]
// CHECK:STDOUT: @_Cv.Main.c324683a75437c9e = global i32 0
// CHECK:STDOUT: @_Cs.C.Main.12514c1149927b7b = global i32 0
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CF.Main.afaa03906b2659d9() #0 !dbg !45 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CG.C.Main.afc0d690278ba72b() #0 !dbg !47 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CG.Inner.C.Main.fb87ff7c60a84a04() #0 !dbg !49 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CM.Base.Main.46540d917b09659f(ptr %self) #0 !dbg !51 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !54
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !56 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store i32 2, ptr @_Cv.Main.c324683a75437c9e, align 4, !dbg !57
// CHECK:STDOUT:   store i32 2, ptr @_Cs.C.Main.12514c1149927b7b, align 4, !dbg !58
// CHECK:STDOUT:   ret void, !dbg !59
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!44}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !23 = !{null}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !25 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !26 = !{null, !25}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !43 = !DIFile(filename: "b.carbon", directory: "")
// CHECK:STDOUT: !44 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !43, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !45 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.afaa03906b2659d9", scope: null, file: !43, line: 7, type: !24, spFlags: DISPFlagDefinition, unit: !44)
// CHECK:STDOUT: !46 = !DILocation(line: 7, column: 1, scope: !45)
// CHECK:STDOUT: !47 = distinct !DISubprogram(name: "G", linkageName: "_CG.C.Main.afc0d690278ba72b", scope: null, file: !43, line: 12, type: !24, spFlags: DISPFlagDefinition, unit: !44)
// CHECK:STDOUT: !48 = !DILocation(line: 12, column: 3, scope: !47)
// CHECK:STDOUT: !49 = distinct !DISubprogram(name: "G", linkageName: "_CG.Inner.C.Main.fb87ff7c60a84a04", scope: null, file: !43, line: 14, type: !24, spFlags: DISPFlagDefinition, unit: !44)
// CHECK:STDOUT: !50 = !DILocation(line: 14, column: 5, scope: !49)
// CHECK:STDOUT: !51 = distinct !DISubprogram(name: "M", linkageName: "_CM.Base.Main.46540d917b09659f", scope: null, file: !43, line: 20, type: !27, spFlags: DISPFlagDefinition, unit: !44, retainedNodes: !55)
// CHECK:STDOUT: !52 = !DILocalVariable(arg: 1, scope: !51, type: !25)
// CHECK:STDOUT: !54 = !DILocation(line: 20, column: 3, scope: !51)
// CHECK:STDOUT: !55 = !{!52}
// CHECK:STDOUT: !56 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !43, type: !24, spFlags: DISPFlagDefinition, unit: !44)
// CHECK:STDOUT: !57 = !DILocation(line: 4, column: 9, scope: !56)
// CHECK:STDOUT: !58 = !DILocation(line: 11, column: 10, scope: !56)
// CHECK:STDOUT: !59 = !DILocation(line: 0, scope: !56)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use.carbon'
// CHECK:STDOUT: source_filename = "use.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CBase.Main.3ae84b42c786b7e3.$vtable" = external unnamed_addr constant [1 x i32]
// CHECK:STDOUT: @"_CBase.Main.aa877af8d171478a.$vtable" = external unnamed_addr constant [1 x i32]
// CHECK:STDOUT: @_Cv.Main.109fca09bec80011 = global i32 0
// CHECK:STDOUT: @_Cv.Main.2447a9cd2b044588 = external global i32
// CHECK:STDOUT: @_Cs.C.Main.62b549ae4e5fee06 = external global i32
// CHECK:STDOUT: @_Cv.Main.c324683a75437c9e = external global i32
// CHECK:STDOUT: @_Cs.C.Main.12514c1149927b7b = external global i32
// CHECK:STDOUT: @Base.val.85d.loc15_3 = internal constant { ptr } { ptr @"_CBase.Main.3ae84b42c786b7e3.$vtable" }
// CHECK:STDOUT: @Base.val.8fc.loc24_3 = internal constant { ptr } { ptr @"_CBase.Main.aa877af8d171478a.$vtable" }
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUseA.Main() #0 !dbg !62 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %_.var = alloca { ptr }, align 8, !dbg !70
// CHECK:STDOUT:   %.loc10 = load i32, ptr @_Cv.Main.2447a9cd2b044588, align 4, !dbg !63
// CHECK:STDOUT:   store i32 %.loc10, ptr @_Cv.Main.109fca09bec80011, align 4, !dbg !64
// CHECK:STDOUT:   %.loc11 = load i32, ptr @_Cs.C.Main.62b549ae4e5fee06, align 4, !dbg !65
// CHECK:STDOUT:   store i32 %.loc11, ptr @_Cv.Main.109fca09bec80011, align 4, !dbg !66
// CHECK:STDOUT:   call void @_CF.Main.4482a4d0796132e0(), !dbg !67
// CHECK:STDOUT:   call void @_CG.C.Main.5925f21d18a6830e(), !dbg !68
// CHECK:STDOUT:   call void @_CG.Inner.C.Main.7f8f99fa25ffaa81(), !dbg !69
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var), !dbg !70
// CHECK:STDOUT:   %.loc15_20.2.vptr = getelementptr inbounds nuw i8, ptr %_.var, i64 0, !dbg !71
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %_.var, ptr align 8 @Base.val.85d.loc15_3, i64 8, i1 false), !dbg !70
// CHECK:STDOUT:   ret void, !dbg !73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CF.Main.4482a4d0796132e0()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CG.C.Main.5925f21d18a6830e()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CG.Inner.C.Main.7f8f99fa25ffaa81()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CM.Base.Main.7d4d2a35c45795a5(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUseB.Main() #0 !dbg !74 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %_.var = alloca { ptr }, align 8, !dbg !82
// CHECK:STDOUT:   %.loc19 = load i32, ptr @_Cv.Main.c324683a75437c9e, align 4, !dbg !75
// CHECK:STDOUT:   store i32 %.loc19, ptr @_Cv.Main.109fca09bec80011, align 4, !dbg !76
// CHECK:STDOUT:   %.loc20 = load i32, ptr @_Cs.C.Main.12514c1149927b7b, align 4, !dbg !77
// CHECK:STDOUT:   store i32 %.loc20, ptr @_Cv.Main.109fca09bec80011, align 4, !dbg !78
// CHECK:STDOUT:   call void @_CF.Main.afaa03906b2659d9(), !dbg !79
// CHECK:STDOUT:   call void @_CG.C.Main.afc0d690278ba72b(), !dbg !80
// CHECK:STDOUT:   call void @_CG.Inner.C.Main.fb87ff7c60a84a04(), !dbg !81
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var), !dbg !82
// CHECK:STDOUT:   %.loc24_20.2.vptr = getelementptr inbounds nuw i8, ptr %_.var, i64 0, !dbg !83
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %_.var, ptr align 8 @Base.val.8fc.loc24_3, i64 8, i1 false), !dbg !82
// CHECK:STDOUT:   ret void, !dbg !85
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CF.Main.afaa03906b2659d9()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CG.C.Main.afc0d690278ba72b()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CG.Inner.C.Main.fb87ff7c60a84a04()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CM.Base.Main.46540d917b09659f(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !86 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store i32 3, ptr @_Cv.Main.109fca09bec80011, align 4, !dbg !87
// CHECK:STDOUT:   ret void, !dbg !88
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!61}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !23 = !{null}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !60 = !DIFile(filename: "use.carbon", directory: "")
// CHECK:STDOUT: !61 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !60, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "UseA", linkageName: "_CUseA.Main", scope: null, file: !60, line: 9, type: !24, spFlags: DISPFlagDefinition, unit: !61)
// CHECK:STDOUT: !63 = !DILocation(line: 10, column: 7, scope: !62)
// CHECK:STDOUT: !64 = !DILocation(line: 10, column: 3, scope: !62)
// CHECK:STDOUT: !65 = !DILocation(line: 11, column: 7, scope: !62)
// CHECK:STDOUT: !66 = !DILocation(line: 11, column: 3, scope: !62)
// CHECK:STDOUT: !67 = !DILocation(line: 12, column: 3, scope: !62)
// CHECK:STDOUT: !68 = !DILocation(line: 13, column: 3, scope: !62)
// CHECK:STDOUT: !69 = !DILocation(line: 14, column: 3, scope: !62)
// CHECK:STDOUT: !70 = !DILocation(line: 15, column: 3, scope: !62)
// CHECK:STDOUT: !71 = !DILocation(line: 15, column: 19, scope: !62)
// CHECK:STDOUT: !73 = !DILocation(line: 9, column: 1, scope: !62)
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "UseB", linkageName: "_CUseB.Main", scope: null, file: !60, line: 18, type: !24, spFlags: DISPFlagDefinition, unit: !61)
// CHECK:STDOUT: !75 = !DILocation(line: 19, column: 7, scope: !74)
// CHECK:STDOUT: !76 = !DILocation(line: 19, column: 3, scope: !74)
// CHECK:STDOUT: !77 = !DILocation(line: 20, column: 7, scope: !74)
// CHECK:STDOUT: !78 = !DILocation(line: 20, column: 3, scope: !74)
// CHECK:STDOUT: !79 = !DILocation(line: 21, column: 3, scope: !74)
// CHECK:STDOUT: !80 = !DILocation(line: 22, column: 3, scope: !74)
// CHECK:STDOUT: !81 = !DILocation(line: 23, column: 3, scope: !74)
// CHECK:STDOUT: !82 = !DILocation(line: 24, column: 3, scope: !74)
// CHECK:STDOUT: !83 = !DILocation(line: 24, column: 19, scope: !74)
// CHECK:STDOUT: !85 = !DILocation(line: 18, column: 1, scope: !74)
// CHECK:STDOUT: !86 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !60, type: !24, spFlags: DISPFlagDefinition, unit: !61)
// CHECK:STDOUT: !87 = !DILocation(line: 7, column: 9, scope: !86)
// CHECK:STDOUT: !88 = !DILocation(line: 0, scope: !86)
// CHECK:STDOUT:
