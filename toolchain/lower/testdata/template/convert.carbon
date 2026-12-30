// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/convert.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/convert.carbon

// --- convert.carbon

library "[[@TEST_NAME]]";

fn F[template T: type](x: T) -> i32 {
  let n: i32 = x;
  return n;
}

fn Test1(n: i32) -> i32 {
  return F(n);
}

class C {
  var n: i32;
  impl as Core.ImplicitAs(i32) {
    fn Convert(self) -> i32 { return self.n; }
  }
}

fn Test2(c: C) -> i32 {
  return F(c);
}

// --- initialize_dependent_target_from_literal.carbon

library "[[@TEST_NAME]]";

fn F(template T: type) {
  var unused w: T = 0;
}

fn G() {
  F(i32);
}

// --- initialize_primitive.carbon

library "[[@TEST_NAME]]";

fn F[template T: type](x: T) {
  var unused w: i32 = x;
}

fn G() {
  F(0 as i32);
}

// --- initialize_from_tuple.carbon

library "[[@TEST_NAME]]";

class X {}
fn Make() -> X;

fn F(template T: type) {
  var unused w: T = (Make(), Make(), Make());
}

class Y {}

impl (X, X, X) as Core.ImplicitAs(Y) {
  fn Convert(unused self: (X, X, X)) -> Y { return {}; }
}

fn G() {
  F((X, X, X));

  F(array(X, 3));

  F(Y);
}

// --- initialize_from_nested_literal.carbon

library "[[@TEST_NAME]]";

class X {}
fn Make() -> X;

//@dump-sem-ir-begin
fn F(template T: type) {
  var unused w: T = ({.a = Make(), .b = Make()}, Make());
}
//@dump-sem-ir-end

class Y {
  impl X as Core.ImplicitAs(Y) {
    fn Convert(self: X) -> Y;
  }
}

class Z {
  var a: X;
  var b: Y;
}

fn G() {
  F(({.a: X, .b: X}, X));

  F(({.a: Y, .b: Y}, Y));

  F((Z, Y));
}

// --- as.carbon

library "[[@TEST_NAME]]";

fn AsI32[template T: type](x: T) -> i32 {
  return x as i32;
}

fn Test1(n: i32) {
  let _: i32 = AsI32(n);
}

class C {
  var n: i32;
  impl as Core.As(i32) {
    fn Convert(self) -> i32 { return self.n; }
  }
}

fn Test2(c: C) {
  let _: i32 = AsI32(c);
}

// --- as_type.carbon

library "[[@TEST_NAME]]";

fn AsType[template T: type](x: T, template U: type) {
  let _: U = x as U;
}

fn Test1(n: i32) {
  AsType(n, i32);
}

class C {
  var n: i32;
  impl as Core.As(i32) {
    fn Convert(self) -> i32 { return self.n; }
  }
}

fn Test2(c: C) {
  AsType(c, i32);
}

// --- initialize_from_template_method_call.carbon

library "[[@TEST_NAME]]";

class B {
  fn MakeB() -> B {
    return {};
  }
}

class A {
  var field: B;
}

fn MakeA(template T: type) -> A {
   return {
     .field = T.MakeB(),
   };
}

fn Run() {
  MakeA(B);
}

// --- as_aggregate.carbon

library "[[@TEST_NAME]]";

class P { var a: i32; var b: i32; }

class C {
  var n: i32;
  impl as Core.As({.a: i32, .b: i32}) {
    fn Convert(self) -> {.a: i32, .b: i32} { return {.a = self.n, .b = 1}; }
  }
  impl as Core.As((i32, i32)) {
    fn Convert(self) -> (i32, i32) { return (self.n, 2); }
  }
}

fn SameStruct[template T: type](x: T) -> i32 {
  let s: {.a: i32, .b: i32} = x as {.a: i32, .b: i32};
  return s.a;
}

fn ReorderStruct[template T: type](x: T) -> i32 {
  let s: {.b: i32, .a: i32} = x as {.a: i32, .b: i32};
  return s.b;
}

fn Tuple[template T: type](x: T) -> i32 {
  let t: (i32, i32) = x as (i32, i32);
  return t.1;
}

fn ToArray[template T: type](x: T) -> i32 {
  var arr: array(i32, 2) = x as (i32, i32);
  return arr[1];
}

fn ToClass[template T: type](x: T) -> i32 {
  var p: P = x as {.a: i32, .b: i32};
  return p.b;
}

fn Test(c: C, s: {.a: i32, .b: i32}) {
  let _: i32 = SameStruct(c);
  let _: i32 = ReorderStruct(c);
  let _: i32 = Tuple(c);
  let _: i32 = SameStruct(s);
  let _: i32 = ToArray(c);
  let _: i32 = ToClass(c);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'convert.carbon'
// CHECK:STDOUT: source_filename = "convert.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CTest1.Main(i32 %n) #0 !dbg !42 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %F.call = call i32 @_CF.Main.55456748a8a2eb70(i32 %n), !dbg !48
// CHECK:STDOUT:   ret i32 %F.call, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CConvert.C.Main:ImplicitAs.55456748a8a2eb70.Core"(ptr %self) #0 !dbg !51 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_42.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !56
// CHECK:STDOUT:   %.loc16_42.2 = load i32, ptr %.loc16_42.1.n, align 4, !dbg !56
// CHECK:STDOUT:   ret i32 %.loc16_42.2, !dbg !57
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CTest2.Main(ptr %c) #0 !dbg !59 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %F.call = call i32 @_CF.Main.9522ff908e97e267(ptr %c), !dbg !65
// CHECK:STDOUT:   ret i32 %F.call, !dbg !66
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CF.Main.55456748a8a2eb70(i32 %x) #0 !dbg !68 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 %x, !dbg !77
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CF.Main.9522ff908e97e267(ptr %x) #0 !dbg !79 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %C.as.ImplicitAs.impl.Convert.call = call i32 @"_CConvert.C.Main:ImplicitAs.55456748a8a2eb70.Core"(ptr %x), !dbg !84
// CHECK:STDOUT:   ret i32 %C.as.ImplicitAs.impl.Convert.call, !dbg !88
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!36}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !35 = !DIFile(filename: "convert.carbon", directory: "")
// CHECK:STDOUT: !36 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !35, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !37 = !{!6, !6}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !39 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !40 = !{!6, !39}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "Test1", linkageName: "_CTest1.Main", scope: null, file: !35, line: 9, type: !38, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !50)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 1, scope: !42, type: !6)
// CHECK:STDOUT: !48 = !DILocation(line: 10, column: 10, scope: !42)
// CHECK:STDOUT: !49 = !DILocation(line: 10, column: 3, scope: !42)
// CHECK:STDOUT: !50 = !{!43}
// CHECK:STDOUT: !51 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.C.Main:ImplicitAs.55456748a8a2eb70.Core", scope: null, file: !35, line: 16, type: !41, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !58)
// CHECK:STDOUT: !52 = !DILocalVariable(arg: 1, scope: !51, type: !39)
// CHECK:STDOUT: !56 = !DILocation(line: 16, column: 38, scope: !51)
// CHECK:STDOUT: !57 = !DILocation(line: 16, column: 31, scope: !51)
// CHECK:STDOUT: !58 = !{!52}
// CHECK:STDOUT: !59 = distinct !DISubprogram(name: "Test2", linkageName: "_CTest2.Main", scope: null, file: !35, line: 20, type: !41, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !67)
// CHECK:STDOUT: !60 = !DILocalVariable(arg: 1, scope: !59, type: !39)
// CHECK:STDOUT: !65 = !DILocation(line: 21, column: 10, scope: !59)
// CHECK:STDOUT: !66 = !DILocation(line: 21, column: 3, scope: !59)
// CHECK:STDOUT: !67 = !{!60}
// CHECK:STDOUT: !68 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.55456748a8a2eb70", scope: null, file: !35, line: 4, type: !38, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !78)
// CHECK:STDOUT: !69 = !DILocalVariable(arg: 1, scope: !68, type: !6)
// CHECK:STDOUT: !77 = !DILocation(line: 6, column: 3, scope: !68)
// CHECK:STDOUT: !78 = !{!69}
// CHECK:STDOUT: !79 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.9522ff908e97e267", scope: null, file: !35, line: 4, type: !41, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !89)
// CHECK:STDOUT: !80 = !DILocalVariable(arg: 1, scope: !79, type: !39)
// CHECK:STDOUT: !84 = !DILocation(line: 5, column: 16, scope: !79)
// CHECK:STDOUT: !88 = !DILocation(line: 6, column: 3, scope: !79)
// CHECK:STDOUT: !89 = !{!80}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'initialize_dependent_target_from_literal.carbon'
// CHECK:STDOUT: source_filename = "initialize_dependent_target_from_literal.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CG.Main() #0 !dbg !94 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.Main.55456748a8a2eb70(), !dbg !95
// CHECK:STDOUT:   ret void, !dbg !96
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.55456748a8a2eb70() #0 !dbg !97 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %w.var = alloca i32, align 4, !dbg !98
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %w.var), !dbg !98
// CHECK:STDOUT:   store i32 0, ptr %w.var, align 4, !dbg !98
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.532282f4172ef384(ptr %w.var), !dbg !98
// CHECK:STDOUT:   ret void, !dbg !102
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.532282f4172ef384(ptr %t) #0 !dbg !103 {
// CHECK:STDOUT:   ret void, !dbg !108
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!91}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !25 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !90 = !DIFile(filename: "initialize_dependent_target_from_literal.carbon", directory: "")
// CHECK:STDOUT: !91 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !90, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !92 = !{null}
// CHECK:STDOUT: !93 = !DISubroutineType(types: !92)
// CHECK:STDOUT: !94 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main", scope: null, file: !90, line: 8, type: !93, spFlags: DISPFlagDefinition, unit: !91)
// CHECK:STDOUT: !95 = !DILocation(line: 9, column: 3, scope: !94)
// CHECK:STDOUT: !96 = !DILocation(line: 8, column: 1, scope: !94)
// CHECK:STDOUT: !97 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.55456748a8a2eb70", scope: null, file: !90, line: 4, type: !93, spFlags: DISPFlagDefinition, unit: !91)
// CHECK:STDOUT: !98 = !DILocation(line: 5, column: 3, scope: !97)
// CHECK:STDOUT: !100 = !{null, !6}
// CHECK:STDOUT: !101 = !DISubroutineType(types: !100)
// CHECK:STDOUT: !102 = !DILocation(line: 4, column: 1, scope: !97)
// CHECK:STDOUT: !103 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.532282f4172ef384", scope: null, file: !25, line: 28, type: !101, spFlags: DISPFlagDefinition, unit: !91, retainedNodes: !109)
// CHECK:STDOUT: !104 = !DILocalVariable(arg: 1, scope: !103, type: !6)
// CHECK:STDOUT: !108 = !DILocation(line: 28, column: 1, scope: !103)
// CHECK:STDOUT: !109 = !{!104}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'initialize_primitive.carbon'
// CHECK:STDOUT: source_filename = "initialize_primitive.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CG.Main() #0 !dbg !112 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.Main.55456748a8a2eb70(i32 0), !dbg !113
// CHECK:STDOUT:   ret void, !dbg !114
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.55456748a8a2eb70(i32 %x) #0 !dbg !115 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %w.var = alloca i32, align 4, !dbg !118
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %w.var), !dbg !118
// CHECK:STDOUT:   store i32 %x, ptr %w.var, align 4, !dbg !118
// CHECK:STDOUT:   ret void, !dbg !121
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!111}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !92 = !{null}
// CHECK:STDOUT: !93 = !DISubroutineType(types: !92)
// CHECK:STDOUT: !100 = !{null, !6}
// CHECK:STDOUT: !101 = !DISubroutineType(types: !100)
// CHECK:STDOUT: !110 = !DIFile(filename: "initialize_primitive.carbon", directory: "")
// CHECK:STDOUT: !111 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !110, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !112 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main", scope: null, file: !110, line: 8, type: !93, spFlags: DISPFlagDefinition, unit: !111)
// CHECK:STDOUT: !113 = !DILocation(line: 9, column: 3, scope: !112)
// CHECK:STDOUT: !114 = !DILocation(line: 8, column: 1, scope: !112)
// CHECK:STDOUT: !115 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.55456748a8a2eb70", scope: null, file: !110, line: 4, type: !101, spFlags: DISPFlagDefinition, unit: !111, retainedNodes: !122)
// CHECK:STDOUT: !116 = !DILocalVariable(arg: 1, scope: !115, type: !6)
// CHECK:STDOUT: !118 = !DILocation(line: 5, column: 3, scope: !115)
// CHECK:STDOUT: !121 = !DILocation(line: 4, column: 1, scope: !115)
// CHECK:STDOUT: !122 = !{!116}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'initialize_from_tuple.carbon'
// CHECK:STDOUT: source_filename = "initialize_from_tuple.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Y.val.loc14_54 = internal constant <{ [1 x i8] }> zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMake.Main(ptr sret(<{ [1 x i8] }>))
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CConvert.92e03c783d6af646:ImplicitAs.be297cc7300419fe.Core"(ptr sret(<{ [1 x i8] }>) %return, ptr %self) #0 !dbg !129 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 1 @Y.val.loc14_54, i64 0, i1 false), !dbg !134
// CHECK:STDOUT:   ret void, !dbg !134
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CG.Main() #0 !dbg !136 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.Main.fb3d597a6b1c4ee1(), !dbg !137
// CHECK:STDOUT:   call void @_CF.Main.689d8af583927bab(), !dbg !138
// CHECK:STDOUT:   call void @_CF.Main.be297cc7300419fe(), !dbg !139
// CHECK:STDOUT:   ret void, !dbg !140
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.fb3d597a6b1c4ee1() #0 !dbg !141 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %w.var = alloca { <{ [1 x i8] }>, <{ [1 x i8] }>, <{ [1 x i8] }> }, align 1, !dbg !142
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %w.var), !dbg !142
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %w.var, i64 0, !dbg !144
// CHECK:STDOUT:   call void @_CMake.Main(ptr %tuple.elem0.tuple.elem), !dbg !143
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %w.var, i64 1, !dbg !144
// CHECK:STDOUT:   call void @_CMake.Main(ptr %tuple.elem1.tuple.elem), !dbg !145
// CHECK:STDOUT:   %tuple.elem2.tuple.elem = getelementptr inbounds nuw i8, ptr %w.var, i64 2, !dbg !144
// CHECK:STDOUT:   call void @_CMake.Main(ptr %tuple.elem2.tuple.elem), !dbg !146
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.1e31f4fcd18af321(ptr %w.var), !dbg !142
// CHECK:STDOUT:   ret void, !dbg !150
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.689d8af583927bab() #0 !dbg !151 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %w.var = alloca [3 x <{ [1 x i8] }>], align 1, !dbg !152
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %w.var), !dbg !152
// CHECK:STDOUT:   %.94e.array.index = getelementptr inbounds i8, ptr %w.var, i64 0, !dbg !154
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.94e.array.index), !dbg !153
// CHECK:STDOUT:   %.e6f.array.index = getelementptr inbounds i8, ptr %w.var, i64 1, !dbg !154
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.e6f.array.index), !dbg !155
// CHECK:STDOUT:   %.413.array.index = getelementptr inbounds i8, ptr %w.var, i64 2, !dbg !154
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.413.array.index), !dbg !156
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7f6210b173c501ff(ptr %w.var), !dbg !152
// CHECK:STDOUT:   ret void, !dbg !158
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.be297cc7300419fe() #0 !dbg !159 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %w.var = alloca <{ [1 x i8] }>, align 1, !dbg !160
// CHECK:STDOUT:   %.7a56fd.1.temp = alloca <{ [1 x i8] }>, align 1, !dbg !161
// CHECK:STDOUT:   %.7a56fd.2.temp = alloca <{ [1 x i8] }>, align 1, !dbg !162
// CHECK:STDOUT:   %.7a56fd.3.temp = alloca <{ [1 x i8] }>, align 1, !dbg !163
// CHECK:STDOUT:   %tuple.6e8 = alloca { ptr, ptr, ptr }, align 8, !dbg !164
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %w.var), !dbg !160
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.7a56fd.1.temp), !dbg !161
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.7a56fd.1.temp), !dbg !161
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.7a56fd.2.temp), !dbg !162
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.7a56fd.2.temp), !dbg !162
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.7a56fd.3.temp), !dbg !163
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.7a56fd.3.temp), !dbg !163
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple.6e8), !dbg !164
// CHECK:STDOUT:   %tuple.6e81 = getelementptr inbounds nuw i8, ptr %tuple.6e8, i64 0, !dbg !164
// CHECK:STDOUT:   store ptr %.7a56fd.1.temp, ptr %tuple.6e81, align 8, !dbg !164
// CHECK:STDOUT:   %tuple.6e82 = getelementptr inbounds nuw i8, ptr %tuple.6e8, i64 8, !dbg !164
// CHECK:STDOUT:   store ptr %.7a56fd.2.temp, ptr %tuple.6e82, align 8, !dbg !164
// CHECK:STDOUT:   %tuple.6e83 = getelementptr inbounds nuw i8, ptr %tuple.6e8, i64 16, !dbg !164
// CHECK:STDOUT:   store ptr %.7a56fd.3.temp, ptr %tuple.6e83, align 8, !dbg !164
// CHECK:STDOUT:   call void @"_CConvert.92e03c783d6af646:ImplicitAs.be297cc7300419fe.Core"(ptr %w.var, ptr %tuple.6e8), !dbg !160
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.850f5894219f35e7(ptr %w.var), !dbg !160
// CHECK:STDOUT:   ret void, !dbg !166
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.1e31f4fcd18af321(ptr %t) #0 !dbg !167 {
// CHECK:STDOUT:   ret void, !dbg !172
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7f6210b173c501ff(ptr %t) #0 !dbg !174 {
// CHECK:STDOUT:   ret void, !dbg !179
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.850f5894219f35e7(ptr %t) #0 !dbg !181 {
// CHECK:STDOUT:   ret void, !dbg !186
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!124}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !25 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !39 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !92 = !{null}
// CHECK:STDOUT: !93 = !DISubroutineType(types: !92)
// CHECK:STDOUT: !123 = !DIFile(filename: "initialize_from_tuple.carbon", directory: "")
// CHECK:STDOUT: !124 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !123, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !127 = !{!39, !39}
// CHECK:STDOUT: !128 = !DISubroutineType(types: !127)
// CHECK:STDOUT: !129 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.92e03c783d6af646:ImplicitAs.be297cc7300419fe.Core", scope: null, file: !123, line: 14, type: !128, spFlags: DISPFlagDefinition, unit: !124, retainedNodes: !135)
// CHECK:STDOUT: !130 = !DILocalVariable(arg: 1, scope: !129, type: !39)
// CHECK:STDOUT: !134 = !DILocation(line: 14, column: 45, scope: !129)
// CHECK:STDOUT: !135 = !{!130}
// CHECK:STDOUT: !136 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main", scope: null, file: !123, line: 17, type: !93, spFlags: DISPFlagDefinition, unit: !124)
// CHECK:STDOUT: !137 = !DILocation(line: 18, column: 3, scope: !136)
// CHECK:STDOUT: !138 = !DILocation(line: 20, column: 3, scope: !136)
// CHECK:STDOUT: !139 = !DILocation(line: 22, column: 3, scope: !136)
// CHECK:STDOUT: !140 = !DILocation(line: 17, column: 1, scope: !136)
// CHECK:STDOUT: !141 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.fb3d597a6b1c4ee1", scope: null, file: !123, line: 7, type: !93, spFlags: DISPFlagDefinition, unit: !124)
// CHECK:STDOUT: !142 = !DILocation(line: 8, column: 3, scope: !141)
// CHECK:STDOUT: !143 = !DILocation(line: 8, column: 22, scope: !141)
// CHECK:STDOUT: !144 = !DILocation(line: 8, column: 21, scope: !141)
// CHECK:STDOUT: !145 = !DILocation(line: 8, column: 30, scope: !141)
// CHECK:STDOUT: !146 = !DILocation(line: 8, column: 38, scope: !141)
// CHECK:STDOUT: !148 = !{null, !39}
// CHECK:STDOUT: !149 = !DISubroutineType(types: !148)
// CHECK:STDOUT: !150 = !DILocation(line: 7, column: 1, scope: !141)
// CHECK:STDOUT: !151 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.689d8af583927bab", scope: null, file: !123, line: 7, type: !93, spFlags: DISPFlagDefinition, unit: !124)
// CHECK:STDOUT: !152 = !DILocation(line: 8, column: 3, scope: !151)
// CHECK:STDOUT: !153 = !DILocation(line: 8, column: 22, scope: !151)
// CHECK:STDOUT: !154 = !DILocation(line: 8, column: 21, scope: !151)
// CHECK:STDOUT: !155 = !DILocation(line: 8, column: 30, scope: !151)
// CHECK:STDOUT: !156 = !DILocation(line: 8, column: 38, scope: !151)
// CHECK:STDOUT: !158 = !DILocation(line: 7, column: 1, scope: !151)
// CHECK:STDOUT: !159 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.be297cc7300419fe", scope: null, file: !123, line: 7, type: !93, spFlags: DISPFlagDefinition, unit: !124)
// CHECK:STDOUT: !160 = !DILocation(line: 8, column: 3, scope: !159)
// CHECK:STDOUT: !161 = !DILocation(line: 8, column: 22, scope: !159)
// CHECK:STDOUT: !162 = !DILocation(line: 8, column: 30, scope: !159)
// CHECK:STDOUT: !163 = !DILocation(line: 8, column: 38, scope: !159)
// CHECK:STDOUT: !164 = !DILocation(line: 8, column: 21, scope: !159)
// CHECK:STDOUT: !166 = !DILocation(line: 7, column: 1, scope: !159)
// CHECK:STDOUT: !167 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.1e31f4fcd18af321", scope: null, file: !25, line: 28, type: !149, spFlags: DISPFlagDefinition, unit: !124, retainedNodes: !173)
// CHECK:STDOUT: !168 = !DILocalVariable(arg: 1, scope: !167, type: !39)
// CHECK:STDOUT: !172 = !DILocation(line: 28, column: 1, scope: !167)
// CHECK:STDOUT: !173 = !{!168}
// CHECK:STDOUT: !174 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7f6210b173c501ff", scope: null, file: !25, line: 28, type: !149, spFlags: DISPFlagDefinition, unit: !124, retainedNodes: !180)
// CHECK:STDOUT: !175 = !DILocalVariable(arg: 1, scope: !174, type: !39)
// CHECK:STDOUT: !179 = !DILocation(line: 28, column: 1, scope: !174)
// CHECK:STDOUT: !180 = !{!175}
// CHECK:STDOUT: !181 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.850f5894219f35e7", scope: null, file: !25, line: 28, type: !149, spFlags: DISPFlagDefinition, unit: !124, retainedNodes: !187)
// CHECK:STDOUT: !182 = !DILocalVariable(arg: 1, scope: !181, type: !39)
// CHECK:STDOUT: !186 = !DILocation(line: 28, column: 1, scope: !181)
// CHECK:STDOUT: !187 = !{!182}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'initialize_from_nested_literal.carbon'
// CHECK:STDOUT: source_filename = "initialize_from_nested_literal.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMake.Main(ptr sret(<{ [1 x i8] }>))
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_CConvert.X.Main:ImplicitAs.be297cc7300419fe.Core"(ptr sret(<{ [1 x i8] }>), ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CG.Main() #0 !dbg !190 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.Main.75a9ebb2041c173b(), !dbg !191
// CHECK:STDOUT:   call void @_CF.Main.f5d9b693014ce43e(), !dbg !192
// CHECK:STDOUT:   call void @_CF.Main.84270bb113cb754b(), !dbg !193
// CHECK:STDOUT:   ret void, !dbg !194
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.75a9ebb2041c173b() #0 !dbg !195 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %w.var = alloca { { <{ [1 x i8] }>, <{ [1 x i8] }> }, <{ [1 x i8] }> }, align 1, !dbg !196
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %w.var), !dbg !196
// CHECK:STDOUT:   %tuple.elem0.54e.tuple.elem = getelementptr inbounds nuw i8, ptr %w.var, i64 0, !dbg !199
// CHECK:STDOUT:   %.da1.a = getelementptr inbounds nuw i8, ptr %tuple.elem0.54e.tuple.elem, i64 0, !dbg !198
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.da1.a), !dbg !197
// CHECK:STDOUT:   %.7f7.b = getelementptr inbounds nuw i8, ptr %tuple.elem0.54e.tuple.elem, i64 1, !dbg !198
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.7f7.b), !dbg !200
// CHECK:STDOUT:   %tuple.elem1.04e.tuple.elem = getelementptr inbounds nuw i8, ptr %w.var, i64 2, !dbg !199
// CHECK:STDOUT:   call void @_CMake.Main(ptr %tuple.elem1.04e.tuple.elem), !dbg !201
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8a2addd6397cc58e(ptr %w.var), !dbg !196
// CHECK:STDOUT:   ret void, !dbg !203
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.f5d9b693014ce43e() #0 !dbg !204 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %w.var = alloca { { <{ [1 x i8] }>, <{ [1 x i8] }> }, <{ [1 x i8] }> }, align 1, !dbg !205
// CHECK:STDOUT:   %.7a56fd.5.temp = alloca <{ [1 x i8] }>, align 1, !dbg !206
// CHECK:STDOUT:   %.7a56fd.1.temp = alloca <{ [1 x i8] }>, align 1, !dbg !208
// CHECK:STDOUT:   %.7a56fd.2.temp = alloca <{ [1 x i8] }>, align 1, !dbg !210
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %w.var), !dbg !205
// CHECK:STDOUT:   %tuple.elem0.247.tuple.elem = getelementptr inbounds nuw i8, ptr %w.var, i64 0, !dbg !207
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.7a56fd.5.temp), !dbg !206
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.7a56fd.5.temp), !dbg !206
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.7a56fd.1.temp), !dbg !208
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.7a56fd.1.temp), !dbg !208
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.7a56fd.2.temp), !dbg !210
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.7a56fd.2.temp), !dbg !210
// CHECK:STDOUT:   %.22f.a = getelementptr inbounds nuw i8, ptr %tuple.elem0.247.tuple.elem, i64 0, !dbg !209
// CHECK:STDOUT:   call void @"_CConvert.X.Main:ImplicitAs.be297cc7300419fe.Core"(ptr %.22f.a, ptr %.7a56fd.5.temp), !dbg !209
// CHECK:STDOUT:   %.067.b = getelementptr inbounds nuw i8, ptr %tuple.elem0.247.tuple.elem, i64 1, !dbg !209
// CHECK:STDOUT:   call void @"_CConvert.X.Main:ImplicitAs.be297cc7300419fe.Core"(ptr %.067.b, ptr %.7a56fd.1.temp), !dbg !209
// CHECK:STDOUT:   %tuple.elem1.584.tuple.elem = getelementptr inbounds nuw i8, ptr %w.var, i64 2, !dbg !207
// CHECK:STDOUT:   call void @"_CConvert.X.Main:ImplicitAs.be297cc7300419fe.Core"(ptr %tuple.elem1.584.tuple.elem, ptr %.7a56fd.2.temp), !dbg !207
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6fc618130f59187b(ptr %w.var), !dbg !205
// CHECK:STDOUT:   ret void, !dbg !212
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.84270bb113cb754b() #0 !dbg !213 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %w.var = alloca { { <{ [1 x i8] }>, <{ [1 x i8] }> }, <{ [1 x i8] }> }, align 1, !dbg !214
// CHECK:STDOUT:   %.7a56fd.3.temp = alloca <{ [1 x i8] }>, align 1, !dbg !218
// CHECK:STDOUT:   %.7a56fd.4.temp = alloca <{ [1 x i8] }>, align 1, !dbg !219
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %w.var), !dbg !214
// CHECK:STDOUT:   %tuple.elem0.7a5.tuple.elem = getelementptr inbounds nuw i8, ptr %w.var, i64 0, !dbg !217
// CHECK:STDOUT:   %.e22.a = getelementptr inbounds nuw i8, ptr %tuple.elem0.7a5.tuple.elem, i64 0, !dbg !216
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.e22.a), !dbg !215
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.7a56fd.3.temp), !dbg !218
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.7a56fd.3.temp), !dbg !218
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.7a56fd.4.temp), !dbg !219
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.7a56fd.4.temp), !dbg !219
// CHECK:STDOUT:   %.316.b = getelementptr inbounds nuw i8, ptr %tuple.elem0.7a5.tuple.elem, i64 1, !dbg !216
// CHECK:STDOUT:   call void @"_CConvert.X.Main:ImplicitAs.be297cc7300419fe.Core"(ptr %.316.b, ptr %.7a56fd.3.temp), !dbg !216
// CHECK:STDOUT:   %tuple.elem1.e17.tuple.elem = getelementptr inbounds nuw i8, ptr %w.var, i64 2, !dbg !217
// CHECK:STDOUT:   call void @"_CConvert.X.Main:ImplicitAs.be297cc7300419fe.Core"(ptr %tuple.elem1.e17.tuple.elem, ptr %.7a56fd.4.temp), !dbg !217
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.414f7784adacbf4f(ptr %w.var), !dbg !214
// CHECK:STDOUT:   ret void, !dbg !221
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.8a2addd6397cc58e(ptr %t) #0 !dbg !222 {
// CHECK:STDOUT:   ret void, !dbg !227
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.6fc618130f59187b(ptr %t) #0 !dbg !229 {
// CHECK:STDOUT:   ret void, !dbg !234
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.414f7784adacbf4f(ptr %t) #0 !dbg !236 {
// CHECK:STDOUT:   ret void, !dbg !241
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 7, 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!189}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !25 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !39 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !92 = !{null}
// CHECK:STDOUT: !93 = !DISubroutineType(types: !92)
// CHECK:STDOUT: !148 = !{null, !39}
// CHECK:STDOUT: !149 = !DISubroutineType(types: !148)
// CHECK:STDOUT: !188 = !DIFile(filename: "initialize_from_nested_literal.carbon", directory: "")
// CHECK:STDOUT: !189 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !188, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !190 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main", scope: null, file: !188, line: 24, type: !93, spFlags: DISPFlagDefinition, unit: !189)
// CHECK:STDOUT: !191 = !DILocation(line: 25, column: 3, scope: !190)
// CHECK:STDOUT: !192 = !DILocation(line: 27, column: 3, scope: !190)
// CHECK:STDOUT: !193 = !DILocation(line: 29, column: 3, scope: !190)
// CHECK:STDOUT: !194 = !DILocation(line: 24, column: 1, scope: !190)
// CHECK:STDOUT: !195 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.75a9ebb2041c173b", scope: null, file: !188, line: 8, type: !93, spFlags: DISPFlagDefinition, unit: !189)
// CHECK:STDOUT: !196 = !DILocation(line: 9, column: 3, scope: !195)
// CHECK:STDOUT: !197 = !DILocation(line: 9, column: 28, scope: !195)
// CHECK:STDOUT: !198 = !DILocation(line: 9, column: 22, scope: !195)
// CHECK:STDOUT: !199 = !DILocation(line: 9, column: 21, scope: !195)
// CHECK:STDOUT: !200 = !DILocation(line: 9, column: 41, scope: !195)
// CHECK:STDOUT: !201 = !DILocation(line: 9, column: 50, scope: !195)
// CHECK:STDOUT: !203 = !DILocation(line: 8, column: 1, scope: !195)
// CHECK:STDOUT: !204 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.f5d9b693014ce43e", scope: null, file: !188, line: 8, type: !93, spFlags: DISPFlagDefinition, unit: !189)
// CHECK:STDOUT: !205 = !DILocation(line: 9, column: 3, scope: !204)
// CHECK:STDOUT: !206 = !DILocation(line: 9, column: 28, scope: !204)
// CHECK:STDOUT: !207 = !DILocation(line: 9, column: 21, scope: !204)
// CHECK:STDOUT: !208 = !DILocation(line: 9, column: 41, scope: !204)
// CHECK:STDOUT: !209 = !DILocation(line: 9, column: 22, scope: !204)
// CHECK:STDOUT: !210 = !DILocation(line: 9, column: 50, scope: !204)
// CHECK:STDOUT: !212 = !DILocation(line: 8, column: 1, scope: !204)
// CHECK:STDOUT: !213 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.84270bb113cb754b", scope: null, file: !188, line: 8, type: !93, spFlags: DISPFlagDefinition, unit: !189)
// CHECK:STDOUT: !214 = !DILocation(line: 9, column: 3, scope: !213)
// CHECK:STDOUT: !215 = !DILocation(line: 9, column: 28, scope: !213)
// CHECK:STDOUT: !216 = !DILocation(line: 9, column: 22, scope: !213)
// CHECK:STDOUT: !217 = !DILocation(line: 9, column: 21, scope: !213)
// CHECK:STDOUT: !218 = !DILocation(line: 9, column: 41, scope: !213)
// CHECK:STDOUT: !219 = !DILocation(line: 9, column: 50, scope: !213)
// CHECK:STDOUT: !221 = !DILocation(line: 8, column: 1, scope: !213)
// CHECK:STDOUT: !222 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.8a2addd6397cc58e", scope: null, file: !25, line: 28, type: !149, spFlags: DISPFlagDefinition, unit: !189, retainedNodes: !228)
// CHECK:STDOUT: !223 = !DILocalVariable(arg: 1, scope: !222, type: !39)
// CHECK:STDOUT: !227 = !DILocation(line: 28, column: 1, scope: !222)
// CHECK:STDOUT: !228 = !{!223}
// CHECK:STDOUT: !229 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.6fc618130f59187b", scope: null, file: !25, line: 28, type: !149, spFlags: DISPFlagDefinition, unit: !189, retainedNodes: !235)
// CHECK:STDOUT: !230 = !DILocalVariable(arg: 1, scope: !229, type: !39)
// CHECK:STDOUT: !234 = !DILocation(line: 28, column: 1, scope: !229)
// CHECK:STDOUT: !235 = !{!230}
// CHECK:STDOUT: !236 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.414f7784adacbf4f", scope: null, file: !25, line: 28, type: !149, spFlags: DISPFlagDefinition, unit: !189, retainedNodes: !242)
// CHECK:STDOUT: !237 = !DILocalVariable(arg: 1, scope: !236, type: !39)
// CHECK:STDOUT: !241 = !DILocation(line: 28, column: 1, scope: !236)
// CHECK:STDOUT: !242 = !{!237}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'as.carbon'
// CHECK:STDOUT: source_filename = "as.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CTest1.Main(i32 %n) #0 !dbg !245 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %AsI32.call = call i32 @_CAsI32.Main.55456748a8a2eb70(i32 %n), !dbg !249
// CHECK:STDOUT:   ret void, !dbg !252
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CConvert.C.Main:As.55456748a8a2eb70.Core"(ptr %self) #0 !dbg !254 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc15_42.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !259
// CHECK:STDOUT:   %.loc15_42.2 = load i32, ptr %.loc15_42.1.n, align 4, !dbg !259
// CHECK:STDOUT:   ret i32 %.loc15_42.2, !dbg !260
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CTest2.Main(ptr %c) #0 !dbg !262 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %AsI32.call = call i32 @_CAsI32.Main.9522ff908e97e267(ptr %c), !dbg !266
// CHECK:STDOUT:   ret void, !dbg !269
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CAsI32.Main.55456748a8a2eb70(i32 %x) #0 !dbg !271 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 %x, !dbg !277
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CAsI32.Main.9522ff908e97e267(ptr %x) #0 !dbg !279 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %C.as.As.impl.Convert.call = call i32 @"_CConvert.C.Main:As.55456748a8a2eb70.Core"(ptr %x), !dbg !284
// CHECK:STDOUT:   ret i32 %C.as.As.impl.Convert.call, !dbg !285
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!244}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !37 = !{!6, !6}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !39 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !40 = !{!6, !39}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !100 = !{null, !6}
// CHECK:STDOUT: !101 = !DISubroutineType(types: !100)
// CHECK:STDOUT: !148 = !{null, !39}
// CHECK:STDOUT: !149 = !DISubroutineType(types: !148)
// CHECK:STDOUT: !243 = !DIFile(filename: "as.carbon", directory: "")
// CHECK:STDOUT: !244 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !243, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !245 = distinct !DISubprogram(name: "Test1", linkageName: "_CTest1.Main", scope: null, file: !243, line: 8, type: !101, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !253)
// CHECK:STDOUT: !246 = !DILocalVariable(arg: 1, scope: !245, type: !6)
// CHECK:STDOUT: !249 = !DILocation(line: 9, column: 16, scope: !245)
// CHECK:STDOUT: !252 = !DILocation(line: 8, column: 1, scope: !245)
// CHECK:STDOUT: !253 = !{!246}
// CHECK:STDOUT: !254 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.C.Main:As.55456748a8a2eb70.Core", scope: null, file: !243, line: 15, type: !41, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !261)
// CHECK:STDOUT: !255 = !DILocalVariable(arg: 1, scope: !254, type: !39)
// CHECK:STDOUT: !259 = !DILocation(line: 15, column: 38, scope: !254)
// CHECK:STDOUT: !260 = !DILocation(line: 15, column: 31, scope: !254)
// CHECK:STDOUT: !261 = !{!255}
// CHECK:STDOUT: !262 = distinct !DISubprogram(name: "Test2", linkageName: "_CTest2.Main", scope: null, file: !243, line: 19, type: !149, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !270)
// CHECK:STDOUT: !263 = !DILocalVariable(arg: 1, scope: !262, type: !39)
// CHECK:STDOUT: !266 = !DILocation(line: 20, column: 16, scope: !262)
// CHECK:STDOUT: !269 = !DILocation(line: 19, column: 1, scope: !262)
// CHECK:STDOUT: !270 = !{!263}
// CHECK:STDOUT: !271 = distinct !DISubprogram(name: "AsI32", linkageName: "_CAsI32.Main.55456748a8a2eb70", scope: null, file: !243, line: 4, type: !38, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !278)
// CHECK:STDOUT: !272 = !DILocalVariable(arg: 1, scope: !271, type: !6)
// CHECK:STDOUT: !277 = !DILocation(line: 5, column: 3, scope: !271)
// CHECK:STDOUT: !278 = !{!272}
// CHECK:STDOUT: !279 = distinct !DISubprogram(name: "AsI32", linkageName: "_CAsI32.Main.9522ff908e97e267", scope: null, file: !243, line: 4, type: !41, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !286)
// CHECK:STDOUT: !280 = !DILocalVariable(arg: 1, scope: !279, type: !39)
// CHECK:STDOUT: !284 = !DILocation(line: 5, column: 10, scope: !279)
// CHECK:STDOUT: !285 = !DILocation(line: 5, column: 3, scope: !279)
// CHECK:STDOUT: !286 = !{!280}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'as_type.carbon'
// CHECK:STDOUT: source_filename = "as_type.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CTest1.Main(i32 %n) #0 !dbg !289 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CAsType.Main.0f3e15a21cc8e963(i32 %n), !dbg !293
// CHECK:STDOUT:   ret void, !dbg !294
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CConvert.C.Main:As.55456748a8a2eb70.Core"(ptr %self) #0 !dbg !296 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc15_42.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !301
// CHECK:STDOUT:   %.loc15_42.2 = load i32, ptr %.loc15_42.1.n, align 4, !dbg !301
// CHECK:STDOUT:   ret i32 %.loc15_42.2, !dbg !302
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CTest2.Main(ptr %c) #0 !dbg !304 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CAsType.Main.9f9f842f4c8e7f62(ptr %c), !dbg !308
// CHECK:STDOUT:   ret void, !dbg !309
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAsType.Main.0f3e15a21cc8e963(i32 %x) #0 !dbg !311 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !317
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAsType.Main.9f9f842f4c8e7f62(ptr %x) #0 !dbg !319 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %C.as.As.impl.Convert.call = call i32 @"_CConvert.C.Main:As.55456748a8a2eb70.Core"(ptr %x), !dbg !322
// CHECK:STDOUT:   ret void, !dbg !325
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!288}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !39 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !40 = !{!6, !39}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !100 = !{null, !6}
// CHECK:STDOUT: !101 = !DISubroutineType(types: !100)
// CHECK:STDOUT: !148 = !{null, !39}
// CHECK:STDOUT: !149 = !DISubroutineType(types: !148)
// CHECK:STDOUT: !287 = !DIFile(filename: "as_type.carbon", directory: "")
// CHECK:STDOUT: !288 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !287, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !289 = distinct !DISubprogram(name: "Test1", linkageName: "_CTest1.Main", scope: null, file: !287, line: 8, type: !101, spFlags: DISPFlagDefinition, unit: !288, retainedNodes: !295)
// CHECK:STDOUT: !290 = !DILocalVariable(arg: 1, scope: !289, type: !6)
// CHECK:STDOUT: !293 = !DILocation(line: 9, column: 3, scope: !289)
// CHECK:STDOUT: !294 = !DILocation(line: 8, column: 1, scope: !289)
// CHECK:STDOUT: !295 = !{!290}
// CHECK:STDOUT: !296 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.C.Main:As.55456748a8a2eb70.Core", scope: null, file: !287, line: 15, type: !41, spFlags: DISPFlagDefinition, unit: !288, retainedNodes: !303)
// CHECK:STDOUT: !297 = !DILocalVariable(arg: 1, scope: !296, type: !39)
// CHECK:STDOUT: !301 = !DILocation(line: 15, column: 38, scope: !296)
// CHECK:STDOUT: !302 = !DILocation(line: 15, column: 31, scope: !296)
// CHECK:STDOUT: !303 = !{!297}
// CHECK:STDOUT: !304 = distinct !DISubprogram(name: "Test2", linkageName: "_CTest2.Main", scope: null, file: !287, line: 19, type: !149, spFlags: DISPFlagDefinition, unit: !288, retainedNodes: !310)
// CHECK:STDOUT: !305 = !DILocalVariable(arg: 1, scope: !304, type: !39)
// CHECK:STDOUT: !308 = !DILocation(line: 20, column: 3, scope: !304)
// CHECK:STDOUT: !309 = !DILocation(line: 19, column: 1, scope: !304)
// CHECK:STDOUT: !310 = !{!305}
// CHECK:STDOUT: !311 = distinct !DISubprogram(name: "AsType", linkageName: "_CAsType.Main.0f3e15a21cc8e963", scope: null, file: !287, line: 4, type: !101, spFlags: DISPFlagDefinition, unit: !288, retainedNodes: !318)
// CHECK:STDOUT: !312 = !DILocalVariable(arg: 1, scope: !311, type: !6)
// CHECK:STDOUT: !317 = !DILocation(line: 4, column: 1, scope: !311)
// CHECK:STDOUT: !318 = !{!312}
// CHECK:STDOUT: !319 = distinct !DISubprogram(name: "AsType", linkageName: "_CAsType.Main.9f9f842f4c8e7f62", scope: null, file: !287, line: 4, type: !149, spFlags: DISPFlagDefinition, unit: !288, retainedNodes: !326)
// CHECK:STDOUT: !320 = !DILocalVariable(arg: 1, scope: !319, type: !39)
// CHECK:STDOUT: !322 = !DILocation(line: 5, column: 14, scope: !319)
// CHECK:STDOUT: !325 = !DILocation(line: 4, column: 1, scope: !319)
// CHECK:STDOUT: !326 = !{!320}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'initialize_from_template_method_call.carbon'
// CHECK:STDOUT: source_filename = "initialize_from_template_method_call.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @B.val.loc6_14 = internal constant <{ [1 x i8] }> zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeB.B.Main(ptr sret(<{ [1 x i8] }>) %return) #0 !dbg !331 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 1 @B.val.loc6_14, i64 0, i1 false), !dbg !334
// CHECK:STDOUT:   ret void, !dbg !334
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !335 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_10.1.temp = alloca { <{ [1 x i8] }> }, align 1, !dbg !336
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc21_10.1.temp), !dbg !336
// CHECK:STDOUT:   call void @_CMakeA.Main.a6a60dfee2d7d273(ptr %.loc21_10.1.temp), !dbg !336
// CHECK:STDOUT:   ret i32 0, !dbg !337
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMakeA.Main.a6a60dfee2d7d273(ptr sret({ <{ [1 x i8] }> }) %return) #0 !dbg !338 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.f4aa6f.1.field = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !342
// CHECK:STDOUT:   call void @_CMakeB.B.Main(ptr %.f4aa6f.1.field), !dbg !341
// CHECK:STDOUT:   ret void, !dbg !343
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!328}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !39 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !125 = !{!39}
// CHECK:STDOUT: !126 = !DISubroutineType(types: !125)
// CHECK:STDOUT: !327 = !DIFile(filename: "initialize_from_template_method_call.carbon", directory: "")
// CHECK:STDOUT: !328 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !327, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !329 = !{!6}
// CHECK:STDOUT: !330 = !DISubroutineType(types: !329)
// CHECK:STDOUT: !331 = distinct !DISubprogram(name: "MakeB", linkageName: "_CMakeB.B.Main", scope: null, file: !327, line: 5, type: !126, spFlags: DISPFlagDefinition, unit: !328)
// CHECK:STDOUT: !334 = !DILocation(line: 6, column: 5, scope: !331)
// CHECK:STDOUT: !335 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !327, line: 20, type: !330, spFlags: DISPFlagDefinition, unit: !328)
// CHECK:STDOUT: !336 = !DILocation(line: 21, column: 3, scope: !335)
// CHECK:STDOUT: !337 = !DILocation(line: 20, column: 1, scope: !335)
// CHECK:STDOUT: !338 = distinct !DISubprogram(name: "MakeA", linkageName: "_CMakeA.Main.a6a60dfee2d7d273", scope: null, file: !327, line: 14, type: !126, spFlags: DISPFlagDefinition, unit: !328)
// CHECK:STDOUT: !341 = !DILocation(line: 16, column: 15, scope: !338)
// CHECK:STDOUT: !342 = !DILocation(line: 15, column: 11, scope: !338)
// CHECK:STDOUT: !343 = !DILocation(line: 15, column: 4, scope: !338)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'as_aggregate.carbon'
// CHECK:STDOUT: source_filename = "as_aggregate.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CConvert.C.Main:As.252306d7e1a77ca2.Core"(ptr sret({ i32, i32 }) %return, ptr %self) #0 !dbg !348 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_63.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !353
// CHECK:STDOUT:   %.loc9_63.2 = load i32, ptr %.loc9_63.1.n, align 4, !dbg !353
// CHECK:STDOUT:   %.loc9_73.2.a = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !354
// CHECK:STDOUT:   store i32 %.loc9_63.2, ptr %.loc9_73.2.a, align 4, !dbg !354
// CHECK:STDOUT:   %.loc9_73.5.b = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !354
// CHECK:STDOUT:   store i32 1, ptr %.loc9_73.5.b, align 4, !dbg !354
// CHECK:STDOUT:   ret void, !dbg !355
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CConvert.C.Main:As.21463f880400c67f.Core"(ptr sret({ i32, i32 }) %return, ptr %self) #0 !dbg !357 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_50.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !362
// CHECK:STDOUT:   %.loc12_50.2 = load i32, ptr %.loc12_50.1.n, align 4, !dbg !362
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !363
// CHECK:STDOUT:   store i32 %.loc12_50.2, ptr %tuple.elem0.tuple.elem, align 4, !dbg !363
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !363
// CHECK:STDOUT:   store i32 2, ptr %tuple.elem1.tuple.elem, align 4, !dbg !363
// CHECK:STDOUT:   ret void, !dbg !364
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CTest.Main(ptr %c, ptr %s) #0 !dbg !366 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %SameStruct.call.loc42 = call i32 @_CSameStruct.Main.9522ff908e97e267(ptr %c), !dbg !372
// CHECK:STDOUT:   %ReorderStruct.call = call i32 @_CReorderStruct.Main.9522ff908e97e267(ptr %c), !dbg !376
// CHECK:STDOUT:   %Tuple.call = call i32 @_CTuple.Main.9522ff908e97e267(ptr %c), !dbg !380
// CHECK:STDOUT:   %SameStruct.call.loc45 = call i32 @_CSameStruct.Main.252306d7e1a77ca2(ptr %s), !dbg !384
// CHECK:STDOUT:   %ToArray.call = call i32 @_CToArray.Main.9522ff908e97e267(ptr %c), !dbg !388
// CHECK:STDOUT:   %ToClass.call = call i32 @_CToClass.Main.9522ff908e97e267(ptr %c), !dbg !392
// CHECK:STDOUT:   ret void, !dbg !395
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CSameStruct.Main.9522ff908e97e267(ptr %x) #0 !dbg !397 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.a5da46.3.temp = alloca { i32, i32 }, align 4, !dbg !402
// CHECK:STDOUT:   %struct.loc17_33.1 = alloca { i32, i32 }, align 4, !dbg !402
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.a5da46.3.temp), !dbg !402
// CHECK:STDOUT:   call void @"_CConvert.C.Main:As.252306d7e1a77ca2.Core"(ptr %.a5da46.3.temp, ptr %x), !dbg !402
// CHECK:STDOUT:   %.loc17_33.3.a = getelementptr inbounds nuw i8, ptr %.a5da46.3.temp, i64 0, !dbg !402
// CHECK:STDOUT:   %.cf9 = load i32, ptr %.loc17_33.3.a, align 4, !dbg !402
// CHECK:STDOUT:   %.loc17_33.5.b = getelementptr inbounds nuw i8, ptr %.a5da46.3.temp, i64 4, !dbg !402
// CHECK:STDOUT:   %.3ba = load i32, ptr %.loc17_33.5.b, align 4, !dbg !402
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %struct.loc17_33.1), !dbg !402
// CHECK:STDOUT:   %struct.loc17_33.11 = getelementptr inbounds nuw i8, ptr %struct.loc17_33.1, i64 0, !dbg !402
// CHECK:STDOUT:   store i32 %.cf9, ptr %struct.loc17_33.11, align 4, !dbg !402
// CHECK:STDOUT:   %struct.loc17_33.12 = getelementptr inbounds nuw i8, ptr %struct.loc17_33.1, i64 4, !dbg !402
// CHECK:STDOUT:   store i32 %.3ba, ptr %struct.loc17_33.12, align 4, !dbg !402
// CHECK:STDOUT:   %.loc18.a = getelementptr inbounds nuw i8, ptr %struct.loc17_33.1, i64 0, !dbg !405
// CHECK:STDOUT:   %.loc18.a.load = load i32, ptr %.loc18.a, align 4, !dbg !405
// CHECK:STDOUT:   ret i32 %.loc18.a.load, !dbg !406
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CReorderStruct.Main.9522ff908e97e267(ptr %x) #0 !dbg !408 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.a5da46.2.temp = alloca { i32, i32 }, align 4, !dbg !413
// CHECK:STDOUT:   %struct.loc22_33.1 = alloca { i32, i32 }, align 4, !dbg !413
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.a5da46.2.temp), !dbg !413
// CHECK:STDOUT:   call void @"_CConvert.C.Main:As.252306d7e1a77ca2.Core"(ptr %.a5da46.2.temp, ptr %x), !dbg !413
// CHECK:STDOUT:   %.loc22_33.3.b = getelementptr inbounds nuw i8, ptr %.a5da46.2.temp, i64 4, !dbg !413
// CHECK:STDOUT:   %.cb5 = load i32, ptr %.loc22_33.3.b, align 4, !dbg !413
// CHECK:STDOUT:   %.loc22_33.5.a = getelementptr inbounds nuw i8, ptr %.a5da46.2.temp, i64 0, !dbg !413
// CHECK:STDOUT:   %.851 = load i32, ptr %.loc22_33.5.a, align 4, !dbg !413
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %struct.loc22_33.1), !dbg !413
// CHECK:STDOUT:   %struct.loc22_33.11 = getelementptr inbounds nuw i8, ptr %struct.loc22_33.1, i64 0, !dbg !413
// CHECK:STDOUT:   store i32 %.cb5, ptr %struct.loc22_33.11, align 4, !dbg !413
// CHECK:STDOUT:   %struct.loc22_33.12 = getelementptr inbounds nuw i8, ptr %struct.loc22_33.1, i64 4, !dbg !413
// CHECK:STDOUT:   store i32 %.851, ptr %struct.loc22_33.12, align 4, !dbg !413
// CHECK:STDOUT:   %.loc23.b = getelementptr inbounds nuw i8, ptr %struct.loc22_33.1, i64 0, !dbg !416
// CHECK:STDOUT:   %.loc23.b.load = load i32, ptr %.loc23.b, align 4, !dbg !416
// CHECK:STDOUT:   ret i32 %.loc23.b.load, !dbg !417
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CTuple.Main.9522ff908e97e267(ptr %x) #0 !dbg !419 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.9053e8.2.temp = alloca { i32, i32 }, align 4, !dbg !424
// CHECK:STDOUT:   %tuple.loc27_25.1 = alloca { i32, i32 }, align 4, !dbg !424
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.9053e8.2.temp), !dbg !424
// CHECK:STDOUT:   call void @"_CConvert.C.Main:As.21463f880400c67f.Core"(ptr %.9053e8.2.temp, ptr %x), !dbg !424
// CHECK:STDOUT:   %tuple.elem0.loc27_25.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.9053e8.2.temp, i64 0, !dbg !424
// CHECK:STDOUT:   %.dff = load i32, ptr %tuple.elem0.loc27_25.1.tuple.elem, align 4, !dbg !424
// CHECK:STDOUT:   %tuple.elem1.loc27_25.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.9053e8.2.temp, i64 4, !dbg !424
// CHECK:STDOUT:   %.8de = load i32, ptr %tuple.elem1.loc27_25.1.tuple.elem, align 4, !dbg !424
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple.loc27_25.1), !dbg !424
// CHECK:STDOUT:   %tuple.loc27_25.11 = getelementptr inbounds nuw i8, ptr %tuple.loc27_25.1, i64 0, !dbg !424
// CHECK:STDOUT:   store i32 %.dff, ptr %tuple.loc27_25.11, align 4, !dbg !424
// CHECK:STDOUT:   %tuple.loc27_25.12 = getelementptr inbounds nuw i8, ptr %tuple.loc27_25.1, i64 4, !dbg !424
// CHECK:STDOUT:   store i32 %.8de, ptr %tuple.loc27_25.12, align 4, !dbg !424
// CHECK:STDOUT:   %tuple.elem1.loc28.tuple.elem = getelementptr inbounds nuw i8, ptr %tuple.loc27_25.1, i64 4, !dbg !427
// CHECK:STDOUT:   %tuple.elem1.loc28.tuple.elem.load = load i32, ptr %tuple.elem1.loc28.tuple.elem, align 4, !dbg !427
// CHECK:STDOUT:   ret i32 %tuple.elem1.loc28.tuple.elem.load, !dbg !428
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CSameStruct.Main.252306d7e1a77ca2(ptr %x) #0 !dbg !430 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %struct.loc17_33.1 = alloca { i32, i32 }, align 4, !dbg !435
// CHECK:STDOUT:   %.loc17_33.3.a = getelementptr inbounds nuw i8, ptr %x, i64 0, !dbg !435
// CHECK:STDOUT:   %.loc17_33.3.a.load = load i32, ptr %.loc17_33.3.a, align 4, !dbg !435
// CHECK:STDOUT:   %.loc17_33.5.b = getelementptr inbounds nuw i8, ptr %x, i64 4, !dbg !435
// CHECK:STDOUT:   %.loc17_33.5.b.load = load i32, ptr %.loc17_33.5.b, align 4, !dbg !435
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %struct.loc17_33.1), !dbg !435
// CHECK:STDOUT:   %struct.loc17_33.11 = getelementptr inbounds nuw i8, ptr %struct.loc17_33.1, i64 0, !dbg !435
// CHECK:STDOUT:   store i32 %.loc17_33.3.a.load, ptr %struct.loc17_33.11, align 4, !dbg !435
// CHECK:STDOUT:   %struct.loc17_33.12 = getelementptr inbounds nuw i8, ptr %struct.loc17_33.1, i64 4, !dbg !435
// CHECK:STDOUT:   store i32 %.loc17_33.5.b.load, ptr %struct.loc17_33.12, align 4, !dbg !435
// CHECK:STDOUT:   %.loc18.a = getelementptr inbounds nuw i8, ptr %struct.loc17_33.1, i64 0, !dbg !438
// CHECK:STDOUT:   %.loc18.a.load = load i32, ptr %.loc18.a, align 4, !dbg !438
// CHECK:STDOUT:   ret i32 %.loc18.a.load, !dbg !439
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CToArray.Main.9522ff908e97e267(ptr %x) #0 !dbg !441 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %arr.var = alloca [2 x i32], align 4, !dbg !446
// CHECK:STDOUT:   %.9053e8.1.temp = alloca { i32, i32 }, align 4, !dbg !447
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %arr.var), !dbg !446
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.9053e8.1.temp), !dbg !447
// CHECK:STDOUT:   call void @"_CConvert.C.Main:As.21463f880400c67f.Core"(ptr %.9053e8.1.temp, ptr %x), !dbg !447
// CHECK:STDOUT:   %tuple.elem0.loc32_30.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.9053e8.1.temp, i64 0, !dbg !447
// CHECK:STDOUT:   %.3de = load i32, ptr %tuple.elem0.loc32_30.1.tuple.elem, align 4, !dbg !447
// CHECK:STDOUT:   %.477.array.index = getelementptr inbounds i8, ptr %arr.var, i64 0, !dbg !447
// CHECK:STDOUT:   store i32 %.3de, ptr %.477.array.index, align 4, !dbg !447
// CHECK:STDOUT:   %tuple.elem1.loc32_30.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.9053e8.1.temp, i64 4, !dbg !447
// CHECK:STDOUT:   %.cc2 = load i32, ptr %tuple.elem1.loc32_30.1.tuple.elem, align 4, !dbg !447
// CHECK:STDOUT:   %.6f3.array.index = getelementptr inbounds i8, ptr %arr.var, i64 4, !dbg !447
// CHECK:STDOUT:   store i32 %.cc2, ptr %.6f3.array.index, align 4, !dbg !447
// CHECK:STDOUT:   %.loc33_15.1.array.index = getelementptr inbounds i8, ptr %arr.var, i64 4, !dbg !449
// CHECK:STDOUT:   %.loc33_15.2 = load i32, ptr %.loc33_15.1.array.index, align 4, !dbg !449
// CHECK:STDOUT:   ret i32 %.loc33_15.2, !dbg !450
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CToClass.Main.9522ff908e97e267(ptr %x) #0 !dbg !452 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %p.var = alloca { i32, i32 }, align 4, !dbg !457
// CHECK:STDOUT:   %.a5da46.1.temp = alloca { i32, i32 }, align 4, !dbg !458
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %p.var), !dbg !457
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.a5da46.1.temp), !dbg !458
// CHECK:STDOUT:   call void @"_CConvert.C.Main:As.252306d7e1a77ca2.Core"(ptr %.a5da46.1.temp, ptr %x), !dbg !458
// CHECK:STDOUT:   %.loc37_16.2.a = getelementptr inbounds nuw i8, ptr %.a5da46.1.temp, i64 0, !dbg !458
// CHECK:STDOUT:   %.68f = load i32, ptr %.loc37_16.2.a, align 4, !dbg !458
// CHECK:STDOUT:   %.1ac.a = getelementptr inbounds nuw i8, ptr %p.var, i64 0, !dbg !458
// CHECK:STDOUT:   store i32 %.68f, ptr %.1ac.a, align 4, !dbg !458
// CHECK:STDOUT:   %.loc37_16.4.b = getelementptr inbounds nuw i8, ptr %.a5da46.1.temp, i64 4, !dbg !458
// CHECK:STDOUT:   %.23d9 = load i32, ptr %.loc37_16.4.b, align 4, !dbg !458
// CHECK:STDOUT:   %.67b.b = getelementptr inbounds nuw i8, ptr %p.var, i64 4, !dbg !458
// CHECK:STDOUT:   store i32 %.23d9, ptr %.67b.b, align 4, !dbg !458
// CHECK:STDOUT:   %.loc38_11.1.b = getelementptr inbounds nuw i8, ptr %p.var, i64 4, !dbg !460
// CHECK:STDOUT:   %.loc38_11.2 = load i32, ptr %.loc38_11.1.b, align 4, !dbg !460
// CHECK:STDOUT:   ret i32 %.loc38_11.2, !dbg !461
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 10, 9, 8, 7, 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!345}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !39 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !40 = !{!6, !39}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !127 = !{!39, !39}
// CHECK:STDOUT: !128 = !DISubroutineType(types: !127)
// CHECK:STDOUT: !344 = !DIFile(filename: "as_aggregate.carbon", directory: "")
// CHECK:STDOUT: !345 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !344, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !346 = !{null, !39, !39}
// CHECK:STDOUT: !347 = !DISubroutineType(types: !346)
// CHECK:STDOUT: !348 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.C.Main:As.252306d7e1a77ca2.Core", scope: null, file: !344, line: 9, type: !128, spFlags: DISPFlagDefinition, unit: !345, retainedNodes: !356)
// CHECK:STDOUT: !349 = !DILocalVariable(arg: 1, scope: !348, type: !39)
// CHECK:STDOUT: !353 = !DILocation(line: 9, column: 59, scope: !348)
// CHECK:STDOUT: !354 = !DILocation(line: 9, column: 53, scope: !348)
// CHECK:STDOUT: !355 = !DILocation(line: 9, column: 46, scope: !348)
// CHECK:STDOUT: !356 = !{!349}
// CHECK:STDOUT: !357 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.C.Main:As.21463f880400c67f.Core", scope: null, file: !344, line: 12, type: !128, spFlags: DISPFlagDefinition, unit: !345, retainedNodes: !365)
// CHECK:STDOUT: !358 = !DILocalVariable(arg: 1, scope: !357, type: !39)
// CHECK:STDOUT: !362 = !DILocation(line: 12, column: 46, scope: !357)
// CHECK:STDOUT: !363 = !DILocation(line: 12, column: 45, scope: !357)
// CHECK:STDOUT: !364 = !DILocation(line: 12, column: 38, scope: !357)
// CHECK:STDOUT: !365 = !{!358}
// CHECK:STDOUT: !366 = distinct !DISubprogram(name: "Test", linkageName: "_CTest.Main", scope: null, file: !344, line: 41, type: !347, spFlags: DISPFlagDefinition, unit: !345, retainedNodes: !396)
// CHECK:STDOUT: !367 = !DILocalVariable(arg: 1, scope: !366, type: !39)
// CHECK:STDOUT: !368 = !DILocalVariable(arg: 2, scope: !366, type: !39)
// CHECK:STDOUT: !372 = !DILocation(line: 42, column: 16, scope: !366)
// CHECK:STDOUT: !376 = !DILocation(line: 43, column: 16, scope: !366)
// CHECK:STDOUT: !380 = !DILocation(line: 44, column: 16, scope: !366)
// CHECK:STDOUT: !384 = !DILocation(line: 45, column: 16, scope: !366)
// CHECK:STDOUT: !388 = !DILocation(line: 46, column: 16, scope: !366)
// CHECK:STDOUT: !392 = !DILocation(line: 47, column: 16, scope: !366)
// CHECK:STDOUT: !395 = !DILocation(line: 41, column: 1, scope: !366)
// CHECK:STDOUT: !396 = !{!367, !368}
// CHECK:STDOUT: !397 = distinct !DISubprogram(name: "SameStruct", linkageName: "_CSameStruct.Main.9522ff908e97e267", scope: null, file: !344, line: 16, type: !41, spFlags: DISPFlagDefinition, unit: !345, retainedNodes: !407)
// CHECK:STDOUT: !398 = !DILocalVariable(arg: 1, scope: !397, type: !39)
// CHECK:STDOUT: !402 = !DILocation(line: 17, column: 31, scope: !397)
// CHECK:STDOUT: !405 = !DILocation(line: 18, column: 10, scope: !397)
// CHECK:STDOUT: !406 = !DILocation(line: 18, column: 3, scope: !397)
// CHECK:STDOUT: !407 = !{!398}
// CHECK:STDOUT: !408 = distinct !DISubprogram(name: "ReorderStruct", linkageName: "_CReorderStruct.Main.9522ff908e97e267", scope: null, file: !344, line: 21, type: !41, spFlags: DISPFlagDefinition, unit: !345, retainedNodes: !418)
// CHECK:STDOUT: !409 = !DILocalVariable(arg: 1, scope: !408, type: !39)
// CHECK:STDOUT: !413 = !DILocation(line: 22, column: 31, scope: !408)
// CHECK:STDOUT: !416 = !DILocation(line: 23, column: 10, scope: !408)
// CHECK:STDOUT: !417 = !DILocation(line: 23, column: 3, scope: !408)
// CHECK:STDOUT: !418 = !{!409}
// CHECK:STDOUT: !419 = distinct !DISubprogram(name: "Tuple", linkageName: "_CTuple.Main.9522ff908e97e267", scope: null, file: !344, line: 26, type: !41, spFlags: DISPFlagDefinition, unit: !345, retainedNodes: !429)
// CHECK:STDOUT: !420 = !DILocalVariable(arg: 1, scope: !419, type: !39)
// CHECK:STDOUT: !424 = !DILocation(line: 27, column: 23, scope: !419)
// CHECK:STDOUT: !427 = !DILocation(line: 28, column: 10, scope: !419)
// CHECK:STDOUT: !428 = !DILocation(line: 28, column: 3, scope: !419)
// CHECK:STDOUT: !429 = !{!420}
// CHECK:STDOUT: !430 = distinct !DISubprogram(name: "SameStruct", linkageName: "_CSameStruct.Main.252306d7e1a77ca2", scope: null, file: !344, line: 16, type: !41, spFlags: DISPFlagDefinition, unit: !345, retainedNodes: !440)
// CHECK:STDOUT: !431 = !DILocalVariable(arg: 1, scope: !430, type: !39)
// CHECK:STDOUT: !435 = !DILocation(line: 17, column: 31, scope: !430)
// CHECK:STDOUT: !438 = !DILocation(line: 18, column: 10, scope: !430)
// CHECK:STDOUT: !439 = !DILocation(line: 18, column: 3, scope: !430)
// CHECK:STDOUT: !440 = !{!431}
// CHECK:STDOUT: !441 = distinct !DISubprogram(name: "ToArray", linkageName: "_CToArray.Main.9522ff908e97e267", scope: null, file: !344, line: 31, type: !41, spFlags: DISPFlagDefinition, unit: !345, retainedNodes: !451)
// CHECK:STDOUT: !442 = !DILocalVariable(arg: 1, scope: !441, type: !39)
// CHECK:STDOUT: !446 = !DILocation(line: 32, column: 3, scope: !441)
// CHECK:STDOUT: !447 = !DILocation(line: 32, column: 28, scope: !441)
// CHECK:STDOUT: !449 = !DILocation(line: 33, column: 10, scope: !441)
// CHECK:STDOUT: !450 = !DILocation(line: 33, column: 3, scope: !441)
// CHECK:STDOUT: !451 = !{!442}
// CHECK:STDOUT: !452 = distinct !DISubprogram(name: "ToClass", linkageName: "_CToClass.Main.9522ff908e97e267", scope: null, file: !344, line: 36, type: !41, spFlags: DISPFlagDefinition, unit: !345, retainedNodes: !462)
// CHECK:STDOUT: !453 = !DILocalVariable(arg: 1, scope: !452, type: !39)
// CHECK:STDOUT: !457 = !DILocation(line: 37, column: 3, scope: !452)
// CHECK:STDOUT: !458 = !DILocation(line: 37, column: 14, scope: !452)
// CHECK:STDOUT: !460 = !DILocation(line: 38, column: 10, scope: !452)
// CHECK:STDOUT: !461 = !DILocation(line: 38, column: 3, scope: !452)
// CHECK:STDOUT: !462 = !{!453}
// CHECK:STDOUT:
