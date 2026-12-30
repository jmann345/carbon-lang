// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/impl/thunk.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/impl/thunk.carbon

// --- thunk.carbon

library "[[@TEST_NAME]]";

class A { var a: i32; }
class B { var b: i32; }
class C { var c: i32; }

impl A as Core.ImplicitAs(B) {
  fn Convert(self: A) -> B { return {.b = self.a}; }
}
impl B as Core.ImplicitAs(C) {
  fn Convert(self: B) -> C { return {.c = self.b}; }
}

interface I {
  fn F(a: A) -> C;
}

impl () as I {
  fn F(b: B) -> B { return {.b = b.b}; }
}

fn Test(a: A) -> C {
  return ().(I.F)(a);
}

// --- generic_thunk.carbon

library "[[@TEST_NAME]]";

class A {}
class B {
  impl as Core.ImplicitAs(A) {
    fn Convert(unused self) -> A { return {}; }
  }
}

interface I(T: type) {
  fn F(self, x: B) -> A;
}

class C(U: type) {}

impl forall [V: type] C(V) as I(V) {
  fn F(unused self, _: A) -> B { return {}; }
}

fn Call(c: C(()), b: B) -> A {
  return c.(I(()).F)(b);
}

fn CallGeneric[T: I(())](c: T, b: B) -> A {
  return c.F(b);
}

fn CallCallGeneric(c: C(()), b: B) -> A {
  return CallGeneric(c, b);
}

// --- ref_result_for_val.carbon

library "[[@TEST_NAME]]";

// The interface declares a value result and the impl returns a reference. A
// call through the witness reaches a thunk that reads the value from the
// referenced field, not the impl's function, which returns its address.
interface Get {
  fn Read(ref self) -> val i32;
}

class Box { var n: i32; }

impl Box as Get {
  fn Read(ref self) -> ref i32 { return self.n; }
}

fn ReadGeneric[T: Get](ref x: T) -> i32 {
  return x.(Get.Read)();
}

fn Call(ref box: Box) -> i32 {
  return ReadGeneric(ref box);
}

// --- val_result_for_new_object.carbon

library "[[@TEST_NAME]]";

// The interface declares a new object and the impl returns a value. A call
// through the witness reaches a thunk that copies the value into the caller's
// return slot.
interface Make {
  fn Get(self) -> {.a: i32, .b: i32};
}

impl {.a: i32, .b: i32} as Make {
  fn Get(self) -> val {.a: i32, .b: i32} { return self; }
}

fn GetGeneric[T: Make](x: T) -> i32 {
  return x.(Make.Get)().b;
}

fn Call(p: {.a: i32, .b: i32}) -> i32 {
  return GetGeneric(p);
}

// --- alias_of_virtual_function.carbon

library "[[@TEST_NAME]]";

class A { var a: i32; }
class B { var b: i32; }

impl A as Core.ImplicitAs(B) {
  fn Convert(self) -> B { return {.b = self.a}; }
}

interface I {
  fn F(self) -> B;
}

base class V {
  virtual fn G(self) -> A;
}

impl V as I {
  alias F = V.G;
}

// The thunk is no virtual function: `Test` calls it, and it calls `G` through the
// vtable.
fn Test(v: V) -> B {
  return v.(I.F)();
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'thunk.carbon'
// CHECK:STDOUT: source_filename = "thunk.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CConvert.A.Main:ImplicitAs.a6a60dfee2d7d273.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !26 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_47.1.a = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !31
// CHECK:STDOUT:   %.loc9_47.2 = load i32, ptr %.loc9_47.1.a, align 4, !dbg !31
// CHECK:STDOUT:   %.loc9_49.2.b = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !32
// CHECK:STDOUT:   store i32 %.loc9_47.2, ptr %.loc9_49.2.b, align 4, !dbg !32
// CHECK:STDOUT:   ret void, !dbg !33
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CConvert.B.Main:ImplicitAs.9522ff908e97e267.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !35 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_47.1.b = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !40
// CHECK:STDOUT:   %.loc12_47.2 = load i32, ptr %.loc12_47.1.b, align 4, !dbg !40
// CHECK:STDOUT:   %.loc12_49.2.c = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !41
// CHECK:STDOUT:   store i32 %.loc12_47.2, ptr %.loc12_49.2.c, align 4, !dbg !41
// CHECK:STDOUT:   ret void, !dbg !42
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CF.61ea2aba74ab3bf1:I.Main"(ptr sret({ i32 }) %return, ptr %b) #0 !dbg !44 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_35.1.b = getelementptr inbounds nuw i8, ptr %b, i64 0, !dbg !49
// CHECK:STDOUT:   %.loc20_35.2 = load i32, ptr %.loc20_35.1.b, align 4, !dbg !49
// CHECK:STDOUT:   %.loc20_37.2.b = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !50
// CHECK:STDOUT:   store i32 %.loc20_35.2, ptr %.loc20_37.2.b, align 4, !dbg !50
// CHECK:STDOUT:   ret void, !dbg !51
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_CF:thunk:I.e76857549f5899e0.Main:61ea2aba74ab3bf1:I.Main"(ptr sret({ i32 }) %return, ptr %a) #1 !dbg !53 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_19.1.temp = alloca { i32 }, align 4, !dbg !56
// CHECK:STDOUT:   %.loc20_19.2.temp = alloca { i32 }, align 4, !dbg !56
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_19.1.temp), !dbg !56
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_19.2.temp), !dbg !56
// CHECK:STDOUT:   call void @"_CConvert.A.Main:ImplicitAs.a6a60dfee2d7d273.Core"(ptr %.loc20_19.2.temp, ptr %a), !dbg !56
// CHECK:STDOUT:   call void @"_CF.61ea2aba74ab3bf1:I.Main"(ptr %.loc20_19.1.temp, ptr %.loc20_19.2.temp), !dbg !56
// CHECK:STDOUT:   call void @"_CConvert.B.Main:ImplicitAs.9522ff908e97e267.Core"(ptr %return, ptr %.loc20_19.1.temp), !dbg !56
// CHECK:STDOUT:   ret void, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CTest.Main(ptr sret({ i32 }) %return, ptr %a) #0 !dbg !58 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_CF:thunk:I.e76857549f5899e0.Main:61ea2aba74ab3bf1:I.Main"(ptr %return, ptr %a), !dbg !64
// CHECK:STDOUT:   ret void, !dbg !65
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "thunk.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !24 = !{!23, !23}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !26 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.A.Main:ImplicitAs.a6a60dfee2d7d273.Core", scope: null, file: !20, line: 9, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !34)
// CHECK:STDOUT: !27 = !DILocalVariable(arg: 1, scope: !26, type: !23)
// CHECK:STDOUT: !31 = !DILocation(line: 9, column: 43, scope: !26)
// CHECK:STDOUT: !32 = !DILocation(line: 9, column: 37, scope: !26)
// CHECK:STDOUT: !33 = !DILocation(line: 9, column: 30, scope: !26)
// CHECK:STDOUT: !34 = !{!27}
// CHECK:STDOUT: !35 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.B.Main:ImplicitAs.9522ff908e97e267.Core", scope: null, file: !20, line: 12, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !43)
// CHECK:STDOUT: !36 = !DILocalVariable(arg: 1, scope: !35, type: !23)
// CHECK:STDOUT: !40 = !DILocation(line: 12, column: 43, scope: !35)
// CHECK:STDOUT: !41 = !DILocation(line: 12, column: 37, scope: !35)
// CHECK:STDOUT: !42 = !DILocation(line: 12, column: 30, scope: !35)
// CHECK:STDOUT: !43 = !{!36}
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "F", linkageName: "_CF.61ea2aba74ab3bf1:I.Main", scope: null, file: !20, line: 20, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !52)
// CHECK:STDOUT: !45 = !DILocalVariable(arg: 1, scope: !44, type: !23)
// CHECK:STDOUT: !49 = !DILocation(line: 20, column: 34, scope: !44)
// CHECK:STDOUT: !50 = !DILocation(line: 20, column: 28, scope: !44)
// CHECK:STDOUT: !51 = !DILocation(line: 20, column: 21, scope: !44)
// CHECK:STDOUT: !52 = !{!45}
// CHECK:STDOUT: !53 = distinct !DISubprogram(name: "F", linkageName: "_CF:thunk:I.e76857549f5899e0.Main:61ea2aba74ab3bf1:I.Main", scope: null, file: !20, line: 20, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !57)
// CHECK:STDOUT: !54 = !DILocalVariable(arg: 1, scope: !53, type: !23)
// CHECK:STDOUT: !56 = !DILocation(line: 20, column: 3, scope: !53)
// CHECK:STDOUT: !57 = !{!54}
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "Test", linkageName: "_CTest.Main", scope: null, file: !20, line: 23, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !66)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 1, scope: !58, type: !23)
// CHECK:STDOUT: !64 = !DILocation(line: 24, column: 10, scope: !58)
// CHECK:STDOUT: !65 = !DILocation(line: 24, column: 3, scope: !58)
// CHECK:STDOUT: !66 = !{!59}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'generic_thunk.carbon'
// CHECK:STDOUT: source_filename = "generic_thunk.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @A.val.loc7_45 = internal constant <{ [1 x i8] }> zeroinitializer
// CHECK:STDOUT: @B.val.loc18_43 = internal constant <{ [1 x i8] }> zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CConvert.B.Main:ImplicitAs.bd4fb75a414fe858.Core"(ptr sret(<{ [1 x i8] }>) %return, ptr %self) #0 !dbg !71 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 1 @A.val.loc7_45, i64 0, i1 false), !dbg !76
// CHECK:STDOUT:   ret void, !dbg !76
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr sret(<{ [1 x i8] }>) %return, ptr %c, ptr %b) #0 !dbg !78 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_CF:thunk:I.6eb64a3d46eb7469.Main:C.b1503e02d616a614.Main:I.b1503e02d616a614.Main.e43630e9a6c38c3f"(ptr %return, ptr %c, ptr %b), !dbg !85
// CHECK:STDOUT:   ret void, !dbg !87
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallCallGeneric.Main(ptr sret(<{ [1 x i8] }>) %return, ptr %c, ptr %b) #0 !dbg !89 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CCallGeneric.Main.fa407d7a3dce7d1a(ptr %return, ptr %c, ptr %b), !dbg !98
// CHECK:STDOUT:   ret void, !dbg !99
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CF:thunk:I.6eb64a3d46eb7469.Main:C.b1503e02d616a614.Main:I.b1503e02d616a614.Main.e43630e9a6c38c3f"(ptr sret(<{ [1 x i8] }>) %return, ptr %self, ptr %x) #2 !dbg !101 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc18_32.2.temp = alloca <{ [1 x i8] }>, align 1, !dbg !105
// CHECK:STDOUT:   %.loc18_32.3.temp = alloca <{ [1 x i8] }>, align 1, !dbg !105
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc18_32.2.temp), !dbg !105
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc18_32.3.temp), !dbg !105
// CHECK:STDOUT:   call void @"_CConvert.B.Main:ImplicitAs.bd4fb75a414fe858.Core"(ptr %.loc18_32.3.temp, ptr %x), !dbg !105
// CHECK:STDOUT:   call void @"_CF.C.b1503e02d616a614.Main:I.b1503e02d616a614.Main.e43630e9a6c38c3f"(ptr %.loc18_32.2.temp, ptr %self, ptr %.loc18_32.3.temp), !dbg !105
// CHECK:STDOUT:   call void @"_CConvert.B.Main:ImplicitAs.bd4fb75a414fe858.Core"(ptr %return, ptr %.loc18_32.2.temp), !dbg !105
// CHECK:STDOUT:   ret void, !dbg !105
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CCallGeneric.Main.fa407d7a3dce7d1a(ptr sret(<{ [1 x i8] }>) %return, ptr %c, ptr %b) #0 !dbg !107 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_CF:thunk:I.6eb64a3d46eb7469.Main:C.b1503e02d616a614.Main:I.b1503e02d616a614.Main.e43630e9a6c38c3f"(ptr %return, ptr %c, ptr %b), !dbg !114
// CHECK:STDOUT:   ret void, !dbg !116
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CF.C.b1503e02d616a614.Main:I.b1503e02d616a614.Main.e43630e9a6c38c3f"(ptr sret(<{ [1 x i8] }>) %return, ptr %self, ptr %_) #0 !dbg !118 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 1 @B.val.loc18_43, i64 0, i1 false), !dbg !125
// CHECK:STDOUT:   ret void, !dbg !125
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!68}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !24 = !{!23, !23}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !67 = !DIFile(filename: "generic_thunk.carbon", directory: "")
// CHECK:STDOUT: !68 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !67, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !69 = !{!23, !23, !23}
// CHECK:STDOUT: !70 = !DISubroutineType(types: !69)
// CHECK:STDOUT: !71 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.B.Main:ImplicitAs.bd4fb75a414fe858.Core", scope: null, file: !67, line: 7, type: !25, spFlags: DISPFlagDefinition, unit: !68, retainedNodes: !77)
// CHECK:STDOUT: !72 = !DILocalVariable(arg: 1, scope: !71, type: !23)
// CHECK:STDOUT: !76 = !DILocation(line: 7, column: 36, scope: !71)
// CHECK:STDOUT: !77 = !{!72}
// CHECK:STDOUT: !78 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !67, line: 21, type: !70, spFlags: DISPFlagDefinition, unit: !68, retainedNodes: !88)
// CHECK:STDOUT: !79 = !DILocalVariable(arg: 1, scope: !78, type: !23)
// CHECK:STDOUT: !80 = !DILocalVariable(arg: 2, scope: !78, type: !23)
// CHECK:STDOUT: !85 = !DILocation(line: 22, column: 10, scope: !78)
// CHECK:STDOUT: !87 = !DILocation(line: 22, column: 3, scope: !78)
// CHECK:STDOUT: !88 = !{!79, !80}
// CHECK:STDOUT: !89 = distinct !DISubprogram(name: "CallCallGeneric", linkageName: "_CCallCallGeneric.Main", scope: null, file: !67, line: 29, type: !70, spFlags: DISPFlagDefinition, unit: !68, retainedNodes: !100)
// CHECK:STDOUT: !90 = !DILocalVariable(arg: 1, scope: !89, type: !23)
// CHECK:STDOUT: !91 = !DILocalVariable(arg: 2, scope: !89, type: !23)
// CHECK:STDOUT: !98 = !DILocation(line: 30, column: 10, scope: !89)
// CHECK:STDOUT: !99 = !DILocation(line: 30, column: 3, scope: !89)
// CHECK:STDOUT: !100 = !{!90, !91}
// CHECK:STDOUT: !101 = distinct !DISubprogram(name: "F", linkageName: "_CF:thunk:I.6eb64a3d46eb7469.Main:C.b1503e02d616a614.Main:I.b1503e02d616a614.Main.e43630e9a6c38c3f", scope: null, file: !67, line: 18, type: !70, spFlags: DISPFlagDefinition, unit: !68, retainedNodes: !106)
// CHECK:STDOUT: !102 = !DILocalVariable(arg: 1, scope: !101, type: !23)
// CHECK:STDOUT: !103 = !DILocalVariable(arg: 2, scope: !101, type: !23)
// CHECK:STDOUT: !105 = !DILocation(line: 18, column: 3, scope: !101)
// CHECK:STDOUT: !106 = !{!102, !103}
// CHECK:STDOUT: !107 = distinct !DISubprogram(name: "CallGeneric", linkageName: "_CCallGeneric.Main.fa407d7a3dce7d1a", scope: null, file: !67, line: 25, type: !70, spFlags: DISPFlagDefinition, unit: !68, retainedNodes: !117)
// CHECK:STDOUT: !108 = !DILocalVariable(arg: 1, scope: !107, type: !23)
// CHECK:STDOUT: !109 = !DILocalVariable(arg: 2, scope: !107, type: !23)
// CHECK:STDOUT: !114 = !DILocation(line: 26, column: 10, scope: !107)
// CHECK:STDOUT: !116 = !DILocation(line: 26, column: 3, scope: !107)
// CHECK:STDOUT: !117 = !{!108, !109}
// CHECK:STDOUT: !118 = distinct !DISubprogram(name: "F", linkageName: "_CF.C.b1503e02d616a614.Main:I.b1503e02d616a614.Main.e43630e9a6c38c3f", scope: null, file: !67, line: 18, type: !70, spFlags: DISPFlagDefinition, unit: !68, retainedNodes: !126)
// CHECK:STDOUT: !119 = !DILocalVariable(arg: 1, scope: !118, type: !23)
// CHECK:STDOUT: !120 = !DILocalVariable(arg: 2, scope: !118, type: !23)
// CHECK:STDOUT: !125 = !DILocation(line: 18, column: 34, scope: !118)
// CHECK:STDOUT: !126 = !{!119, !120}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'ref_result_for_val.carbon'
// CHECK:STDOUT: source_filename = "ref_result_for_val.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @"_CRead.Box.Main:Get.Main"(ptr %self) #0 !dbg !131 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_45.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !136
// CHECK:STDOUT:   ret ptr %.loc14_45.n, !dbg !137
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr i32 @"_CRead:thunk:Get.259a59f6df9af290.Main:Box.Main:Get.Main"(ptr %self) #1 !dbg !139 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Box.as.Get.impl.Read.call = call ptr @"_CRead.Box.Main:Get.Main"(ptr %self), !dbg !142
// CHECK:STDOUT:   %.loc14 = load i32, ptr %Box.as.Get.impl.Read.call, align 4, !dbg !142
// CHECK:STDOUT:   ret i32 %.loc14, !dbg !142
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCall.Main(ptr %box) #0 !dbg !144 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %ReadGeneric.call = call i32 @_CReadGeneric.Main.259a59f6df9af290(ptr %box), !dbg !151
// CHECK:STDOUT:   ret i32 %ReadGeneric.call, !dbg !152
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CReadGeneric.Main.259a59f6df9af290(ptr %x) #0 !dbg !154 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Get.WithSelf.Read.call = call i32 @"_CRead:thunk:Get.259a59f6df9af290.Main:Box.Main:Get.Main"(ptr %x), !dbg !159
// CHECK:STDOUT:   ret i32 %Get.WithSelf.Read.call, !dbg !160
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!128}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !24 = !{!23, !23}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !127 = !DIFile(filename: "ref_result_for_val.carbon", directory: "")
// CHECK:STDOUT: !128 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !127, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !129 = !{!22, !23}
// CHECK:STDOUT: !130 = !DISubroutineType(types: !129)
// CHECK:STDOUT: !131 = distinct !DISubprogram(name: "Read", linkageName: "_CRead.Box.Main:Get.Main", scope: null, file: !127, line: 14, type: !25, spFlags: DISPFlagDefinition, unit: !128, retainedNodes: !138)
// CHECK:STDOUT: !132 = !DILocalVariable(arg: 1, scope: !131, type: !23)
// CHECK:STDOUT: !136 = !DILocation(line: 14, column: 41, scope: !131)
// CHECK:STDOUT: !137 = !DILocation(line: 14, column: 34, scope: !131)
// CHECK:STDOUT: !138 = !{!132}
// CHECK:STDOUT: !139 = distinct !DISubprogram(name: "Read", linkageName: "_CRead:thunk:Get.259a59f6df9af290.Main:Box.Main:Get.Main", scope: null, file: !127, line: 14, type: !130, spFlags: DISPFlagDefinition, unit: !128, retainedNodes: !143)
// CHECK:STDOUT: !140 = !DILocalVariable(arg: 1, scope: !139, type: !23)
// CHECK:STDOUT: !142 = !DILocation(line: 14, column: 3, scope: !139)
// CHECK:STDOUT: !143 = !{!140}
// CHECK:STDOUT: !144 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !127, line: 21, type: !130, spFlags: DISPFlagDefinition, unit: !128, retainedNodes: !153)
// CHECK:STDOUT: !145 = !DILocalVariable(arg: 1, scope: !144, type: !23)
// CHECK:STDOUT: !151 = !DILocation(line: 22, column: 10, scope: !144)
// CHECK:STDOUT: !152 = !DILocation(line: 22, column: 3, scope: !144)
// CHECK:STDOUT: !153 = !{!145}
// CHECK:STDOUT: !154 = distinct !DISubprogram(name: "ReadGeneric", linkageName: "_CReadGeneric.Main.259a59f6df9af290", scope: null, file: !127, line: 17, type: !130, spFlags: DISPFlagDefinition, unit: !128, retainedNodes: !161)
// CHECK:STDOUT: !155 = !DILocalVariable(arg: 1, scope: !154, type: !23)
// CHECK:STDOUT: !159 = !DILocation(line: 18, column: 10, scope: !154)
// CHECK:STDOUT: !160 = !DILocation(line: 18, column: 3, scope: !154)
// CHECK:STDOUT: !161 = !{!155}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'val_result_for_new_object.carbon'
// CHECK:STDOUT: source_filename = "val_result_for_new_object.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @"_CGet.2508ed710019eba8:Make.Main"(ptr %self) #0 !dbg !164 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret ptr %self, !dbg !170
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_CGet:thunk:Make.def858e75c3c12ec.Main:2508ed710019eba8:Make.Main"(ptr sret({ i32, i32 }) %return, ptr %self) #1 !dbg !172 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %struct_type.a.b.as.Make.impl.Get.call = call ptr @"_CGet.2508ed710019eba8:Make.Main"(ptr %self), !dbg !175
// CHECK:STDOUT:   %.loc12_42.1.a = getelementptr inbounds nuw i8, ptr %struct_type.a.b.as.Make.impl.Get.call, i64 0, !dbg !175
// CHECK:STDOUT:   %.loc12_42.1.a.load = load i32, ptr %.loc12_42.1.a, align 4, !dbg !175
// CHECK:STDOUT:   %.loc12_42.2.a = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !175
// CHECK:STDOUT:   store i32 %.loc12_42.1.a.load, ptr %.loc12_42.2.a, align 4, !dbg !175
// CHECK:STDOUT:   %.loc12_42.4.b = getelementptr inbounds nuw i8, ptr %struct_type.a.b.as.Make.impl.Get.call, i64 4, !dbg !175
// CHECK:STDOUT:   %.loc12_42.4.b.load = load i32, ptr %.loc12_42.4.b, align 4, !dbg !175
// CHECK:STDOUT:   %.loc12_42.5.b = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !175
// CHECK:STDOUT:   store i32 %.loc12_42.4.b.load, ptr %.loc12_42.5.b, align 4, !dbg !175
// CHECK:STDOUT:   ret void, !dbg !175
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCall.Main(ptr %p) #0 !dbg !177 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %GetGeneric.call = call i32 @_CGetGeneric.Main.def858e75c3c12ec(ptr %p), !dbg !183
// CHECK:STDOUT:   ret i32 %GetGeneric.call, !dbg !184
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGetGeneric.Main.def858e75c3c12ec(ptr %x) #0 !dbg !186 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_23.1.temp = alloca { i32, i32 }, align 4, !dbg !191
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_23.1.temp), !dbg !191
// CHECK:STDOUT:   call void @"_CGet:thunk:Make.def858e75c3c12ec.Main:2508ed710019eba8:Make.Main"(ptr %.loc16_23.1.temp, ptr %x), !dbg !191
// CHECK:STDOUT:   %.loc16_24.1.b = getelementptr inbounds nuw i8, ptr %.loc16_23.1.temp, i64 4, !dbg !191
// CHECK:STDOUT:   %.loc16_24.2 = load i32, ptr %.loc16_24.1.b, align 4, !dbg !191
// CHECK:STDOUT:   ret i32 %.loc16_24.2, !dbg !192
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!163}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !24 = !{!23, !23}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !129 = !{!22, !23}
// CHECK:STDOUT: !130 = !DISubroutineType(types: !129)
// CHECK:STDOUT: !162 = !DIFile(filename: "val_result_for_new_object.carbon", directory: "")
// CHECK:STDOUT: !163 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !162, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !164 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.2508ed710019eba8:Make.Main", scope: null, file: !162, line: 12, type: !25, spFlags: DISPFlagDefinition, unit: !163, retainedNodes: !171)
// CHECK:STDOUT: !165 = !DILocalVariable(arg: 1, scope: !164, type: !23)
// CHECK:STDOUT: !170 = !DILocation(line: 12, column: 44, scope: !164)
// CHECK:STDOUT: !171 = !{!165}
// CHECK:STDOUT: !172 = distinct !DISubprogram(name: "Get", linkageName: "_CGet:thunk:Make.def858e75c3c12ec.Main:2508ed710019eba8:Make.Main", scope: null, file: !162, line: 12, type: !25, spFlags: DISPFlagDefinition, unit: !163, retainedNodes: !176)
// CHECK:STDOUT: !173 = !DILocalVariable(arg: 1, scope: !172, type: !23)
// CHECK:STDOUT: !175 = !DILocation(line: 12, column: 3, scope: !172)
// CHECK:STDOUT: !176 = !{!173}
// CHECK:STDOUT: !177 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !162, line: 19, type: !130, spFlags: DISPFlagDefinition, unit: !163, retainedNodes: !185)
// CHECK:STDOUT: !178 = !DILocalVariable(arg: 1, scope: !177, type: !23)
// CHECK:STDOUT: !183 = !DILocation(line: 20, column: 10, scope: !177)
// CHECK:STDOUT: !184 = !DILocation(line: 20, column: 3, scope: !177)
// CHECK:STDOUT: !185 = !{!178}
// CHECK:STDOUT: !186 = distinct !DISubprogram(name: "GetGeneric", linkageName: "_CGetGeneric.Main.def858e75c3c12ec", scope: null, file: !162, line: 15, type: !130, spFlags: DISPFlagDefinition, unit: !163, retainedNodes: !193)
// CHECK:STDOUT: !187 = !DILocalVariable(arg: 1, scope: !186, type: !23)
// CHECK:STDOUT: !191 = !DILocation(line: 16, column: 10, scope: !186)
// CHECK:STDOUT: !192 = !DILocation(line: 16, column: 3, scope: !186)
// CHECK:STDOUT: !193 = !{!187}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'alias_of_virtual_function.carbon'
// CHECK:STDOUT: source_filename = "alias_of_virtual_function.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CV.Main.$vtable" = unnamed_addr constant [1 x i32] [i32 trunc (i64 sub (i64 ptrtoint (ptr @_CG.V.Main to i64), i64 ptrtoint (ptr @"_CV.Main.$vtable" to i64)) to i32)]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CConvert.A.Main:ImplicitAs.a6a60dfee2d7d273.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !196 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_44.1.a = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !201
// CHECK:STDOUT:   %.loc8_44.2 = load i32, ptr %.loc8_44.1.a, align 4, !dbg !201
// CHECK:STDOUT:   %.loc8_46.2.b = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !202
// CHECK:STDOUT:   store i32 %.loc8_44.2, ptr %.loc8_46.2.b, align 4, !dbg !202
// CHECK:STDOUT:   ret void, !dbg !203
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CG.V.Main(ptr sret({ i32 }), ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_CF:thunk:I.bbbfa46da20d47d9.Main:V.Main"(ptr sret({ i32 }) %return, ptr %self) #1 !dbg !205 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_9.1.temp = alloca { i32 }, align 4, !dbg !208
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_9.1.temp), !dbg !208
// CHECK:STDOUT:   %V.G.call.vtable = load ptr, ptr %self, align 8, !dbg !208
// CHECK:STDOUT:   %V.G.call = call ptr @llvm.load.relative.i32(ptr %V.G.call.vtable, i32 0), !dbg !208
// CHECK:STDOUT:   call void %V.G.call(ptr sret({ i32 }) %.loc20_9.1.temp, ptr %self), !dbg !208
// CHECK:STDOUT:   call void @"_CConvert.A.Main:ImplicitAs.a6a60dfee2d7d273.Core"(ptr %return, ptr %.loc20_9.1.temp), !dbg !208
// CHECK:STDOUT:   ret void, !dbg !208
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CTest.Main(ptr sret({ i32 }) %return, ptr %v) #0 !dbg !210 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_CF:thunk:I.bbbfa46da20d47d9.Main:V.Main"(ptr %return, ptr %v), !dbg !215
// CHECK:STDOUT:   ret void, !dbg !216
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: read)
// CHECK:STDOUT: declare ptr @llvm.load.relative.i32(ptr, i32) #3
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #3 = { nocallback nofree nosync nounwind willreturn memory(argmem: read) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!195}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !24 = !{!23, !23}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !194 = !DIFile(filename: "alias_of_virtual_function.carbon", directory: "")
// CHECK:STDOUT: !195 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !194, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !196 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.A.Main:ImplicitAs.a6a60dfee2d7d273.Core", scope: null, file: !194, line: 8, type: !25, spFlags: DISPFlagDefinition, unit: !195, retainedNodes: !204)
// CHECK:STDOUT: !197 = !DILocalVariable(arg: 1, scope: !196, type: !23)
// CHECK:STDOUT: !201 = !DILocation(line: 8, column: 40, scope: !196)
// CHECK:STDOUT: !202 = !DILocation(line: 8, column: 34, scope: !196)
// CHECK:STDOUT: !203 = !DILocation(line: 8, column: 27, scope: !196)
// CHECK:STDOUT: !204 = !{!197}
// CHECK:STDOUT: !205 = distinct !DISubprogram(name: "F", linkageName: "_CF:thunk:I.bbbfa46da20d47d9.Main:V.Main", scope: null, file: !194, line: 20, type: !25, spFlags: DISPFlagDefinition, unit: !195, retainedNodes: !209)
// CHECK:STDOUT: !206 = !DILocalVariable(arg: 1, scope: !205, type: !23)
// CHECK:STDOUT: !208 = !DILocation(line: 20, column: 9, scope: !205)
// CHECK:STDOUT: !209 = !{!206}
// CHECK:STDOUT: !210 = distinct !DISubprogram(name: "Test", linkageName: "_CTest.Main", scope: null, file: !194, line: 25, type: !25, spFlags: DISPFlagDefinition, unit: !195, retainedNodes: !217)
// CHECK:STDOUT: !211 = !DILocalVariable(arg: 1, scope: !210, type: !23)
// CHECK:STDOUT: !215 = !DILocation(line: 26, column: 10, scope: !210)
// CHECK:STDOUT: !216 = !DILocation(line: 26, column: 3, scope: !210)
// CHECK:STDOUT: !217 = !{!211}
// CHECK:STDOUT:
