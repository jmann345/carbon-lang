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
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !13 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca { i64, i32 }, align 8, !dbg !16
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !16
// CHECK:STDOUT:   call void @_CMake.Box.Main.11aea39ffc693d27(ptr %b.var, i32 1, i64 0), !dbg !17
// CHECK:STDOUT:   call void @"_CAdd:overload0.Box.Main.11aea39ffc693d27"(ptr %b.var, i32 1), !dbg !21
// CHECK:STDOUT:   call void @"_CAdd:overload1.Box.Main.11aea39ffc693d27"(ptr %b.var, i1 true), !dbg !24
// CHECK:STDOUT:   %Box.Get.call = call i32 @_CGet.Box.Main.11aea39ffc693d27(ptr %b.var), !dbg !27
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5a96c8ecadf3b1e3(ptr %b.var), !dbg !16
// CHECK:STDOUT:   ret i32 %Box.Get.call, !dbg !30
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f41b6832221599ef:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !31 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_3.1.total = getelementptr inbounds nuw { i64, i32 }, ptr %self, i32 0, i32 1, !dbg !33
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc14_3.1.total), !dbg !33
// CHECK:STDOUT:   %.loc14_3.4.tag = getelementptr inbounds nuw { i64, i32 }, ptr %self, i32 0, i32 0, !dbg !33
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %.loc14_3.4.tag), !dbg !33
// CHECK:STDOUT:   ret void, !dbg !33
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.4de4e4bbd385ec07:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_3.1.total = getelementptr inbounds nuw { i64, i32 }, ptr %self, i32 0, i32 1, !dbg !41
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc14_3.1.total), !dbg !41
// CHECK:STDOUT:   %.loc14_3.4.tag = getelementptr inbounds nuw { i64, i32 }, ptr %self, i32 0, i32 0, !dbg !41
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %.loc14_3.4.tag), !dbg !41
// CHECK:STDOUT:   ret void, !dbg !41
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake.Box.Main.11aea39ffc693d27(ptr sret({ i64, i32 }) %return, i32 %x, i64 %t) #0 !dbg !43 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_65.2.tag = getelementptr inbounds nuw { i64, i32 }, ptr %return, i32 0, i32 0, !dbg !52
// CHECK:STDOUT:   store i64 %t, ptr %.loc7_65.2.tag, align 8, !dbg !52
// CHECK:STDOUT:   %.loc7_65.4.total = getelementptr inbounds nuw { i64, i32 }, ptr %return, i32 0, i32 1, !dbg !52
// CHECK:STDOUT:   store i32 %x, ptr %.loc7_65.4.total, align 4, !dbg !52
// CHECK:STDOUT:   ret void, !dbg !53
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CAdd:overload0.Box.Main.11aea39ffc693d27"(ptr %self, i32 %n) #0 !dbg !55 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_43.total = getelementptr inbounds nuw { i64, i32 }, ptr %self, i32 0, i32 1, !dbg !60
// CHECK:STDOUT:   %.loc8_56.1.total = getelementptr inbounds nuw { i64, i32 }, ptr %self, i32 0, i32 1, !dbg !61
// CHECK:STDOUT:   %.loc8_56.2 = load i32, ptr %.loc8_56.1.total, align 4, !dbg !61
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc8_56.2, %n, !dbg !61
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %.loc8_43.total, align 4, !dbg !60
// CHECK:STDOUT:   ret void, !dbg !63
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CAdd:overload1.Box.Main.11aea39ffc693d27"(ptr %self, i1 %b) #0 !dbg !65 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   br i1 %b, label %if.then, label %if.else, !dbg !71
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   %.loc9_53.total = getelementptr inbounds nuw { i64, i32 }, ptr %self, i32 0, i32 1, !dbg !72
// CHECK:STDOUT:   %.loc9_66.1.total = getelementptr inbounds nuw { i64, i32 }, ptr %self, i32 0, i32 1, !dbg !73
// CHECK:STDOUT:   %.loc9_66.2 = load i32, ptr %.loc9_66.1.total, align 4, !dbg !73
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc9_66.2, 100, !dbg !73
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %.loc9_53.total, align 4, !dbg !72
// CHECK:STDOUT:   br label %if.else, !dbg !74
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %if.then, %entry
// CHECK:STDOUT:   ret void, !dbg !75
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Box.Main.11aea39ffc693d27(ptr %self) #0 !dbg !77 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_36.1.total = getelementptr inbounds nuw { i64, i32 }, ptr %self, i32 0, i32 1, !dbg !82
// CHECK:STDOUT:   %.loc10_36.2 = load i32, ptr %.loc10_36.1.total, align 4, !dbg !82
// CHECK:STDOUT:   ret i32 %.loc10_36.2, !dbg !83
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.5a96c8ecadf3b1e3(ptr %t) #0 !dbg !86 {
// CHECK:STDOUT:   call void @"_COp.4de4e4bbd385ec07:core.SubobjectDestroy.Core"(ptr %t), !dbg !90
// CHECK:STDOUT:   ret void, !dbg !91
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !93 {
// CHECK:STDOUT:   ret void, !dbg !98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !100 {
// CHECK:STDOUT:   ret void, !dbg !105
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.7e9df21fc3951ad1, { 1, 0 }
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
// CHECK:STDOUT: !10 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !11 = !{null, !10}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !4, line: 13, type: !9, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !16 = !DILocation(line: 14, column: 3, scope: !13)
// CHECK:STDOUT: !17 = !DILocation(line: 14, column: 21, scope: !13)
// CHECK:STDOUT: !18 = !{!10, !6, !7}
// CHECK:STDOUT: !19 = !DISubroutineType(types: !18)
// CHECK:STDOUT: !21 = !DILocation(line: 15, column: 3, scope: !13)
// CHECK:STDOUT: !22 = !{null, !10, !6}
// CHECK:STDOUT: !23 = !DISubroutineType(types: !22)
// CHECK:STDOUT: !24 = !DILocation(line: 16, column: 3, scope: !13)
// CHECK:STDOUT: !25 = !{null, !10, !10}
// CHECK:STDOUT: !26 = !DISubroutineType(types: !25)
// CHECK:STDOUT: !27 = !DILocation(line: 17, column: 10, scope: !13)
// CHECK:STDOUT: !28 = !{!6, !10}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !30 = !DILocation(line: 17, column: 3, scope: !13)
// CHECK:STDOUT: !31 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f41b6832221599ef:core.SubobjectDestroy.Core", scope: null, file: !4, line: 14, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !38)
// CHECK:STDOUT: !32 = !DILocalVariable(arg: 1, scope: !31, type: !10)
// CHECK:STDOUT: !33 = !DILocation(line: 14, column: 3, scope: !31)
// CHECK:STDOUT: !34 = !{null, !6}
// CHECK:STDOUT: !35 = !DISubroutineType(types: !34)
// CHECK:STDOUT: !36 = !{null, !7}
// CHECK:STDOUT: !37 = !DISubroutineType(types: !36)
// CHECK:STDOUT: !38 = !{!32}
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "Op", linkageName: "_COp.4de4e4bbd385ec07:core.SubobjectDestroy.Core", scope: null, file: !4, line: 14, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !42)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !10)
// CHECK:STDOUT: !41 = !DILocation(line: 14, column: 3, scope: !39)
// CHECK:STDOUT: !42 = !{!40}
// CHECK:STDOUT: !43 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Box.Main.11aea39ffc693d27", scope: null, file: !4, line: 7, type: !19, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !54)
// CHECK:STDOUT: !44 = !DILocalVariable(arg: 1, scope: !43, type: !6)
// CHECK:STDOUT: !45 = !DILocalVariable(arg: 2, scope: !43, type: !7)
// CHECK:STDOUT: !52 = !DILocation(line: 7, column: 44, scope: !43)
// CHECK:STDOUT: !53 = !DILocation(line: 7, column: 37, scope: !43)
// CHECK:STDOUT: !54 = !{!44, !45}
// CHECK:STDOUT: !55 = distinct !DISubprogram(name: "Add", linkageName: "_CAdd:overload0.Box.Main.11aea39ffc693d27", scope: null, file: !4, line: 8, type: !23, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !64)
// CHECK:STDOUT: !56 = !DILocalVariable(arg: 1, scope: !55, type: !10)
// CHECK:STDOUT: !57 = !DILocalVariable(arg: 2, scope: !55, type: !6)
// CHECK:STDOUT: !60 = !DILocation(line: 8, column: 39, scope: !55)
// CHECK:STDOUT: !61 = !DILocation(line: 8, column: 52, scope: !55)
// CHECK:STDOUT: !63 = !DILocation(line: 8, column: 3, scope: !55)
// CHECK:STDOUT: !64 = !{!56, !57}
// CHECK:STDOUT: !65 = distinct !DISubprogram(name: "Add", linkageName: "_CAdd:overload1.Box.Main.11aea39ffc693d27", scope: null, file: !4, line: 9, type: !26, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !76)
// CHECK:STDOUT: !66 = !DILocalVariable(arg: 1, scope: !65, type: !10)
// CHECK:STDOUT: !67 = !DILocalVariable(arg: 2, scope: !65, type: !10)
// CHECK:STDOUT: !71 = !DILocation(line: 9, column: 43, scope: !65)
// CHECK:STDOUT: !72 = !DILocation(line: 9, column: 49, scope: !65)
// CHECK:STDOUT: !73 = !DILocation(line: 9, column: 62, scope: !65)
// CHECK:STDOUT: !74 = !DILocation(line: 9, column: 40, scope: !65)
// CHECK:STDOUT: !75 = !DILocation(line: 9, column: 3, scope: !65)
// CHECK:STDOUT: !76 = !{!66, !67}
// CHECK:STDOUT: !77 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Box.Main.11aea39ffc693d27", scope: null, file: !4, line: 10, type: !29, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !84)
// CHECK:STDOUT: !78 = !DILocalVariable(arg: 1, scope: !77, type: !10)
// CHECK:STDOUT: !82 = !DILocation(line: 10, column: 32, scope: !77)
// CHECK:STDOUT: !83 = !DILocation(line: 10, column: 25, scope: !77)
// CHECK:STDOUT: !84 = !{!78}
// CHECK:STDOUT: !85 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !86 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.5a96c8ecadf3b1e3", scope: null, file: !85, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !92)
// CHECK:STDOUT: !87 = !DILocalVariable(arg: 1, scope: !86, type: !10)
// CHECK:STDOUT: !90 = !DILocation(line: 38, column: 5, scope: !86)
// CHECK:STDOUT: !91 = !DILocation(line: 36, column: 1, scope: !86)
// CHECK:STDOUT: !92 = !{!87}
// CHECK:STDOUT: !93 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !85, line: 36, type: !35, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !99)
// CHECK:STDOUT: !94 = !DILocalVariable(arg: 1, scope: !93, type: !6)
// CHECK:STDOUT: !98 = !DILocation(line: 36, column: 1, scope: !93)
// CHECK:STDOUT: !99 = !{!94}
// CHECK:STDOUT: !100 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !85, line: 36, type: !37, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !106)
// CHECK:STDOUT: !101 = !DILocalVariable(arg: 1, scope: !100, type: !7)
// CHECK:STDOUT: !105 = !DILocation(line: 36, column: 1, scope: !100)
// CHECK:STDOUT: !106 = !{!101}
// CHECK:STDOUT:
