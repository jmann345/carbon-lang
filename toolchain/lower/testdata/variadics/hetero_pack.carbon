// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/variadics/hetero_pack.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/variadics/hetero_pack.carbon

// --- call.carbon
library "[[@TEST_NAME]]";

interface Code {
  fn Get(self) -> i64;
}

class A {}
impl A as Code {
  fn Get(unused self) -> i64 { return 1; }
}

class B {}
impl B as Code {
  fn Get(unused self) -> i64 { return 2; }
}

fn Consume(x: i64);

fn ForEach[... each T: Code](... each x: each T) {
  ... Consume(each x.Get());
}

fn Call(a: A, b: B) {
  ForEach(a, b, a);
  ForEach();
}

// --- layout.carbon
library "[[@TEST_NAME]]";

fn Add(a: i64, b: i64) -> i64 = "int.sadd";

fn One[V: type](unused v: V) -> i64 { return 1; }

fn Count[... each T: type](... each x: each T) -> i64 {
  var n: i64 = 0;
  ... n = Add(n, One(each x));
  return n;
}

fn Call() -> i64 {
  return Count(1 as i64, true, 2 as i32);
}

// --- forward.carbon
library "[[@TEST_NAME]]";

interface Code {
  fn Get(self) -> i64;
}

class A {}
impl A as Code {
  fn Get(unused self) -> i64 { return 1; }
}

class B {}
impl B as Code {
  fn Get(unused self) -> i64 { return 2; }
}

fn Consume(x: i64);

fn ForEach[... each T: Code](... each x: each T) {
  ... Consume(each x.Get());
}

fn Forward[... each U: Code](... each y: each U) {
  ForEach(... each y);
}

fn Call(a: A, b: B) {
  Forward(a, b);
}

// --- lib.carbon
library "[[@TEST_NAME]]";

interface Code {
  fn Get(self) -> i64;
}

class A {}
impl A as Code {
  fn Get(unused self) -> i64 { return 1; }
}

class B {}
impl B as Code {
  fn Get(unused self) -> i64 { return 2; }
}

fn Consume(x: i64);

fn ForEach[... each T: Code](... each x: each T) {
  ... Consume(each x.Get());
}

fn Add(a: i64, b: i64) -> i64 = "int.sadd";

fn One[V: type](unused v: V) -> i64 { return 1; }

fn Count[... each T: type](... each x: each T) -> i64 {
  var n: i64 = 0;
  ... n = Add(n, One(each x));
  return n;
}

// --- use.carbon
library "[[@TEST_NAME]]";

import library "lib";

fn Call(a: A, b: B) -> i64 {
  ForEach(a, b, a);
  return Count(1 as i64, true, 2 as i32);
}

// --- generic_caller.carbon
library "[[@TEST_NAME]]";

interface Code {
  fn Get(self) -> i64;
}

class A {}
impl A as Code {
  fn Get(unused self) -> i64 { return 1; }
}

class B {}
impl B as Code {
  fn Get(unused self) -> i64 { return 2; }
}

fn Consume(x: i64);

fn ForEach[... each T: Code](... each x: each T) {
  ... Consume(each x.Get());
}

fn Caller[T: Code, U: Code](x: T, y: U) {
  ForEach(x, y, x);
}

fn Call(a: A, b: B) {
  Caller(a, b);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'call.carbon'
// CHECK:STDOUT: source_filename = "call.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @.0e2.loc25_11.7 = internal constant {} zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CGet.A.Main:Code.Main"(ptr %self) #0 !dbg !45 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 1, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CGet.B.Main:Code.Main"(ptr %self) #0 !dbg !52 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 2, !dbg !57
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CConsume.Main(i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr %a, ptr %b) #0 !dbg !59 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_11.3.pack = alloca { ptr, ptr, ptr }, align 8, !dbg !64
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc24_11.3.pack), !dbg !64
// CHECK:STDOUT:   %.loc24_11.3.pack.elem = getelementptr inbounds i8, ptr %.loc24_11.3.pack, i64 0, !dbg !64
// CHECK:STDOUT:   store ptr %a, ptr %.loc24_11.3.pack.elem, align 8, !dbg !64
// CHECK:STDOUT:   %.loc24_11.3.pack.elem1 = getelementptr inbounds i8, ptr %.loc24_11.3.pack, i64 8, !dbg !64
// CHECK:STDOUT:   store ptr %b, ptr %.loc24_11.3.pack.elem1, align 8, !dbg !64
// CHECK:STDOUT:   %.loc24_11.3.pack.elem2 = getelementptr inbounds i8, ptr %.loc24_11.3.pack, i64 16, !dbg !64
// CHECK:STDOUT:   store ptr %a, ptr %.loc24_11.3.pack.elem2, align 8, !dbg !64
// CHECK:STDOUT:   call void @_CForEach.Main.8e0cf7c81998970e(ptr %.loc24_11.3.pack), !dbg !67
// CHECK:STDOUT:   call void @_CForEach.Main.7bc2c31d91944def(ptr @.0e2.loc25_11.7), !dbg !70
// CHECK:STDOUT:   ret void, !dbg !71
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CForEach.Main.8e0cf7c81998970e(ptr %x) #0 !dbg !73 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_15.5.pack.elem = getelementptr inbounds i8, ptr %x, i64 0, !dbg !77
// CHECK:STDOUT:   %.loc20_15.5.pack.elem.load = load ptr, ptr %.loc20_15.5.pack.elem, align 8, !dbg !77
// CHECK:STDOUT:   %Code.WithSelf.Get.call = call i64 @"_CGet.A.Main:Code.Main"(ptr %.loc20_15.5.pack.elem.load), !dbg !77
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %Code.WithSelf.Get.call), !dbg !78
// CHECK:STDOUT:   %.loc20_15.5.pack.elem1 = getelementptr inbounds i8, ptr %x, i64 8, !dbg !77
// CHECK:STDOUT:   %.loc20_15.5.pack.elem.load2 = load ptr, ptr %.loc20_15.5.pack.elem1, align 8, !dbg !77
// CHECK:STDOUT:   %Code.WithSelf.Get.call3 = call i64 @"_CGet.B.Main:Code.Main"(ptr %.loc20_15.5.pack.elem.load2), !dbg !77
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %Code.WithSelf.Get.call3), !dbg !78
// CHECK:STDOUT:   %.loc20_15.5.pack.elem4 = getelementptr inbounds i8, ptr %x, i64 16, !dbg !77
// CHECK:STDOUT:   %.loc20_15.5.pack.elem.load5 = load ptr, ptr %.loc20_15.5.pack.elem4, align 8, !dbg !77
// CHECK:STDOUT:   %Code.WithSelf.Get.call6 = call i64 @"_CGet.A.Main:Code.Main"(ptr %.loc20_15.5.pack.elem.load5), !dbg !77
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %Code.WithSelf.Get.call6), !dbg !78
// CHECK:STDOUT:   ret void, !dbg !79
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CForEach.Main.7bc2c31d91944def(ptr %x) #0 !dbg !81 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !85
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!36}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !35 = !DIFile(filename: "call.carbon", directory: "")
// CHECK:STDOUT: !36 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !35, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !37 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !38 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !39 = !{!37, !38}
// CHECK:STDOUT: !40 = !DISubroutineType(types: !39)
// CHECK:STDOUT: !43 = !{null, !38, !38}
// CHECK:STDOUT: !44 = !DISubroutineType(types: !43)
// CHECK:STDOUT: !45 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.A.Main:Code.Main", scope: null, file: !35, line: 9, type: !40, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !51)
// CHECK:STDOUT: !46 = !DILocalVariable(arg: 1, scope: !45, type: !38)
// CHECK:STDOUT: !50 = !DILocation(line: 9, column: 32, scope: !45)
// CHECK:STDOUT: !51 = !{!46}
// CHECK:STDOUT: !52 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.B.Main:Code.Main", scope: null, file: !35, line: 14, type: !40, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !58)
// CHECK:STDOUT: !53 = !DILocalVariable(arg: 1, scope: !52, type: !38)
// CHECK:STDOUT: !57 = !DILocation(line: 14, column: 32, scope: !52)
// CHECK:STDOUT: !58 = !{!53}
// CHECK:STDOUT: !59 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !35, line: 23, type: !44, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !72)
// CHECK:STDOUT: !60 = !DILocalVariable(arg: 1, scope: !59, type: !38)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 2, scope: !59, type: !38)
// CHECK:STDOUT: !64 = !DILocation(line: 24, column: 11, scope: !59)
// CHECK:STDOUT: !67 = !DILocation(line: 24, column: 3, scope: !59)
// CHECK:STDOUT: !68 = !{null, !38}
// CHECK:STDOUT: !69 = !DISubroutineType(types: !68)
// CHECK:STDOUT: !70 = !DILocation(line: 25, column: 3, scope: !59)
// CHECK:STDOUT: !71 = !DILocation(line: 23, column: 1, scope: !59)
// CHECK:STDOUT: !72 = !{!60, !61}
// CHECK:STDOUT: !73 = distinct !DISubprogram(name: "ForEach", linkageName: "_CForEach.Main.8e0cf7c81998970e", scope: null, file: !35, line: 19, type: !69, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !80)
// CHECK:STDOUT: !74 = !DILocalVariable(arg: 1, scope: !73, type: !38)
// CHECK:STDOUT: !77 = !DILocation(line: 20, column: 15, scope: !73)
// CHECK:STDOUT: !78 = !DILocation(line: 20, column: 7, scope: !73)
// CHECK:STDOUT: !79 = !DILocation(line: 19, column: 1, scope: !73)
// CHECK:STDOUT: !80 = !{!74}
// CHECK:STDOUT: !81 = distinct !DISubprogram(name: "ForEach", linkageName: "_CForEach.Main.7bc2c31d91944def", scope: null, file: !35, line: 19, type: !69, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !86)
// CHECK:STDOUT: !82 = !DILocalVariable(arg: 1, scope: !81, type: !38)
// CHECK:STDOUT: !85 = !DILocation(line: 19, column: 1, scope: !81)
// CHECK:STDOUT: !86 = !{!82}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'layout.carbon'
// CHECK:STDOUT: source_filename = "layout.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @.b0d.loc14_18.5 = internal constant { i64, i1, i32 } { i64 1, i1 true, i32 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main() #0 !dbg !91 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Count.call = call i64 @_CCount.Main.2041c16f1017a50c(ptr @.b0d.loc14_18.5), !dbg !95
// CHECK:STDOUT:   ret i64 %Count.call, !dbg !96
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CCount.Main.2041c16f1017a50c(ptr %x) #0 !dbg !97 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %n.var = alloca i64, align 8, !dbg !102
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %n.var), !dbg !102
// CHECK:STDOUT:   store i64 0, ptr %n.var, align 8, !dbg !102
// CHECK:STDOUT:   %.loc9_22.4.pack.elem = getelementptr inbounds i8, ptr %x, i64 0, !dbg !107
// CHECK:STDOUT:   %.loc9_22.4.pack.elem.load = load i64, ptr %.loc9_22.4.pack.elem, align 8, !dbg !107
// CHECK:STDOUT:   %One.call = call i64 @_COne.Main.91c23f20d9f8e694(i64 %.loc9_22.4.pack.elem.load), !dbg !108
// CHECK:STDOUT:   %.loc9_15 = load i64, ptr %n.var, align 8, !dbg !106
// CHECK:STDOUT:   %Add.call = add i64 %.loc9_15, %One.call, !dbg !111
// CHECK:STDOUT:   store i64 %Add.call, ptr %n.var, align 8, !dbg !105
// CHECK:STDOUT:   %.loc9_22.4.pack.elem1 = getelementptr inbounds i8, ptr %x, i64 8, !dbg !107
// CHECK:STDOUT:   %.loc9_22.4.pack.elem.load2 = load i8, ptr %.loc9_22.4.pack.elem1, align 1, !dbg !107
// CHECK:STDOUT:   %.loc9_22.4 = trunc i8 %.loc9_22.4.pack.elem.load2 to i1, !dbg !107
// CHECK:STDOUT:   %One.call3 = call i64 @_COne.Main.a4c7fafe8a72cac4(i1 %.loc9_22.4), !dbg !108
// CHECK:STDOUT:   %.loc9_154 = load i64, ptr %n.var, align 8, !dbg !106
// CHECK:STDOUT:   %Add.call5 = add i64 %.loc9_154, %One.call3, !dbg !111
// CHECK:STDOUT:   store i64 %Add.call5, ptr %n.var, align 8, !dbg !105
// CHECK:STDOUT:   %.loc9_22.4.pack.elem6 = getelementptr inbounds i8, ptr %x, i64 12, !dbg !107
// CHECK:STDOUT:   %.loc9_22.4.pack.elem.load7 = load i32, ptr %.loc9_22.4.pack.elem6, align 4, !dbg !107
// CHECK:STDOUT:   %One.call8 = call i64 @_COne.Main.55456748a8a2eb70(i32 %.loc9_22.4.pack.elem.load7), !dbg !108
// CHECK:STDOUT:   %.loc9_159 = load i64, ptr %n.var, align 8, !dbg !106
// CHECK:STDOUT:   %Add.call10 = add i64 %.loc9_159, %One.call8, !dbg !111
// CHECK:STDOUT:   store i64 %Add.call10, ptr %n.var, align 8, !dbg !105
// CHECK:STDOUT:   %.loc10 = load i64, ptr %n.var, align 8, !dbg !114
// CHECK:STDOUT:   ret i64 %.loc10, !dbg !115
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_COne.Main.91c23f20d9f8e694(i64 %v) #0 !dbg !117 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 1, !dbg !122
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_COne.Main.a4c7fafe8a72cac4(i1 %v) #0 !dbg !124 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 1, !dbg !129
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_COne.Main.55456748a8a2eb70(i32 %v) #0 !dbg !131 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 1, !dbg !136
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!88}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !37 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !38 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !39 = !{!37, !38}
// CHECK:STDOUT: !40 = !DISubroutineType(types: !39)
// CHECK:STDOUT: !87 = !DIFile(filename: "layout.carbon", directory: "")
// CHECK:STDOUT: !88 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !87, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !89 = !{!37}
// CHECK:STDOUT: !90 = !DISubroutineType(types: !89)
// CHECK:STDOUT: !91 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !87, line: 13, type: !90, spFlags: DISPFlagDefinition, unit: !88)
// CHECK:STDOUT: !95 = !DILocation(line: 14, column: 10, scope: !91)
// CHECK:STDOUT: !96 = !DILocation(line: 14, column: 3, scope: !91)
// CHECK:STDOUT: !97 = distinct !DISubprogram(name: "Count", linkageName: "_CCount.Main.2041c16f1017a50c", scope: null, file: !87, line: 7, type: !40, spFlags: DISPFlagDefinition, unit: !88, retainedNodes: !116)
// CHECK:STDOUT: !98 = !DILocalVariable(arg: 1, scope: !97, type: !38)
// CHECK:STDOUT: !102 = !DILocation(line: 8, column: 3, scope: !97)
// CHECK:STDOUT: !105 = !DILocation(line: 9, column: 7, scope: !97)
// CHECK:STDOUT: !106 = !DILocation(line: 9, column: 15, scope: !97)
// CHECK:STDOUT: !107 = !DILocation(line: 9, column: 22, scope: !97)
// CHECK:STDOUT: !108 = !DILocation(line: 9, column: 18, scope: !97)
// CHECK:STDOUT: !109 = !{!37, !37}
// CHECK:STDOUT: !110 = !DISubroutineType(types: !109)
// CHECK:STDOUT: !111 = !DILocation(line: 9, column: 11, scope: !97)
// CHECK:STDOUT: !112 = !{!37, !6}
// CHECK:STDOUT: !113 = !DISubroutineType(types: !112)
// CHECK:STDOUT: !114 = !DILocation(line: 10, column: 10, scope: !97)
// CHECK:STDOUT: !115 = !DILocation(line: 10, column: 3, scope: !97)
// CHECK:STDOUT: !116 = !{!98}
// CHECK:STDOUT: !117 = distinct !DISubprogram(name: "One", linkageName: "_COne.Main.91c23f20d9f8e694", scope: null, file: !87, line: 5, type: !110, spFlags: DISPFlagDefinition, unit: !88, retainedNodes: !123)
// CHECK:STDOUT: !118 = !DILocalVariable(arg: 1, scope: !117, type: !37)
// CHECK:STDOUT: !122 = !DILocation(line: 5, column: 39, scope: !117)
// CHECK:STDOUT: !123 = !{!118}
// CHECK:STDOUT: !124 = distinct !DISubprogram(name: "One", linkageName: "_COne.Main.a4c7fafe8a72cac4", scope: null, file: !87, line: 5, type: !40, spFlags: DISPFlagDefinition, unit: !88, retainedNodes: !130)
// CHECK:STDOUT: !125 = !DILocalVariable(arg: 1, scope: !124, type: !38)
// CHECK:STDOUT: !129 = !DILocation(line: 5, column: 39, scope: !124)
// CHECK:STDOUT: !130 = !{!125}
// CHECK:STDOUT: !131 = distinct !DISubprogram(name: "One", linkageName: "_COne.Main.55456748a8a2eb70", scope: null, file: !87, line: 5, type: !113, spFlags: DISPFlagDefinition, unit: !88, retainedNodes: !137)
// CHECK:STDOUT: !132 = !DILocalVariable(arg: 1, scope: !131, type: !6)
// CHECK:STDOUT: !136 = !DILocation(line: 5, column: 39, scope: !131)
// CHECK:STDOUT: !137 = !{!132}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'forward.carbon'
// CHECK:STDOUT: source_filename = "forward.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CGet.A.Main:Code.Main"(ptr %self) #0 !dbg !140 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 1, !dbg !145
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CGet.B.Main:Code.Main"(ptr %self) #0 !dbg !147 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 2, !dbg !152
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CConsume.Main(i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr %a, ptr %b) #0 !dbg !154 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc28_11.3.pack = alloca { ptr, ptr }, align 8, !dbg !159
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc28_11.3.pack), !dbg !159
// CHECK:STDOUT:   %.loc28_11.3.pack.elem = getelementptr inbounds i8, ptr %.loc28_11.3.pack, i64 0, !dbg !159
// CHECK:STDOUT:   store ptr %a, ptr %.loc28_11.3.pack.elem, align 8, !dbg !159
// CHECK:STDOUT:   %.loc28_11.3.pack.elem1 = getelementptr inbounds i8, ptr %.loc28_11.3.pack, i64 8, !dbg !159
// CHECK:STDOUT:   store ptr %b, ptr %.loc28_11.3.pack.elem1, align 8, !dbg !159
// CHECK:STDOUT:   call void @_CForward.Main.52ad412d4e0e2654(ptr %.loc28_11.3.pack), !dbg !161
// CHECK:STDOUT:   ret void, !dbg !162
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CForward.Main.52ad412d4e0e2654(ptr %y) #0 !dbg !164 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_11.pack = alloca { ptr, ptr }, align 8, !dbg !167
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc24_11.pack), !dbg !167
// CHECK:STDOUT:   %.loc24_15.5.pack.elem = getelementptr inbounds i8, ptr %y, i64 0, !dbg !168
// CHECK:STDOUT:   %.loc24_15.5.pack.elem.load = load ptr, ptr %.loc24_15.5.pack.elem, align 8, !dbg !168
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds i8, ptr %.loc24_11.pack, i64 0
// CHECK:STDOUT:   store ptr %.loc24_15.5.pack.elem.load, ptr %pack.elem, align 8
// CHECK:STDOUT:   %.loc24_15.5.pack.elem1 = getelementptr inbounds i8, ptr %y, i64 8, !dbg !168
// CHECK:STDOUT:   %.loc24_15.5.pack.elem.load2 = load ptr, ptr %.loc24_15.5.pack.elem1, align 8, !dbg !168
// CHECK:STDOUT:   %pack.elem3 = getelementptr inbounds i8, ptr %.loc24_11.pack, i64 8
// CHECK:STDOUT:   store ptr %.loc24_15.5.pack.elem.load2, ptr %pack.elem3, align 8
// CHECK:STDOUT:   call void @_CForEach.Main.52ad412d4e0e2654(ptr %.loc24_11.pack), !dbg !169
// CHECK:STDOUT:   ret void, !dbg !170
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CForEach.Main.52ad412d4e0e2654(ptr %x) #0 !dbg !172 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_15.5.pack.elem = getelementptr inbounds i8, ptr %x, i64 0, !dbg !176
// CHECK:STDOUT:   %.loc20_15.5.pack.elem.load = load ptr, ptr %.loc20_15.5.pack.elem, align 8, !dbg !176
// CHECK:STDOUT:   %Code.WithSelf.Get.call = call i64 @"_CGet.A.Main:Code.Main"(ptr %.loc20_15.5.pack.elem.load), !dbg !176
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %Code.WithSelf.Get.call), !dbg !177
// CHECK:STDOUT:   %.loc20_15.5.pack.elem1 = getelementptr inbounds i8, ptr %x, i64 8, !dbg !176
// CHECK:STDOUT:   %.loc20_15.5.pack.elem.load2 = load ptr, ptr %.loc20_15.5.pack.elem1, align 8, !dbg !176
// CHECK:STDOUT:   %Code.WithSelf.Get.call3 = call i64 @"_CGet.B.Main:Code.Main"(ptr %.loc20_15.5.pack.elem.load2), !dbg !176
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %Code.WithSelf.Get.call3), !dbg !177
// CHECK:STDOUT:   ret void, !dbg !178
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!139}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !37 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !38 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !39 = !{!37, !38}
// CHECK:STDOUT: !40 = !DISubroutineType(types: !39)
// CHECK:STDOUT: !43 = !{null, !38, !38}
// CHECK:STDOUT: !44 = !DISubroutineType(types: !43)
// CHECK:STDOUT: !68 = !{null, !38}
// CHECK:STDOUT: !69 = !DISubroutineType(types: !68)
// CHECK:STDOUT: !138 = !DIFile(filename: "forward.carbon", directory: "")
// CHECK:STDOUT: !139 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !138, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !140 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.A.Main:Code.Main", scope: null, file: !138, line: 9, type: !40, spFlags: DISPFlagDefinition, unit: !139, retainedNodes: !146)
// CHECK:STDOUT: !141 = !DILocalVariable(arg: 1, scope: !140, type: !38)
// CHECK:STDOUT: !145 = !DILocation(line: 9, column: 32, scope: !140)
// CHECK:STDOUT: !146 = !{!141}
// CHECK:STDOUT: !147 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.B.Main:Code.Main", scope: null, file: !138, line: 14, type: !40, spFlags: DISPFlagDefinition, unit: !139, retainedNodes: !153)
// CHECK:STDOUT: !148 = !DILocalVariable(arg: 1, scope: !147, type: !38)
// CHECK:STDOUT: !152 = !DILocation(line: 14, column: 32, scope: !147)
// CHECK:STDOUT: !153 = !{!148}
// CHECK:STDOUT: !154 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !138, line: 27, type: !44, spFlags: DISPFlagDefinition, unit: !139, retainedNodes: !163)
// CHECK:STDOUT: !155 = !DILocalVariable(arg: 1, scope: !154, type: !38)
// CHECK:STDOUT: !156 = !DILocalVariable(arg: 2, scope: !154, type: !38)
// CHECK:STDOUT: !159 = !DILocation(line: 28, column: 11, scope: !154)
// CHECK:STDOUT: !161 = !DILocation(line: 28, column: 3, scope: !154)
// CHECK:STDOUT: !162 = !DILocation(line: 27, column: 1, scope: !154)
// CHECK:STDOUT: !163 = !{!155, !156}
// CHECK:STDOUT: !164 = distinct !DISubprogram(name: "Forward", linkageName: "_CForward.Main.52ad412d4e0e2654", scope: null, file: !138, line: 23, type: !69, spFlags: DISPFlagDefinition, unit: !139, retainedNodes: !171)
// CHECK:STDOUT: !165 = !DILocalVariable(arg: 1, scope: !164, type: !38)
// CHECK:STDOUT: !167 = !DILocation(line: 24, column: 11, scope: !164)
// CHECK:STDOUT: !168 = !DILocation(line: 24, column: 15, scope: !164)
// CHECK:STDOUT: !169 = !DILocation(line: 24, column: 3, scope: !164)
// CHECK:STDOUT: !170 = !DILocation(line: 23, column: 1, scope: !164)
// CHECK:STDOUT: !171 = !{!165}
// CHECK:STDOUT: !172 = distinct !DISubprogram(name: "ForEach", linkageName: "_CForEach.Main.52ad412d4e0e2654", scope: null, file: !138, line: 19, type: !69, spFlags: DISPFlagDefinition, unit: !139, retainedNodes: !179)
// CHECK:STDOUT: !173 = !DILocalVariable(arg: 1, scope: !172, type: !38)
// CHECK:STDOUT: !176 = !DILocation(line: 20, column: 15, scope: !172)
// CHECK:STDOUT: !177 = !DILocation(line: 20, column: 7, scope: !172)
// CHECK:STDOUT: !178 = !DILocation(line: 19, column: 1, scope: !172)
// CHECK:STDOUT: !179 = !{!173}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'lib.carbon'
// CHECK:STDOUT: source_filename = "lib.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CGet.A.Main:Code.Main"(ptr %self) #0 !dbg !182 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 1, !dbg !187
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CGet.B.Main:Code.Main"(ptr %self) #0 !dbg !189 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 2, !dbg !194
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CConsume.Main(i64)
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!181}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !37 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !38 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !39 = !{!37, !38}
// CHECK:STDOUT: !40 = !DISubroutineType(types: !39)
// CHECK:STDOUT: !180 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !181 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !180, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !182 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.A.Main:Code.Main", scope: null, file: !180, line: 9, type: !40, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !188)
// CHECK:STDOUT: !183 = !DILocalVariable(arg: 1, scope: !182, type: !38)
// CHECK:STDOUT: !187 = !DILocation(line: 9, column: 32, scope: !182)
// CHECK:STDOUT: !188 = !{!183}
// CHECK:STDOUT: !189 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.B.Main:Code.Main", scope: null, file: !180, line: 14, type: !40, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !195)
// CHECK:STDOUT: !190 = !DILocalVariable(arg: 1, scope: !189, type: !38)
// CHECK:STDOUT: !194 = !DILocation(line: 14, column: 32, scope: !189)
// CHECK:STDOUT: !195 = !{!190}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use.carbon'
// CHECK:STDOUT: source_filename = "use.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @.b0d.loc7_18.5 = internal constant { i64, i1, i32 } { i64 1, i1 true, i32 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main(ptr %a, ptr %b) #0 !dbg !200 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_11.3.pack = alloca { ptr, ptr, ptr }, align 8, !dbg !207
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc6_11.3.pack), !dbg !207
// CHECK:STDOUT:   %.loc6_11.3.pack.elem = getelementptr inbounds i8, ptr %.loc6_11.3.pack, i64 0, !dbg !207
// CHECK:STDOUT:   store ptr %a, ptr %.loc6_11.3.pack.elem, align 8, !dbg !207
// CHECK:STDOUT:   %.loc6_11.3.pack.elem1 = getelementptr inbounds i8, ptr %.loc6_11.3.pack, i64 8, !dbg !207
// CHECK:STDOUT:   store ptr %b, ptr %.loc6_11.3.pack.elem1, align 8, !dbg !207
// CHECK:STDOUT:   %.loc6_11.3.pack.elem2 = getelementptr inbounds i8, ptr %.loc6_11.3.pack, i64 16, !dbg !207
// CHECK:STDOUT:   store ptr %a, ptr %.loc6_11.3.pack.elem2, align 8, !dbg !207
// CHECK:STDOUT:   call void @_CForEach.Main.472a0ee31b6570c3(ptr %.loc6_11.3.pack), !dbg !210
// CHECK:STDOUT:   %Count.call = call i64 @_CCount.Main.2041c16f1017a50c(ptr @.b0d.loc7_18.5), !dbg !212
// CHECK:STDOUT:   ret i64 %Count.call, !dbg !213
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @"_CGet.A.Main:Code.Main"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @"_CGet.B.Main:Code.Main"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CForEach.Main.472a0ee31b6570c3(ptr %x) #0 !dbg !215 {
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds i8, ptr %x, i64 0, !dbg !219
// CHECK:STDOUT:   %pack.elem.load = load ptr, ptr %pack.elem, align 8, !dbg !219
// CHECK:STDOUT:   %1 = call i64 @"_CGet.A.Main:Code.Main"(ptr %pack.elem.load), !dbg !219
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %1), !dbg !220
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds i8, ptr %x, i64 8, !dbg !219
// CHECK:STDOUT:   %pack.elem.load2 = load ptr, ptr %pack.elem1, align 8, !dbg !219
// CHECK:STDOUT:   %2 = call i64 @"_CGet.B.Main:Code.Main"(ptr %pack.elem.load2), !dbg !219
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %2), !dbg !220
// CHECK:STDOUT:   %pack.elem3 = getelementptr inbounds i8, ptr %x, i64 16, !dbg !219
// CHECK:STDOUT:   %pack.elem.load4 = load ptr, ptr %pack.elem3, align 8, !dbg !219
// CHECK:STDOUT:   %3 = call i64 @"_CGet.A.Main:Code.Main"(ptr %pack.elem.load4), !dbg !219
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %3), !dbg !220
// CHECK:STDOUT:   ret void, !dbg !221
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CCount.Main.2041c16f1017a50c(ptr %x) #0 !dbg !223 {
// CHECK:STDOUT:   %1 = alloca i64, align 8, !dbg !228
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !228
// CHECK:STDOUT:   store i64 0, ptr %1, align 8, !dbg !228
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds i8, ptr %x, i64 0, !dbg !233
// CHECK:STDOUT:   %pack.elem.load = load i64, ptr %pack.elem, align 8, !dbg !233
// CHECK:STDOUT:   %2 = call i64 @_COne.Main.91c23f20d9f8e694(i64 %pack.elem.load), !dbg !234
// CHECK:STDOUT:   %3 = load i64, ptr %1, align 8, !dbg !232
// CHECK:STDOUT:   %4 = add i64 %3, %2, !dbg !235
// CHECK:STDOUT:   store i64 %4, ptr %1, align 8, !dbg !231
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds i8, ptr %x, i64 8, !dbg !233
// CHECK:STDOUT:   %pack.elem.load2 = load i8, ptr %pack.elem1, align 1, !dbg !233
// CHECK:STDOUT:   %5 = trunc i8 %pack.elem.load2 to i1, !dbg !233
// CHECK:STDOUT:   %6 = call i64 @_COne.Main.a4c7fafe8a72cac4(i1 %5), !dbg !234
// CHECK:STDOUT:   %7 = load i64, ptr %1, align 8, !dbg !232
// CHECK:STDOUT:   %8 = add i64 %7, %6, !dbg !235
// CHECK:STDOUT:   store i64 %8, ptr %1, align 8, !dbg !231
// CHECK:STDOUT:   %pack.elem3 = getelementptr inbounds i8, ptr %x, i64 12, !dbg !233
// CHECK:STDOUT:   %pack.elem.load4 = load i32, ptr %pack.elem3, align 4, !dbg !233
// CHECK:STDOUT:   %9 = call i64 @_COne.Main.55456748a8a2eb70(i32 %pack.elem.load4), !dbg !234
// CHECK:STDOUT:   %10 = load i64, ptr %1, align 8, !dbg !232
// CHECK:STDOUT:   %11 = add i64 %10, %9, !dbg !235
// CHECK:STDOUT:   store i64 %11, ptr %1, align 8, !dbg !231
// CHECK:STDOUT:   %12 = load i64, ptr %1, align 8, !dbg !236
// CHECK:STDOUT:   ret i64 %12, !dbg !237
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CConsume.Main(i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_COne.Main.91c23f20d9f8e694(i64 %v) #0 !dbg !239 {
// CHECK:STDOUT:   ret i64 1, !dbg !244
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_COne.Main.a4c7fafe8a72cac4(i1 %v) #0 !dbg !246 {
// CHECK:STDOUT:   ret i64 1, !dbg !251
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_COne.Main.55456748a8a2eb70(i32 %v) #0 !dbg !253 {
// CHECK:STDOUT:   ret i64 1, !dbg !258
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CConsume.Main, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!197}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !37 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !38 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !39 = !{!37, !38}
// CHECK:STDOUT: !40 = !DISubroutineType(types: !39)
// CHECK:STDOUT: !68 = !{null, !38}
// CHECK:STDOUT: !69 = !DISubroutineType(types: !68)
// CHECK:STDOUT: !109 = !{!37, !37}
// CHECK:STDOUT: !110 = !DISubroutineType(types: !109)
// CHECK:STDOUT: !112 = !{!37, !6}
// CHECK:STDOUT: !113 = !DISubroutineType(types: !112)
// CHECK:STDOUT: !180 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !196 = !DIFile(filename: "use.carbon", directory: "")
// CHECK:STDOUT: !197 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !196, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !198 = !{!37, !38, !38}
// CHECK:STDOUT: !199 = !DISubroutineType(types: !198)
// CHECK:STDOUT: !200 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !196, line: 5, type: !199, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !214)
// CHECK:STDOUT: !201 = !DILocalVariable(arg: 1, scope: !200, type: !38)
// CHECK:STDOUT: !202 = !DILocalVariable(arg: 2, scope: !200, type: !38)
// CHECK:STDOUT: !207 = !DILocation(line: 6, column: 11, scope: !200)
// CHECK:STDOUT: !210 = !DILocation(line: 6, column: 3, scope: !200)
// CHECK:STDOUT: !212 = !DILocation(line: 7, column: 10, scope: !200)
// CHECK:STDOUT: !213 = !DILocation(line: 7, column: 3, scope: !200)
// CHECK:STDOUT: !214 = !{!201, !202}
// CHECK:STDOUT: !215 = distinct !DISubprogram(name: "ForEach", linkageName: "_CForEach.Main.472a0ee31b6570c3", scope: null, file: !180, line: 19, type: !69, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !222)
// CHECK:STDOUT: !216 = !DILocalVariable(arg: 1, scope: !215, type: !38)
// CHECK:STDOUT: !219 = !DILocation(line: 20, column: 15, scope: !215)
// CHECK:STDOUT: !220 = !DILocation(line: 20, column: 7, scope: !215)
// CHECK:STDOUT: !221 = !DILocation(line: 19, column: 1, scope: !215)
// CHECK:STDOUT: !222 = !{!216}
// CHECK:STDOUT: !223 = distinct !DISubprogram(name: "Count", linkageName: "_CCount.Main.2041c16f1017a50c", scope: null, file: !180, line: 27, type: !40, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !238)
// CHECK:STDOUT: !224 = !DILocalVariable(arg: 1, scope: !223, type: !38)
// CHECK:STDOUT: !228 = !DILocation(line: 28, column: 3, scope: !223)
// CHECK:STDOUT: !231 = !DILocation(line: 29, column: 7, scope: !223)
// CHECK:STDOUT: !232 = !DILocation(line: 29, column: 15, scope: !223)
// CHECK:STDOUT: !233 = !DILocation(line: 29, column: 22, scope: !223)
// CHECK:STDOUT: !234 = !DILocation(line: 29, column: 18, scope: !223)
// CHECK:STDOUT: !235 = !DILocation(line: 29, column: 11, scope: !223)
// CHECK:STDOUT: !236 = !DILocation(line: 30, column: 10, scope: !223)
// CHECK:STDOUT: !237 = !DILocation(line: 30, column: 3, scope: !223)
// CHECK:STDOUT: !238 = !{!224}
// CHECK:STDOUT: !239 = distinct !DISubprogram(name: "One", linkageName: "_COne.Main.91c23f20d9f8e694", scope: null, file: !180, line: 25, type: !110, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !245)
// CHECK:STDOUT: !240 = !DILocalVariable(arg: 1, scope: !239, type: !37)
// CHECK:STDOUT: !244 = !DILocation(line: 25, column: 39, scope: !239)
// CHECK:STDOUT: !245 = !{!240}
// CHECK:STDOUT: !246 = distinct !DISubprogram(name: "One", linkageName: "_COne.Main.a4c7fafe8a72cac4", scope: null, file: !180, line: 25, type: !40, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !252)
// CHECK:STDOUT: !247 = !DILocalVariable(arg: 1, scope: !246, type: !38)
// CHECK:STDOUT: !251 = !DILocation(line: 25, column: 39, scope: !246)
// CHECK:STDOUT: !252 = !{!247}
// CHECK:STDOUT: !253 = distinct !DISubprogram(name: "One", linkageName: "_COne.Main.55456748a8a2eb70", scope: null, file: !180, line: 25, type: !113, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !259)
// CHECK:STDOUT: !254 = !DILocalVariable(arg: 1, scope: !253, type: !6)
// CHECK:STDOUT: !258 = !DILocation(line: 25, column: 39, scope: !253)
// CHECK:STDOUT: !259 = !{!254}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'generic_caller.carbon'
// CHECK:STDOUT: source_filename = "generic_caller.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CGet.A.Main:Code.Main"(ptr %self) #0 !dbg !262 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 1, !dbg !267
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CGet.B.Main:Code.Main"(ptr %self) #0 !dbg !269 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 2, !dbg !274
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CConsume.Main(i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr %a, ptr %b) #0 !dbg !276 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CCaller.Main.1acc04fe9131b02c(ptr %a, ptr %b), !dbg !283
// CHECK:STDOUT:   ret void, !dbg !284
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CCaller.Main.1acc04fe9131b02c(ptr %x, ptr %y) #0 !dbg !286 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_11.4.pack = alloca { ptr, ptr, ptr }, align 8, !dbg !291
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc24_11.4.pack), !dbg !291
// CHECK:STDOUT:   %.loc24_11.4.pack.elem = getelementptr inbounds i8, ptr %.loc24_11.4.pack, i64 0, !dbg !291
// CHECK:STDOUT:   store ptr %x, ptr %.loc24_11.4.pack.elem, align 8, !dbg !291
// CHECK:STDOUT:   %.loc24_11.4.pack.elem1 = getelementptr inbounds i8, ptr %.loc24_11.4.pack, i64 8, !dbg !291
// CHECK:STDOUT:   store ptr %y, ptr %.loc24_11.4.pack.elem1, align 8, !dbg !291
// CHECK:STDOUT:   %.loc24_11.4.pack.elem2 = getelementptr inbounds i8, ptr %.loc24_11.4.pack, i64 16, !dbg !291
// CHECK:STDOUT:   store ptr %x, ptr %.loc24_11.4.pack.elem2, align 8, !dbg !291
// CHECK:STDOUT:   call void @_CForEach.Main.8e0cf7c81998970e(ptr %.loc24_11.4.pack), !dbg !294
// CHECK:STDOUT:   ret void, !dbg !295
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CForEach.Main.8e0cf7c81998970e(ptr %x) #0 !dbg !297 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_15.5.pack.elem = getelementptr inbounds i8, ptr %x, i64 0, !dbg !301
// CHECK:STDOUT:   %.loc20_15.5.pack.elem.load = load ptr, ptr %.loc20_15.5.pack.elem, align 8, !dbg !301
// CHECK:STDOUT:   %Code.WithSelf.Get.call = call i64 @"_CGet.A.Main:Code.Main"(ptr %.loc20_15.5.pack.elem.load), !dbg !301
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %Code.WithSelf.Get.call), !dbg !302
// CHECK:STDOUT:   %.loc20_15.5.pack.elem1 = getelementptr inbounds i8, ptr %x, i64 8, !dbg !301
// CHECK:STDOUT:   %.loc20_15.5.pack.elem.load2 = load ptr, ptr %.loc20_15.5.pack.elem1, align 8, !dbg !301
// CHECK:STDOUT:   %Code.WithSelf.Get.call3 = call i64 @"_CGet.B.Main:Code.Main"(ptr %.loc20_15.5.pack.elem.load2), !dbg !301
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %Code.WithSelf.Get.call3), !dbg !302
// CHECK:STDOUT:   %.loc20_15.5.pack.elem4 = getelementptr inbounds i8, ptr %x, i64 16, !dbg !301
// CHECK:STDOUT:   %.loc20_15.5.pack.elem.load5 = load ptr, ptr %.loc20_15.5.pack.elem4, align 8, !dbg !301
// CHECK:STDOUT:   %Code.WithSelf.Get.call6 = call i64 @"_CGet.A.Main:Code.Main"(ptr %.loc20_15.5.pack.elem.load5), !dbg !301
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %Code.WithSelf.Get.call6), !dbg !302
// CHECK:STDOUT:   ret void, !dbg !303
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!261}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !37 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !38 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !39 = !{!37, !38}
// CHECK:STDOUT: !40 = !DISubroutineType(types: !39)
// CHECK:STDOUT: !43 = !{null, !38, !38}
// CHECK:STDOUT: !44 = !DISubroutineType(types: !43)
// CHECK:STDOUT: !68 = !{null, !38}
// CHECK:STDOUT: !69 = !DISubroutineType(types: !68)
// CHECK:STDOUT: !260 = !DIFile(filename: "generic_caller.carbon", directory: "")
// CHECK:STDOUT: !261 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !260, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !262 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.A.Main:Code.Main", scope: null, file: !260, line: 9, type: !40, spFlags: DISPFlagDefinition, unit: !261, retainedNodes: !268)
// CHECK:STDOUT: !263 = !DILocalVariable(arg: 1, scope: !262, type: !38)
// CHECK:STDOUT: !267 = !DILocation(line: 9, column: 32, scope: !262)
// CHECK:STDOUT: !268 = !{!263}
// CHECK:STDOUT: !269 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.B.Main:Code.Main", scope: null, file: !260, line: 14, type: !40, spFlags: DISPFlagDefinition, unit: !261, retainedNodes: !275)
// CHECK:STDOUT: !270 = !DILocalVariable(arg: 1, scope: !269, type: !38)
// CHECK:STDOUT: !274 = !DILocation(line: 14, column: 32, scope: !269)
// CHECK:STDOUT: !275 = !{!270}
// CHECK:STDOUT: !276 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !260, line: 27, type: !44, spFlags: DISPFlagDefinition, unit: !261, retainedNodes: !285)
// CHECK:STDOUT: !277 = !DILocalVariable(arg: 1, scope: !276, type: !38)
// CHECK:STDOUT: !278 = !DILocalVariable(arg: 2, scope: !276, type: !38)
// CHECK:STDOUT: !283 = !DILocation(line: 28, column: 3, scope: !276)
// CHECK:STDOUT: !284 = !DILocation(line: 27, column: 1, scope: !276)
// CHECK:STDOUT: !285 = !{!277, !278}
// CHECK:STDOUT: !286 = distinct !DISubprogram(name: "Caller", linkageName: "_CCaller.Main.1acc04fe9131b02c", scope: null, file: !260, line: 23, type: !44, spFlags: DISPFlagDefinition, unit: !261, retainedNodes: !296)
// CHECK:STDOUT: !287 = !DILocalVariable(arg: 1, scope: !286, type: !38)
// CHECK:STDOUT: !288 = !DILocalVariable(arg: 2, scope: !286, type: !38)
// CHECK:STDOUT: !291 = !DILocation(line: 24, column: 11, scope: !286)
// CHECK:STDOUT: !294 = !DILocation(line: 24, column: 3, scope: !286)
// CHECK:STDOUT: !295 = !DILocation(line: 23, column: 1, scope: !286)
// CHECK:STDOUT: !296 = !{!287, !288}
// CHECK:STDOUT: !297 = distinct !DISubprogram(name: "ForEach", linkageName: "_CForEach.Main.8e0cf7c81998970e", scope: null, file: !260, line: 19, type: !69, spFlags: DISPFlagDefinition, unit: !261, retainedNodes: !304)
// CHECK:STDOUT: !298 = !DILocalVariable(arg: 1, scope: !297, type: !38)
// CHECK:STDOUT: !301 = !DILocation(line: 20, column: 15, scope: !297)
// CHECK:STDOUT: !302 = !DILocation(line: 20, column: 7, scope: !297)
// CHECK:STDOUT: !303 = !DILocation(line: 19, column: 1, scope: !297)
// CHECK:STDOUT: !304 = !{!298}
// CHECK:STDOUT:
