// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/class/abstract_function.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/class/abstract_function.carbon

// The vtable of an abstract class points the slot of its abstract function at
// a local stub that traps, as the function has no definition. The vtable of a
// derived class points the slot at the override.

abstract class Shape {
  var id: i32;
  abstract fn Area(self) -> i32;
  virtual fn Sides(unused self) -> i32 { return 0; }
}

base class Square {
  extend base: Shape;
  var side: i32;
  override fn Area(self) -> i32 { return self.side; }
}

fn AreaOf(s: Shape*) -> i32 { return s->Area(); }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'abstract_function.carbon'
// CHECK:STDOUT: source_filename = "abstract_function.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CShape.Main.$vtable" = unnamed_addr constant [6 x ptr] [ptr null, ptr null, ptr @"_CArea.Shape.Main:cpp_entry", ptr @"_C$abstract_function", ptr @"_CSides.Shape.Main:cpp_entry", ptr @_CSides.Shape.Main]
// CHECK:STDOUT: @"_CSquare.Main.$vtable" = unnamed_addr constant [6 x ptr] [ptr null, ptr null, ptr @"_CArea.Shape.Main:cpp_entry", ptr @"_CArea:thunk:Shape.Main:Square.Main", ptr @"_CSides.Shape.Main:cpp_entry", ptr @_CSides.Shape.Main]
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CArea.Shape.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CSides.Shape.Main(ptr %self) #0 !dbg !26 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 0, !dbg !31
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CArea.Square.Main(ptr %self) #0 !dbg !33 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc26_46.1.side = getelementptr inbounds nuw i8, ptr %self, i64 16, !dbg !38
// CHECK:STDOUT:   %.loc26_46.2 = load i32, ptr %.loc26_46.1.side, align 4, !dbg !38
// CHECK:STDOUT:   ret i32 %.loc26_46.2, !dbg !39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr i32 @"_CArea:thunk:Shape.Main:Square.Main"(ptr %self) #1 !dbg !41 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Square.Area.call = call i32 @_CArea.Square.Main(ptr %self), !dbg !44
// CHECK:STDOUT:   ret i32 %Square.Area.call, !dbg !44
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CAreaOf.Main(ptr %s) #0 !dbg !46 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Shape.Area.call.vtable = load ptr, ptr %s, align 8, !dbg !51
// CHECK:STDOUT:   %Shape.Area.call = getelementptr i8, ptr %Shape.Area.call.vtable, i64 8, !dbg !51
// CHECK:STDOUT:   %Shape.Area.call.memptr.virtualfn = load ptr, ptr %Shape.Area.call, align 8, !dbg !51
// CHECK:STDOUT:   %Shape.Area.call1 = call i32 %Shape.Area.call.memptr.virtualfn(ptr %s), !dbg !51
// CHECK:STDOUT:   ret i32 %Shape.Area.call1, !dbg !52
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CArea.Shape.Main:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noreturn nounwind
// CHECK:STDOUT: define internal void @"_C$abstract_function"() #2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.trap()
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: cold noreturn nounwind memory(inaccessiblemem: write)
// CHECK:STDOUT: declare void @llvm.trap() #3
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CSides.Shape.Main:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSides.Shape.Main, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CArea.Shape.Main:cpp_entry", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CSides.Shape.Main:cpp_entry", { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { noreturn nounwind }
// CHECK:STDOUT: attributes #3 = { cold noreturn nounwind memory(inaccessiblemem: write) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "abstract_function.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !24 = !{!22, !23}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !26 = distinct !DISubprogram(name: "Sides", linkageName: "_CSides.Shape.Main", scope: null, file: !20, line: 20, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !32)
// CHECK:STDOUT: !27 = !DILocalVariable(arg: 1, scope: !26, type: !23)
// CHECK:STDOUT: !31 = !DILocation(line: 20, column: 42, scope: !26)
// CHECK:STDOUT: !32 = !{!27}
// CHECK:STDOUT: !33 = distinct !DISubprogram(name: "Area", linkageName: "_CArea.Square.Main", scope: null, file: !20, line: 26, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !40)
// CHECK:STDOUT: !34 = !DILocalVariable(arg: 1, scope: !33, type: !23)
// CHECK:STDOUT: !38 = !DILocation(line: 26, column: 42, scope: !33)
// CHECK:STDOUT: !39 = !DILocation(line: 26, column: 35, scope: !33)
// CHECK:STDOUT: !40 = !{!34}
// CHECK:STDOUT: !41 = distinct !DISubprogram(name: "Area", linkageName: "_CArea:thunk:Shape.Main:Square.Main", scope: null, file: !20, line: 26, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !45)
// CHECK:STDOUT: !42 = !DILocalVariable(arg: 1, scope: !41, type: !23)
// CHECK:STDOUT: !44 = !DILocation(line: 26, column: 3, scope: !41)
// CHECK:STDOUT: !45 = !{!42}
// CHECK:STDOUT: !46 = distinct !DISubprogram(name: "AreaOf", linkageName: "_CAreaOf.Main", scope: null, file: !20, line: 29, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !53)
// CHECK:STDOUT: !47 = !DILocalVariable(arg: 1, scope: !46, type: !23)
// CHECK:STDOUT: !51 = !DILocation(line: 29, column: 38, scope: !46)
// CHECK:STDOUT: !52 = !DILocation(line: 29, column: 31, scope: !46)
// CHECK:STDOUT: !53 = !{!47}
// CHECK:STDOUT:
