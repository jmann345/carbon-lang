// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/function/overload/generic_class.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/function/overload/generic_class.carbon

// The members of an `overload fn` set declared in a generic class lower once
// per specific of the class, each under the set-relative marker THEN the
// specific fingerprint (`_CAdd:overload0.Box.Main.<16 hex>` and
// `_CAdd:overload1.Box.Main.<16 hex>`, the mangler's marker-before-specific
// order) — two `define`s per specific, and `Use` calls each once.

// --- generic_class.carbon

library "[[@TEST_NAME]]";

class Box(T: Core.Copy) {
  var tag: T;
  var total: i32;
  fn Make(x: i32, t: T) -> Box(T) { return {.tag = t, .total = x}; }
  overload fn Add(ref self, n: i32) { self.total = self.total + n; }
  overload fn Add(ref self, b: bool) { if (b) { self.total = self.total + 100; } }
  fn Get(self) -> i32 { return self.total; }
}

fn Use() -> i32 {
  var b: Box(i64) = Box(i64).Make(1, 0 as i64);
  b.Add(1);
  b.Add(true);
  return b.Get();
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'generic_class.carbon'
// CHECK:STDOUT: source_filename = "generic_class.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !10 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca <{ i64, i32 }>, align 8, !dbg !13
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !13
// CHECK:STDOUT:   call void @_CMake.Box.Main.e35051056dd95430(ptr %b.var, i32 1, i64 0), !dbg !14
// CHECK:STDOUT:   call void @"_CAdd:overload0.Box.Main.e35051056dd95430"(ptr %b.var, i32 1), !dbg !19
// CHECK:STDOUT:   call void @"_CAdd:overload1.Box.Main.e35051056dd95430"(ptr %b.var, i1 true), !dbg !22
// CHECK:STDOUT:   %Box.Get.call = call i32 @_CGet.Box.Main.e35051056dd95430(ptr %b.var), !dbg !25
// CHECK:STDOUT:   ret i32 %Box.Get.call, !dbg !28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake.Box.Main.e35051056dd95430(ptr sret(<{ i64, i32 }>) %return, i32 %x, i64 %t) #0 !dbg !29 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_65.2.tag = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !38
// CHECK:STDOUT:   store i64 %t, ptr %.loc7_65.2.tag, align 8, !dbg !38
// CHECK:STDOUT:   %.loc7_65.4.total = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !38
// CHECK:STDOUT:   store i32 %x, ptr %.loc7_65.4.total, align 4, !dbg !38
// CHECK:STDOUT:   ret void, !dbg !39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CAdd:overload0.Box.Main.e35051056dd95430"(ptr %self, i32 %n) #0 !dbg !41 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_43.total = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !46
// CHECK:STDOUT:   %.loc8_56.1.total = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !47
// CHECK:STDOUT:   %.loc8_56.2 = load i32, ptr %.loc8_56.1.total, align 4, !dbg !47
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc8_56.2, %n, !dbg !47
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %.loc8_43.total, align 4, !dbg !46
// CHECK:STDOUT:   ret void, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CAdd:overload1.Box.Main.e35051056dd95430"(ptr %self, i1 %b) #0 !dbg !51 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   br i1 %b, label %if.then, label %if.else, !dbg !57
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   %.loc9_53.total = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !58
// CHECK:STDOUT:   %.loc9_66.1.total = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !59
// CHECK:STDOUT:   %.loc9_66.2 = load i32, ptr %.loc9_66.1.total, align 4, !dbg !59
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc9_66.2, 100, !dbg !59
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %.loc9_53.total, align 4, !dbg !58
// CHECK:STDOUT:   br label %if.else, !dbg !60
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %if.then, %entry
// CHECK:STDOUT:   ret void, !dbg !61
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Box.Main.e35051056dd95430(ptr %self) #0 !dbg !63 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_36.1.total = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !68
// CHECK:STDOUT:   %.loc10_36.2 = load i32, ptr %.loc10_36.1.total, align 4, !dbg !68
// CHECK:STDOUT:   ret i32 %.loc10_36.2, !dbg !69
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "generic_class.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !{!6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !4, line: 13, type: !9, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !13 = !DILocation(line: 14, column: 3, scope: !10)
// CHECK:STDOUT: !14 = !DILocation(line: 14, column: 21, scope: !10)
// CHECK:STDOUT: !15 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !16 = !{!15, !6, !7}
// CHECK:STDOUT: !17 = !DISubroutineType(types: !16)
// CHECK:STDOUT: !19 = !DILocation(line: 15, column: 3, scope: !10)
// CHECK:STDOUT: !20 = !{null, !15, !6}
// CHECK:STDOUT: !21 = !DISubroutineType(types: !20)
// CHECK:STDOUT: !22 = !DILocation(line: 16, column: 3, scope: !10)
// CHECK:STDOUT: !23 = !{null, !15, !15}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !25 = !DILocation(line: 17, column: 10, scope: !10)
// CHECK:STDOUT: !26 = !{!6, !15}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = !DILocation(line: 17, column: 3, scope: !10)
// CHECK:STDOUT: !29 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Box.Main.e35051056dd95430", scope: null, file: !4, line: 7, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !40)
// CHECK:STDOUT: !30 = !DILocalVariable(arg: 1, scope: !29, type: !6)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 2, scope: !29, type: !7)
// CHECK:STDOUT: !38 = !DILocation(line: 7, column: 44, scope: !29)
// CHECK:STDOUT: !39 = !DILocation(line: 7, column: 37, scope: !29)
// CHECK:STDOUT: !40 = !{!30, !31}
// CHECK:STDOUT: !41 = distinct !DISubprogram(name: "Add", linkageName: "_CAdd:overload0.Box.Main.e35051056dd95430", scope: null, file: !4, line: 8, type: !21, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !50)
// CHECK:STDOUT: !42 = !DILocalVariable(arg: 1, scope: !41, type: !15)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 2, scope: !41, type: !6)
// CHECK:STDOUT: !46 = !DILocation(line: 8, column: 39, scope: !41)
// CHECK:STDOUT: !47 = !DILocation(line: 8, column: 52, scope: !41)
// CHECK:STDOUT: !49 = !DILocation(line: 8, column: 3, scope: !41)
// CHECK:STDOUT: !50 = !{!42, !43}
// CHECK:STDOUT: !51 = distinct !DISubprogram(name: "Add", linkageName: "_CAdd:overload1.Box.Main.e35051056dd95430", scope: null, file: !4, line: 9, type: !24, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !62)
// CHECK:STDOUT: !52 = !DILocalVariable(arg: 1, scope: !51, type: !15)
// CHECK:STDOUT: !53 = !DILocalVariable(arg: 2, scope: !51, type: !15)
// CHECK:STDOUT: !57 = !DILocation(line: 9, column: 43, scope: !51)
// CHECK:STDOUT: !58 = !DILocation(line: 9, column: 49, scope: !51)
// CHECK:STDOUT: !59 = !DILocation(line: 9, column: 62, scope: !51)
// CHECK:STDOUT: !60 = !DILocation(line: 9, column: 40, scope: !51)
// CHECK:STDOUT: !61 = !DILocation(line: 9, column: 3, scope: !51)
// CHECK:STDOUT: !62 = !{!52, !53}
// CHECK:STDOUT: !63 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Box.Main.e35051056dd95430", scope: null, file: !4, line: 10, type: !27, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !70)
// CHECK:STDOUT: !64 = !DILocalVariable(arg: 1, scope: !63, type: !15)
// CHECK:STDOUT: !68 = !DILocation(line: 10, column: 32, scope: !63)
// CHECK:STDOUT: !69 = !DILocation(line: 10, column: 25, scope: !63)
// CHECK:STDOUT: !70 = !{!64}
// CHECK:STDOUT:
