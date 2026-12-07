// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/function/overload/import_generic_class.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/function/overload/import_generic_class.carbon

// The members of an imported generic class's `overload fn` set lower in the
// importing file once per specific it uses, under the set-relative marker THEN
// the specific fingerprint (`_CAdd:overload0.Box.Main.<16 hex>` and
// `_CAdd:overload1.Box.Main.<16 hex>`, as in generic_class.carbon for the
// declaring file): two `define`s for `Box(i64)`, and `Use` calls each once.

// --- lib.carbon

library "[[@TEST_NAME]]";

class Box(T: Core.Copy) {
  var tag: T;
  var total: i32;
  fn Make(x: i32, t: T) -> Box(T) { return {.tag = t, .total = x}; }
  overload fn Add(ref self, n: i32) { self.total = self.total + n; }
  overload fn Add(ref self, b: bool) { if (b) { self.total = self.total + 100; } }
  fn Get(self) -> i32 { return self.total; }
}

// --- use.carbon

library "[[@TEST_NAME]]";

import library "lib";

fn Use() -> i32 {
  var b: Box(i64) = Box(i64).Make(1, 0 as i64);
  b.Add(1);
  b.Add(true);
  return b.Get();
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'lib.carbon'
// CHECK:STDOUT: source_filename = "lib.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use.carbon'
// CHECK:STDOUT: source_filename = "use.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !15 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca { i64, i32 }, align 8, !dbg !18
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !18
// CHECK:STDOUT:   call void @_CMake.Box.Main.11aea39ffc693d27(ptr %b.var, i32 1, i64 0), !dbg !19
// CHECK:STDOUT:   call void @"_CAdd:overload0.Box.Main.11aea39ffc693d27"(ptr %b.var, i32 1), !dbg !23
// CHECK:STDOUT:   call void @"_CAdd:overload1.Box.Main.11aea39ffc693d27"(ptr %b.var, i1 true), !dbg !26
// CHECK:STDOUT:   %Box.Get.call = call i32 @_CGet.Box.Main.11aea39ffc693d27(ptr %b.var), !dbg !29
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5a96c8ecadf3b1e3(ptr %b.var), !dbg !18
// CHECK:STDOUT:   ret i32 %Box.Get.call, !dbg !32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f41b6832221599ef:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !33 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_3.1.total = getelementptr inbounds nuw { i64, i32 }, ptr %self, i32 0, i32 1, !dbg !35
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc7_3.1.total), !dbg !35
// CHECK:STDOUT:   %.loc7_3.4.tag = getelementptr inbounds nuw { i64, i32 }, ptr %self, i32 0, i32 0, !dbg !35
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %.loc7_3.4.tag), !dbg !35
// CHECK:STDOUT:   ret void, !dbg !35
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.4de4e4bbd385ec07:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !41 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_3.1.total = getelementptr inbounds nuw { i64, i32 }, ptr %self, i32 0, i32 1, !dbg !43
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc7_3.1.total), !dbg !43
// CHECK:STDOUT:   %.loc7_3.4.tag = getelementptr inbounds nuw { i64, i32 }, ptr %self, i32 0, i32 0, !dbg !43
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %.loc7_3.4.tag), !dbg !43
// CHECK:STDOUT:   ret void, !dbg !43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake.Box.Main.11aea39ffc693d27(ptr sret({ i64, i32 }) %return, i32 %x, i64 %t) #0 !dbg !45 {
// CHECK:STDOUT:   %tag = getelementptr inbounds nuw { i64, i32 }, ptr %return, i32 0, i32 0, !dbg !54
// CHECK:STDOUT:   store i64 %t, ptr %tag, align 8, !dbg !54
// CHECK:STDOUT:   %total = getelementptr inbounds nuw { i64, i32 }, ptr %return, i32 0, i32 1, !dbg !54
// CHECK:STDOUT:   store i32 %x, ptr %total, align 4, !dbg !54
// CHECK:STDOUT:   ret void, !dbg !55
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CAdd:overload0.Box.Main.11aea39ffc693d27"(ptr %self, i32 %n) #0 !dbg !57 {
// CHECK:STDOUT:   %total = getelementptr inbounds nuw { i64, i32 }, ptr %self, i32 0, i32 1, !dbg !62
// CHECK:STDOUT:   %total1 = getelementptr inbounds nuw { i64, i32 }, ptr %self, i32 0, i32 1, !dbg !63
// CHECK:STDOUT:   %1 = load i32, ptr %total1, align 4, !dbg !63
// CHECK:STDOUT:   %2 = add i32 %1, %n, !dbg !63
// CHECK:STDOUT:   store i32 %2, ptr %total, align 4, !dbg !62
// CHECK:STDOUT:   ret void, !dbg !65
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CAdd:overload1.Box.Main.11aea39ffc693d27"(ptr %self, i1 %b) #0 !dbg !67 {
// CHECK:STDOUT:   br i1 %b, label %1, label %4, !dbg !73
// CHECK:STDOUT:
// CHECK:STDOUT: 1:                                                ; preds = %0
// CHECK:STDOUT:   %total = getelementptr inbounds nuw { i64, i32 }, ptr %self, i32 0, i32 1, !dbg !74
// CHECK:STDOUT:   %total1 = getelementptr inbounds nuw { i64, i32 }, ptr %self, i32 0, i32 1, !dbg !75
// CHECK:STDOUT:   %2 = load i32, ptr %total1, align 4, !dbg !75
// CHECK:STDOUT:   %3 = add i32 %2, 100, !dbg !75
// CHECK:STDOUT:   store i32 %3, ptr %total, align 4, !dbg !74
// CHECK:STDOUT:   br label %4, !dbg !76
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %1, %0
// CHECK:STDOUT:   ret void, !dbg !77
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Box.Main.11aea39ffc693d27(ptr %self) #0 !dbg !79 {
// CHECK:STDOUT:   %total = getelementptr inbounds nuw { i64, i32 }, ptr %self, i32 0, i32 1, !dbg !84
// CHECK:STDOUT:   %1 = load i32, ptr %total, align 4, !dbg !84
// CHECK:STDOUT:   ret i32 %1, !dbg !85
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.5a96c8ecadf3b1e3(ptr %t) #0 !dbg !88 {
// CHECK:STDOUT:   call void @"_COp.4de4e4bbd385ec07:core.SubobjectDestroy.Core"(ptr %t), !dbg !92
// CHECK:STDOUT:   ret void, !dbg !93
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !95 {
// CHECK:STDOUT:   ret void, !dbg !100
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !102 {
// CHECK:STDOUT:   ret void, !dbg !107
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.7e9df21fc3951ad1, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!8}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIFile(filename: "use.carbon", directory: "")
// CHECK:STDOUT: !8 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !7, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !9 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !13 = !{null, !12}
// CHECK:STDOUT: !14 = !DISubroutineType(types: !13)
// CHECK:STDOUT: !15 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !7, line: 6, type: !11, spFlags: DISPFlagDefinition, unit: !8)
// CHECK:STDOUT: !18 = !DILocation(line: 7, column: 3, scope: !15)
// CHECK:STDOUT: !19 = !DILocation(line: 7, column: 21, scope: !15)
// CHECK:STDOUT: !20 = !{!12, !6, !9}
// CHECK:STDOUT: !21 = !DISubroutineType(types: !20)
// CHECK:STDOUT: !23 = !DILocation(line: 8, column: 3, scope: !15)
// CHECK:STDOUT: !24 = !{null, !12, !6}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !26 = !DILocation(line: 9, column: 3, scope: !15)
// CHECK:STDOUT: !27 = !{null, !12, !12}
// CHECK:STDOUT: !28 = !DISubroutineType(types: !27)
// CHECK:STDOUT: !29 = !DILocation(line: 10, column: 10, scope: !15)
// CHECK:STDOUT: !30 = !{!6, !12}
// CHECK:STDOUT: !31 = !DISubroutineType(types: !30)
// CHECK:STDOUT: !32 = !DILocation(line: 10, column: 3, scope: !15)
// CHECK:STDOUT: !33 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f41b6832221599ef:core.SubobjectDestroy.Core", scope: null, file: !7, line: 7, type: !14, spFlags: DISPFlagDefinition, unit: !8, retainedNodes: !40)
// CHECK:STDOUT: !34 = !DILocalVariable(arg: 1, scope: !33, type: !12)
// CHECK:STDOUT: !35 = !DILocation(line: 7, column: 3, scope: !33)
// CHECK:STDOUT: !36 = !{null, !6}
// CHECK:STDOUT: !37 = !DISubroutineType(types: !36)
// CHECK:STDOUT: !38 = !{null, !9}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !40 = !{!34}
// CHECK:STDOUT: !41 = distinct !DISubprogram(name: "Op", linkageName: "_COp.4de4e4bbd385ec07:core.SubobjectDestroy.Core", scope: null, file: !7, line: 7, type: !14, spFlags: DISPFlagDefinition, unit: !8, retainedNodes: !44)
// CHECK:STDOUT: !42 = !DILocalVariable(arg: 1, scope: !41, type: !12)
// CHECK:STDOUT: !43 = !DILocation(line: 7, column: 3, scope: !41)
// CHECK:STDOUT: !44 = !{!42}
// CHECK:STDOUT: !45 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Box.Main.11aea39ffc693d27", scope: null, file: !4, line: 7, type: !21, spFlags: DISPFlagDefinition, unit: !8, retainedNodes: !56)
// CHECK:STDOUT: !46 = !DILocalVariable(arg: 1, scope: !45, type: !6)
// CHECK:STDOUT: !47 = !DILocalVariable(arg: 2, scope: !45, type: !9)
// CHECK:STDOUT: !54 = !DILocation(line: 7, column: 44, scope: !45)
// CHECK:STDOUT: !55 = !DILocation(line: 7, column: 37, scope: !45)
// CHECK:STDOUT: !56 = !{!46, !47}
// CHECK:STDOUT: !57 = distinct !DISubprogram(name: "Add", linkageName: "_CAdd:overload0.Box.Main.11aea39ffc693d27", scope: null, file: !4, line: 8, type: !25, spFlags: DISPFlagDefinition, unit: !8, retainedNodes: !66)
// CHECK:STDOUT: !58 = !DILocalVariable(arg: 1, scope: !57, type: !12)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 2, scope: !57, type: !6)
// CHECK:STDOUT: !62 = !DILocation(line: 8, column: 39, scope: !57)
// CHECK:STDOUT: !63 = !DILocation(line: 8, column: 52, scope: !57)
// CHECK:STDOUT: !65 = !DILocation(line: 8, column: 3, scope: !57)
// CHECK:STDOUT: !66 = !{!58, !59}
// CHECK:STDOUT: !67 = distinct !DISubprogram(name: "Add", linkageName: "_CAdd:overload1.Box.Main.11aea39ffc693d27", scope: null, file: !4, line: 9, type: !28, spFlags: DISPFlagDefinition, unit: !8, retainedNodes: !78)
// CHECK:STDOUT: !68 = !DILocalVariable(arg: 1, scope: !67, type: !12)
// CHECK:STDOUT: !69 = !DILocalVariable(arg: 2, scope: !67, type: !12)
// CHECK:STDOUT: !73 = !DILocation(line: 9, column: 43, scope: !67)
// CHECK:STDOUT: !74 = !DILocation(line: 9, column: 49, scope: !67)
// CHECK:STDOUT: !75 = !DILocation(line: 9, column: 62, scope: !67)
// CHECK:STDOUT: !76 = !DILocation(line: 9, column: 40, scope: !67)
// CHECK:STDOUT: !77 = !DILocation(line: 9, column: 3, scope: !67)
// CHECK:STDOUT: !78 = !{!68, !69}
// CHECK:STDOUT: !79 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Box.Main.11aea39ffc693d27", scope: null, file: !4, line: 10, type: !31, spFlags: DISPFlagDefinition, unit: !8, retainedNodes: !86)
// CHECK:STDOUT: !80 = !DILocalVariable(arg: 1, scope: !79, type: !12)
// CHECK:STDOUT: !84 = !DILocation(line: 10, column: 32, scope: !79)
// CHECK:STDOUT: !85 = !DILocation(line: 10, column: 25, scope: !79)
// CHECK:STDOUT: !86 = !{!80}
// CHECK:STDOUT: !87 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !88 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.5a96c8ecadf3b1e3", scope: null, file: !87, line: 36, type: !14, spFlags: DISPFlagDefinition, unit: !8, retainedNodes: !94)
// CHECK:STDOUT: !89 = !DILocalVariable(arg: 1, scope: !88, type: !12)
// CHECK:STDOUT: !92 = !DILocation(line: 38, column: 5, scope: !88)
// CHECK:STDOUT: !93 = !DILocation(line: 36, column: 1, scope: !88)
// CHECK:STDOUT: !94 = !{!89}
// CHECK:STDOUT: !95 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !87, line: 36, type: !37, spFlags: DISPFlagDefinition, unit: !8, retainedNodes: !101)
// CHECK:STDOUT: !96 = !DILocalVariable(arg: 1, scope: !95, type: !6)
// CHECK:STDOUT: !100 = !DILocation(line: 36, column: 1, scope: !95)
// CHECK:STDOUT: !101 = !{!96}
// CHECK:STDOUT: !102 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !87, line: 36, type: !39, spFlags: DISPFlagDefinition, unit: !8, retainedNodes: !108)
// CHECK:STDOUT: !103 = !DILocalVariable(arg: 1, scope: !102, type: !9)
// CHECK:STDOUT: !107 = !DILocation(line: 36, column: 1, scope: !102)
// CHECK:STDOUT: !108 = !{!103}
// CHECK:STDOUT:
