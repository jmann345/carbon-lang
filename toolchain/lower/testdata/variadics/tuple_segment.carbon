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
// CHECK:STDOUT:
// CHECK:STDOUT: @.f42.loc8_22.5 = internal constant { i64, i1, i32 } { i64 1, i1 true, i32 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr sret({ i64, i1, i32 }) %return) #0 !dbg !41 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMakeTuple.Main.7726aff40f8054d3(ptr %return, ptr @.f42.loc8_22.5), !dbg !45
// CHECK:STDOUT:   ret void, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMakeTuple.Main.7726aff40f8054d3(ptr sret({ i64, i1, i32 }) %return, ptr %x) #0 !dbg !49 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc4_21.7.pack.elem = getelementptr inbounds { i64, i1, i32 }, ptr %x, i32 0, i32 0, !dbg !55
// CHECK:STDOUT:   %.loc4_21.7.pack.elem.load = load i64, ptr %.loc4_21.7.pack.elem, align 8, !dbg !55
// CHECK:STDOUT:   %.loc4_21.13.tuple.elem = getelementptr inbounds nuw { i64, i1, i32 }, ptr %return, i32 0, i32 0, !dbg !55
// CHECK:STDOUT:   store i64 %.loc4_21.7.pack.elem.load, ptr %.loc4_21.13.tuple.elem, align 8, !dbg !55
// CHECK:STDOUT:   %.loc4_21.7.pack.elem1 = getelementptr inbounds { i64, i1, i32 }, ptr %x, i32 0, i32 1, !dbg !55
// CHECK:STDOUT:   %.loc4_21.7.pack.elem.load2 = load i8, ptr %.loc4_21.7.pack.elem1, align 1, !dbg !55
// CHECK:STDOUT:   %.loc4_21.7 = trunc i8 %.loc4_21.7.pack.elem.load2 to i1, !dbg !55
// CHECK:STDOUT:   %.loc4_21.13.tuple.elem3 = getelementptr inbounds nuw { i64, i1, i32 }, ptr %return, i32 0, i32 1, !dbg !55
// CHECK:STDOUT:   %.loc4_21.14 = zext i1 %.loc4_21.7 to i8, !dbg !55
// CHECK:STDOUT:   store i8 %.loc4_21.14, ptr %.loc4_21.13.tuple.elem3, align 1, !dbg !55
// CHECK:STDOUT:   %.loc4_21.7.pack.elem4 = getelementptr inbounds { i64, i1, i32 }, ptr %x, i32 0, i32 2, !dbg !55
// CHECK:STDOUT:   %.loc4_21.7.pack.elem.load5 = load i32, ptr %.loc4_21.7.pack.elem4, align 4, !dbg !55
// CHECK:STDOUT:   %.loc4_21.13.tuple.elem6 = getelementptr inbounds nuw { i64, i1, i32 }, ptr %return, i32 0, i32 2, !dbg !55
// CHECK:STDOUT:   store i32 %.loc4_21.7.pack.elem.load5, ptr %.loc4_21.13.tuple.elem6, align 4, !dbg !55
// CHECK:STDOUT:   ret void, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!35}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !34 = !DIFile(filename: "make_tuple.carbon", directory: "")
// CHECK:STDOUT: !35 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !34, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !38 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !39 = !{!38}
// CHECK:STDOUT: !40 = !DISubroutineType(types: !39)
// CHECK:STDOUT: !41 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !34, line: 7, type: !40, spFlags: DISPFlagDefinition, unit: !35)
// CHECK:STDOUT: !45 = !DILocation(line: 8, column: 10, scope: !41)
// CHECK:STDOUT: !46 = !{!38, !38}
// CHECK:STDOUT: !47 = !DISubroutineType(types: !46)
// CHECK:STDOUT: !48 = !DILocation(line: 8, column: 3, scope: !41)
// CHECK:STDOUT: !49 = distinct !DISubprogram(name: "MakeTuple", linkageName: "_CMakeTuple.Main.7726aff40f8054d3", scope: null, file: !34, line: 3, type: !47, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !57)
// CHECK:STDOUT: !50 = !DILocalVariable(arg: 1, scope: !49, type: !38)
// CHECK:STDOUT: !55 = !DILocation(line: 4, column: 10, scope: !49)
// CHECK:STDOUT: !56 = !DILocation(line: 4, column: 3, scope: !49)
// CHECK:STDOUT: !57 = !{!50}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let.carbon'
// CHECK:STDOUT: source_filename = "let.carbon"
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
// CHECK:STDOUT:   %Sum.call = call i64 @_CSum.Main.6eeb69d06563c07d(ptr %t), !dbg !78
// CHECK:STDOUT:   ret i64 %Sum.call, !dbg !79
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSum.Main.6eeb69d06563c07d(ptr %t) #0 !dbg !81 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %total.var = alloca i64, align 8, !dbg !90
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %total.var), !dbg !90
// CHECK:STDOUT:   store i64 0, ptr %total.var, align 8, !dbg !90
// CHECK:STDOUT:   %.loc16_26.5.pack.elem = getelementptr inbounds { i64, i64, i64 }, ptr %t, i32 0, i32 0, !dbg !95
// CHECK:STDOUT:   %.loc16_26.5.pack.elem.load = load i64, ptr %.loc16_26.5.pack.elem, align 8, !dbg !95
// CHECK:STDOUT:   %Code.WithSelf.Get.call = call i64 @"_CGet.Int.9025b11fc94ef1f2.Core:Code.Main"(i64 %.loc16_26.5.pack.elem.load), !dbg !95
// CHECK:STDOUT:   %.loc16_19 = load i64, ptr %total.var, align 8, !dbg !94
// CHECK:STDOUT:   %Add.call = add i64 %.loc16_19, %Code.WithSelf.Get.call, !dbg !96
// CHECK:STDOUT:   store i64 %Add.call, ptr %total.var, align 8, !dbg !93
// CHECK:STDOUT:   %.loc16_26.5.pack.elem1 = getelementptr inbounds { i64, i64, i64 }, ptr %t, i32 0, i32 1, !dbg !95
// CHECK:STDOUT:   %.loc16_26.5.pack.elem.load2 = load i64, ptr %.loc16_26.5.pack.elem1, align 8, !dbg !95
// CHECK:STDOUT:   %Code.WithSelf.Get.call3 = call i64 @"_CGet.Int.9025b11fc94ef1f2.Core:Code.Main"(i64 %.loc16_26.5.pack.elem.load2), !dbg !95
// CHECK:STDOUT:   %.loc16_194 = load i64, ptr %total.var, align 8, !dbg !94
// CHECK:STDOUT:   %Add.call5 = add i64 %.loc16_194, %Code.WithSelf.Get.call3, !dbg !96
// CHECK:STDOUT:   store i64 %Add.call5, ptr %total.var, align 8, !dbg !93
// CHECK:STDOUT:   %.loc16_26.5.pack.elem6 = getelementptr inbounds { i64, i64, i64 }, ptr %t, i32 0, i32 2, !dbg !95
// CHECK:STDOUT:   %.loc16_26.5.pack.elem.load7 = load i64, ptr %.loc16_26.5.pack.elem6, align 8, !dbg !95
// CHECK:STDOUT:   %Code.WithSelf.Get.call8 = call i64 @"_CGet.Int.9025b11fc94ef1f2.Core:Code.Main"(i64 %.loc16_26.5.pack.elem.load7), !dbg !95
// CHECK:STDOUT:   %.loc16_199 = load i64, ptr %total.var, align 8, !dbg !94
// CHECK:STDOUT:   %Add.call10 = add i64 %.loc16_199, %Code.WithSelf.Get.call8, !dbg !96
// CHECK:STDOUT:   store i64 %Add.call10, ptr %total.var, align 8, !dbg !93
// CHECK:STDOUT:   %.loc17 = load i64, ptr %total.var, align 8, !dbg !97
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %total.var), !dbg !90
// CHECK:STDOUT:   ret i64 %.loc17, !dbg !100
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !102 {
// CHECK:STDOUT:   ret void, !dbg !107
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!59}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !26 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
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
// CHECK:STDOUT: !81 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum.Main.6eeb69d06563c07d", scope: null, file: !58, line: 13, type: !63, spFlags: DISPFlagDefinition, unit: !59, retainedNodes: !101)
// CHECK:STDOUT: !82 = !DILocalVariable(arg: 1, scope: !81, type: !38)
// CHECK:STDOUT: !90 = !DILocation(line: 15, column: 3, scope: !81)
// CHECK:STDOUT: !93 = !DILocation(line: 16, column: 7, scope: !81)
// CHECK:STDOUT: !94 = !DILocation(line: 16, column: 19, scope: !81)
// CHECK:STDOUT: !95 = !DILocation(line: 16, column: 26, scope: !81)
// CHECK:STDOUT: !96 = !DILocation(line: 16, column: 15, scope: !81)
// CHECK:STDOUT: !97 = !DILocation(line: 17, column: 10, scope: !81)
// CHECK:STDOUT: !98 = !{null, !37}
// CHECK:STDOUT: !99 = !DISubroutineType(types: !98)
// CHECK:STDOUT: !100 = !DILocation(line: 17, column: 3, scope: !81)
// CHECK:STDOUT: !101 = !{!82}
// CHECK:STDOUT: !102 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !26, line: 32, type: !99, spFlags: DISPFlagDefinition, unit: !59, retainedNodes: !108)
// CHECK:STDOUT: !103 = !DILocalVariable(arg: 1, scope: !102, type: !37)
// CHECK:STDOUT: !107 = !DILocation(line: 32, column: 1, scope: !102)
// CHECK:STDOUT: !108 = !{!103}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'impl.carbon'
// CHECK:STDOUT: source_filename = "impl.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CGet.Int.9025b11fc94ef1f2.Core:Code.Main"(i64 %self) #0 !dbg !111 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 %self, !dbg !117
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main(ptr %t) #0 !dbg !119 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.type.as.Code.impl.Get.call = call i64 @"_CGet.95020fcee389aab0:Code.Main.425277467fc8bf73"(ptr %t), !dbg !124
// CHECK:STDOUT:   ret i64 %tuple.type.as.Code.impl.Get.call, !dbg !125
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CGet.95020fcee389aab0:Code.Main.425277467fc8bf73"(ptr %self) #0 !dbg !127 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %total.var = alloca i64, align 8, !dbg !136
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %total.var), !dbg !136
// CHECK:STDOUT:   store i64 0, ptr %total.var, align 8, !dbg !136
// CHECK:STDOUT:   %.loc17_28.5.pack.elem = getelementptr inbounds { i64, ptr }, ptr %self, i32 0, i32 0, !dbg !141
// CHECK:STDOUT:   %.loc17_28.5.pack.elem.load = load i64, ptr %.loc17_28.5.pack.elem, align 8, !dbg !141
// CHECK:STDOUT:   %Code.WithSelf.Get.call = call i64 @"_CGet.Int.9025b11fc94ef1f2.Core:Code.Main"(i64 %.loc17_28.5.pack.elem.load), !dbg !141
// CHECK:STDOUT:   %.loc17_21 = load i64, ptr %total.var, align 8, !dbg !140
// CHECK:STDOUT:   %Add.call = add i64 %.loc17_21, %Code.WithSelf.Get.call, !dbg !142
// CHECK:STDOUT:   store i64 %Add.call, ptr %total.var, align 8, !dbg !139
// CHECK:STDOUT:   %.loc17_28.5.pack.elem1 = getelementptr inbounds { i64, ptr }, ptr %self, i32 0, i32 1, !dbg !141
// CHECK:STDOUT:   %.loc17_28.5.pack.elem.load2 = load ptr, ptr %.loc17_28.5.pack.elem1, align 8, !dbg !141
// CHECK:STDOUT:   %Code.WithSelf.Get.call3 = call i64 @"_CGet.95020fcee389aab0:Code.Main.1df0a0ae4d3931be"(ptr %.loc17_28.5.pack.elem.load2), !dbg !141
// CHECK:STDOUT:   %.loc17_214 = load i64, ptr %total.var, align 8, !dbg !140
// CHECK:STDOUT:   %Add.call5 = add i64 %.loc17_214, %Code.WithSelf.Get.call3, !dbg !142
// CHECK:STDOUT:   store i64 %Add.call5, ptr %total.var, align 8, !dbg !139
// CHECK:STDOUT:   %.loc18 = load i64, ptr %total.var, align 8, !dbg !143
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %total.var), !dbg !136
// CHECK:STDOUT:   ret i64 %.loc18, !dbg !144
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CGet.95020fcee389aab0:Code.Main.1df0a0ae4d3931be"(ptr %self) #0 !dbg !146 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %total.var = alloca i64, align 8, !dbg !155
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %total.var), !dbg !155
// CHECK:STDOUT:   store i64 0, ptr %total.var, align 8, !dbg !155
// CHECK:STDOUT:   %.loc17_28.5.pack.elem = getelementptr inbounds { i64, i64 }, ptr %self, i32 0, i32 0, !dbg !160
// CHECK:STDOUT:   %.loc17_28.5.pack.elem.load = load i64, ptr %.loc17_28.5.pack.elem, align 8, !dbg !160
// CHECK:STDOUT:   %Code.WithSelf.Get.call = call i64 @"_CGet.Int.9025b11fc94ef1f2.Core:Code.Main"(i64 %.loc17_28.5.pack.elem.load), !dbg !160
// CHECK:STDOUT:   %.loc17_21 = load i64, ptr %total.var, align 8, !dbg !159
// CHECK:STDOUT:   %Add.call = add i64 %.loc17_21, %Code.WithSelf.Get.call, !dbg !161
// CHECK:STDOUT:   store i64 %Add.call, ptr %total.var, align 8, !dbg !158
// CHECK:STDOUT:   %.loc17_28.5.pack.elem1 = getelementptr inbounds { i64, i64 }, ptr %self, i32 0, i32 1, !dbg !160
// CHECK:STDOUT:   %.loc17_28.5.pack.elem.load2 = load i64, ptr %.loc17_28.5.pack.elem1, align 8, !dbg !160
// CHECK:STDOUT:   %Code.WithSelf.Get.call3 = call i64 @"_CGet.Int.9025b11fc94ef1f2.Core:Code.Main"(i64 %.loc17_28.5.pack.elem.load2), !dbg !160
// CHECK:STDOUT:   %.loc17_214 = load i64, ptr %total.var, align 8, !dbg !159
// CHECK:STDOUT:   %Add.call5 = add i64 %.loc17_214, %Code.WithSelf.Get.call3, !dbg !161
// CHECK:STDOUT:   store i64 %Add.call5, ptr %total.var, align 8, !dbg !158
// CHECK:STDOUT:   %.loc18 = load i64, ptr %total.var, align 8, !dbg !162
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %total.var), !dbg !155
// CHECK:STDOUT:   ret i64 %.loc18, !dbg !163
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !165 {
// CHECK:STDOUT:   ret void, !dbg !170
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.7e9df21fc3951ad1, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!110}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !26 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !37 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !38 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !60 = !{!37, !37}
// CHECK:STDOUT: !61 = !DISubroutineType(types: !60)
// CHECK:STDOUT: !62 = !{!37, !38}
// CHECK:STDOUT: !63 = !DISubroutineType(types: !62)
// CHECK:STDOUT: !98 = !{null, !37}
// CHECK:STDOUT: !99 = !DISubroutineType(types: !98)
// CHECK:STDOUT: !109 = !DIFile(filename: "impl.carbon", directory: "")
// CHECK:STDOUT: !110 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !109, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !111 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Int.9025b11fc94ef1f2.Core:Code.Main", scope: null, file: !109, line: 10, type: !61, spFlags: DISPFlagDefinition, unit: !110, retainedNodes: !118)
// CHECK:STDOUT: !112 = !DILocalVariable(arg: 1, scope: !111, type: !37)
// CHECK:STDOUT: !117 = !DILocation(line: 10, column: 25, scope: !111)
// CHECK:STDOUT: !118 = !{!112}
// CHECK:STDOUT: !119 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !109, line: 22, type: !63, spFlags: DISPFlagDefinition, unit: !110, retainedNodes: !126)
// CHECK:STDOUT: !120 = !DILocalVariable(arg: 1, scope: !119, type: !38)
// CHECK:STDOUT: !124 = !DILocation(line: 23, column: 10, scope: !119)
// CHECK:STDOUT: !125 = !DILocation(line: 23, column: 3, scope: !119)
// CHECK:STDOUT: !126 = !{!120}
// CHECK:STDOUT: !127 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.95020fcee389aab0:Code.Main.425277467fc8bf73", scope: null, file: !109, line: 14, type: !63, spFlags: DISPFlagDefinition, unit: !110, retainedNodes: !145)
// CHECK:STDOUT: !128 = !DILocalVariable(arg: 1, scope: !127, type: !38)
// CHECK:STDOUT: !136 = !DILocation(line: 16, column: 5, scope: !127)
// CHECK:STDOUT: !139 = !DILocation(line: 17, column: 9, scope: !127)
// CHECK:STDOUT: !140 = !DILocation(line: 17, column: 21, scope: !127)
// CHECK:STDOUT: !141 = !DILocation(line: 17, column: 28, scope: !127)
// CHECK:STDOUT: !142 = !DILocation(line: 17, column: 17, scope: !127)
// CHECK:STDOUT: !143 = !DILocation(line: 18, column: 12, scope: !127)
// CHECK:STDOUT: !144 = !DILocation(line: 18, column: 5, scope: !127)
// CHECK:STDOUT: !145 = !{!128}
// CHECK:STDOUT: !146 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.95020fcee389aab0:Code.Main.1df0a0ae4d3931be", scope: null, file: !109, line: 14, type: !63, spFlags: DISPFlagDefinition, unit: !110, retainedNodes: !164)
// CHECK:STDOUT: !147 = !DILocalVariable(arg: 1, scope: !146, type: !38)
// CHECK:STDOUT: !155 = !DILocation(line: 16, column: 5, scope: !146)
// CHECK:STDOUT: !158 = !DILocation(line: 17, column: 9, scope: !146)
// CHECK:STDOUT: !159 = !DILocation(line: 17, column: 21, scope: !146)
// CHECK:STDOUT: !160 = !DILocation(line: 17, column: 28, scope: !146)
// CHECK:STDOUT: !161 = !DILocation(line: 17, column: 17, scope: !146)
// CHECK:STDOUT: !162 = !DILocation(line: 18, column: 12, scope: !146)
// CHECK:STDOUT: !163 = !DILocation(line: 18, column: 5, scope: !146)
// CHECK:STDOUT: !164 = !{!147}
// CHECK:STDOUT: !165 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !26, line: 32, type: !99, spFlags: DISPFlagDefinition, unit: !110, retainedNodes: !171)
// CHECK:STDOUT: !166 = !DILocalVariable(arg: 1, scope: !165, type: !37)
// CHECK:STDOUT: !170 = !DILocation(line: 32, column: 1, scope: !165)
// CHECK:STDOUT: !171 = !{!166}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'one_tuple.carbon'
// CHECK:STDOUT: source_filename = "one_tuple.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @.755.loc8_22.5 = internal constant { i64 } { i64 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define { i64 } @_CCall.Main() #0 !dbg !174 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %MakeTuple.call = call { i64 } @_CMakeTuple.Main.73aa6c9ce203bbc0(ptr @.755.loc8_22.5), !dbg !178
// CHECK:STDOUT:   ret { i64 } %MakeTuple.call, !dbg !179
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr { i64 } @_CMakeTuple.Main.73aa6c9ce203bbc0(ptr %x) #0 !dbg !180 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc4_21.2.tuple.init = alloca { i64 }, align 8, !dbg !186
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc4_21.2.tuple.init), !dbg !186
// CHECK:STDOUT:   %.loc4_21.7.pack.elem = getelementptr inbounds { i64 }, ptr %x, i32 0, i32 0, !dbg !186
// CHECK:STDOUT:   %.loc4_21.7.pack.elem.load = load i64, ptr %.loc4_21.7.pack.elem, align 8, !dbg !186
// CHECK:STDOUT:   %.loc4_21.13.tuple.elem = getelementptr inbounds nuw { i64 }, ptr %.loc4_21.2.tuple.init, i32 0, i32 0, !dbg !186
// CHECK:STDOUT:   store i64 %.loc4_21.7.pack.elem.load, ptr %.loc4_21.13.tuple.elem, align 8, !dbg !186
// CHECK:STDOUT:   %tuple.init = load { i64 }, ptr %.loc4_21.2.tuple.init, align 8
// CHECK:STDOUT:   ret { i64 } %tuple.init, !dbg !187
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!173}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !38 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !39 = !{!38}
// CHECK:STDOUT: !40 = !DISubroutineType(types: !39)
// CHECK:STDOUT: !46 = !{!38, !38}
// CHECK:STDOUT: !47 = !DISubroutineType(types: !46)
// CHECK:STDOUT: !172 = !DIFile(filename: "one_tuple.carbon", directory: "")
// CHECK:STDOUT: !173 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !172, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !174 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !172, line: 7, type: !40, spFlags: DISPFlagDefinition, unit: !173)
// CHECK:STDOUT: !178 = !DILocation(line: 8, column: 10, scope: !174)
// CHECK:STDOUT: !179 = !DILocation(line: 8, column: 3, scope: !174)
// CHECK:STDOUT: !180 = distinct !DISubprogram(name: "MakeTuple", linkageName: "_CMakeTuple.Main.73aa6c9ce203bbc0", scope: null, file: !172, line: 3, type: !47, spFlags: DISPFlagDefinition, unit: !173, retainedNodes: !188)
// CHECK:STDOUT: !181 = !DILocalVariable(arg: 1, scope: !180, type: !38)
// CHECK:STDOUT: !186 = !DILocation(line: 4, column: 10, scope: !180)
// CHECK:STDOUT: !187 = !DILocation(line: 4, column: 3, scope: !180)
// CHECK:STDOUT: !188 = !{!181}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'self_return.carbon'
// CHECK:STDOUT: source_filename = "self_return.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr sret({ i64, i64, i64, i64 }) %return, ptr %t) #0 !dbg !191 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.4239cb399c0b0701:Cp.Main.169edd879cab93e0"(ptr %return, ptr %t), !dbg !196
// CHECK:STDOUT:   ret void, !dbg !197
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.4239cb399c0b0701:Cp.Main.169edd879cab93e0"(ptr sret({ i64, i64, i64, i64 }) %return, ptr %self) #0 !dbg !199 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMake.Main.248493579de7d7c1(ptr %return, ptr %self), !dbg !205
// CHECK:STDOUT:   ret void, !dbg !206
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake.Main.248493579de7d7c1(ptr sret({ i64, i64, i64, i64 }) %return, ptr %x) #0 !dbg !208 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMake.Main.248493579de7d7c1(ptr %return, ptr %x), !dbg !214
// CHECK:STDOUT:   ret void, !dbg !215
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!190}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !38 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !46 = !{!38, !38}
// CHECK:STDOUT: !47 = !DISubroutineType(types: !46)
// CHECK:STDOUT: !189 = !DIFile(filename: "self_return.carbon", directory: "")
// CHECK:STDOUT: !190 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !189, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !191 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !189, line: 15, type: !47, spFlags: DISPFlagDefinition, unit: !190, retainedNodes: !198)
// CHECK:STDOUT: !192 = !DILocalVariable(arg: 1, scope: !191, type: !38)
// CHECK:STDOUT: !196 = !DILocation(line: 16, column: 10, scope: !191)
// CHECK:STDOUT: !197 = !DILocation(line: 16, column: 3, scope: !191)
// CHECK:STDOUT: !198 = !{!192}
// CHECK:STDOUT: !199 = distinct !DISubprogram(name: "Op", linkageName: "_COp.4239cb399c0b0701:Cp.Main.169edd879cab93e0", scope: null, file: !189, line: 12, type: !47, spFlags: DISPFlagDefinition, unit: !190, retainedNodes: !207)
// CHECK:STDOUT: !200 = !DILocalVariable(arg: 1, scope: !199, type: !38)
// CHECK:STDOUT: !205 = !DILocation(line: 12, column: 32, scope: !199)
// CHECK:STDOUT: !206 = !DILocation(line: 12, column: 25, scope: !199)
// CHECK:STDOUT: !207 = !{!200}
// CHECK:STDOUT: !208 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main.248493579de7d7c1", scope: null, file: !189, line: 7, type: !47, spFlags: DISPFlagDefinition, unit: !190, retainedNodes: !216)
// CHECK:STDOUT: !209 = !DILocalVariable(arg: 1, scope: !208, type: !38)
// CHECK:STDOUT: !214 = !DILocation(line: 8, column: 10, scope: !208)
// CHECK:STDOUT: !215 = !DILocation(line: 8, column: 3, scope: !208)
// CHECK:STDOUT: !216 = !{!209}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'impl_body.carbon'
// CHECK:STDOUT: source_filename = "impl_body.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main(ptr %t) #0 !dbg !219 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.call = call i64 @"_CGet.57a8d7c35f6d6d1d:Sum.Main.ec2f99a2131e237a"(ptr %t), !dbg !224
// CHECK:STDOUT:   ret i64 %tuple.type.as.Sum.impl.Get.call, !dbg !225
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CGet.57a8d7c35f6d6d1d:Sum.Main.ec2f99a2131e237a"(ptr %self) #0 !dbg !227 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %s.var = alloca i64, align 8, !dbg !232
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %s.var), !dbg !232
// CHECK:STDOUT:   store i64 0, ptr %s.var, align 8, !dbg !232
// CHECK:STDOUT:   %.loc18_17 = load i64, ptr %s.var, align 8, !dbg !236
// CHECK:STDOUT:   %Add.call = add i64 %.loc18_17, 3, !dbg !237
// CHECK:STDOUT:   store i64 %Add.call, ptr %s.var, align 8, !dbg !235
// CHECK:STDOUT:   %.loc18_171 = load i64, ptr %s.var, align 8, !dbg !236
// CHECK:STDOUT:   %Add.call2 = add i64 %.loc18_171, 40, !dbg !237
// CHECK:STDOUT:   store i64 %Add.call2, ptr %s.var, align 8, !dbg !235
// CHECK:STDOUT:   %.loc18_173 = load i64, ptr %s.var, align 8, !dbg !236
// CHECK:STDOUT:   %Add.call4 = add i64 %.loc18_173, 3, !dbg !237
// CHECK:STDOUT:   store i64 %Add.call4, ptr %s.var, align 8, !dbg !235
// CHECK:STDOUT:   %.loc19 = load i64, ptr %s.var, align 8, !dbg !238
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %s.var), !dbg !232
// CHECK:STDOUT:   ret i64 %.loc19, !dbg !239
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !241 {
// CHECK:STDOUT:   ret void, !dbg !246
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!218}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !26 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !37 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !38 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !62 = !{!37, !38}
// CHECK:STDOUT: !63 = !DISubroutineType(types: !62)
// CHECK:STDOUT: !98 = !{null, !37}
// CHECK:STDOUT: !99 = !DISubroutineType(types: !98)
// CHECK:STDOUT: !217 = !DIFile(filename: "impl_body.carbon", directory: "")
// CHECK:STDOUT: !218 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !217, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !219 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !217, line: 23, type: !63, spFlags: DISPFlagDefinition, unit: !218, retainedNodes: !226)
// CHECK:STDOUT: !220 = !DILocalVariable(arg: 1, scope: !219, type: !38)
// CHECK:STDOUT: !224 = !DILocation(line: 24, column: 10, scope: !219)
// CHECK:STDOUT: !225 = !DILocation(line: 24, column: 3, scope: !219)
// CHECK:STDOUT: !226 = !{!220}
// CHECK:STDOUT: !227 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.57a8d7c35f6d6d1d:Sum.Main.ec2f99a2131e237a", scope: null, file: !217, line: 16, type: !63, spFlags: DISPFlagDefinition, unit: !218, retainedNodes: !240)
// CHECK:STDOUT: !228 = !DILocalVariable(arg: 1, scope: !227, type: !38)
// CHECK:STDOUT: !232 = !DILocation(line: 17, column: 5, scope: !227)
// CHECK:STDOUT: !235 = !DILocation(line: 18, column: 9, scope: !227)
// CHECK:STDOUT: !236 = !DILocation(line: 18, column: 17, scope: !227)
// CHECK:STDOUT: !237 = !DILocation(line: 18, column: 13, scope: !227)
// CHECK:STDOUT: !238 = !DILocation(line: 19, column: 12, scope: !227)
// CHECK:STDOUT: !239 = !DILocation(line: 19, column: 5, scope: !227)
// CHECK:STDOUT: !240 = !{!228}
// CHECK:STDOUT: !241 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !26, line: 32, type: !99, spFlags: DISPFlagDefinition, unit: !218, retainedNodes: !247)
// CHECK:STDOUT: !242 = !DILocalVariable(arg: 1, scope: !241, type: !37)
// CHECK:STDOUT: !246 = !DILocation(line: 32, column: 1, scope: !241)
// CHECK:STDOUT: !247 = !{!242}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'impl_lib.carbon'
// CHECK:STDOUT: source_filename = "impl_lib.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!249}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !248 = !DIFile(filename: "impl_lib.carbon", directory: "")
// CHECK:STDOUT: !249 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !248, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'impl_use.carbon'
// CHECK:STDOUT: source_filename = "impl_use.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main(ptr %t) #0 !dbg !252 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.type.as.Sum.impl.Get.call = call i64 @"_CGet.57a8d7c35f6d6d1d:Sum.Main.8b599b6779e0f502"(ptr %t), !dbg !257
// CHECK:STDOUT:   ret i64 %tuple.type.as.Sum.impl.Get.call, !dbg !258
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CGet.57a8d7c35f6d6d1d:Sum.Main.8b599b6779e0f502"(ptr %self) #0 !dbg !260 {
// CHECK:STDOUT:   %1 = alloca i64, align 8, !dbg !265
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !265
// CHECK:STDOUT:   store i64 0, ptr %1, align 8, !dbg !265
// CHECK:STDOUT:   %2 = load i64, ptr %1, align 8, !dbg !269
// CHECK:STDOUT:   %3 = add i64 %2, 3, !dbg !270
// CHECK:STDOUT:   store i64 %3, ptr %1, align 8, !dbg !268
// CHECK:STDOUT:   %4 = load i64, ptr %1, align 8, !dbg !269
// CHECK:STDOUT:   %5 = add i64 %4, 40, !dbg !270
// CHECK:STDOUT:   store i64 %5, ptr %1, align 8, !dbg !268
// CHECK:STDOUT:   %6 = load i64, ptr %1, align 8, !dbg !269
// CHECK:STDOUT:   %7 = add i64 %6, 3, !dbg !270
// CHECK:STDOUT:   store i64 %7, ptr %1, align 8, !dbg !268
// CHECK:STDOUT:   %8 = load i64, ptr %1, align 8, !dbg !271
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %1), !dbg !265
// CHECK:STDOUT:   ret i64 %8, !dbg !272
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !274 {
// CHECK:STDOUT:   ret void, !dbg !279
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!251}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !26 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !37 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !38 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !62 = !{!37, !38}
// CHECK:STDOUT: !63 = !DISubroutineType(types: !62)
// CHECK:STDOUT: !98 = !{null, !37}
// CHECK:STDOUT: !99 = !DISubroutineType(types: !98)
// CHECK:STDOUT: !248 = !DIFile(filename: "impl_lib.carbon", directory: "")
// CHECK:STDOUT: !250 = !DIFile(filename: "impl_use.carbon", directory: "")
// CHECK:STDOUT: !251 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !250, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !252 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !250, line: 5, type: !63, spFlags: DISPFlagDefinition, unit: !251, retainedNodes: !259)
// CHECK:STDOUT: !253 = !DILocalVariable(arg: 1, scope: !252, type: !38)
// CHECK:STDOUT: !257 = !DILocation(line: 6, column: 10, scope: !252)
// CHECK:STDOUT: !258 = !DILocation(line: 6, column: 3, scope: !252)
// CHECK:STDOUT: !259 = !{!253}
// CHECK:STDOUT: !260 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.57a8d7c35f6d6d1d:Sum.Main.8b599b6779e0f502", scope: null, file: !248, line: 16, type: !63, spFlags: DISPFlagDefinition, unit: !251, retainedNodes: !273)
// CHECK:STDOUT: !261 = !DILocalVariable(arg: 1, scope: !260, type: !38)
// CHECK:STDOUT: !265 = !DILocation(line: 17, column: 5, scope: !260)
// CHECK:STDOUT: !268 = !DILocation(line: 18, column: 9, scope: !260)
// CHECK:STDOUT: !269 = !DILocation(line: 18, column: 17, scope: !260)
// CHECK:STDOUT: !270 = !DILocation(line: 18, column: 13, scope: !260)
// CHECK:STDOUT: !271 = !DILocation(line: 19, column: 12, scope: !260)
// CHECK:STDOUT: !272 = !DILocation(line: 19, column: 5, scope: !260)
// CHECK:STDOUT: !273 = !{!261}
// CHECK:STDOUT: !274 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !26, line: 32, type: !99, spFlags: DISPFlagDefinition, unit: !251, retainedNodes: !280)
// CHECK:STDOUT: !275 = !DILocalVariable(arg: 1, scope: !274, type: !37)
// CHECK:STDOUT: !279 = !DILocation(line: 32, column: 1, scope: !274)
// CHECK:STDOUT: !280 = !{!275}
// CHECK:STDOUT:
