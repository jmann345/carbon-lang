// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/destroy.carbon
// EXTRA-ARGS: --target=arm64-apple-macosx13.0.0 --clang-arg=-fno-exceptions
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/virtual_carbon_root.darwin.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/virtual_carbon_root.darwin.carbon

// The linker for Mach-O rejects a weak reference that nothing defines. So the
// entry for calls from C++ jumps to an address that a file with C++ defines.

// --- shapes.carbon
library "shapes";

base class Shape {
  virtual fn Draw(unused self) {}
}

// --- main.carbon
library "main";
import Cpp;
import library "shapes";

inline Cpp '''c++
inline void Draw(const Carbon::Shape& shape) { shape.Draw(); }
''';

fn Call(shape: Shape) {
  Cpp.Draw(shape);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'shapes.carbon'
// CHECK:STDOUT: source_filename = "shapes.carbon"
// CHECK:STDOUT: target datalayout = "e-m:o-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-n32:64-S128-Fn32"
// CHECK:STDOUT: target triple = "arm64-apple-macosx13.0.0"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CShape.Main.$vtable" = unnamed_addr constant [4 x ptr] [ptr null, ptr null, ptr @"_CDraw.Shape.Main:cpp_entry:jump", ptr @_CDraw.Shape.Main]
// CHECK:STDOUT: @"_CDraw.Shape.Main:cpp_entry:address" = common global ptr null
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CDraw.Shape.Main(ptr %self) #0 !dbg !17 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !20
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: define internal void @"_CDraw.Shape.Main:cpp_entry:jump"(ptr %0, ...) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %1 = load ptr, ptr @"_CDraw.Shape.Main:cpp_entry:address", align 8
// CHECK:STDOUT:   musttail call void (ptr, ...) %1(ptr %0, ...)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { "thunk" }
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
// CHECK:STDOUT: !17 = distinct !DISubprogram(name: "Draw", linkageName: "_CDraw.Shape.Main", scope: null, file: !12, line: 4, type: !16, spFlags: DISPFlagDefinition, unit: !13, retainedNodes: !21)
// CHECK:STDOUT: !18 = !DILocalVariable(arg: 1, scope: !17, type: !14)
// CHECK:STDOUT: !20 = !DILocation(line: 4, column: 3, scope: !17)
// CHECK:STDOUT: !21 = !{!18}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'main.carbon'
// CHECK:STDOUT: source_filename = "main.carbon"
// CHECK:STDOUT: target datalayout = "e-m:o-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-n32:64-S128-Fn32"
// CHECK:STDOUT: target triple = "arm64-apple-macosx13.0.0"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CDraw.Shape.Main:cpp_entry:address" = weak_odr global ptr @"\01__CDraw.Shape.Main:cpp_entry"
// CHECK:STDOUT: @"_CShape.Main.$vtable" = external unnamed_addr constant [4 x ptr]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind ssp
// CHECK:STDOUT: define weak void @"\01__CDraw.Shape.Main:cpp_entry"(ptr noundef nonnull align 8 dereferenceable(8) %this) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !47
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"\01__CDraw:cpp_virtual_thunk.Shape.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CDraw.Shape.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"\01__CDraw:cpp_thunk.Shape.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self) #1 !dbg !24 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDraw.Shape.Main(ptr %self), !dbg !26
// CHECK:STDOUT:   ret void, !dbg !26
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"\01__CDraw:cpp_virtual_thunk.Shape.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self) #1 !dbg !28 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Shape.Draw.call.vtable = load ptr, ptr %self, align 8, !dbg !30
// CHECK:STDOUT:   %Shape.Draw.call = getelementptr i8, ptr %Shape.Draw.call.vtable, i64 8, !dbg !30
// CHECK:STDOUT:   %Shape.Draw.call.memptr.virtualfn = load ptr, ptr %Shape.Draw.call, align 8, !dbg !30
// CHECK:STDOUT:   call void %Shape.Draw.call.memptr.virtualfn(ptr %self), !dbg !30
// CHECK:STDOUT:   ret void, !dbg !30
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr %shape) #2 !dbg !32 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"\01_Z4DrawRKN6Carbon4Main5ShapeE.carbon_thunk._"(ptr %shape), !dbg !36
// CHECK:STDOUT:   ret void, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind ssp
// CHECK:STDOUT: define internal void @"\01_Z4DrawRKN6Carbon4Main5ShapeE.carbon_thunk._"(ptr noundef %shape) #3 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %shape.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %shape, ptr %shape.addr, align 8, !tbaa !47
// CHECK:STDOUT:   %0 = load ptr, ptr %shape.addr, align 8, !tbaa !47
// CHECK:STDOUT:   call void @_Z4DrawRKN6Carbon4Main5ShapeE(ptr noundef nonnull align 8 dereferenceable(8) %0)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Shape.Main"(ptr %self) #4 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !41
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind ssp
// CHECK:STDOUT: define linkonce_odr void @_Z4DrawRKN6Carbon4Main5ShapeE(ptr noundef nonnull align 8 dereferenceable(8) %shape) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %shape.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %shape, ptr %shape.addr, align 8, !tbaa !47
// CHECK:STDOUT:   %0 = load ptr, ptr %shape.addr, align 8, !tbaa !47, !nonnull !49, !align !50
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !52
// CHECK:STDOUT:   %vfn = getelementptr inbounds i8, ptr %vtable, i64 0
// CHECK:STDOUT:   %1 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   call void %1(ptr noundef nonnull align 8 dereferenceable(8) %0)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { inlinehint mustprogress nounwind ssp "frame-pointer"="non-leaf-no-reserve" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="apple-m1" "target-features"="+aes,+altnzcv,+ccdp,+ccidx,+ccpp,+complxnum,+crc,+dit,+dotprod,+flagm,+fp-armv8,+fp16fml,+fptoint,+fullfp16,+jsconv,+lse,+lse2,+neon,+pauth,+perfmon,+predres,+ras,+rcpc,+rdm,+sb,+sha2,+sha3,+specrestrict,+ssbs,+v8.1a,+v8.2a,+v8.3a,+v8.4a,+v8a" "tune-cpu"="apple-m6" }
// CHECK:STDOUT: attributes #1 = { nounwind "frame-pointer"="non-leaf-no-reserve" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="apple-m1" "target-features"="+aes,+altnzcv,+ccdp,+ccidx,+ccpp,+complxnum,+crc,+dit,+dotprod,+flagm,+fp-armv8,+fp16fml,+fptoint,+fullfp16,+jsconv,+lse,+lse2,+neon,+pauth,+perfmon,+predres,+ras,+rcpc,+rdm,+sb,+sha2,+sha3,+specrestrict,+ssbs,+v8.1a,+v8.2a,+v8.3a,+v8.4a,+v8a" "tune-cpu"="apple-m6" }
// CHECK:STDOUT: attributes #2 = { nounwind }
// CHECK:STDOUT: attributes #3 = { alwaysinline mustprogress nounwind ssp "frame-pointer"="non-leaf-no-reserve" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="apple-m1" "target-features"="+aes,+altnzcv,+ccdp,+ccidx,+ccpp,+complxnum,+crc,+dit,+dotprod,+flagm,+fp-armv8,+fp16fml,+fptoint,+fullfp16,+jsconv,+lse,+lse2,+neon,+pauth,+perfmon,+predres,+ras,+rcpc,+rdm,+sb,+sha2,+sha3,+specrestrict,+ssbs,+v8.1a,+v8.2a,+v8.3a,+v8.4a,+v8a" "tune-cpu"="apple-m6" }
// CHECK:STDOUT: attributes #4 = { alwaysinline nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!23}
// CHECK:STDOUT: !llvm.module.flags = !{!53, !54, !55, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!58}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !12 = !DIFile(filename: "shapes.carbon", directory: "")
// CHECK:STDOUT: !14 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !15 = !{null, !14}
// CHECK:STDOUT: !16 = !DISubroutineType(types: !15)
// CHECK:STDOUT: !22 = !DIFile(filename: "main.carbon", directory: "")
// CHECK:STDOUT: !23 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !22, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !24 = distinct !DISubprogram(name: "Draw", linkageName: "_CDraw:cpp_thunk.Shape.Main", scope: null, file: !12, line: 4, type: !16, spFlags: DISPFlagDefinition, unit: !23, retainedNodes: !27)
// CHECK:STDOUT: !25 = !DILocalVariable(arg: 1, scope: !24, type: !14)
// CHECK:STDOUT: !26 = !DILocation(line: 4, column: 3, scope: !24)
// CHECK:STDOUT: !27 = !{!25}
// CHECK:STDOUT: !28 = distinct !DISubprogram(name: "Draw", linkageName: "_CDraw:cpp_virtual_thunk.Shape.Main", scope: null, file: !12, line: 4, type: !16, spFlags: DISPFlagDefinition, unit: !23, retainedNodes: !31)
// CHECK:STDOUT: !29 = !DILocalVariable(arg: 1, scope: !28, type: !14)
// CHECK:STDOUT: !30 = !DILocation(line: 4, column: 3, scope: !28)
// CHECK:STDOUT: !31 = !{!29}
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !22, line: 9, type: !16, spFlags: DISPFlagDefinition, unit: !23, retainedNodes: !38)
// CHECK:STDOUT: !33 = !DILocalVariable(arg: 1, scope: !32, type: !14)
// CHECK:STDOUT: !36 = !DILocation(line: 10, column: 3, scope: !32)
// CHECK:STDOUT: !37 = !DILocation(line: 9, column: 1, scope: !32)
// CHECK:STDOUT: !38 = !{!33}
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.Shape.Main", scope: null, file: !12, line: 3, type: !16, spFlags: DISPFlagDefinition, unit: !23, retainedNodes: !42)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !14)
// CHECK:STDOUT: !41 = !DILocation(line: 3, column: 1, scope: !39)
// CHECK:STDOUT: !42 = !{!40}
// CHECK:STDOUT: !43 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !44 = !{!"omnipotent char", !43, i64 0}
// CHECK:STDOUT: !45 = !{!"any pointer", !44, i64 0}
// CHECK:STDOUT: !46 = !{!"p1 _ZTSN6Carbon4Main5ShapeE", !45, i64 0}
// CHECK:STDOUT: !47 = !{!46, !46, i64 0}
// CHECK:STDOUT: !49 = !{}
// CHECK:STDOUT: !50 = !{i64 8}
// CHECK:STDOUT: !51 = !{!"vtable pointer", !43, i64 0}
// CHECK:STDOUT: !52 = !{!51, !51, i64 0}
// CHECK:STDOUT: !53 = !{i32 2, !"debugger-tuning", !"lldb"}
// CHECK:STDOUT: !54 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !55 = !{i32 7, !"frame-pointer", i32 4}
// CHECK:STDOUT: !56 = !{!"int", !44, i64 0}
// CHECK:STDOUT: !57 = !{!"__libc_errno", !56, i64 0}
// CHECK:STDOUT: !58 = !{!57, !56, i64 0}
// CHECK:STDOUT:
