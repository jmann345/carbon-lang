// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/destroy.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/virtual_carbon_root.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/virtual_carbon_root.carbon

// --- shapes.carbon
library "shapes";

// This file doesn't know C++. The entries for calls from C++ are weak
// references.
base class Shape {
  virtual fn Draw(unused self) {}
  virtual fn Move(unused ref self) {}
}

base class Square {
  extend base: Shape;
  override fn Draw(unused self) {}
}

class ColoredSquare {
  extend base: Square;
  override fn Draw(unused self) {}
}

// --- main.carbon
library "main";
import Cpp;
import library "shapes";

// This file shows `Shape` to C++, so it defines the entries for its functions.
inline Cpp '''c++
inline void DrawAndMove(Carbon::Shape& shape) {
  shape.Draw();
  shape.Move();
}
''';

fn Call(ref shape: Shape) {
  Cpp.DrawAndMove(ref shape);
  shape.Move();
}

// --- same_file.carbon
library "same_file";
import Cpp;

abstract class Animal {
  impl as Core.DestroyImpl { fn Op(unused ref self) {} }
  abstract fn Speak(self);
}

class Dog {
  extend base: Animal;
  override fn Speak(unused self) {}
}

inline Cpp '''c++
inline void Speak(const Carbon::Animal& animal) { animal.Speak(); }
''';

fn Bark(dog: Dog) {
  Cpp.Speak(dog);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'shapes.carbon'
// CHECK:STDOUT: source_filename = "shapes.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CShape.Main.$vtable" = unnamed_addr constant [6 x ptr] [ptr null, ptr null, ptr @"_CDraw.Shape.Main:cpp_entry", ptr @_CDraw.Shape.Main, ptr @"_CMove.Shape.Main:cpp_entry", ptr @_CMove.Shape.Main]
// CHECK:STDOUT: @"_CSquare.Main.$vtable" = unnamed_addr constant [6 x ptr] [ptr null, ptr null, ptr @"_CDraw.Shape.Main:cpp_entry", ptr @"_CDraw:thunk:Shape.Main:Square.Main", ptr @"_CMove.Shape.Main:cpp_entry", ptr @_CMove.Shape.Main]
// CHECK:STDOUT: @"_CColoredSquare.Main.$vtable" = unnamed_addr constant [6 x ptr] [ptr null, ptr null, ptr @"_CDraw.Shape.Main:cpp_entry", ptr @"_CDraw:thunk:Shape.Main:ColoredSquare.Main", ptr @"_CMove.Shape.Main:cpp_entry", ptr @_CMove.Shape.Main]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CDraw.Shape.Main(ptr %self) #0 !dbg !17 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !20
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMove.Shape.Main(ptr %self) #0 !dbg !22 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !25
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CDraw.Square.Main(ptr %self) #0 !dbg !27 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !30
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_CDraw:thunk:Shape.Main:Square.Main"(ptr %self) #1 !dbg !32 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDraw.Square.Main(ptr %self), !dbg !35
// CHECK:STDOUT:   ret void, !dbg !35
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CDraw.ColoredSquare.Main(ptr %self) #0 !dbg !37 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !40
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_CDraw:thunk:Shape.Main:ColoredSquare.Main"(ptr %self) #1 !dbg !42 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDraw.ColoredSquare.Main(ptr %self), !dbg !45
// CHECK:STDOUT:   ret void, !dbg !45
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CDraw.Shape.Main:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CMove.Shape.Main:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CMove.Shape.Main, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CDraw.Shape.Main:cpp_entry", { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CMove.Shape.Main:cpp_entry", { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!13}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !12 = !DIFile(filename: "shapes.carbon", directory: "")
// CHECK:STDOUT: !13 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !12, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !14 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !15 = !{null, !14}
// CHECK:STDOUT: !16 = !DISubroutineType(types: !15)
// CHECK:STDOUT: !17 = distinct !DISubprogram(name: "Draw", linkageName: "_CDraw.Shape.Main", scope: null, file: !12, line: 6, type: !16, spFlags: DISPFlagDefinition, unit: !13, retainedNodes: !21)
// CHECK:STDOUT: !18 = !DILocalVariable(arg: 1, scope: !17, type: !14)
// CHECK:STDOUT: !20 = !DILocation(line: 6, column: 3, scope: !17)
// CHECK:STDOUT: !21 = !{!18}
// CHECK:STDOUT: !22 = distinct !DISubprogram(name: "Move", linkageName: "_CMove.Shape.Main", scope: null, file: !12, line: 7, type: !16, spFlags: DISPFlagDefinition, unit: !13, retainedNodes: !26)
// CHECK:STDOUT: !23 = !DILocalVariable(arg: 1, scope: !22, type: !14)
// CHECK:STDOUT: !25 = !DILocation(line: 7, column: 3, scope: !22)
// CHECK:STDOUT: !26 = !{!23}
// CHECK:STDOUT: !27 = distinct !DISubprogram(name: "Draw", linkageName: "_CDraw.Square.Main", scope: null, file: !12, line: 12, type: !16, spFlags: DISPFlagDefinition, unit: !13, retainedNodes: !31)
// CHECK:STDOUT: !28 = !DILocalVariable(arg: 1, scope: !27, type: !14)
// CHECK:STDOUT: !30 = !DILocation(line: 12, column: 3, scope: !27)
// CHECK:STDOUT: !31 = !{!28}
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "Draw", linkageName: "_CDraw:thunk:Shape.Main:Square.Main", scope: null, file: !12, line: 12, type: !16, spFlags: DISPFlagDefinition, unit: !13, retainedNodes: !36)
// CHECK:STDOUT: !33 = !DILocalVariable(arg: 1, scope: !32, type: !14)
// CHECK:STDOUT: !35 = !DILocation(line: 12, column: 3, scope: !32)
// CHECK:STDOUT: !36 = !{!33}
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "Draw", linkageName: "_CDraw.ColoredSquare.Main", scope: null, file: !12, line: 17, type: !16, spFlags: DISPFlagDefinition, unit: !13, retainedNodes: !41)
// CHECK:STDOUT: !38 = !DILocalVariable(arg: 1, scope: !37, type: !14)
// CHECK:STDOUT: !40 = !DILocation(line: 17, column: 3, scope: !37)
// CHECK:STDOUT: !41 = !{!38}
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "Draw", linkageName: "_CDraw:thunk:Shape.Main:ColoredSquare.Main", scope: null, file: !12, line: 17, type: !16, spFlags: DISPFlagDefinition, unit: !13, retainedNodes: !46)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 1, scope: !42, type: !14)
// CHECK:STDOUT: !45 = !DILocation(line: 17, column: 3, scope: !42)
// CHECK:STDOUT: !46 = !{!43}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'main.carbon'
// CHECK:STDOUT: source_filename = "main.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $"_CDraw.Shape.Main:cpp_entry" = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $"_CMove.Shape.Main:cpp_entry" = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z11DrawAndMoveRN6Carbon4Main5ShapeE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CShape.Main.$vtable" = external unnamed_addr constant [6 x ptr]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define weak dso_local void @"_CDraw.Shape.Main:cpp_entry"(ptr noundef nonnull align 8 dereferenceable(8) %this) #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !82
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CDraw:cpp_virtual_thunk.Shape.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define weak dso_local void @"_CMove.Shape.Main:cpp_entry"(ptr noundef nonnull align 8 dereferenceable(8) %this) #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !82
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CMove:cpp_virtual_thunk.Shape.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CDraw.Shape.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMove.Shape.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CDraw:cpp_thunk.Shape.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self) #1 !dbg !49 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDraw.Shape.Main(ptr %self), !dbg !51
// CHECK:STDOUT:   ret void, !dbg !51
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CMove:cpp_thunk.Shape.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self) #1 !dbg !53 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMove.Shape.Main(ptr %self), !dbg !55
// CHECK:STDOUT:   ret void, !dbg !55
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CDraw:cpp_virtual_thunk.Shape.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self) #1 !dbg !57 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Shape.Draw.call.vtable = load ptr, ptr %self, align 8, !dbg !59
// CHECK:STDOUT:   %Shape.Draw.call = getelementptr i8, ptr %Shape.Draw.call.vtable, i64 8, !dbg !59
// CHECK:STDOUT:   %Shape.Draw.call.memptr.virtualfn = load ptr, ptr %Shape.Draw.call, align 8, !dbg !59
// CHECK:STDOUT:   call void %Shape.Draw.call.memptr.virtualfn(ptr %self), !dbg !59
// CHECK:STDOUT:   ret void, !dbg !59
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CMove:cpp_virtual_thunk.Shape.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self) #1 !dbg !61 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Shape.Move.call.vtable = load ptr, ptr %self, align 8, !dbg !63
// CHECK:STDOUT:   %Shape.Move.call = getelementptr i8, ptr %Shape.Move.call.vtable, i64 24, !dbg !63
// CHECK:STDOUT:   %Shape.Move.call.memptr.virtualfn = load ptr, ptr %Shape.Move.call, align 8, !dbg !63
// CHECK:STDOUT:   call void %Shape.Move.call.memptr.virtualfn(ptr %self), !dbg !63
// CHECK:STDOUT:   ret void, !dbg !63
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr %shape) #2 !dbg !65 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Z11DrawAndMoveRN6Carbon4Main5ShapeE(ptr %shape), !dbg !70
// CHECK:STDOUT:   %Shape.Move.call.vtable = load ptr, ptr %shape, align 8, !dbg !71
// CHECK:STDOUT:   %Shape.Move.call = getelementptr i8, ptr %Shape.Move.call.vtable, i64 24, !dbg !71
// CHECK:STDOUT:   %Shape.Move.call.memptr.virtualfn = load ptr, ptr %Shape.Move.call, align 8, !dbg !71
// CHECK:STDOUT:   call void %Shape.Move.call.memptr.virtualfn(ptr %shape), !dbg !71
// CHECK:STDOUT:   ret void, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_Z11DrawAndMoveRN6Carbon4Main5ShapeE(ptr noundef nonnull align 8 dereferenceable(8) %shape) #0 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %shape.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %shape, ptr %shape.addr, align 8, !tbaa !82
// CHECK:STDOUT:   %0 = load ptr, ptr %shape.addr, align 8, !tbaa !82, !nonnull !84, !align !85
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !87
// CHECK:STDOUT:   %vfn = getelementptr inbounds i8, ptr %vtable, i64 0
// CHECK:STDOUT:   %1 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   call void %1(ptr noundef nonnull align 8 dereferenceable(8) %0)
// CHECK:STDOUT:   %2 = load ptr, ptr %shape.addr, align 8, !tbaa !82, !nonnull !84, !align !85
// CHECK:STDOUT:   %vtable1 = load ptr, ptr %2, align 8, !tbaa !87
// CHECK:STDOUT:   %vfn2 = getelementptr inbounds i8, ptr %vtable1, i64 16
// CHECK:STDOUT:   %3 = load ptr, ptr %vfn2, align 8
// CHECK:STDOUT:   call void %3(ptr noundef nonnull align 8 dereferenceable(8) %2)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Shape.Main"(ptr %self) #3 !dbg !74 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !76
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { inlinehint mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nounwind }
// CHECK:STDOUT: attributes #3 = { alwaysinline nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!48}
// CHECK:STDOUT: !llvm.module.flags = !{!88, !89, !90, !91, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!94}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !12 = !DIFile(filename: "shapes.carbon", directory: "")
// CHECK:STDOUT: !14 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !15 = !{null, !14}
// CHECK:STDOUT: !16 = !DISubroutineType(types: !15)
// CHECK:STDOUT: !47 = !DIFile(filename: "main.carbon", directory: "")
// CHECK:STDOUT: !48 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !47, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !49 = distinct !DISubprogram(name: "Draw", linkageName: "_CDraw:cpp_thunk.Shape.Main", scope: null, file: !12, line: 6, type: !16, spFlags: DISPFlagDefinition, unit: !48, retainedNodes: !52)
// CHECK:STDOUT: !50 = !DILocalVariable(arg: 1, scope: !49, type: !14)
// CHECK:STDOUT: !51 = !DILocation(line: 6, column: 3, scope: !49)
// CHECK:STDOUT: !52 = !{!50}
// CHECK:STDOUT: !53 = distinct !DISubprogram(name: "Move", linkageName: "_CMove:cpp_thunk.Shape.Main", scope: null, file: !12, line: 7, type: !16, spFlags: DISPFlagDefinition, unit: !48, retainedNodes: !56)
// CHECK:STDOUT: !54 = !DILocalVariable(arg: 1, scope: !53, type: !14)
// CHECK:STDOUT: !55 = !DILocation(line: 7, column: 3, scope: !53)
// CHECK:STDOUT: !56 = !{!54}
// CHECK:STDOUT: !57 = distinct !DISubprogram(name: "Draw", linkageName: "_CDraw:cpp_virtual_thunk.Shape.Main", scope: null, file: !12, line: 6, type: !16, spFlags: DISPFlagDefinition, unit: !48, retainedNodes: !60)
// CHECK:STDOUT: !58 = !DILocalVariable(arg: 1, scope: !57, type: !14)
// CHECK:STDOUT: !59 = !DILocation(line: 6, column: 3, scope: !57)
// CHECK:STDOUT: !60 = !{!58}
// CHECK:STDOUT: !61 = distinct !DISubprogram(name: "Move", linkageName: "_CMove:cpp_virtual_thunk.Shape.Main", scope: null, file: !12, line: 7, type: !16, spFlags: DISPFlagDefinition, unit: !48, retainedNodes: !64)
// CHECK:STDOUT: !62 = !DILocalVariable(arg: 1, scope: !61, type: !14)
// CHECK:STDOUT: !63 = !DILocation(line: 7, column: 3, scope: !61)
// CHECK:STDOUT: !64 = !{!62}
// CHECK:STDOUT: !65 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !47, line: 13, type: !16, spFlags: DISPFlagDefinition, unit: !48, retainedNodes: !73)
// CHECK:STDOUT: !66 = !DILocalVariable(arg: 1, scope: !65, type: !14)
// CHECK:STDOUT: !70 = !DILocation(line: 14, column: 3, scope: !65)
// CHECK:STDOUT: !71 = !DILocation(line: 15, column: 3, scope: !65)
// CHECK:STDOUT: !72 = !DILocation(line: 13, column: 1, scope: !65)
// CHECK:STDOUT: !73 = !{!66}
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.Shape.Main", scope: null, file: !12, line: 5, type: !16, spFlags: DISPFlagDefinition, unit: !48, retainedNodes: !77)
// CHECK:STDOUT: !75 = !DILocalVariable(arg: 1, scope: !74, type: !14)
// CHECK:STDOUT: !76 = !DILocation(line: 5, column: 1, scope: !74)
// CHECK:STDOUT: !77 = !{!75}
// CHECK:STDOUT: !78 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !79 = !{!"omnipotent char", !78, i64 0}
// CHECK:STDOUT: !80 = !{!"any pointer", !79, i64 0}
// CHECK:STDOUT: !81 = !{!"p1 _ZTSN6Carbon4Main5ShapeE", !80, i64 0}
// CHECK:STDOUT: !82 = !{!81, !81, i64 0}
// CHECK:STDOUT: !84 = !{}
// CHECK:STDOUT: !85 = !{i64 8}
// CHECK:STDOUT: !86 = !{!"vtable pointer", !78, i64 0}
// CHECK:STDOUT: !87 = !{!86, !86, i64 0}
// CHECK:STDOUT: !88 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !89 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !90 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !91 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !92 = !{!"int", !79, i64 0}
// CHECK:STDOUT: !93 = !{!"__libc_errno", !92, i64 0}
// CHECK:STDOUT: !94 = !{!93, !92, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'same_file.carbon'
// CHECK:STDOUT: source_filename = "same_file.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $"_CSpeak.Animal.Main:cpp_entry" = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z5SpeakRKN6Carbon4Main6AnimalE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CAnimal.Main.$vtable" = unnamed_addr constant [4 x ptr] [ptr null, ptr null, ptr @"_CSpeak.Animal.Main:cpp_entry", ptr @"_C$abstract_function"]
// CHECK:STDOUT: @"_CDog.Main.$vtable" = unnamed_addr constant [4 x ptr] [ptr null, ptr null, ptr @"_CSpeak.Animal.Main:cpp_entry", ptr @"_CSpeak:thunk:Animal.Main:Dog.Main"]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define weak dso_local void @"_CSpeak.Animal.Main:cpp_entry"(ptr noundef nonnull align 8 dereferenceable(8) %this) #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !155
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CSpeak:cpp_virtual_thunk.Animal.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Animal.Main:DestroyImpl.Core"(ptr %self) #1 !dbg !97 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !100
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CSpeak.Animal.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CSpeak.Dog.Main(ptr %self) #1 !dbg !102 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !105
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_CSpeak:thunk:Animal.Main:Dog.Main"(ptr %self) #2 !dbg !107 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSpeak.Dog.Main(ptr %self), !dbg !110
// CHECK:STDOUT:   ret void, !dbg !110
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CSpeak:cpp_virtual_thunk.Animal.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self) #3 !dbg !112 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Animal.Speak.call.vtable = load ptr, ptr %self, align 8, !dbg !114
// CHECK:STDOUT:   %Animal.Speak.call = getelementptr i8, ptr %Animal.Speak.call.vtable, i64 8, !dbg !114
// CHECK:STDOUT:   %Animal.Speak.call.memptr.virtualfn = load ptr, ptr %Animal.Speak.call, align 8, !dbg !114
// CHECK:STDOUT:   call void %Animal.Speak.call.memptr.virtualfn(ptr %self), !dbg !114
// CHECK:STDOUT:   ret void, !dbg !114
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CBark.Main(ptr %dog) #1 !dbg !116 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_13.1.base = getelementptr inbounds nuw i8, ptr %dog, i64 0, !dbg !119
// CHECK:STDOUT:   call void @_Z5SpeakRKN6Carbon4Main6AnimalE.carbon_thunk._(ptr %.loc19_13.1.base), !dbg !120
// CHECK:STDOUT:   ret void, !dbg !121
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CSpeak:cpp_thunk.Dog.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self) #3 !dbg !123 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSpeak.Dog.Main(ptr %self), !dbg !125
// CHECK:STDOUT:   ret void, !dbg !125
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z5SpeakRKN6Carbon4Main6AnimalE.carbon_thunk._(ptr noundef %animal) #4 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %animal.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %animal, ptr %animal.addr, align 8, !tbaa !155
// CHECK:STDOUT:   %0 = load ptr, ptr %animal.addr, align 8, !tbaa !155
// CHECK:STDOUT:   call void @_Z5SpeakRKN6Carbon4Main6AnimalE(ptr noundef nonnull align 8 dereferenceable(8) %0)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Animal.Main"(ptr %self) #2 !dbg !127 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.Animal.Main:DestroyImpl.Core"(ptr %self), !dbg !129
// CHECK:STDOUT:   ret void, !dbg !129
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Dog.Main"(ptr %self) #2 !dbg !131 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !133
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.169c0904546623bc:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !135 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_11.1.base = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !137
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8ccb986e2460af7d(ptr %.loc9_11.1.base), !dbg !137
// CHECK:STDOUT:   ret void, !dbg !137
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noreturn nounwind
// CHECK:STDOUT: define internal void @"_C$abstract_function"() #5 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.trap()
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: cold noreturn nounwind memory(inaccessiblemem: write)
// CHECK:STDOUT: declare void @llvm.trap() #6
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.8ccb986e2460af7d(ptr %t) #1 !dbg !139 {
// CHECK:STDOUT:   call void @"_COp.c359edf69df1660d:DestroyImpl.Core.0c8713485971436c"(ptr %t), !dbg !142
// CHECK:STDOUT:   ret void, !dbg !144
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.c359edf69df1660d:DestroyImpl.Core.0c8713485971436c"(ptr %self) #1 !dbg !146 {
// CHECK:STDOUT:   call void @"_COp.Animal.Main:DestroyImpl.Core"(ptr %self), !dbg !151
// CHECK:STDOUT:   ret void, !dbg !152
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_Z5SpeakRKN6Carbon4Main6AnimalE(ptr noundef nonnull align 8 dereferenceable(8) %animal) #0 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %animal.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %animal, ptr %animal.addr, align 8, !tbaa !155
// CHECK:STDOUT:   %0 = load ptr, ptr %animal.addr, align 8, !tbaa !155, !nonnull !84, !align !85
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !87
// CHECK:STDOUT:   %vfn = getelementptr inbounds i8, ptr %vtable, i64 0
// CHECK:STDOUT:   %1 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   call void %1(ptr noundef nonnull align 8 dereferenceable(8) %0)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @"_CSpeak.Animal.Main:cpp_entry", { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { inlinehint mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nounwind }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { noreturn nounwind }
// CHECK:STDOUT: attributes #6 = { cold noreturn nounwind memory(inaccessiblemem: write) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!96}
// CHECK:STDOUT: !llvm.module.flags = !{!88, !89, !90, !91, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!94}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !14 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !15 = !{null, !14}
// CHECK:STDOUT: !16 = !DISubroutineType(types: !15)
// CHECK:STDOUT: !78 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !79 = !{!"omnipotent char", !78, i64 0}
// CHECK:STDOUT: !80 = !{!"any pointer", !79, i64 0}
// CHECK:STDOUT: !84 = !{}
// CHECK:STDOUT: !85 = !{i64 8}
// CHECK:STDOUT: !86 = !{!"vtable pointer", !78, i64 0}
// CHECK:STDOUT: !87 = !{!86, !86, i64 0}
// CHECK:STDOUT: !88 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !89 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !90 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !91 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !92 = !{!"int", !79, i64 0}
// CHECK:STDOUT: !93 = !{!"__libc_errno", !92, i64 0}
// CHECK:STDOUT: !94 = !{!93, !92, i64 0}
// CHECK:STDOUT: !95 = !DIFile(filename: "same_file.carbon", directory: "")
// CHECK:STDOUT: !96 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !95, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !97 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Animal.Main:DestroyImpl.Core", scope: null, file: !95, line: 5, type: !16, spFlags: DISPFlagDefinition, unit: !96, retainedNodes: !101)
// CHECK:STDOUT: !98 = !DILocalVariable(arg: 1, scope: !97, type: !14)
// CHECK:STDOUT: !100 = !DILocation(line: 5, column: 30, scope: !97)
// CHECK:STDOUT: !101 = !{!98}
// CHECK:STDOUT: !102 = distinct !DISubprogram(name: "Speak", linkageName: "_CSpeak.Dog.Main", scope: null, file: !95, line: 11, type: !16, spFlags: DISPFlagDefinition, unit: !96, retainedNodes: !106)
// CHECK:STDOUT: !103 = !DILocalVariable(arg: 1, scope: !102, type: !14)
// CHECK:STDOUT: !105 = !DILocation(line: 11, column: 3, scope: !102)
// CHECK:STDOUT: !106 = !{!103}
// CHECK:STDOUT: !107 = distinct !DISubprogram(name: "Speak", linkageName: "_CSpeak:thunk:Animal.Main:Dog.Main", scope: null, file: !95, line: 11, type: !16, spFlags: DISPFlagDefinition, unit: !96, retainedNodes: !111)
// CHECK:STDOUT: !108 = !DILocalVariable(arg: 1, scope: !107, type: !14)
// CHECK:STDOUT: !110 = !DILocation(line: 11, column: 3, scope: !107)
// CHECK:STDOUT: !111 = !{!108}
// CHECK:STDOUT: !112 = distinct !DISubprogram(name: "Speak", linkageName: "_CSpeak:cpp_virtual_thunk.Animal.Main", scope: null, file: !95, line: 6, type: !16, spFlags: DISPFlagDefinition, unit: !96, retainedNodes: !115)
// CHECK:STDOUT: !113 = !DILocalVariable(arg: 1, scope: !112, type: !14)
// CHECK:STDOUT: !114 = !DILocation(line: 6, column: 3, scope: !112)
// CHECK:STDOUT: !115 = !{!113}
// CHECK:STDOUT: !116 = distinct !DISubprogram(name: "Bark", linkageName: "_CBark.Main", scope: null, file: !95, line: 18, type: !16, spFlags: DISPFlagDefinition, unit: !96, retainedNodes: !122)
// CHECK:STDOUT: !117 = !DILocalVariable(arg: 1, scope: !116, type: !14)
// CHECK:STDOUT: !119 = !DILocation(line: 19, column: 13, scope: !116)
// CHECK:STDOUT: !120 = !DILocation(line: 19, column: 3, scope: !116)
// CHECK:STDOUT: !121 = !DILocation(line: 18, column: 1, scope: !116)
// CHECK:STDOUT: !122 = !{!117}
// CHECK:STDOUT: !123 = distinct !DISubprogram(name: "Speak", linkageName: "_CSpeak:cpp_thunk.Dog.Main", scope: null, file: !95, line: 11, type: !16, spFlags: DISPFlagDefinition, unit: !96, retainedNodes: !126)
// CHECK:STDOUT: !124 = !DILocalVariable(arg: 1, scope: !123, type: !14)
// CHECK:STDOUT: !125 = !DILocation(line: 11, column: 3, scope: !123)
// CHECK:STDOUT: !126 = !{!124}
// CHECK:STDOUT: !127 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.Animal.Main", scope: null, file: !95, line: 4, type: !16, spFlags: DISPFlagDefinition, unit: !96, retainedNodes: !130)
// CHECK:STDOUT: !128 = !DILocalVariable(arg: 1, scope: !127, type: !14)
// CHECK:STDOUT: !129 = !DILocation(line: 4, column: 1, scope: !127)
// CHECK:STDOUT: !130 = !{!128}
// CHECK:STDOUT: !131 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.Dog.Main", scope: null, file: !95, line: 9, type: !16, spFlags: DISPFlagDefinition, unit: !96, retainedNodes: !134)
// CHECK:STDOUT: !132 = !DILocalVariable(arg: 1, scope: !131, type: !14)
// CHECK:STDOUT: !133 = !DILocation(line: 9, column: 1, scope: !131)
// CHECK:STDOUT: !134 = !{!132}
// CHECK:STDOUT: !135 = distinct !DISubprogram(name: "Op", linkageName: "_COp.169c0904546623bc:core.SubobjectDestroy.Core", scope: null, file: !95, line: 9, type: !16, spFlags: DISPFlagDefinition, unit: !96, retainedNodes: !138)
// CHECK:STDOUT: !136 = !DILocalVariable(arg: 1, scope: !135, type: !14)
// CHECK:STDOUT: !137 = !DILocation(line: 9, column: 1, scope: !135)
// CHECK:STDOUT: !138 = !{!136}
// CHECK:STDOUT: !139 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.8ccb986e2460af7d", scope: null, file: !4, line: 28, type: !16, spFlags: DISPFlagDefinition, unit: !96, retainedNodes: !145)
// CHECK:STDOUT: !140 = !DILocalVariable(arg: 1, scope: !139, type: !14)
// CHECK:STDOUT: !142 = !DILocation(line: 29, column: 5, scope: !139)
// CHECK:STDOUT: !144 = !DILocation(line: 28, column: 1, scope: !139)
// CHECK:STDOUT: !145 = !{!140}
// CHECK:STDOUT: !146 = distinct !DISubprogram(name: "Op", linkageName: "_COp.c359edf69df1660d:DestroyImpl.Core.0c8713485971436c", scope: null, file: !4, line: 57, type: !16, spFlags: DISPFlagDefinition, unit: !96, retainedNodes: !153)
// CHECK:STDOUT: !147 = !DILocalVariable(arg: 1, scope: !146, type: !14)
// CHECK:STDOUT: !151 = !DILocation(line: 58, column: 7, scope: !146)
// CHECK:STDOUT: !152 = !DILocation(line: 57, column: 5, scope: !146)
// CHECK:STDOUT: !153 = !{!147}
// CHECK:STDOUT: !154 = !{!"p1 _ZTSN6Carbon4Main6AnimalE", !80, i64 0}
// CHECK:STDOUT: !155 = !{!154, !154, i64 0}
// CHECK:STDOUT:
