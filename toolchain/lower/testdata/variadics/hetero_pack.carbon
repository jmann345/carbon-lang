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
// CHECK:STDOUT:
// CHECK:STDOUT: @.610.loc25_11.7 = internal constant {} zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CGet.A.Main:Code.Main"(ptr %self) #0 !dbg !44 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 1, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CGet.B.Main:Code.Main"(ptr %self) #0 !dbg !51 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 2, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CConsume.Main(i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr %a, ptr %b) #0 !dbg !58 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_11.3.pack = alloca { ptr, ptr, ptr }, align 8, !dbg !63
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc24_11.3.pack), !dbg !63
// CHECK:STDOUT:   %.loc24_11.3.pack.elem = getelementptr inbounds { ptr, ptr, ptr }, ptr %.loc24_11.3.pack, i32 0, i32 0, !dbg !63
// CHECK:STDOUT:   store ptr %a, ptr %.loc24_11.3.pack.elem, align 8, !dbg !63
// CHECK:STDOUT:   %.loc24_11.3.pack.elem1 = getelementptr inbounds { ptr, ptr, ptr }, ptr %.loc24_11.3.pack, i32 0, i32 1, !dbg !63
// CHECK:STDOUT:   store ptr %b, ptr %.loc24_11.3.pack.elem1, align 8, !dbg !63
// CHECK:STDOUT:   %.loc24_11.3.pack.elem2 = getelementptr inbounds { ptr, ptr, ptr }, ptr %.loc24_11.3.pack, i32 0, i32 2, !dbg !63
// CHECK:STDOUT:   store ptr %a, ptr %.loc24_11.3.pack.elem2, align 8, !dbg !63
// CHECK:STDOUT:   call void @_CForEach.Main.a68351f87c3c8f6d(ptr %.loc24_11.3.pack), !dbg !66
// CHECK:STDOUT:   call void @_CForEach.Main.898fb224e7835977(ptr @.610.loc25_11.7), !dbg !69
// CHECK:STDOUT:   ret void, !dbg !70
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CForEach.Main.a68351f87c3c8f6d(ptr %x) #0 !dbg !72 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_15.5.pack.elem = getelementptr inbounds { ptr, ptr, ptr }, ptr %x, i32 0, i32 0, !dbg !76
// CHECK:STDOUT:   %.loc20_15.5.pack.elem.load = load ptr, ptr %.loc20_15.5.pack.elem, align 8, !dbg !76
// CHECK:STDOUT:   %Code.WithSelf.Get.call = call i64 @"_CGet.A.Main:Code.Main"(ptr %.loc20_15.5.pack.elem.load), !dbg !76
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %Code.WithSelf.Get.call), !dbg !77
// CHECK:STDOUT:   %.loc20_15.5.pack.elem1 = getelementptr inbounds { ptr, ptr, ptr }, ptr %x, i32 0, i32 1, !dbg !76
// CHECK:STDOUT:   %.loc20_15.5.pack.elem.load2 = load ptr, ptr %.loc20_15.5.pack.elem1, align 8, !dbg !76
// CHECK:STDOUT:   %Code.WithSelf.Get.call3 = call i64 @"_CGet.B.Main:Code.Main"(ptr %.loc20_15.5.pack.elem.load2), !dbg !76
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %Code.WithSelf.Get.call3), !dbg !77
// CHECK:STDOUT:   %.loc20_15.5.pack.elem4 = getelementptr inbounds { ptr, ptr, ptr }, ptr %x, i32 0, i32 2, !dbg !76
// CHECK:STDOUT:   %.loc20_15.5.pack.elem.load5 = load ptr, ptr %.loc20_15.5.pack.elem4, align 8, !dbg !76
// CHECK:STDOUT:   %Code.WithSelf.Get.call6 = call i64 @"_CGet.A.Main:Code.Main"(ptr %.loc20_15.5.pack.elem.load5), !dbg !76
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %Code.WithSelf.Get.call6), !dbg !77
// CHECK:STDOUT:   ret void, !dbg !78
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CForEach.Main.898fb224e7835977(ptr %x) #0 !dbg !80 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !84
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!35}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !34 = !DIFile(filename: "call.carbon", directory: "")
// CHECK:STDOUT: !35 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !34, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !36 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !37 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !38 = !{!36, !37}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !42 = !{null, !37, !37}
// CHECK:STDOUT: !43 = !DISubroutineType(types: !42)
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.A.Main:Code.Main", scope: null, file: !34, line: 9, type: !39, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !50)
// CHECK:STDOUT: !45 = !DILocalVariable(arg: 1, scope: !44, type: !37)
// CHECK:STDOUT: !49 = !DILocation(line: 9, column: 32, scope: !44)
// CHECK:STDOUT: !50 = !{!45}
// CHECK:STDOUT: !51 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.B.Main:Code.Main", scope: null, file: !34, line: 14, type: !39, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !57)
// CHECK:STDOUT: !52 = !DILocalVariable(arg: 1, scope: !51, type: !37)
// CHECK:STDOUT: !56 = !DILocation(line: 14, column: 32, scope: !51)
// CHECK:STDOUT: !57 = !{!52}
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !34, line: 23, type: !43, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !71)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 1, scope: !58, type: !37)
// CHECK:STDOUT: !60 = !DILocalVariable(arg: 2, scope: !58, type: !37)
// CHECK:STDOUT: !63 = !DILocation(line: 24, column: 11, scope: !58)
// CHECK:STDOUT: !66 = !DILocation(line: 24, column: 3, scope: !58)
// CHECK:STDOUT: !67 = !{null, !37}
// CHECK:STDOUT: !68 = !DISubroutineType(types: !67)
// CHECK:STDOUT: !69 = !DILocation(line: 25, column: 3, scope: !58)
// CHECK:STDOUT: !70 = !DILocation(line: 23, column: 1, scope: !58)
// CHECK:STDOUT: !71 = !{!59, !60}
// CHECK:STDOUT: !72 = distinct !DISubprogram(name: "ForEach", linkageName: "_CForEach.Main.a68351f87c3c8f6d", scope: null, file: !34, line: 19, type: !68, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !79)
// CHECK:STDOUT: !73 = !DILocalVariable(arg: 1, scope: !72, type: !37)
// CHECK:STDOUT: !76 = !DILocation(line: 20, column: 15, scope: !72)
// CHECK:STDOUT: !77 = !DILocation(line: 20, column: 7, scope: !72)
// CHECK:STDOUT: !78 = !DILocation(line: 19, column: 1, scope: !72)
// CHECK:STDOUT: !79 = !{!73}
// CHECK:STDOUT: !80 = distinct !DISubprogram(name: "ForEach", linkageName: "_CForEach.Main.898fb224e7835977", scope: null, file: !34, line: 19, type: !68, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !85)
// CHECK:STDOUT: !81 = !DILocalVariable(arg: 1, scope: !80, type: !37)
// CHECK:STDOUT: !84 = !DILocation(line: 19, column: 1, scope: !80)
// CHECK:STDOUT: !85 = !{!81}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'layout.carbon'
// CHECK:STDOUT: source_filename = "layout.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @.91b.loc14_18.5 = internal constant { i64, i1, i32 } { i64 1, i1 true, i32 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main() #0 !dbg !91 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Count.call = call i64 @_CCount.Main.1334eb7c77a34401(ptr @.91b.loc14_18.5), !dbg !95
// CHECK:STDOUT:   ret i64 %Count.call, !dbg !96
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CCount.Main.1334eb7c77a34401(ptr %x) #0 !dbg !97 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %n.var = alloca i64, align 8, !dbg !102
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %n.var), !dbg !102
// CHECK:STDOUT:   store i64 0, ptr %n.var, align 8, !dbg !102
// CHECK:STDOUT:   %.loc9_22.4.pack.elem = getelementptr inbounds { i64, i1, i32 }, ptr %x, i32 0, i32 0, !dbg !107
// CHECK:STDOUT:   %.loc9_22.4.pack.elem.load = load i64, ptr %.loc9_22.4.pack.elem, align 8, !dbg !107
// CHECK:STDOUT:   %One.call = call i64 @_COne.Main.91c23f20d9f8e694(i64 %.loc9_22.4.pack.elem.load), !dbg !108
// CHECK:STDOUT:   %.loc9_15 = load i64, ptr %n.var, align 8, !dbg !106
// CHECK:STDOUT:   %Add.call = add i64 %.loc9_15, %One.call, !dbg !111
// CHECK:STDOUT:   store i64 %Add.call, ptr %n.var, align 8, !dbg !105
// CHECK:STDOUT:   %.loc9_22.4.pack.elem1 = getelementptr inbounds { i64, i1, i32 }, ptr %x, i32 0, i32 1, !dbg !107
// CHECK:STDOUT:   %.loc9_22.4.pack.elem.load2 = load i8, ptr %.loc9_22.4.pack.elem1, align 1, !dbg !107
// CHECK:STDOUT:   %.loc9_22.4 = trunc i8 %.loc9_22.4.pack.elem.load2 to i1, !dbg !107
// CHECK:STDOUT:   %One.call3 = call i64 @_COne.Main.a4c7fafe8a72cac4(i1 %.loc9_22.4), !dbg !108
// CHECK:STDOUT:   %.loc9_154 = load i64, ptr %n.var, align 8, !dbg !106
// CHECK:STDOUT:   %Add.call5 = add i64 %.loc9_154, %One.call3, !dbg !111
// CHECK:STDOUT:   store i64 %Add.call5, ptr %n.var, align 8, !dbg !105
// CHECK:STDOUT:   %.loc9_22.4.pack.elem6 = getelementptr inbounds { i64, i1, i32 }, ptr %x, i32 0, i32 2, !dbg !107
// CHECK:STDOUT:   %.loc9_22.4.pack.elem.load7 = load i32, ptr %.loc9_22.4.pack.elem6, align 4, !dbg !107
// CHECK:STDOUT:   %One.call8 = call i64 @_COne.Main.55456748a8a2eb70(i32 %.loc9_22.4.pack.elem.load7), !dbg !108
// CHECK:STDOUT:   %.loc9_159 = load i64, ptr %n.var, align 8, !dbg !106
// CHECK:STDOUT:   %Add.call10 = add i64 %.loc9_159, %One.call8, !dbg !111
// CHECK:STDOUT:   store i64 %Add.call10, ptr %n.var, align 8, !dbg !105
// CHECK:STDOUT:   %.loc10 = load i64, ptr %n.var, align 8, !dbg !114
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %n.var), !dbg !102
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
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !138 {
// CHECK:STDOUT:   ret void, !dbg !143
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!87}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !26 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !36 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !37 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !38 = !{!36, !37}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !40 = !{null, !36}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !86 = !DIFile(filename: "layout.carbon", directory: "")
// CHECK:STDOUT: !87 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !86, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !88 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !89 = !{!36}
// CHECK:STDOUT: !90 = !DISubroutineType(types: !89)
// CHECK:STDOUT: !91 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !86, line: 13, type: !90, spFlags: DISPFlagDefinition, unit: !87)
// CHECK:STDOUT: !95 = !DILocation(line: 14, column: 10, scope: !91)
// CHECK:STDOUT: !96 = !DILocation(line: 14, column: 3, scope: !91)
// CHECK:STDOUT: !97 = distinct !DISubprogram(name: "Count", linkageName: "_CCount.Main.1334eb7c77a34401", scope: null, file: !86, line: 7, type: !39, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !116)
// CHECK:STDOUT: !98 = !DILocalVariable(arg: 1, scope: !97, type: !37)
// CHECK:STDOUT: !102 = !DILocation(line: 8, column: 3, scope: !97)
// CHECK:STDOUT: !105 = !DILocation(line: 9, column: 7, scope: !97)
// CHECK:STDOUT: !106 = !DILocation(line: 9, column: 15, scope: !97)
// CHECK:STDOUT: !107 = !DILocation(line: 9, column: 22, scope: !97)
// CHECK:STDOUT: !108 = !DILocation(line: 9, column: 18, scope: !97)
// CHECK:STDOUT: !109 = !{!36, !36}
// CHECK:STDOUT: !110 = !DISubroutineType(types: !109)
// CHECK:STDOUT: !111 = !DILocation(line: 9, column: 11, scope: !97)
// CHECK:STDOUT: !112 = !{!36, !88}
// CHECK:STDOUT: !113 = !DISubroutineType(types: !112)
// CHECK:STDOUT: !114 = !DILocation(line: 10, column: 10, scope: !97)
// CHECK:STDOUT: !115 = !DILocation(line: 10, column: 3, scope: !97)
// CHECK:STDOUT: !116 = !{!98}
// CHECK:STDOUT: !117 = distinct !DISubprogram(name: "One", linkageName: "_COne.Main.91c23f20d9f8e694", scope: null, file: !86, line: 5, type: !110, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !123)
// CHECK:STDOUT: !118 = !DILocalVariable(arg: 1, scope: !117, type: !36)
// CHECK:STDOUT: !122 = !DILocation(line: 5, column: 39, scope: !117)
// CHECK:STDOUT: !123 = !{!118}
// CHECK:STDOUT: !124 = distinct !DISubprogram(name: "One", linkageName: "_COne.Main.a4c7fafe8a72cac4", scope: null, file: !86, line: 5, type: !39, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !130)
// CHECK:STDOUT: !125 = !DILocalVariable(arg: 1, scope: !124, type: !37)
// CHECK:STDOUT: !129 = !DILocation(line: 5, column: 39, scope: !124)
// CHECK:STDOUT: !130 = !{!125}
// CHECK:STDOUT: !131 = distinct !DISubprogram(name: "One", linkageName: "_COne.Main.55456748a8a2eb70", scope: null, file: !86, line: 5, type: !113, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !137)
// CHECK:STDOUT: !132 = !DILocalVariable(arg: 1, scope: !131, type: !88)
// CHECK:STDOUT: !136 = !DILocation(line: 5, column: 39, scope: !131)
// CHECK:STDOUT: !137 = !{!132}
// CHECK:STDOUT: !138 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !26, line: 32, type: !41, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !144)
// CHECK:STDOUT: !139 = !DILocalVariable(arg: 1, scope: !138, type: !36)
// CHECK:STDOUT: !143 = !DILocation(line: 32, column: 1, scope: !138)
// CHECK:STDOUT: !144 = !{!139}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'forward.carbon'
// CHECK:STDOUT: source_filename = "forward.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CGet.A.Main:Code.Main"(ptr %self) #0 !dbg !147 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 1, !dbg !152
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CGet.B.Main:Code.Main"(ptr %self) #0 !dbg !154 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 2, !dbg !159
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CConsume.Main(i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr %a, ptr %b) #0 !dbg !161 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc28_11.3.pack = alloca { ptr, ptr }, align 8, !dbg !166
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc28_11.3.pack), !dbg !166
// CHECK:STDOUT:   %.loc28_11.3.pack.elem = getelementptr inbounds { ptr, ptr }, ptr %.loc28_11.3.pack, i32 0, i32 0, !dbg !166
// CHECK:STDOUT:   store ptr %a, ptr %.loc28_11.3.pack.elem, align 8, !dbg !166
// CHECK:STDOUT:   %.loc28_11.3.pack.elem1 = getelementptr inbounds { ptr, ptr }, ptr %.loc28_11.3.pack, i32 0, i32 1, !dbg !166
// CHECK:STDOUT:   store ptr %b, ptr %.loc28_11.3.pack.elem1, align 8, !dbg !166
// CHECK:STDOUT:   call void @_CForward.Main.c476c7ad775aab97(ptr %.loc28_11.3.pack), !dbg !168
// CHECK:STDOUT:   ret void, !dbg !169
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CForward.Main.c476c7ad775aab97(ptr %y) #0 !dbg !171 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_11.pack = alloca { ptr, ptr }, align 8, !dbg !174
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc24_11.pack), !dbg !174
// CHECK:STDOUT:   %.loc24_15.5.pack.elem = getelementptr inbounds { ptr, ptr }, ptr %y, i32 0, i32 0, !dbg !175
// CHECK:STDOUT:   %.loc24_15.5.pack.elem.load = load ptr, ptr %.loc24_15.5.pack.elem, align 8, !dbg !175
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds { ptr, ptr }, ptr %.loc24_11.pack, i32 0, i32 0
// CHECK:STDOUT:   store ptr %.loc24_15.5.pack.elem.load, ptr %pack.elem, align 8
// CHECK:STDOUT:   %.loc24_15.5.pack.elem1 = getelementptr inbounds { ptr, ptr }, ptr %y, i32 0, i32 1, !dbg !175
// CHECK:STDOUT:   %.loc24_15.5.pack.elem.load2 = load ptr, ptr %.loc24_15.5.pack.elem1, align 8, !dbg !175
// CHECK:STDOUT:   %pack.elem3 = getelementptr inbounds { ptr, ptr }, ptr %.loc24_11.pack, i32 0, i32 1
// CHECK:STDOUT:   store ptr %.loc24_15.5.pack.elem.load2, ptr %pack.elem3, align 8
// CHECK:STDOUT:   call void @_CForEach.Main.c476c7ad775aab97(ptr %.loc24_11.pack), !dbg !176
// CHECK:STDOUT:   ret void, !dbg !177
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CForEach.Main.c476c7ad775aab97(ptr %x) #0 !dbg !179 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_15.5.pack.elem = getelementptr inbounds { ptr, ptr }, ptr %x, i32 0, i32 0, !dbg !183
// CHECK:STDOUT:   %.loc20_15.5.pack.elem.load = load ptr, ptr %.loc20_15.5.pack.elem, align 8, !dbg !183
// CHECK:STDOUT:   %Code.WithSelf.Get.call = call i64 @"_CGet.A.Main:Code.Main"(ptr %.loc20_15.5.pack.elem.load), !dbg !183
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %Code.WithSelf.Get.call), !dbg !184
// CHECK:STDOUT:   %.loc20_15.5.pack.elem1 = getelementptr inbounds { ptr, ptr }, ptr %x, i32 0, i32 1, !dbg !183
// CHECK:STDOUT:   %.loc20_15.5.pack.elem.load2 = load ptr, ptr %.loc20_15.5.pack.elem1, align 8, !dbg !183
// CHECK:STDOUT:   %Code.WithSelf.Get.call3 = call i64 @"_CGet.B.Main:Code.Main"(ptr %.loc20_15.5.pack.elem.load2), !dbg !183
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %Code.WithSelf.Get.call3), !dbg !184
// CHECK:STDOUT:   ret void, !dbg !185
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!146}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !36 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !37 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !38 = !{!36, !37}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !42 = !{null, !37, !37}
// CHECK:STDOUT: !43 = !DISubroutineType(types: !42)
// CHECK:STDOUT: !67 = !{null, !37}
// CHECK:STDOUT: !68 = !DISubroutineType(types: !67)
// CHECK:STDOUT: !145 = !DIFile(filename: "forward.carbon", directory: "")
// CHECK:STDOUT: !146 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !145, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !147 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.A.Main:Code.Main", scope: null, file: !145, line: 9, type: !39, spFlags: DISPFlagDefinition, unit: !146, retainedNodes: !153)
// CHECK:STDOUT: !148 = !DILocalVariable(arg: 1, scope: !147, type: !37)
// CHECK:STDOUT: !152 = !DILocation(line: 9, column: 32, scope: !147)
// CHECK:STDOUT: !153 = !{!148}
// CHECK:STDOUT: !154 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.B.Main:Code.Main", scope: null, file: !145, line: 14, type: !39, spFlags: DISPFlagDefinition, unit: !146, retainedNodes: !160)
// CHECK:STDOUT: !155 = !DILocalVariable(arg: 1, scope: !154, type: !37)
// CHECK:STDOUT: !159 = !DILocation(line: 14, column: 32, scope: !154)
// CHECK:STDOUT: !160 = !{!155}
// CHECK:STDOUT: !161 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !145, line: 27, type: !43, spFlags: DISPFlagDefinition, unit: !146, retainedNodes: !170)
// CHECK:STDOUT: !162 = !DILocalVariable(arg: 1, scope: !161, type: !37)
// CHECK:STDOUT: !163 = !DILocalVariable(arg: 2, scope: !161, type: !37)
// CHECK:STDOUT: !166 = !DILocation(line: 28, column: 11, scope: !161)
// CHECK:STDOUT: !168 = !DILocation(line: 28, column: 3, scope: !161)
// CHECK:STDOUT: !169 = !DILocation(line: 27, column: 1, scope: !161)
// CHECK:STDOUT: !170 = !{!162, !163}
// CHECK:STDOUT: !171 = distinct !DISubprogram(name: "Forward", linkageName: "_CForward.Main.c476c7ad775aab97", scope: null, file: !145, line: 23, type: !68, spFlags: DISPFlagDefinition, unit: !146, retainedNodes: !178)
// CHECK:STDOUT: !172 = !DILocalVariable(arg: 1, scope: !171, type: !37)
// CHECK:STDOUT: !174 = !DILocation(line: 24, column: 11, scope: !171)
// CHECK:STDOUT: !175 = !DILocation(line: 24, column: 15, scope: !171)
// CHECK:STDOUT: !176 = !DILocation(line: 24, column: 3, scope: !171)
// CHECK:STDOUT: !177 = !DILocation(line: 23, column: 1, scope: !171)
// CHECK:STDOUT: !178 = !{!172}
// CHECK:STDOUT: !179 = distinct !DISubprogram(name: "ForEach", linkageName: "_CForEach.Main.c476c7ad775aab97", scope: null, file: !145, line: 19, type: !68, spFlags: DISPFlagDefinition, unit: !146, retainedNodes: !186)
// CHECK:STDOUT: !180 = !DILocalVariable(arg: 1, scope: !179, type: !37)
// CHECK:STDOUT: !183 = !DILocation(line: 20, column: 15, scope: !179)
// CHECK:STDOUT: !184 = !DILocation(line: 20, column: 7, scope: !179)
// CHECK:STDOUT: !185 = !DILocation(line: 19, column: 1, scope: !179)
// CHECK:STDOUT: !186 = !{!180}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'lib.carbon'
// CHECK:STDOUT: source_filename = "lib.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CGet.A.Main:Code.Main"(ptr %self) #0 !dbg !189 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 1, !dbg !194
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CGet.B.Main:Code.Main"(ptr %self) #0 !dbg !196 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 2, !dbg !201
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CConsume.Main(i64)
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!188}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !36 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !37 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !38 = !{!36, !37}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !187 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !188 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !187, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !189 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.A.Main:Code.Main", scope: null, file: !187, line: 9, type: !39, spFlags: DISPFlagDefinition, unit: !188, retainedNodes: !195)
// CHECK:STDOUT: !190 = !DILocalVariable(arg: 1, scope: !189, type: !37)
// CHECK:STDOUT: !194 = !DILocation(line: 9, column: 32, scope: !189)
// CHECK:STDOUT: !195 = !{!190}
// CHECK:STDOUT: !196 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.B.Main:Code.Main", scope: null, file: !187, line: 14, type: !39, spFlags: DISPFlagDefinition, unit: !188, retainedNodes: !202)
// CHECK:STDOUT: !197 = !DILocalVariable(arg: 1, scope: !196, type: !37)
// CHECK:STDOUT: !201 = !DILocation(line: 14, column: 32, scope: !196)
// CHECK:STDOUT: !202 = !{!197}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use.carbon'
// CHECK:STDOUT: source_filename = "use.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @.91b.loc7_18.5 = internal constant { i64, i1, i32 } { i64 1, i1 true, i32 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main(ptr %a, ptr %b) #0 !dbg !207 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_11.3.pack = alloca { ptr, ptr, ptr }, align 8, !dbg !214
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc6_11.3.pack), !dbg !214
// CHECK:STDOUT:   %.loc6_11.3.pack.elem = getelementptr inbounds { ptr, ptr, ptr }, ptr %.loc6_11.3.pack, i32 0, i32 0, !dbg !214
// CHECK:STDOUT:   store ptr %a, ptr %.loc6_11.3.pack.elem, align 8, !dbg !214
// CHECK:STDOUT:   %.loc6_11.3.pack.elem1 = getelementptr inbounds { ptr, ptr, ptr }, ptr %.loc6_11.3.pack, i32 0, i32 1, !dbg !214
// CHECK:STDOUT:   store ptr %b, ptr %.loc6_11.3.pack.elem1, align 8, !dbg !214
// CHECK:STDOUT:   %.loc6_11.3.pack.elem2 = getelementptr inbounds { ptr, ptr, ptr }, ptr %.loc6_11.3.pack, i32 0, i32 2, !dbg !214
// CHECK:STDOUT:   store ptr %a, ptr %.loc6_11.3.pack.elem2, align 8, !dbg !214
// CHECK:STDOUT:   call void @_CForEach.Main.5fd020f59c727035(ptr %.loc6_11.3.pack), !dbg !217
// CHECK:STDOUT:   %Count.call = call i64 @_CCount.Main.1334eb7c77a34401(ptr @.91b.loc7_18.5), !dbg !219
// CHECK:STDOUT:   ret i64 %Count.call, !dbg !220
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
// CHECK:STDOUT: define linkonce_odr void @_CForEach.Main.5fd020f59c727035(ptr %x) #0 !dbg !222 {
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds { ptr, ptr, ptr }, ptr %x, i32 0, i32 0, !dbg !226
// CHECK:STDOUT:   %pack.elem.load = load ptr, ptr %pack.elem, align 8, !dbg !226
// CHECK:STDOUT:   %1 = call i64 @"_CGet.A.Main:Code.Main"(ptr %pack.elem.load), !dbg !226
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %1), !dbg !227
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds { ptr, ptr, ptr }, ptr %x, i32 0, i32 1, !dbg !226
// CHECK:STDOUT:   %pack.elem.load2 = load ptr, ptr %pack.elem1, align 8, !dbg !226
// CHECK:STDOUT:   %2 = call i64 @"_CGet.B.Main:Code.Main"(ptr %pack.elem.load2), !dbg !226
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %2), !dbg !227
// CHECK:STDOUT:   %pack.elem3 = getelementptr inbounds { ptr, ptr, ptr }, ptr %x, i32 0, i32 2, !dbg !226
// CHECK:STDOUT:   %pack.elem.load4 = load ptr, ptr %pack.elem3, align 8, !dbg !226
// CHECK:STDOUT:   %3 = call i64 @"_CGet.A.Main:Code.Main"(ptr %pack.elem.load4), !dbg !226
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %3), !dbg !227
// CHECK:STDOUT:   ret void, !dbg !228
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CCount.Main.1334eb7c77a34401(ptr %x) #0 !dbg !230 {
// CHECK:STDOUT:   %1 = alloca i64, align 8, !dbg !235
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !235
// CHECK:STDOUT:   store i64 0, ptr %1, align 8, !dbg !235
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds { i64, i1, i32 }, ptr %x, i32 0, i32 0, !dbg !240
// CHECK:STDOUT:   %pack.elem.load = load i64, ptr %pack.elem, align 8, !dbg !240
// CHECK:STDOUT:   %2 = call i64 @_COne.Main.91c23f20d9f8e694(i64 %pack.elem.load), !dbg !241
// CHECK:STDOUT:   %3 = load i64, ptr %1, align 8, !dbg !239
// CHECK:STDOUT:   %4 = add i64 %3, %2, !dbg !242
// CHECK:STDOUT:   store i64 %4, ptr %1, align 8, !dbg !238
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds { i64, i1, i32 }, ptr %x, i32 0, i32 1, !dbg !240
// CHECK:STDOUT:   %pack.elem.load2 = load i8, ptr %pack.elem1, align 1, !dbg !240
// CHECK:STDOUT:   %5 = trunc i8 %pack.elem.load2 to i1, !dbg !240
// CHECK:STDOUT:   %6 = call i64 @_COne.Main.a4c7fafe8a72cac4(i1 %5), !dbg !241
// CHECK:STDOUT:   %7 = load i64, ptr %1, align 8, !dbg !239
// CHECK:STDOUT:   %8 = add i64 %7, %6, !dbg !242
// CHECK:STDOUT:   store i64 %8, ptr %1, align 8, !dbg !238
// CHECK:STDOUT:   %pack.elem3 = getelementptr inbounds { i64, i1, i32 }, ptr %x, i32 0, i32 2, !dbg !240
// CHECK:STDOUT:   %pack.elem.load4 = load i32, ptr %pack.elem3, align 4, !dbg !240
// CHECK:STDOUT:   %9 = call i64 @_COne.Main.55456748a8a2eb70(i32 %pack.elem.load4), !dbg !241
// CHECK:STDOUT:   %10 = load i64, ptr %1, align 8, !dbg !239
// CHECK:STDOUT:   %11 = add i64 %10, %9, !dbg !242
// CHECK:STDOUT:   store i64 %11, ptr %1, align 8, !dbg !238
// CHECK:STDOUT:   %12 = load i64, ptr %1, align 8, !dbg !243
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %1), !dbg !235
// CHECK:STDOUT:   ret i64 %12, !dbg !244
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CConsume.Main(i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_COne.Main.91c23f20d9f8e694(i64 %v) #0 !dbg !246 {
// CHECK:STDOUT:   ret i64 1, !dbg !251
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_COne.Main.a4c7fafe8a72cac4(i1 %v) #0 !dbg !253 {
// CHECK:STDOUT:   ret i64 1, !dbg !258
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_COne.Main.55456748a8a2eb70(i32 %v) #0 !dbg !260 {
// CHECK:STDOUT:   ret i64 1, !dbg !265
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !267 {
// CHECK:STDOUT:   ret void, !dbg !272
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CConsume.Main, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!204}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !26 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !36 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !37 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !38 = !{!36, !37}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !40 = !{null, !36}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !67 = !{null, !37}
// CHECK:STDOUT: !68 = !DISubroutineType(types: !67)
// CHECK:STDOUT: !88 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !109 = !{!36, !36}
// CHECK:STDOUT: !110 = !DISubroutineType(types: !109)
// CHECK:STDOUT: !112 = !{!36, !88}
// CHECK:STDOUT: !113 = !DISubroutineType(types: !112)
// CHECK:STDOUT: !187 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !203 = !DIFile(filename: "use.carbon", directory: "")
// CHECK:STDOUT: !204 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !203, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !205 = !{!36, !37, !37}
// CHECK:STDOUT: !206 = !DISubroutineType(types: !205)
// CHECK:STDOUT: !207 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !203, line: 5, type: !206, spFlags: DISPFlagDefinition, unit: !204, retainedNodes: !221)
// CHECK:STDOUT: !208 = !DILocalVariable(arg: 1, scope: !207, type: !37)
// CHECK:STDOUT: !209 = !DILocalVariable(arg: 2, scope: !207, type: !37)
// CHECK:STDOUT: !214 = !DILocation(line: 6, column: 11, scope: !207)
// CHECK:STDOUT: !217 = !DILocation(line: 6, column: 3, scope: !207)
// CHECK:STDOUT: !219 = !DILocation(line: 7, column: 10, scope: !207)
// CHECK:STDOUT: !220 = !DILocation(line: 7, column: 3, scope: !207)
// CHECK:STDOUT: !221 = !{!208, !209}
// CHECK:STDOUT: !222 = distinct !DISubprogram(name: "ForEach", linkageName: "_CForEach.Main.5fd020f59c727035", scope: null, file: !187, line: 19, type: !68, spFlags: DISPFlagDefinition, unit: !204, retainedNodes: !229)
// CHECK:STDOUT: !223 = !DILocalVariable(arg: 1, scope: !222, type: !37)
// CHECK:STDOUT: !226 = !DILocation(line: 20, column: 15, scope: !222)
// CHECK:STDOUT: !227 = !DILocation(line: 20, column: 7, scope: !222)
// CHECK:STDOUT: !228 = !DILocation(line: 19, column: 1, scope: !222)
// CHECK:STDOUT: !229 = !{!223}
// CHECK:STDOUT: !230 = distinct !DISubprogram(name: "Count", linkageName: "_CCount.Main.1334eb7c77a34401", scope: null, file: !187, line: 27, type: !39, spFlags: DISPFlagDefinition, unit: !204, retainedNodes: !245)
// CHECK:STDOUT: !231 = !DILocalVariable(arg: 1, scope: !230, type: !37)
// CHECK:STDOUT: !235 = !DILocation(line: 28, column: 3, scope: !230)
// CHECK:STDOUT: !238 = !DILocation(line: 29, column: 7, scope: !230)
// CHECK:STDOUT: !239 = !DILocation(line: 29, column: 15, scope: !230)
// CHECK:STDOUT: !240 = !DILocation(line: 29, column: 22, scope: !230)
// CHECK:STDOUT: !241 = !DILocation(line: 29, column: 18, scope: !230)
// CHECK:STDOUT: !242 = !DILocation(line: 29, column: 11, scope: !230)
// CHECK:STDOUT: !243 = !DILocation(line: 30, column: 10, scope: !230)
// CHECK:STDOUT: !244 = !DILocation(line: 30, column: 3, scope: !230)
// CHECK:STDOUT: !245 = !{!231}
// CHECK:STDOUT: !246 = distinct !DISubprogram(name: "One", linkageName: "_COne.Main.91c23f20d9f8e694", scope: null, file: !187, line: 25, type: !110, spFlags: DISPFlagDefinition, unit: !204, retainedNodes: !252)
// CHECK:STDOUT: !247 = !DILocalVariable(arg: 1, scope: !246, type: !36)
// CHECK:STDOUT: !251 = !DILocation(line: 25, column: 39, scope: !246)
// CHECK:STDOUT: !252 = !{!247}
// CHECK:STDOUT: !253 = distinct !DISubprogram(name: "One", linkageName: "_COne.Main.a4c7fafe8a72cac4", scope: null, file: !187, line: 25, type: !39, spFlags: DISPFlagDefinition, unit: !204, retainedNodes: !259)
// CHECK:STDOUT: !254 = !DILocalVariable(arg: 1, scope: !253, type: !37)
// CHECK:STDOUT: !258 = !DILocation(line: 25, column: 39, scope: !253)
// CHECK:STDOUT: !259 = !{!254}
// CHECK:STDOUT: !260 = distinct !DISubprogram(name: "One", linkageName: "_COne.Main.55456748a8a2eb70", scope: null, file: !187, line: 25, type: !113, spFlags: DISPFlagDefinition, unit: !204, retainedNodes: !266)
// CHECK:STDOUT: !261 = !DILocalVariable(arg: 1, scope: !260, type: !88)
// CHECK:STDOUT: !265 = !DILocation(line: 25, column: 39, scope: !260)
// CHECK:STDOUT: !266 = !{!261}
// CHECK:STDOUT: !267 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !26, line: 32, type: !41, spFlags: DISPFlagDefinition, unit: !204, retainedNodes: !273)
// CHECK:STDOUT: !268 = !DILocalVariable(arg: 1, scope: !267, type: !36)
// CHECK:STDOUT: !272 = !DILocation(line: 32, column: 1, scope: !267)
// CHECK:STDOUT: !273 = !{!268}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'generic_caller.carbon'
// CHECK:STDOUT: source_filename = "generic_caller.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CGet.A.Main:Code.Main"(ptr %self) #0 !dbg !276 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 1, !dbg !281
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CGet.B.Main:Code.Main"(ptr %self) #0 !dbg !283 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 2, !dbg !288
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CConsume.Main(i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr %a, ptr %b) #0 !dbg !290 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CCaller.Main.bb61c1939a998b64(ptr %a, ptr %b), !dbg !297
// CHECK:STDOUT:   ret void, !dbg !298
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CCaller.Main.bb61c1939a998b64(ptr %x, ptr %y) #0 !dbg !300 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_11.4.pack = alloca { ptr, ptr, ptr }, align 8, !dbg !305
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc24_11.4.pack), !dbg !305
// CHECK:STDOUT:   %.loc24_11.4.pack.elem = getelementptr inbounds { ptr, ptr, ptr }, ptr %.loc24_11.4.pack, i32 0, i32 0, !dbg !305
// CHECK:STDOUT:   store ptr %x, ptr %.loc24_11.4.pack.elem, align 8, !dbg !305
// CHECK:STDOUT:   %.loc24_11.4.pack.elem1 = getelementptr inbounds { ptr, ptr, ptr }, ptr %.loc24_11.4.pack, i32 0, i32 1, !dbg !305
// CHECK:STDOUT:   store ptr %y, ptr %.loc24_11.4.pack.elem1, align 8, !dbg !305
// CHECK:STDOUT:   %.loc24_11.4.pack.elem2 = getelementptr inbounds { ptr, ptr, ptr }, ptr %.loc24_11.4.pack, i32 0, i32 2, !dbg !305
// CHECK:STDOUT:   store ptr %x, ptr %.loc24_11.4.pack.elem2, align 8, !dbg !305
// CHECK:STDOUT:   call void @_CForEach.Main.a68351f87c3c8f6d(ptr %.loc24_11.4.pack), !dbg !308
// CHECK:STDOUT:   ret void, !dbg !309
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CForEach.Main.a68351f87c3c8f6d(ptr %x) #0 !dbg !311 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_15.5.pack.elem = getelementptr inbounds { ptr, ptr, ptr }, ptr %x, i32 0, i32 0, !dbg !315
// CHECK:STDOUT:   %.loc20_15.5.pack.elem.load = load ptr, ptr %.loc20_15.5.pack.elem, align 8, !dbg !315
// CHECK:STDOUT:   %Code.WithSelf.Get.call = call i64 @"_CGet.A.Main:Code.Main"(ptr %.loc20_15.5.pack.elem.load), !dbg !315
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %Code.WithSelf.Get.call), !dbg !316
// CHECK:STDOUT:   %.loc20_15.5.pack.elem1 = getelementptr inbounds { ptr, ptr, ptr }, ptr %x, i32 0, i32 1, !dbg !315
// CHECK:STDOUT:   %.loc20_15.5.pack.elem.load2 = load ptr, ptr %.loc20_15.5.pack.elem1, align 8, !dbg !315
// CHECK:STDOUT:   %Code.WithSelf.Get.call3 = call i64 @"_CGet.B.Main:Code.Main"(ptr %.loc20_15.5.pack.elem.load2), !dbg !315
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %Code.WithSelf.Get.call3), !dbg !316
// CHECK:STDOUT:   %.loc20_15.5.pack.elem4 = getelementptr inbounds { ptr, ptr, ptr }, ptr %x, i32 0, i32 2, !dbg !315
// CHECK:STDOUT:   %.loc20_15.5.pack.elem.load5 = load ptr, ptr %.loc20_15.5.pack.elem4, align 8, !dbg !315
// CHECK:STDOUT:   %Code.WithSelf.Get.call6 = call i64 @"_CGet.A.Main:Code.Main"(ptr %.loc20_15.5.pack.elem.load5), !dbg !315
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %Code.WithSelf.Get.call6), !dbg !316
// CHECK:STDOUT:   ret void, !dbg !317
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!275}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !36 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !37 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !38 = !{!36, !37}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !42 = !{null, !37, !37}
// CHECK:STDOUT: !43 = !DISubroutineType(types: !42)
// CHECK:STDOUT: !67 = !{null, !37}
// CHECK:STDOUT: !68 = !DISubroutineType(types: !67)
// CHECK:STDOUT: !274 = !DIFile(filename: "generic_caller.carbon", directory: "")
// CHECK:STDOUT: !275 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !274, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !276 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.A.Main:Code.Main", scope: null, file: !274, line: 9, type: !39, spFlags: DISPFlagDefinition, unit: !275, retainedNodes: !282)
// CHECK:STDOUT: !277 = !DILocalVariable(arg: 1, scope: !276, type: !37)
// CHECK:STDOUT: !281 = !DILocation(line: 9, column: 32, scope: !276)
// CHECK:STDOUT: !282 = !{!277}
// CHECK:STDOUT: !283 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.B.Main:Code.Main", scope: null, file: !274, line: 14, type: !39, spFlags: DISPFlagDefinition, unit: !275, retainedNodes: !289)
// CHECK:STDOUT: !284 = !DILocalVariable(arg: 1, scope: !283, type: !37)
// CHECK:STDOUT: !288 = !DILocation(line: 14, column: 32, scope: !283)
// CHECK:STDOUT: !289 = !{!284}
// CHECK:STDOUT: !290 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !274, line: 27, type: !43, spFlags: DISPFlagDefinition, unit: !275, retainedNodes: !299)
// CHECK:STDOUT: !291 = !DILocalVariable(arg: 1, scope: !290, type: !37)
// CHECK:STDOUT: !292 = !DILocalVariable(arg: 2, scope: !290, type: !37)
// CHECK:STDOUT: !297 = !DILocation(line: 28, column: 3, scope: !290)
// CHECK:STDOUT: !298 = !DILocation(line: 27, column: 1, scope: !290)
// CHECK:STDOUT: !299 = !{!291, !292}
// CHECK:STDOUT: !300 = distinct !DISubprogram(name: "Caller", linkageName: "_CCaller.Main.bb61c1939a998b64", scope: null, file: !274, line: 23, type: !43, spFlags: DISPFlagDefinition, unit: !275, retainedNodes: !310)
// CHECK:STDOUT: !301 = !DILocalVariable(arg: 1, scope: !300, type: !37)
// CHECK:STDOUT: !302 = !DILocalVariable(arg: 2, scope: !300, type: !37)
// CHECK:STDOUT: !305 = !DILocation(line: 24, column: 11, scope: !300)
// CHECK:STDOUT: !308 = !DILocation(line: 24, column: 3, scope: !300)
// CHECK:STDOUT: !309 = !DILocation(line: 23, column: 1, scope: !300)
// CHECK:STDOUT: !310 = !{!301, !302}
// CHECK:STDOUT: !311 = distinct !DISubprogram(name: "ForEach", linkageName: "_CForEach.Main.a68351f87c3c8f6d", scope: null, file: !274, line: 19, type: !68, spFlags: DISPFlagDefinition, unit: !275, retainedNodes: !318)
// CHECK:STDOUT: !312 = !DILocalVariable(arg: 1, scope: !311, type: !37)
// CHECK:STDOUT: !315 = !DILocation(line: 20, column: 15, scope: !311)
// CHECK:STDOUT: !316 = !DILocation(line: 20, column: 7, scope: !311)
// CHECK:STDOUT: !317 = !DILocation(line: 19, column: 1, scope: !311)
// CHECK:STDOUT: !318 = !{!312}
// CHECK:STDOUT:
