// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/variadics/tuple_segment.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/variadics/tuple_segment.carbon

// --- make_tuple.carbon
library "[[@TEST_NAME]]";

fn MakeTuple[... each T: Core.Copy](... each x: each T) -> (... each T) {
  return (... each x);
}

fn Call() -> (i64, bool, i32) {
  return MakeTuple(1 as i64, true, 2 as i32);
}

// --- let.carbon
library "[[@TEST_NAME]]";

fn Add(a: i64, b: i64) -> i64 = "int.sadd";

interface Code {
  fn Get(self) -> i64;
}

impl i64 as Code {
  fn Get(self) -> i64 { return self; }
}

fn Sum[... each T: Code](t: (... each T)) -> i64 {
  let (... each x: each T) = t;
  var total: i64 = 0;
  ... total = Add(total, each x.Get());
  return total;
}

fn Call(t: (i64, i64, i64)) -> i64 {
  return Sum(t);
}

// --- impl.carbon
library "[[@TEST_NAME]]";

fn Add(a: i64, b: i64) -> i64 = "int.sadd";

interface Code {
  fn Get(self) -> i64;
}

impl i64 as Code {
  fn Get(self) -> i64 { return self; }
}

impl forall [... each T: Code] (... each T) as Code {
  fn Get(self) -> i64 {
    let (... each x: each T) = self;
    var total: i64 = 0;
    ... total = Add(total, each x.Get());
    return total;
  }
}

fn Call(t: (i64, (i64, i64))) -> i64 {
  return t.(Code.Get)();
}

// --- one_tuple.carbon
library "[[@TEST_NAME]]";

fn MakeTuple[... each T: Core.Copy](... each x: each T) -> (... each T) {
  return (... each x);
}

fn Call() -> (i64,) {
  return MakeTuple(5 as i64);
}

// --- self_return.carbon
library "[[@TEST_NAME]]";

interface Cp {
  fn Op(self) -> Self;
}

fn Make[T: type](x: T) -> T {
  return Make(x);
}

impl forall [... each T: type] (... each T) as Cp {
  fn Op(self) -> Self { return Make(self); }
}

fn Call(t: (i64, i64, i64, i64)) -> (i64, i64, i64, i64) {
  return t.(Cp.Op)();
}

// --- impl_body.carbon
library "[[@TEST_NAME]]";

interface HasN {
  let N: i64;
}
impl i64 as HasN where .N = 3 {}
impl bool as HasN where .N = 40 {}

interface Sum {
  fn Get(self) -> i64;
}

fn Add(a: i64, b: i64) -> i64 = "int.sadd";

impl forall [... each T: HasN] (... each T) as Sum {
  fn Get(unused self) -> i64 {
    var s: i64 = 0;
    ... s = Add(s, (each T).N);
    return s;
  }
}

fn Call(t: (i64, bool, i64)) -> i64 {
  return t.(Sum.Get)();
}

// --- impl_lib.carbon
library "[[@TEST_NAME]]";

interface HasN {
  let N: i64;
}
impl i64 as HasN where .N = 3 {}
impl bool as HasN where .N = 40 {}

interface Sum {
  fn Get(self) -> i64;
}

fn Add(a: i64, b: i64) -> i64 = "int.sadd";

impl forall [... each T: HasN] (... each T) as Sum {
  fn Get(unused self) -> i64 {
    var s: i64 = 0;
    ... s = Add(s, (each T).N);
    return s;
  }
}

// --- impl_use.carbon
library "[[@TEST_NAME]]";

import library "impl_lib";

fn Call(t: (i64, bool, i64)) -> i64 {
  return t.(Sum.Get)();
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'make_tuple.carbon'
// CHECK:STDOUT: source_filename = "make_tuple.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @.c3e.loc8_22.5 = internal constant { i64, i1, i32 } { i64 1, i1 true, i32 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr sret({ i64, i1, i32 }) %return) #0 !dbg !41 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMakeTuple.Main.4582b5da7ee50d8f(ptr %return, ptr @.c3e.loc8_22.5), !dbg !45
// CHECK:STDOUT:   ret void, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMakeTuple.Main.4582b5da7ee50d8f(ptr sret({ i64, i1, i32 }) %return, ptr %x) #0 !dbg !49 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc4_21.7.pack.elem = getelementptr inbounds i8, ptr %x, i64 0, !dbg !55
// CHECK:STDOUT:   %.loc4_21.7.pack.elem.load = load i64, ptr %.loc4_21.7.pack.elem, align 8, !dbg !55
// CHECK:STDOUT:   %.loc4_21.11.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !55
// CHECK:STDOUT:   store i64 %.loc4_21.7.pack.elem.load, ptr %.loc4_21.11.tuple.elem, align 8, !dbg !55
// CHECK:STDOUT:   %.loc4_21.7.pack.elem1 = getelementptr inbounds i8, ptr %x, i64 8, !dbg !55
// CHECK:STDOUT:   %.loc4_21.7.pack.elem.load2 = load i8, ptr %.loc4_21.7.pack.elem1, align 1, !dbg !55
// CHECK:STDOUT:   %.loc4_21.7 = trunc i8 %.loc4_21.7.pack.elem.load2 to i1, !dbg !55
// CHECK:STDOUT:   %.loc4_21.11.tuple.elem3 = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !55
// CHECK:STDOUT:   %.loc4_21.12 = zext i1 %.loc4_21.7 to i8, !dbg !55
// CHECK:STDOUT:   store i8 %.loc4_21.12, ptr %.loc4_21.11.tuple.elem3, align 1, !dbg !55
// CHECK:STDOUT:   %.loc4_21.7.pack.elem4 = getelementptr inbounds i8, ptr %x, i64 12, !dbg !55
// CHECK:STDOUT:   %.loc4_21.7.pack.elem.load5 = load i32, ptr %.loc4_21.7.pack.elem4, align 4, !dbg !55
// CHECK:STDOUT:   %.loc4_21.11.tuple.elem6 = getelementptr inbounds nuw i8, ptr %return, i64 12, !dbg !55
// CHECK:STDOUT:   store i32 %.loc4_21.7.pack.elem.load5, ptr %.loc4_21.11.tuple.elem6, align 4, !dbg !55
// CHECK:STDOUT:   ret void, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!36}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !35 = !DIFile(filename: "make_tuple.carbon", directory: "")
// CHECK:STDOUT: !36 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !35, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !38 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !39 = !{!38}
// CHECK:STDOUT: !40 = !DISubroutineType(types: !39)
// CHECK:STDOUT: !41 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !35, line: 7, type: !40, spFlags: DISPFlagDefinition, unit: !36)
// CHECK:STDOUT: !45 = !DILocation(line: 8, column: 10, scope: !41)
// CHECK:STDOUT: !46 = !{!38, !38}
// CHECK:STDOUT: !47 = !DISubroutineType(types: !46)
// CHECK:STDOUT: !48 = !DILocation(line: 8, column: 3, scope: !41)
// CHECK:STDOUT: !49 = distinct !DISubprogram(name: "MakeTuple", linkageName: "_CMakeTuple.Main.4582b5da7ee50d8f", scope: null, file: !35, line: 3, type: !47, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !57)
// CHECK:STDOUT: !50 = !DILocalVariable(arg: 1, scope: !49, type: !38)
// CHECK:STDOUT: !55 = !DILocation(line: 4, column: 10, scope: !49)
// CHECK:STDOUT: !56 = !DILocation(line: 4, column: 3, scope: !49)
// CHECK:STDOUT: !57 = !{!50}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let.carbon'
// CHECK:STDOUT: source_filename = "let.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CGet.Int.9025b11fc94ef1f2.Core:Code.Main"(i64 %self) #0 !dbg !64 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 %self, !dbg !70
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main(ptr %t) #0 !dbg !72 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Sum.call = call i64 @_CSum.Main.a9d9eb48b13a8a07(ptr %t), !dbg !78
// CHECK:STDOUT:   ret i64 %Sum.call, !dbg !79
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSum.Main.a9d9eb48b13a8a07(ptr %t) #0 !dbg !81 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %total.var = alloca i64, align 8, !dbg !90
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %total.var), !dbg !90
// CHECK:STDOUT:   store i64 0, ptr %total.var, align 8, !dbg !90
// CHECK:STDOUT:   %.loc16_26.5.pack.elem = getelementptr inbounds i8, ptr %t, i64 0, !dbg !95
// CHECK:STDOUT:   %.loc16_26.5.pack.elem.load = load i64, ptr %.loc16_26.5.pack.elem, align 8, !dbg !95
// CHECK:STDOUT:   %Code.WithSelf.Get.call = call i64 @"_CGet.Int.9025b11fc94ef1f2.Core:Code.Main"(i64 %.loc16_26.5.pack.elem.load), !dbg !95
// CHECK:STDOUT:   %.loc16_19 = load i64, ptr %total.var, align 8, !dbg !94
// CHECK:STDOUT:   %Add.call = add i64 %.loc16_19, %Code.WithSelf.Get.call, !dbg !96
// CHECK:STDOUT:   store i64 %Add.call, ptr %total.var, align 8, !dbg !93
// CHECK:STDOUT:   %.loc16_26.5.pack.elem1 = getelementptr inbounds i8, ptr %t, i64 8, !dbg !95
// CHECK:STDOUT:   %.loc16_26.5.pack.elem.load2 = load i64, ptr %.loc16_26.5.pack.elem1, align 8, !dbg !95
// CHECK:STDOUT:   %Code.WithSelf.Get.call3 = call i64 @"_CGet.Int.9025b11fc94ef1f2.Core:Code.Main"(i64 %.loc16_26.5.pack.elem.load2), !dbg !95
// CHECK:STDOUT:   %.loc16_194 = load i64, ptr %total.var, align 8, !dbg !94
// CHECK:STDOUT:   %Add.call5 = add i64 %.loc16_194, %Code.WithSelf.Get.call3, !dbg !96
// CHECK:STDOUT:   store i64 %Add.call5, ptr %total.var, align 8, !dbg !93
// CHECK:STDOUT:   %.loc16_26.5.pack.elem6 = getelementptr inbounds i8, ptr %t, i64 16, !dbg !95
// CHECK:STDOUT:   %.loc16_26.5.pack.elem.load7 = load i64, ptr %.loc16_26.5.pack.elem6, align 8, !dbg !95
// CHECK:STDOUT:   %Code.WithSelf.Get.call8 = call i64 @"_CGet.Int.9025b11fc94ef1f2.Core:Code.Main"(i64 %.loc16_26.5.pack.elem.load7), !dbg !95
// CHECK:STDOUT:   %.loc16_199 = load i64, ptr %total.var, align 8, !dbg !94
// CHECK:STDOUT:   %Add.call10 = add i64 %.loc16_199, %Code.WithSelf.Get.call8, !dbg !96
// CHECK:STDOUT:   store i64 %Add.call10, ptr %total.var, align 8, !dbg !93
// CHECK:STDOUT:   %.loc17 = load i64, ptr %total.var, align 8, !dbg !97
// CHECK:STDOUT:   ret i64 %.loc17, !dbg !98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!59}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !37 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !38 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !58 = !DIFile(filename: "let.carbon", directory: "")
// CHECK:STDOUT: !59 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !58, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !60 = !{!37, !37}
// CHECK:STDOUT: !61 = !DISubroutineType(types: !60)
// CHECK:STDOUT: !62 = !{!37, !38}
// CHECK:STDOUT: !63 = !DISubroutineType(types: !62)
// CHECK:STDOUT: !64 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Int.9025b11fc94ef1f2.Core:Code.Main", scope: null, file: !58, line: 10, type: !61, spFlags: DISPFlagDefinition, unit: !59, retainedNodes: !71)
// CHECK:STDOUT: !65 = !DILocalVariable(arg: 1, scope: !64, type: !37)
// CHECK:STDOUT: !70 = !DILocation(line: 10, column: 25, scope: !64)
// CHECK:STDOUT: !71 = !{!65}
// CHECK:STDOUT: !72 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !58, line: 20, type: !63, spFlags: DISPFlagDefinition, unit: !59, retainedNodes: !80)
// CHECK:STDOUT: !73 = !DILocalVariable(arg: 1, scope: !72, type: !38)
// CHECK:STDOUT: !78 = !DILocation(line: 21, column: 10, scope: !72)
// CHECK:STDOUT: !79 = !DILocation(line: 21, column: 3, scope: !72)
// CHECK:STDOUT: !80 = !{!73}
// CHECK:STDOUT: !81 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum.Main.a9d9eb48b13a8a07", scope: null, file: !58, line: 13, type: !63, spFlags: DISPFlagDefinition, unit: !59, retainedNodes: !99)
// CHECK:STDOUT: !82 = !DILocalVariable(arg: 1, scope: !81, type: !38)
// CHECK:STDOUT: !90 = !DILocation(line: 15, column: 3, scope: !81)
// CHECK:STDOUT: !93 = !DILocation(line: 16, column: 7, scope: !81)
// CHECK:STDOUT: !94 = !DILocation(line: 16, column: 19, scope: !81)
// CHECK:STDOUT: !95 = !DILocation(line: 16, column: 26, scope: !81)
// CHECK:STDOUT: !96 = !DILocation(line: 16, column: 15, scope: !81)
// CHECK:STDOUT: !97 = !DILocation(line: 17, column: 10, scope: !81)
// CHECK:STDOUT: !98 = !DILocation(line: 17, column: 3, scope: !81)
// CHECK:STDOUT: !99 = !{!82}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'impl.carbon'
// CHECK:STDOUT: source_filename = "impl.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CGet.Int.9025b11fc94ef1f2.Core:Code.Main"(i64 %self) #0 !dbg !102 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 %self, !dbg !108
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main(ptr %t) #0 !dbg !110 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.call = call i64 @"_CGet.ecc2a509c08f6d3f:Code.Main.14be9a84d45c8536"(ptr %t), !dbg !115
// CHECK:STDOUT:   ret i64 %tuple.type.as.Code.impl.Get.call, !dbg !116
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CGet.ecc2a509c08f6d3f:Code.Main.14be9a84d45c8536"(ptr %self) #0 !dbg !118 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %total.var = alloca i64, align 8, !dbg !127
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %total.var), !dbg !127
// CHECK:STDOUT:   store i64 0, ptr %total.var, align 8, !dbg !127
// CHECK:STDOUT:   %.loc17_28.5.pack.elem = getelementptr inbounds i8, ptr %self, i64 0, !dbg !132
// CHECK:STDOUT:   %.loc17_28.5.pack.elem.load = load i64, ptr %.loc17_28.5.pack.elem, align 8, !dbg !132
// CHECK:STDOUT:   %Code.WithSelf.Get.call = call i64 @"_CGet.Int.9025b11fc94ef1f2.Core:Code.Main"(i64 %.loc17_28.5.pack.elem.load), !dbg !132
// CHECK:STDOUT:   %.loc17_21 = load i64, ptr %total.var, align 8, !dbg !131
// CHECK:STDOUT:   %Add.call = add i64 %.loc17_21, %Code.WithSelf.Get.call, !dbg !133
// CHECK:STDOUT:   store i64 %Add.call, ptr %total.var, align 8, !dbg !130
// CHECK:STDOUT:   %.loc17_28.5.pack.elem1 = getelementptr inbounds i8, ptr %self, i64 8, !dbg !132
// CHECK:STDOUT:   %.loc17_28.5.pack.elem.load2 = load ptr, ptr %.loc17_28.5.pack.elem1, align 8, !dbg !132
// CHECK:STDOUT:   %Code.WithSelf.Get.call3 = call i64 @"_CGet.ecc2a509c08f6d3f:Code.Main.64eca3177ad5d2a2"(ptr %.loc17_28.5.pack.elem.load2), !dbg !132
// CHECK:STDOUT:   %.loc17_214 = load i64, ptr %total.var, align 8, !dbg !131
// CHECK:STDOUT:   %Add.call5 = add i64 %.loc17_214, %Code.WithSelf.Get.call3, !dbg !133
// CHECK:STDOUT:   store i64 %Add.call5, ptr %total.var, align 8, !dbg !130
// CHECK:STDOUT:   %.loc18 = load i64, ptr %total.var, align 8, !dbg !134
// CHECK:STDOUT:   ret i64 %.loc18, !dbg !135
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CGet.ecc2a509c08f6d3f:Code.Main.64eca3177ad5d2a2"(ptr %self) #0 !dbg !137 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %total.var = alloca i64, align 8, !dbg !146
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %total.var), !dbg !146
// CHECK:STDOUT:   store i64 0, ptr %total.var, align 8, !dbg !146
// CHECK:STDOUT:   %.loc17_28.5.pack.elem = getelementptr inbounds i8, ptr %self, i64 0, !dbg !151
// CHECK:STDOUT:   %.loc17_28.5.pack.elem.load = load i64, ptr %.loc17_28.5.pack.elem, align 8, !dbg !151
// CHECK:STDOUT:   %Code.WithSelf.Get.call = call i64 @"_CGet.Int.9025b11fc94ef1f2.Core:Code.Main"(i64 %.loc17_28.5.pack.elem.load), !dbg !151
// CHECK:STDOUT:   %.loc17_21 = load i64, ptr %total.var, align 8, !dbg !150
// CHECK:STDOUT:   %Add.call = add i64 %.loc17_21, %Code.WithSelf.Get.call, !dbg !152
// CHECK:STDOUT:   store i64 %Add.call, ptr %total.var, align 8, !dbg !149
// CHECK:STDOUT:   %.loc17_28.5.pack.elem1 = getelementptr inbounds i8, ptr %self, i64 8, !dbg !151
// CHECK:STDOUT:   %.loc17_28.5.pack.elem.load2 = load i64, ptr %.loc17_28.5.pack.elem1, align 8, !dbg !151
// CHECK:STDOUT:   %Code.WithSelf.Get.call3 = call i64 @"_CGet.Int.9025b11fc94ef1f2.Core:Code.Main"(i64 %.loc17_28.5.pack.elem.load2), !dbg !151
// CHECK:STDOUT:   %.loc17_214 = load i64, ptr %total.var, align 8, !dbg !150
// CHECK:STDOUT:   %Add.call5 = add i64 %.loc17_214, %Code.WithSelf.Get.call3, !dbg !152
// CHECK:STDOUT:   store i64 %Add.call5, ptr %total.var, align 8, !dbg !149
// CHECK:STDOUT:   %.loc18 = load i64, ptr %total.var, align 8, !dbg !153
// CHECK:STDOUT:   ret i64 %.loc18, !dbg !154
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!101}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !37 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !38 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !60 = !{!37, !37}
// CHECK:STDOUT: !61 = !DISubroutineType(types: !60)
// CHECK:STDOUT: !62 = !{!37, !38}
// CHECK:STDOUT: !63 = !DISubroutineType(types: !62)
// CHECK:STDOUT: !100 = !DIFile(filename: "impl.carbon", directory: "")
// CHECK:STDOUT: !101 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !100, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !102 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Int.9025b11fc94ef1f2.Core:Code.Main", scope: null, file: !100, line: 10, type: !61, spFlags: DISPFlagDefinition, unit: !101, retainedNodes: !109)
// CHECK:STDOUT: !103 = !DILocalVariable(arg: 1, scope: !102, type: !37)
// CHECK:STDOUT: !108 = !DILocation(line: 10, column: 25, scope: !102)
// CHECK:STDOUT: !109 = !{!103}
// CHECK:STDOUT: !110 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !100, line: 22, type: !63, spFlags: DISPFlagDefinition, unit: !101, retainedNodes: !117)
// CHECK:STDOUT: !111 = !DILocalVariable(arg: 1, scope: !110, type: !38)
// CHECK:STDOUT: !115 = !DILocation(line: 23, column: 10, scope: !110)
// CHECK:STDOUT: !116 = !DILocation(line: 23, column: 3, scope: !110)
// CHECK:STDOUT: !117 = !{!111}
// CHECK:STDOUT: !118 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.ecc2a509c08f6d3f:Code.Main.14be9a84d45c8536", scope: null, file: !100, line: 14, type: !63, spFlags: DISPFlagDefinition, unit: !101, retainedNodes: !136)
// CHECK:STDOUT: !119 = !DILocalVariable(arg: 1, scope: !118, type: !38)
// CHECK:STDOUT: !127 = !DILocation(line: 16, column: 5, scope: !118)
// CHECK:STDOUT: !130 = !DILocation(line: 17, column: 9, scope: !118)
// CHECK:STDOUT: !131 = !DILocation(line: 17, column: 21, scope: !118)
// CHECK:STDOUT: !132 = !DILocation(line: 17, column: 28, scope: !118)
// CHECK:STDOUT: !133 = !DILocation(line: 17, column: 17, scope: !118)
// CHECK:STDOUT: !134 = !DILocation(line: 18, column: 12, scope: !118)
// CHECK:STDOUT: !135 = !DILocation(line: 18, column: 5, scope: !118)
// CHECK:STDOUT: !136 = !{!119}
// CHECK:STDOUT: !137 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.ecc2a509c08f6d3f:Code.Main.64eca3177ad5d2a2", scope: null, file: !100, line: 14, type: !63, spFlags: DISPFlagDefinition, unit: !101, retainedNodes: !155)
// CHECK:STDOUT: !138 = !DILocalVariable(arg: 1, scope: !137, type: !38)
// CHECK:STDOUT: !146 = !DILocation(line: 16, column: 5, scope: !137)
// CHECK:STDOUT: !149 = !DILocation(line: 17, column: 9, scope: !137)
// CHECK:STDOUT: !150 = !DILocation(line: 17, column: 21, scope: !137)
// CHECK:STDOUT: !151 = !DILocation(line: 17, column: 28, scope: !137)
// CHECK:STDOUT: !152 = !DILocation(line: 17, column: 17, scope: !137)
// CHECK:STDOUT: !153 = !DILocation(line: 18, column: 12, scope: !137)
// CHECK:STDOUT: !154 = !DILocation(line: 18, column: 5, scope: !137)
// CHECK:STDOUT: !155 = !{!138}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'one_tuple.carbon'
// CHECK:STDOUT: source_filename = "one_tuple.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @.129.loc8_22.5 = internal constant { i64 } { i64 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define { i64 } @_CCall.Main() #0 !dbg !158 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %MakeTuple.call = call { i64 } @_CMakeTuple.Main.c9b9b4ab97d7d60a(ptr @.129.loc8_22.5), !dbg !162
// CHECK:STDOUT:   ret { i64 } %MakeTuple.call, !dbg !163
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr { i64 } @_CMakeTuple.Main.c9b9b4ab97d7d60a(ptr %x) #0 !dbg !164 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc4_21.2.tuple.init = alloca { i64 }, align 8, !dbg !170
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc4_21.2.tuple.init), !dbg !170
// CHECK:STDOUT:   %.loc4_21.7.pack.elem = getelementptr inbounds i8, ptr %x, i64 0, !dbg !170
// CHECK:STDOUT:   %.loc4_21.7.pack.elem.load = load i64, ptr %.loc4_21.7.pack.elem, align 8, !dbg !170
// CHECK:STDOUT:   %.loc4_21.11.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc4_21.2.tuple.init, i64 0, !dbg !170
// CHECK:STDOUT:   store i64 %.loc4_21.7.pack.elem.load, ptr %.loc4_21.11.tuple.elem, align 8, !dbg !170
// CHECK:STDOUT:   %tuple.init = load { i64 }, ptr %.loc4_21.2.tuple.init, align 8
// CHECK:STDOUT:   ret { i64 } %tuple.init, !dbg !171
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!157}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !38 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !39 = !{!38}
// CHECK:STDOUT: !40 = !DISubroutineType(types: !39)
// CHECK:STDOUT: !46 = !{!38, !38}
// CHECK:STDOUT: !47 = !DISubroutineType(types: !46)
// CHECK:STDOUT: !156 = !DIFile(filename: "one_tuple.carbon", directory: "")
// CHECK:STDOUT: !157 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !156, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !158 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !156, line: 7, type: !40, spFlags: DISPFlagDefinition, unit: !157)
// CHECK:STDOUT: !162 = !DILocation(line: 8, column: 10, scope: !158)
// CHECK:STDOUT: !163 = !DILocation(line: 8, column: 3, scope: !158)
// CHECK:STDOUT: !164 = distinct !DISubprogram(name: "MakeTuple", linkageName: "_CMakeTuple.Main.c9b9b4ab97d7d60a", scope: null, file: !156, line: 3, type: !47, spFlags: DISPFlagDefinition, unit: !157, retainedNodes: !172)
// CHECK:STDOUT: !165 = !DILocalVariable(arg: 1, scope: !164, type: !38)
// CHECK:STDOUT: !170 = !DILocation(line: 4, column: 10, scope: !164)
// CHECK:STDOUT: !171 = !DILocation(line: 4, column: 3, scope: !164)
// CHECK:STDOUT: !172 = !{!165}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'self_return.carbon'
// CHECK:STDOUT: source_filename = "self_return.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr sret({ i64, i64, i64, i64 }) %return, ptr %t) #0 !dbg !175 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.56fcb9da0e438314:Cp.Main.c63304b6189329ff"(ptr %return, ptr %t), !dbg !180
// CHECK:STDOUT:   ret void, !dbg !181
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.56fcb9da0e438314:Cp.Main.c63304b6189329ff"(ptr sret({ i64, i64, i64, i64 }) %return, ptr %self) #0 !dbg !183 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMake.Main.248493579de7d7c1(ptr %return, ptr %self), !dbg !189
// CHECK:STDOUT:   ret void, !dbg !190
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake.Main.248493579de7d7c1(ptr sret({ i64, i64, i64, i64 }) %return, ptr %x) #0 !dbg !192 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMake.Main.248493579de7d7c1(ptr %return, ptr %x), !dbg !198
// CHECK:STDOUT:   ret void, !dbg !199
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!174}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !38 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !46 = !{!38, !38}
// CHECK:STDOUT: !47 = !DISubroutineType(types: !46)
// CHECK:STDOUT: !173 = !DIFile(filename: "self_return.carbon", directory: "")
// CHECK:STDOUT: !174 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !173, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !175 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !173, line: 15, type: !47, spFlags: DISPFlagDefinition, unit: !174, retainedNodes: !182)
// CHECK:STDOUT: !176 = !DILocalVariable(arg: 1, scope: !175, type: !38)
// CHECK:STDOUT: !180 = !DILocation(line: 16, column: 10, scope: !175)
// CHECK:STDOUT: !181 = !DILocation(line: 16, column: 3, scope: !175)
// CHECK:STDOUT: !182 = !{!176}
// CHECK:STDOUT: !183 = distinct !DISubprogram(name: "Op", linkageName: "_COp.56fcb9da0e438314:Cp.Main.c63304b6189329ff", scope: null, file: !173, line: 12, type: !47, spFlags: DISPFlagDefinition, unit: !174, retainedNodes: !191)
// CHECK:STDOUT: !184 = !DILocalVariable(arg: 1, scope: !183, type: !38)
// CHECK:STDOUT: !189 = !DILocation(line: 12, column: 32, scope: !183)
// CHECK:STDOUT: !190 = !DILocation(line: 12, column: 25, scope: !183)
// CHECK:STDOUT: !191 = !{!184}
// CHECK:STDOUT: !192 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main.248493579de7d7c1", scope: null, file: !173, line: 7, type: !47, spFlags: DISPFlagDefinition, unit: !174, retainedNodes: !200)
// CHECK:STDOUT: !193 = !DILocalVariable(arg: 1, scope: !192, type: !38)
// CHECK:STDOUT: !198 = !DILocation(line: 8, column: 10, scope: !192)
// CHECK:STDOUT: !199 = !DILocation(line: 8, column: 3, scope: !192)
// CHECK:STDOUT: !200 = !{!193}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'impl_body.carbon'
// CHECK:STDOUT: source_filename = "impl_body.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main(ptr %t) #0 !dbg !203 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.call = call i64 @"_CGet.6a61586cf0b886bf:Sum.Main.1bcb10aa123c5be7"(ptr %t), !dbg !208
// CHECK:STDOUT:   ret i64 %tuple.type.as.Sum.impl.Get.call, !dbg !209
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CGet.6a61586cf0b886bf:Sum.Main.1bcb10aa123c5be7"(ptr %self) #0 !dbg !211 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %s.var = alloca i64, align 8, !dbg !216
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %s.var), !dbg !216
// CHECK:STDOUT:   store i64 0, ptr %s.var, align 8, !dbg !216
// CHECK:STDOUT:   %.loc18_17 = load i64, ptr %s.var, align 8, !dbg !220
// CHECK:STDOUT:   %Add.call = add i64 %.loc18_17, 3, !dbg !221
// CHECK:STDOUT:   store i64 %Add.call, ptr %s.var, align 8, !dbg !219
// CHECK:STDOUT:   %.loc18_171 = load i64, ptr %s.var, align 8, !dbg !220
// CHECK:STDOUT:   %Add.call2 = add i64 %.loc18_171, 40, !dbg !221
// CHECK:STDOUT:   store i64 %Add.call2, ptr %s.var, align 8, !dbg !219
// CHECK:STDOUT:   %.loc18_173 = load i64, ptr %s.var, align 8, !dbg !220
// CHECK:STDOUT:   %Add.call4 = add i64 %.loc18_173, 3, !dbg !221
// CHECK:STDOUT:   store i64 %Add.call4, ptr %s.var, align 8, !dbg !219
// CHECK:STDOUT:   %.loc19 = load i64, ptr %s.var, align 8, !dbg !222
// CHECK:STDOUT:   ret i64 %.loc19, !dbg !223
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!202}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !37 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !38 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !62 = !{!37, !38}
// CHECK:STDOUT: !63 = !DISubroutineType(types: !62)
// CHECK:STDOUT: !201 = !DIFile(filename: "impl_body.carbon", directory: "")
// CHECK:STDOUT: !202 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !201, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !203 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !201, line: 23, type: !63, spFlags: DISPFlagDefinition, unit: !202, retainedNodes: !210)
// CHECK:STDOUT: !204 = !DILocalVariable(arg: 1, scope: !203, type: !38)
// CHECK:STDOUT: !208 = !DILocation(line: 24, column: 10, scope: !203)
// CHECK:STDOUT: !209 = !DILocation(line: 24, column: 3, scope: !203)
// CHECK:STDOUT: !210 = !{!204}
// CHECK:STDOUT: !211 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.6a61586cf0b886bf:Sum.Main.1bcb10aa123c5be7", scope: null, file: !201, line: 16, type: !63, spFlags: DISPFlagDefinition, unit: !202, retainedNodes: !224)
// CHECK:STDOUT: !212 = !DILocalVariable(arg: 1, scope: !211, type: !38)
// CHECK:STDOUT: !216 = !DILocation(line: 17, column: 5, scope: !211)
// CHECK:STDOUT: !219 = !DILocation(line: 18, column: 9, scope: !211)
// CHECK:STDOUT: !220 = !DILocation(line: 18, column: 17, scope: !211)
// CHECK:STDOUT: !221 = !DILocation(line: 18, column: 13, scope: !211)
// CHECK:STDOUT: !222 = !DILocation(line: 19, column: 12, scope: !211)
// CHECK:STDOUT: !223 = !DILocation(line: 19, column: 5, scope: !211)
// CHECK:STDOUT: !224 = !{!212}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'impl_lib.carbon'
// CHECK:STDOUT: source_filename = "impl_lib.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!226}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !225 = !DIFile(filename: "impl_lib.carbon", directory: "")
// CHECK:STDOUT: !226 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !225, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'impl_use.carbon'
// CHECK:STDOUT: source_filename = "impl_use.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main(ptr %t) #0 !dbg !229 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.call = call i64 @"_CGet.6a61586cf0b886bf:Sum.Main.05b490e458b185cd"(ptr %t), !dbg !234
// CHECK:STDOUT:   ret i64 %tuple.type.as.Sum.impl.Get.call, !dbg !235
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CGet.6a61586cf0b886bf:Sum.Main.05b490e458b185cd"(ptr %self) #0 !dbg !237 {
// CHECK:STDOUT:   %1 = alloca i64, align 8, !dbg !242
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !242
// CHECK:STDOUT:   store i64 0, ptr %1, align 8, !dbg !242
// CHECK:STDOUT:   %2 = load i64, ptr %1, align 8, !dbg !246
// CHECK:STDOUT:   %3 = add i64 %2, 3, !dbg !247
// CHECK:STDOUT:   store i64 %3, ptr %1, align 8, !dbg !245
// CHECK:STDOUT:   %4 = load i64, ptr %1, align 8, !dbg !246
// CHECK:STDOUT:   %5 = add i64 %4, 40, !dbg !247
// CHECK:STDOUT:   store i64 %5, ptr %1, align 8, !dbg !245
// CHECK:STDOUT:   %6 = load i64, ptr %1, align 8, !dbg !246
// CHECK:STDOUT:   %7 = add i64 %6, 3, !dbg !247
// CHECK:STDOUT:   store i64 %7, ptr %1, align 8, !dbg !245
// CHECK:STDOUT:   %8 = load i64, ptr %1, align 8, !dbg !248
// CHECK:STDOUT:   ret i64 %8, !dbg !249
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!228}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !37 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !38 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !62 = !{!37, !38}
// CHECK:STDOUT: !63 = !DISubroutineType(types: !62)
// CHECK:STDOUT: !225 = !DIFile(filename: "impl_lib.carbon", directory: "")
// CHECK:STDOUT: !227 = !DIFile(filename: "impl_use.carbon", directory: "")
// CHECK:STDOUT: !228 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !227, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !229 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !227, line: 5, type: !63, spFlags: DISPFlagDefinition, unit: !228, retainedNodes: !236)
// CHECK:STDOUT: !230 = !DILocalVariable(arg: 1, scope: !229, type: !38)
// CHECK:STDOUT: !234 = !DILocation(line: 6, column: 10, scope: !229)
// CHECK:STDOUT: !235 = !DILocation(line: 6, column: 3, scope: !229)
// CHECK:STDOUT: !236 = !{!230}
// CHECK:STDOUT: !237 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.6a61586cf0b886bf:Sum.Main.05b490e458b185cd", scope: null, file: !225, line: 16, type: !63, spFlags: DISPFlagDefinition, unit: !228, retainedNodes: !250)
// CHECK:STDOUT: !238 = !DILocalVariable(arg: 1, scope: !237, type: !38)
// CHECK:STDOUT: !242 = !DILocation(line: 17, column: 5, scope: !237)
// CHECK:STDOUT: !245 = !DILocation(line: 18, column: 9, scope: !237)
// CHECK:STDOUT: !246 = !DILocation(line: 18, column: 17, scope: !237)
// CHECK:STDOUT: !247 = !DILocation(line: 18, column: 13, scope: !237)
// CHECK:STDOUT: !248 = !DILocation(line: 19, column: 12, scope: !237)
// CHECK:STDOUT: !249 = !DILocation(line: 19, column: 5, scope: !237)
// CHECK:STDOUT: !250 = !{!238}
// CHECK:STDOUT:
