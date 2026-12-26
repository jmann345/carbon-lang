// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/class/generic_member_out_of_line.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/class/generic_member_out_of_line.carbon

// A function of a generic class that is defined outside of the class repeats
// the parameters of the class. Those repeated parameters are constants of the
// class's generic and are not lowered in the function.

class Holder(T: type) {
  var p: T*;
  fn Get(self) -> T*;
  fn Same(p: T*) -> T*;
  fn Other[U: type](self, u: U*) -> (T*, U*);
}

fn Holder(T: type).Get(self) -> T* { return self.p; }
fn Holder(T: type).Same(p: T*) -> T* { return p; }
fn Holder(T: type).Other[U: type](self, u: U*) -> (T*, U*) {
  return (self.p, u);
}

class Outer(T: type) {
  class Inner(U: type) {
    fn Second(a: T*, b: U*) -> (T*, U*);
  }
}

fn Outer(T: type).Inner(U: type).Second(a: T*, b: U*) -> (T*, U*) {
  return (a, b);
}

class Templ(template T: type) {
  fn Id(p: T*) -> T*;
}

fn Templ(template T: type).Id(p: T*) -> T* { return p; }

class Count(N: i32) {
  fn Get() -> i32;
}

fn Count(N: i32).Get() -> i32 { return N; }

fn Use(p: i32*) -> i32* {
  var h: Holder(i32) = {.p = p};
  return Holder(i32).Same(h.Get());
}

fn UseMore(p: i32*, b: bool*) -> (i32*, bool*) {
  var h: Holder(i32) = {.p = p};
  h.Other(b);
  return Outer(i32).Inner(bool).Second(Templ(i32).Id(p), b);
}

fn UseCount() -> i32 {
  return Count(3).Get();
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'generic_member_out_of_line.carbon'
// CHECK:STDOUT: source_filename = "generic_member_out_of_line.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CUse.Main(ptr %p) #0 !dbg !44 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %h.var = alloca { ptr }, align 8, !dbg !49
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %h.var), !dbg !49
// CHECK:STDOUT:   %.loc53_31.2.p = getelementptr inbounds nuw i8, ptr %h.var, i64 0, !dbg !51
// CHECK:STDOUT:   store ptr %p, ptr %.loc53_31.2.p, align 8, !dbg !51
// CHECK:STDOUT:   %Holder.Get.call = call ptr @_CGet.Holder.Main.55456748a8a2eb70(ptr %h.var), !dbg !53
// CHECK:STDOUT:   %Holder.Same.call = call ptr @_CSame.Holder.Main.55456748a8a2eb70(ptr %Holder.Get.call), !dbg !54
// CHECK:STDOUT:   ret ptr %Holder.Same.call, !dbg !55
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUseMore.Main(ptr sret({ ptr, ptr }) %return, ptr %p, ptr %b) #0 !dbg !57 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %h.var = alloca { ptr }, align 8, !dbg !64
// CHECK:STDOUT:   %.loc59_12.1.temp = alloca { ptr, ptr }, align 8, !dbg !68
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %h.var), !dbg !64
// CHECK:STDOUT:   %.loc58_31.2.p = getelementptr inbounds nuw i8, ptr %h.var, i64 0, !dbg !66
// CHECK:STDOUT:   store ptr %p, ptr %.loc58_31.2.p, align 8, !dbg !66
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc59_12.1.temp), !dbg !68
// CHECK:STDOUT:   call void @_COther.Holder.Main.6a8ab5e4e82c0eef(ptr %.loc59_12.1.temp, ptr %h.var, ptr %b), !dbg !68
// CHECK:STDOUT:   %Templ.Id.call = call ptr @_CId.Templ.Main.55456748a8a2eb70(ptr %p), !dbg !71
// CHECK:STDOUT:   call void @_CSecond.Inner.Outer.Main.6a8ab5e4e82c0eef(ptr %return, ptr %Templ.Id.call, ptr %b), !dbg !73
// CHECK:STDOUT:   ret void, !dbg !74
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseCount.Main() #0 !dbg !76 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Count.Get.call = call i32 @_CGet.Count.Main.e5213e63d0e37a17(), !dbg !79
// CHECK:STDOUT:   ret i32 %Count.Get.call, !dbg !80
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @_CGet.Holder.Main.55456748a8a2eb70(ptr %self) #0 !dbg !81 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_49.1.p = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !86
// CHECK:STDOUT:   %.loc24_49.2 = load ptr, ptr %.loc24_49.1.p, align 8, !dbg !86
// CHECK:STDOUT:   ret ptr %.loc24_49.2, !dbg !87
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @_CSame.Holder.Main.55456748a8a2eb70(ptr %p) #0 !dbg !89 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret ptr %p, !dbg !95
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_COther.Holder.Main.6a8ab5e4e82c0eef(ptr sret({ ptr, ptr }) %return, ptr %self, ptr %u) #0 !dbg !97 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc27_15.1.p = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !104
// CHECK:STDOUT:   %.loc27_15.2 = load ptr, ptr %.loc27_15.1.p, align 8, !dbg !104
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !106
// CHECK:STDOUT:   store ptr %.loc27_15.2, ptr %tuple.elem0.tuple.elem, align 8, !dbg !106
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !106
// CHECK:STDOUT:   store ptr %u, ptr %tuple.elem1.tuple.elem, align 8, !dbg !106
// CHECK:STDOUT:   ret void, !dbg !107
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @_CId.Templ.Main.55456748a8a2eb70(ptr %p) #0 !dbg !109 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret ptr %p, !dbg !115
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSecond.Inner.Outer.Main.6a8ab5e4e82c0eef(ptr sret({ ptr, ptr }) %return, ptr %a, ptr %b) #0 !dbg !117 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !126
// CHECK:STDOUT:   store ptr %a, ptr %tuple.elem0.tuple.elem, align 8, !dbg !126
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !126
// CHECK:STDOUT:   store ptr %b, ptr %tuple.elem1.tuple.elem, align 8, !dbg !126
// CHECK:STDOUT:   ret void, !dbg !127
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Count.Main.e5213e63d0e37a17() #0 !dbg !129 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 3, !dbg !132
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 2, 1, 0 }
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
// CHECK:STDOUT: !35 = !DIFile(filename: "generic_member_out_of_line.carbon", directory: "")
// CHECK:STDOUT: !36 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !35, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !37 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !38 = !{!37, !37}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !40 = !{!37, !37, !37}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !42 = !{!6}
// CHECK:STDOUT: !43 = !DISubroutineType(types: !42)
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !35, line: 52, type: !39, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !56)
// CHECK:STDOUT: !45 = !DILocalVariable(arg: 1, scope: !44, type: !37)
// CHECK:STDOUT: !49 = !DILocation(line: 53, column: 3, scope: !44)
// CHECK:STDOUT: !51 = !DILocation(line: 53, column: 24, scope: !44)
// CHECK:STDOUT: !53 = !DILocation(line: 54, column: 27, scope: !44)
// CHECK:STDOUT: !54 = !DILocation(line: 54, column: 10, scope: !44)
// CHECK:STDOUT: !55 = !DILocation(line: 54, column: 3, scope: !44)
// CHECK:STDOUT: !56 = !{!45}
// CHECK:STDOUT: !57 = distinct !DISubprogram(name: "UseMore", linkageName: "_CUseMore.Main", scope: null, file: !35, line: 57, type: !41, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !75)
// CHECK:STDOUT: !58 = !DILocalVariable(arg: 1, scope: !57, type: !37)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 2, scope: !57, type: !37)
// CHECK:STDOUT: !64 = !DILocation(line: 58, column: 3, scope: !57)
// CHECK:STDOUT: !66 = !DILocation(line: 58, column: 24, scope: !57)
// CHECK:STDOUT: !68 = !DILocation(line: 59, column: 3, scope: !57)
// CHECK:STDOUT: !71 = !DILocation(line: 60, column: 40, scope: !57)
// CHECK:STDOUT: !73 = !DILocation(line: 60, column: 10, scope: !57)
// CHECK:STDOUT: !74 = !DILocation(line: 60, column: 3, scope: !57)
// CHECK:STDOUT: !75 = !{!58, !59}
// CHECK:STDOUT: !76 = distinct !DISubprogram(name: "UseCount", linkageName: "_CUseCount.Main", scope: null, file: !35, line: 63, type: !43, spFlags: DISPFlagDefinition, unit: !36)
// CHECK:STDOUT: !79 = !DILocation(line: 64, column: 10, scope: !76)
// CHECK:STDOUT: !80 = !DILocation(line: 64, column: 3, scope: !76)
// CHECK:STDOUT: !81 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Holder.Main.55456748a8a2eb70", scope: null, file: !35, line: 24, type: !39, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !88)
// CHECK:STDOUT: !82 = !DILocalVariable(arg: 1, scope: !81, type: !37)
// CHECK:STDOUT: !86 = !DILocation(line: 24, column: 45, scope: !81)
// CHECK:STDOUT: !87 = !DILocation(line: 24, column: 38, scope: !81)
// CHECK:STDOUT: !88 = !{!82}
// CHECK:STDOUT: !89 = distinct !DISubprogram(name: "Same", linkageName: "_CSame.Holder.Main.55456748a8a2eb70", scope: null, file: !35, line: 25, type: !39, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !96)
// CHECK:STDOUT: !90 = !DILocalVariable(arg: 1, scope: !89, type: !37)
// CHECK:STDOUT: !95 = !DILocation(line: 25, column: 40, scope: !89)
// CHECK:STDOUT: !96 = !{!90}
// CHECK:STDOUT: !97 = distinct !DISubprogram(name: "Other", linkageName: "_COther.Holder.Main.6a8ab5e4e82c0eef", scope: null, file: !35, line: 26, type: !41, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !108)
// CHECK:STDOUT: !98 = !DILocalVariable(arg: 1, scope: !97, type: !37)
// CHECK:STDOUT: !99 = !DILocalVariable(arg: 2, scope: !97, type: !37)
// CHECK:STDOUT: !104 = !DILocation(line: 27, column: 11, scope: !97)
// CHECK:STDOUT: !106 = !DILocation(line: 27, column: 10, scope: !97)
// CHECK:STDOUT: !107 = !DILocation(line: 27, column: 3, scope: !97)
// CHECK:STDOUT: !108 = !{!98, !99}
// CHECK:STDOUT: !109 = distinct !DISubprogram(name: "Id", linkageName: "_CId.Templ.Main.55456748a8a2eb70", scope: null, file: !35, line: 44, type: !39, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !116)
// CHECK:STDOUT: !110 = !DILocalVariable(arg: 1, scope: !109, type: !37)
// CHECK:STDOUT: !115 = !DILocation(line: 44, column: 46, scope: !109)
// CHECK:STDOUT: !116 = !{!110}
// CHECK:STDOUT: !117 = distinct !DISubprogram(name: "Second", linkageName: "_CSecond.Inner.Outer.Main.6a8ab5e4e82c0eef", scope: null, file: !35, line: 36, type: !41, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !128)
// CHECK:STDOUT: !118 = !DILocalVariable(arg: 1, scope: !117, type: !37)
// CHECK:STDOUT: !119 = !DILocalVariable(arg: 2, scope: !117, type: !37)
// CHECK:STDOUT: !126 = !DILocation(line: 37, column: 10, scope: !117)
// CHECK:STDOUT: !127 = !DILocation(line: 37, column: 3, scope: !117)
// CHECK:STDOUT: !128 = !{!118, !119}
// CHECK:STDOUT: !129 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Count.Main.e5213e63d0e37a17", scope: null, file: !35, line: 50, type: !43, spFlags: DISPFlagDefinition, unit: !36)
// CHECK:STDOUT: !132 = !DILocation(line: 50, column: 33, scope: !129)
// CHECK:STDOUT:
