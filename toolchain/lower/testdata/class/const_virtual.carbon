// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/class/const_virtual.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/class/const_virtual.carbon

// A `const` object of a class with virtual functions gets the vtable pointer of
// its class when it is initialized, including when the vtable pointer is in a
// base class.

base class Base {
  var a: i32;
  virtual fn F(self) -> i32 { return self.a; }
}

class Derived {
  extend base: Base;
  var b: i32;
  override fn F(self) -> i32 { return self.a + self.b; }
}

fn Use(p: const Base*) -> i32;

fn Make() -> i32 {
  var b: const Base = {.a = 1};
  var d: const Derived = {.base = {.a = 2}, .b = 3};
  return Use(&b) + Use(&d);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'const_virtual.carbon'
// CHECK:STDOUT: source_filename = "const_virtual.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CBase.Main.$vtable" = unnamed_addr constant [4 x ptr] [ptr null, ptr null, ptr @"_CF.Base.Main:cpp_entry", ptr @_CF.Base.Main]
// CHECK:STDOUT: @"_CDerived.Main.$vtable" = unnamed_addr constant [4 x ptr] [ptr null, ptr null, ptr @"_CF.Base.Main:cpp_entry", ptr @"_CF:thunk:Base.Main:Derived.Main"]
// CHECK:STDOUT: @struct.582.loc31_3 = internal constant { ptr, i32 } { ptr getelementptr inbounds (i8, ptr @"_CBase.Main.$vtable", i64 16), i32 1 }
// CHECK:STDOUT: @struct.b5e.loc32_51.8 = internal constant { { ptr, i32 }, i32 } { { ptr, i32 } { ptr null, i32 2 }, i32 3 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CF.Base.Main(ptr %self) #0 !dbg !12 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_42.1.a = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !17
// CHECK:STDOUT:   %.loc19_42.2 = load i32, ptr %.loc19_42.1.a, align 4, !dbg !17
// CHECK:STDOUT:   ret i32 %.loc19_42.2, !dbg !18
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CF.Derived.Main(ptr %self) #0 !dbg !20 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc25_43.1.base = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !25
// CHECK:STDOUT:   %.loc25_43.3.a = getelementptr inbounds nuw i8, ptr %.loc25_43.1.base, i64 8, !dbg !25
// CHECK:STDOUT:   %.loc25_52.1.b = getelementptr inbounds nuw i8, ptr %self, i64 16, !dbg !26
// CHECK:STDOUT:   %.loc25_52.2 = load i32, ptr %.loc25_52.1.b, align 4, !dbg !26
// CHECK:STDOUT:   %.loc25_43.4 = load i32, ptr %.loc25_43.3.a, align 4, !dbg !25
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc25_43.4, %.loc25_52.2, !dbg !25
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !27
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr i32 @"_CF:thunk:Base.Main:Derived.Main"(ptr %self) #1 !dbg !29 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Derived.F.call = call i32 @_CF.Derived.Main(ptr %self), !dbg !32
// CHECK:STDOUT:   ret i32 %Derived.F.call, !dbg !32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CUse.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CMake.Main() #0 !dbg !34 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca { ptr, i32 }, align 8, !dbg !37
// CHECK:STDOUT:   %d.var = alloca { { ptr, i32 }, i32 }, align 8, !dbg !40
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !37
// CHECK:STDOUT:   %.loc31_30.2.vptr = getelementptr inbounds nuw i8, ptr %b.var, i64 0, !dbg !38
// CHECK:STDOUT:   %.loc31_30.5.a = getelementptr inbounds nuw i8, ptr %b.var, i64 8, !dbg !38
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %b.var, ptr align 8 @struct.582.loc31_3, i64 16, i1 false), !dbg !37
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %d.var), !dbg !40
// CHECK:STDOUT:   %.loc32_51.2.base = getelementptr inbounds nuw i8, ptr %d.var, i64 0, !dbg !41
// CHECK:STDOUT:   %.loc32_42.2.vptr = getelementptr inbounds nuw i8, ptr %.loc32_51.2.base, i64 0, !dbg !42
// CHECK:STDOUT:   %.loc32_42.5.a = getelementptr inbounds nuw i8, ptr %.loc32_51.2.base, i64 8, !dbg !42
// CHECK:STDOUT:   %.loc32_51.6.b = getelementptr inbounds nuw i8, ptr %d.var, i64 16, !dbg !41
// CHECK:STDOUT:   %.loc32_51.9.base = getelementptr inbounds nuw i8, ptr %d.var, i64 0, !dbg !41
// CHECK:STDOUT:   %.loc32_51.10.vptr = getelementptr inbounds nuw i8, ptr %.loc32_51.9.base, i64 0, !dbg !41
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %d.var, ptr align 8 @struct.b5e.loc32_51.8, i64 24, i1 false), !dbg !41
// CHECK:STDOUT:   store ptr getelementptr inbounds (i8, ptr @"_CDerived.Main.$vtable", i64 16), ptr %.loc32_51.10.vptr, align 8, !dbg !41
// CHECK:STDOUT:   %Use.call.loc33_16 = call i32 @_CUse.Main(ptr %b.var), !dbg !46
// CHECK:STDOUT:   %.loc33_24.2.base = getelementptr inbounds nuw i8, ptr %d.var, i64 0, !dbg !48
// CHECK:STDOUT:   %Use.call.loc33_26 = call i32 @_CUse.Main(ptr %.loc33_24.2.base), !dbg !49
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %Use.call.loc33_16, %Use.call.loc33_26, !dbg !46
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CF.Base.Main:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @"_CF.Base.Main:cpp_entry", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "const_virtual.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!6, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = distinct !DISubprogram(name: "F", linkageName: "_CF.Base.Main", scope: null, file: !4, line: 19, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !19)
// CHECK:STDOUT: !13 = !DILocalVariable(arg: 1, scope: !12, type: !7)
// CHECK:STDOUT: !17 = !DILocation(line: 19, column: 38, scope: !12)
// CHECK:STDOUT: !18 = !DILocation(line: 19, column: 31, scope: !12)
// CHECK:STDOUT: !19 = !{!13}
// CHECK:STDOUT: !20 = distinct !DISubprogram(name: "F", linkageName: "_CF.Derived.Main", scope: null, file: !4, line: 25, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !28)
// CHECK:STDOUT: !21 = !DILocalVariable(arg: 1, scope: !20, type: !7)
// CHECK:STDOUT: !25 = !DILocation(line: 25, column: 39, scope: !20)
// CHECK:STDOUT: !26 = !DILocation(line: 25, column: 48, scope: !20)
// CHECK:STDOUT: !27 = !DILocation(line: 25, column: 32, scope: !20)
// CHECK:STDOUT: !28 = !{!21}
// CHECK:STDOUT: !29 = distinct !DISubprogram(name: "F", linkageName: "_CF:thunk:Base.Main:Derived.Main", scope: null, file: !4, line: 25, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !33)
// CHECK:STDOUT: !30 = !DILocalVariable(arg: 1, scope: !29, type: !7)
// CHECK:STDOUT: !32 = !DILocation(line: 25, column: 3, scope: !29)
// CHECK:STDOUT: !33 = !{!30}
// CHECK:STDOUT: !34 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main", scope: null, file: !4, line: 30, type: !11, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !37 = !DILocation(line: 31, column: 3, scope: !34)
// CHECK:STDOUT: !38 = !DILocation(line: 31, column: 23, scope: !34)
// CHECK:STDOUT: !40 = !DILocation(line: 32, column: 3, scope: !34)
// CHECK:STDOUT: !41 = !DILocation(line: 32, column: 26, scope: !34)
// CHECK:STDOUT: !42 = !DILocation(line: 32, column: 35, scope: !34)
// CHECK:STDOUT: !46 = !DILocation(line: 33, column: 10, scope: !34)
// CHECK:STDOUT: !48 = !DILocation(line: 33, column: 24, scope: !34)
// CHECK:STDOUT: !49 = !DILocation(line: 33, column: 20, scope: !34)
// CHECK:STDOUT: !50 = !DILocation(line: 33, column: 3, scope: !34)
// CHECK:STDOUT:
