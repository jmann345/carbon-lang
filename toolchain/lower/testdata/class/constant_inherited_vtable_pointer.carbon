// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/class/constant_inherited_vtable_pointer.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/class/constant_inherited_vtable_pointer.carbon

// A constant object of a class that inherits its vtable pointer has the vtable
// of its own class, also when another file uses it.

// --- lib.carbon

library "lib";

base class Base {
  var n: i32;
  virtual fn F(self) -> i32 { return self.n; }
  eval fn Make(n: i32) -> partial Self { return {.n = n}; }
}

class Derived {
  extend base: Base;
  var d: i32;
  override fn F(self) -> i32 { return self.d; }
}

eval fn MakeDerived(n: i32) -> Derived {
  return {.base = Base.Make(n), .d = 2};
}

let derived: Derived = MakeDerived(1);

// --- main.carbon

import library "lib";

fn CallF(b: Base) -> i32 { return b.F(); }

fn UseConstant() -> i32 { return derived.F(); }

fn InitVar() -> i32 {
  var v: Derived = {.base = {.n = 3}, .d = 4};
  return v.F();
}

// The argument is the whole object and not a copy of its base class part.
fn PassAsBase() -> i32 {
  return CallF({.base = {.n = 5}, .d = 6} as Derived);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'lib.carbon'
// CHECK:STDOUT: source_filename = "lib.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CBase.Main.$vtable" = unnamed_addr constant [1 x i32] [i32 trunc (i64 sub (i64 ptrtoint (ptr @_CF.Base.Main to i64), i64 ptrtoint (ptr @"_CBase.Main.$vtable" to i64)) to i32)]
// CHECK:STDOUT: @"_CDerived.Main.$vtable" = unnamed_addr constant [1 x i32] [i32 trunc (i64 sub (i64 ptrtoint (ptr @"_CF:thunk:Base.Main:Derived.Main" to i64), i64 ptrtoint (ptr @"_CDerived.Main.$vtable" to i64)) to i32)]
// CHECK:STDOUT: @Derived.val.fbc = internal constant { { ptr, i32 }, i32 } { { ptr, i32 } { ptr @"_CDerived.Main.$vtable", i32 1 }, i32 2 }
// CHECK:STDOUT: @_Cderived.Main = constant ptr @Derived.val.fbc.derived
// CHECK:STDOUT: @Derived.val.fbc.derived = internal constant { { ptr, i32 }, i32 } { { ptr, i32 } { ptr @"_CDerived.Main.$vtable", i32 1 }, i32 2 }
// CHECK:STDOUT: @global_init.loc20_37.1.temp = internal global { { ptr, i32 }, i32 } zeroinitializer, align 8
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CF.Base.Main(ptr %self) #0 !dbg !42 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_42.1.n = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !47
// CHECK:STDOUT:   %.loc6_42.2 = load i32, ptr %.loc6_42.1.n, align 4, !dbg !47
// CHECK:STDOUT:   ret i32 %.loc6_42.2, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Base.Main(ptr sret({ ptr, i32 }) %return, i32 %n) #0 !dbg !50 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_56.2.vptr = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !56
// CHECK:STDOUT:   %.loc7_56.4.n = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !56
// CHECK:STDOUT:   store i32 %n, ptr %.loc7_56.4.n, align 4, !dbg !56
// CHECK:STDOUT:   store ptr null, ptr %.loc7_56.2.vptr, align 8, !dbg !56
// CHECK:STDOUT:   ret void, !dbg !57
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CF.Derived.Main(ptr %self) #0 !dbg !59 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_43.1.d = getelementptr inbounds nuw i8, ptr %self, i64 16, !dbg !64
// CHECK:STDOUT:   %.loc13_43.2 = load i32, ptr %.loc13_43.1.d, align 4, !dbg !64
// CHECK:STDOUT:   ret i32 %.loc13_43.2, !dbg !65
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr i32 @"_CF:thunk:Base.Main:Derived.Main"(ptr %self) #1 !dbg !67 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Derived.F.call = call i32 @_CF.Derived.Main(ptr %self), !dbg !70
// CHECK:STDOUT:   ret i32 %Derived.F.call, !dbg !70
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeDerived.Main(ptr sret({ { ptr, i32 }, i32 }) %return, i32 %n) #0 !dbg !72 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_39.1.base = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !78
// CHECK:STDOUT:   call void @_CMake.Base.Main(ptr %.loc17_39.1.base, i32 %n), !dbg !79
// CHECK:STDOUT:   %.loc17_39.5.d = getelementptr inbounds nuw i8, ptr %return, i64 16, !dbg !78
// CHECK:STDOUT:   store i32 2, ptr %.loc17_39.5.d, align 4, !dbg !78
// CHECK:STDOUT:   %.loc17_39.8.base = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !78
// CHECK:STDOUT:   %.loc17_39.9.vptr = getelementptr inbounds nuw i8, ptr %.loc17_39.8.base, i64 0, !dbg !78
// CHECK:STDOUT:   store ptr @"_CDerived.Main.$vtable", ptr %.loc17_39.9.vptr, align 8, !dbg !78
// CHECK:STDOUT:   ret void, !dbg !80
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !84 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 @global_init.loc20_37.1.temp, ptr align 8 @Derived.val.fbc.derived, i64 24, i1 false), !dbg !85
// CHECK:STDOUT:   ret void, !dbg !86
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @"_CDerived.Main.$vtable", { 0, 2, 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!36}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !35 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !36 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !35, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !37 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !38 = !{!6, !37}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !40 = !{!37, !6}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "F", linkageName: "_CF.Base.Main", scope: null, file: !35, line: 6, type: !39, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !49)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 1, scope: !42, type: !37)
// CHECK:STDOUT: !47 = !DILocation(line: 6, column: 38, scope: !42)
// CHECK:STDOUT: !48 = !DILocation(line: 6, column: 31, scope: !42)
// CHECK:STDOUT: !49 = !{!43}
// CHECK:STDOUT: !50 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Base.Main", scope: null, file: !35, line: 7, type: !41, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !58)
// CHECK:STDOUT: !51 = !DILocalVariable(arg: 1, scope: !50, type: !6)
// CHECK:STDOUT: !56 = !DILocation(line: 7, column: 49, scope: !50)
// CHECK:STDOUT: !57 = !DILocation(line: 7, column: 42, scope: !50)
// CHECK:STDOUT: !58 = !{!51}
// CHECK:STDOUT: !59 = distinct !DISubprogram(name: "F", linkageName: "_CF.Derived.Main", scope: null, file: !35, line: 13, type: !39, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !66)
// CHECK:STDOUT: !60 = !DILocalVariable(arg: 1, scope: !59, type: !37)
// CHECK:STDOUT: !64 = !DILocation(line: 13, column: 39, scope: !59)
// CHECK:STDOUT: !65 = !DILocation(line: 13, column: 32, scope: !59)
// CHECK:STDOUT: !66 = !{!60}
// CHECK:STDOUT: !67 = distinct !DISubprogram(name: "F", linkageName: "_CF:thunk:Base.Main:Derived.Main", scope: null, file: !35, line: 13, type: !39, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !71)
// CHECK:STDOUT: !68 = !DILocalVariable(arg: 1, scope: !67, type: !37)
// CHECK:STDOUT: !70 = !DILocation(line: 13, column: 3, scope: !67)
// CHECK:STDOUT: !71 = !{!68}
// CHECK:STDOUT: !72 = distinct !DISubprogram(name: "MakeDerived", linkageName: "_CMakeDerived.Main", scope: null, file: !35, line: 16, type: !41, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !81)
// CHECK:STDOUT: !73 = !DILocalVariable(arg: 1, scope: !72, type: !6)
// CHECK:STDOUT: !78 = !DILocation(line: 17, column: 10, scope: !72)
// CHECK:STDOUT: !79 = !DILocation(line: 17, column: 19, scope: !72)
// CHECK:STDOUT: !80 = !DILocation(line: 17, column: 3, scope: !72)
// CHECK:STDOUT: !81 = !{!73}
// CHECK:STDOUT: !82 = !{null}
// CHECK:STDOUT: !83 = !DISubroutineType(types: !82)
// CHECK:STDOUT: !84 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !35, type: !83, spFlags: DISPFlagDefinition, unit: !36)
// CHECK:STDOUT: !85 = !DILocation(line: 20, column: 24, scope: !84)
// CHECK:STDOUT: !86 = !DILocation(line: 0, scope: !84)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'main.carbon'
// CHECK:STDOUT: source_filename = "main.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CDerived.Main.$vtable" = external unnamed_addr constant [1 x i32]
// CHECK:STDOUT: @Derived.val.279 = internal constant { { ptr, i32 }, i32 } { { ptr, i32 } { ptr @"_CDerived.Main.$vtable", i32 5 }, i32 6 }
// CHECK:STDOUT: @Derived.val.cd5.derived.ref = internal constant { { ptr, i32 }, i32 } { { ptr, i32 } { ptr @"_CDerived.Main.$vtable", i32 1 }, i32 2 }
// CHECK:STDOUT: @Derived.val.afb.loc9_3 = internal constant { { ptr, i32 }, i32 } { { ptr, i32 } { ptr @"_CDerived.Main.$vtable", i32 3 }, i32 4 }
// CHECK:STDOUT: @Derived.val.279.loc15_43.1 = internal constant { { ptr, i32 }, i32 } { { ptr, i32 } { ptr @"_CDerived.Main.$vtable", i32 5 }, i32 6 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallF.Main(ptr %b) #0 !dbg !91 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Base.F.call.vtable = load ptr, ptr %b, align 8, !dbg !96
// CHECK:STDOUT:   %Base.F.call = call ptr @llvm.load.relative.i32(ptr %Base.F.call.vtable, i32 0), !dbg !96
// CHECK:STDOUT:   %Base.F.call1 = call i32 %Base.F.call(ptr %b), !dbg !96
// CHECK:STDOUT:   ret i32 %Base.F.call1, !dbg !97
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CF.Base.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseConstant.Main() #0 !dbg !99 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Base.F.call.vtable = load ptr, ptr @Derived.val.cd5.derived.ref, align 8, !dbg !102
// CHECK:STDOUT:   %Base.F.call = call ptr @llvm.load.relative.i32(ptr %Base.F.call.vtable, i32 0), !dbg !102
// CHECK:STDOUT:   %Base.F.call1 = call i32 %Base.F.call(ptr @Derived.val.cd5.derived.ref), !dbg !102
// CHECK:STDOUT:   ret i32 %Base.F.call1, !dbg !103
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @"_CF:thunk:Base.Main:Derived.Main"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CF.Derived.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CInitVar.Main() #0 !dbg !104 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.var = alloca { { ptr, i32 }, i32 }, align 8, !dbg !107
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %v.var), !dbg !107
// CHECK:STDOUT:   %.loc9_45.2.base = getelementptr inbounds nuw i8, ptr %v.var, i64 0, !dbg !108
// CHECK:STDOUT:   %.loc9_36.2.vptr = getelementptr inbounds nuw i8, ptr %.loc9_45.2.base, i64 0, !dbg !109
// CHECK:STDOUT:   %.loc9_36.5.n = getelementptr inbounds nuw i8, ptr %.loc9_45.2.base, i64 8, !dbg !109
// CHECK:STDOUT:   %.loc9_45.6.d = getelementptr inbounds nuw i8, ptr %v.var, i64 16, !dbg !108
// CHECK:STDOUT:   %.loc9_45.9.base = getelementptr inbounds nuw i8, ptr %v.var, i64 0, !dbg !108
// CHECK:STDOUT:   %.loc9_45.10.vptr = getelementptr inbounds nuw i8, ptr %.loc9_45.9.base, i64 0, !dbg !108
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %v.var, ptr align 8 @Derived.val.afb.loc9_3, i64 24, i1 false), !dbg !107
// CHECK:STDOUT:   %.loc10_10.1.base = getelementptr inbounds nuw i8, ptr %v.var, i64 0, !dbg !111
// CHECK:STDOUT:   %Base.F.call.vtable = load ptr, ptr %.loc10_10.1.base, align 8, !dbg !111
// CHECK:STDOUT:   %Base.F.call = call ptr @llvm.load.relative.i32(ptr %Base.F.call.vtable, i32 0), !dbg !111
// CHECK:STDOUT:   %Base.F.call1 = call i32 %Base.F.call(ptr %.loc10_10.1.base), !dbg !111
// CHECK:STDOUT:   ret i32 %Base.F.call1, !dbg !112
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CPassAsBase.Main() #0 !dbg !113 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc15_41.2.temp = alloca { { ptr, i32 }, i32 }, align 8, !dbg !116
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc15_41.2.temp), !dbg !116
// CHECK:STDOUT:   %.loc15_41.3.base = getelementptr inbounds nuw i8, ptr %.loc15_41.2.temp, i64 0, !dbg !116
// CHECK:STDOUT:   %.loc15_32.2.vptr = getelementptr inbounds nuw i8, ptr %.loc15_41.3.base, i64 0, !dbg !117
// CHECK:STDOUT:   %.loc15_32.5.n = getelementptr inbounds nuw i8, ptr %.loc15_41.3.base, i64 8, !dbg !117
// CHECK:STDOUT:   %.loc15_41.7.d = getelementptr inbounds nuw i8, ptr %.loc15_41.2.temp, i64 16, !dbg !116
// CHECK:STDOUT:   %.loc15_41.10.base = getelementptr inbounds nuw i8, ptr %.loc15_41.2.temp, i64 0, !dbg !116
// CHECK:STDOUT:   %.loc15_41.11.vptr = getelementptr inbounds nuw i8, ptr %.loc15_41.10.base, i64 0, !dbg !116
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %.loc15_41.2.temp, ptr align 8 @Derived.val.279.loc15_43.1, i64 24, i1 false), !dbg !116
// CHECK:STDOUT:   %.loc15_43.3.base = getelementptr inbounds nuw i8, ptr %.loc15_41.2.temp, i64 0, !dbg !116
// CHECK:STDOUT:   %CallF.call = call i32 @_CCallF.Main(ptr %.loc15_43.3.base), !dbg !118
// CHECK:STDOUT:   ret i32 %CallF.call, !dbg !119
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: read)
// CHECK:STDOUT: declare ptr @llvm.load.relative.i32(ptr, i32) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @"_CDerived.Main.$vtable", { 1, 2, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.load.relative.i32, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: read) }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!88}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !37 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !38 = !{!6, !37}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !87 = !DIFile(filename: "main.carbon", directory: "")
// CHECK:STDOUT: !88 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !87, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !89 = !{!6}
// CHECK:STDOUT: !90 = !DISubroutineType(types: !89)
// CHECK:STDOUT: !91 = distinct !DISubprogram(name: "CallF", linkageName: "_CCallF.Main", scope: null, file: !87, line: 4, type: !39, spFlags: DISPFlagDefinition, unit: !88, retainedNodes: !98)
// CHECK:STDOUT: !92 = !DILocalVariable(arg: 1, scope: !91, type: !37)
// CHECK:STDOUT: !96 = !DILocation(line: 4, column: 35, scope: !91)
// CHECK:STDOUT: !97 = !DILocation(line: 4, column: 28, scope: !91)
// CHECK:STDOUT: !98 = !{!92}
// CHECK:STDOUT: !99 = distinct !DISubprogram(name: "UseConstant", linkageName: "_CUseConstant.Main", scope: null, file: !87, line: 6, type: !90, spFlags: DISPFlagDefinition, unit: !88)
// CHECK:STDOUT: !102 = !DILocation(line: 6, column: 34, scope: !99)
// CHECK:STDOUT: !103 = !DILocation(line: 6, column: 27, scope: !99)
// CHECK:STDOUT: !104 = distinct !DISubprogram(name: "InitVar", linkageName: "_CInitVar.Main", scope: null, file: !87, line: 8, type: !90, spFlags: DISPFlagDefinition, unit: !88)
// CHECK:STDOUT: !107 = !DILocation(line: 9, column: 3, scope: !104)
// CHECK:STDOUT: !108 = !DILocation(line: 9, column: 20, scope: !104)
// CHECK:STDOUT: !109 = !DILocation(line: 9, column: 29, scope: !104)
// CHECK:STDOUT: !111 = !DILocation(line: 10, column: 10, scope: !104)
// CHECK:STDOUT: !112 = !DILocation(line: 10, column: 3, scope: !104)
// CHECK:STDOUT: !113 = distinct !DISubprogram(name: "PassAsBase", linkageName: "_CPassAsBase.Main", scope: null, file: !87, line: 14, type: !90, spFlags: DISPFlagDefinition, unit: !88)
// CHECK:STDOUT: !116 = !DILocation(line: 15, column: 16, scope: !113)
// CHECK:STDOUT: !117 = !DILocation(line: 15, column: 25, scope: !113)
// CHECK:STDOUT: !118 = !DILocation(line: 15, column: 10, scope: !113)
// CHECK:STDOUT: !119 = !DILocation(line: 15, column: 3, scope: !113)
// CHECK:STDOUT:
