// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/dependent_call.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/dependent_call.carbon

// --- call_function_typed_value.carbon
library "[[@TEST_NAME]]";

fn Apply[template G: type](h: G, x: i32) -> i32 {
  return h(x);
}

fn Twice(x: i32) -> i32 {
  return 2 * x;
}

fn Use() -> i32 {
  return Apply(Twice, 4);
}

// --- call_method_of_generic_object.carbon
library "[[@TEST_NAME]]";

class V(T: type) {
  var x: T;
  var n: i32;
  fn Set[template U: type](ref self, n: U) {
    self.n = n;
  }
}

// The type of `v` and the function `Set` are not the same in each specific.
fn CallSet[T: type, template U: type](ref v: V(T), n: U) {
  v.Set(n);
}

fn Use(ref a: V(i32), ref b: V(i64), n: i32) {
  CallSet(ref a, n);
  CallSet(ref b, n);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'call_function_typed_value.carbon'
// CHECK:STDOUT: source_filename = "call_function_typed_value.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CTwice.Main(i32 %x) #0 !dbg !11 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %T.as_type.as.MulWith.impl.Op.call = mul i32 2, %x, !dbg !17
// CHECK:STDOUT:   ret i32 %T.as_type.as.MulWith.impl.Op.call, !dbg !18
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !20 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Apply.call = call i32 @_CApply.Main.50eb2843f462a993(i32 4), !dbg !23
// CHECK:STDOUT:   ret i32 %Apply.call, !dbg !24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CApply.Main.50eb2843f462a993(i32 %x) #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Twice.call = call i32 @_CTwice.Main(i32 %x), !dbg !31
// CHECK:STDOUT:   ret i32 %Twice.call, !dbg !33
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "call_function_typed_value.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{!6, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = !{!6}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = distinct !DISubprogram(name: "Twice", linkageName: "_CTwice.Main", scope: null, file: !4, line: 7, type: !8, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !19)
// CHECK:STDOUT: !12 = !DILocalVariable(arg: 1, scope: !11, type: !6)
// CHECK:STDOUT: !17 = !DILocation(line: 8, column: 10, scope: !11)
// CHECK:STDOUT: !18 = !DILocation(line: 8, column: 3, scope: !11)
// CHECK:STDOUT: !19 = !{!12}
// CHECK:STDOUT: !20 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !4, line: 11, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !23 = !DILocation(line: 12, column: 10, scope: !20)
// CHECK:STDOUT: !24 = !DILocation(line: 12, column: 3, scope: !20)
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "Apply", linkageName: "_CApply.Main.50eb2843f462a993", scope: null, file: !4, line: 3, type: !8, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !34)
// CHECK:STDOUT: !26 = !DILocalVariable(arg: 1, scope: !25, type: !6)
// CHECK:STDOUT: !31 = !DILocation(line: 4, column: 10, scope: !25)
// CHECK:STDOUT: !33 = !DILocation(line: 4, column: 3, scope: !25)
// CHECK:STDOUT: !34 = !{!26}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'call_method_of_generic_object.carbon'
// CHECK:STDOUT: source_filename = "call_method_of_generic_object.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr %a, ptr %b, i32 %n) #0 !dbg !41 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CCallSet.Main.0f3e15a21cc8e963(ptr %a, i32 %n), !dbg !51
// CHECK:STDOUT:   call void @_CCallSet.Main.a4a224ad0e73390f(ptr %b, i32 %n), !dbg !57
// CHECK:STDOUT:   ret void, !dbg !58
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CCallSet.Main.0f3e15a21cc8e963(ptr %v, i32 %n) #0 !dbg !60 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSet.V.Main.0f3e15a21cc8e963(ptr %v, i32 %n), !dbg !65
// CHECK:STDOUT:   ret void, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CCallSet.Main.a4a224ad0e73390f(ptr %v, i32 %n) #0 !dbg !69 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSet.V.Main.a4a224ad0e73390f(ptr %v, i32 %n), !dbg !74
// CHECK:STDOUT:   ret void, !dbg !76
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSet.V.Main.0f3e15a21cc8e963(ptr %self, i32 %n) #0 !dbg !78 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_9.n = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !83
// CHECK:STDOUT:   store i32 %n, ptr %.loc7_9.n, align 4, !dbg !83
// CHECK:STDOUT:   ret void, !dbg !85
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSet.V.Main.a4a224ad0e73390f(ptr %self, i32 %n) #0 !dbg !87 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_9.n = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !92
// CHECK:STDOUT:   store i32 %n, ptr %.loc7_9.n, align 4, !dbg !92
// CHECK:STDOUT:   ret void, !dbg !94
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
// CHECK:STDOUT: !35 = !DIFile(filename: "call_method_of_generic_object.carbon", directory: "")
// CHECK:STDOUT: !36 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !35, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !38 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !39 = !{null, !38, !38, !6}
// CHECK:STDOUT: !40 = !DISubroutineType(types: !39)
// CHECK:STDOUT: !41 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !35, line: 16, type: !40, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !59)
// CHECK:STDOUT: !42 = !DILocalVariable(arg: 1, scope: !41, type: !38)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 2, scope: !41, type: !38)
// CHECK:STDOUT: !44 = !DILocalVariable(arg: 3, scope: !41, type: !6)
// CHECK:STDOUT: !51 = !DILocation(line: 17, column: 3, scope: !41)
// CHECK:STDOUT: !52 = !{null, !38, !6}
// CHECK:STDOUT: !53 = !DISubroutineType(types: !52)
// CHECK:STDOUT: !57 = !DILocation(line: 18, column: 3, scope: !41)
// CHECK:STDOUT: !58 = !DILocation(line: 16, column: 1, scope: !41)
// CHECK:STDOUT: !59 = !{!42, !43, !44}
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "CallSet", linkageName: "_CCallSet.Main.0f3e15a21cc8e963", scope: null, file: !35, line: 12, type: !53, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !68)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !38)
// CHECK:STDOUT: !62 = !DILocalVariable(arg: 2, scope: !60, type: !6)
// CHECK:STDOUT: !65 = !DILocation(line: 13, column: 3, scope: !60)
// CHECK:STDOUT: !67 = !DILocation(line: 12, column: 1, scope: !60)
// CHECK:STDOUT: !68 = !{!61, !62}
// CHECK:STDOUT: !69 = distinct !DISubprogram(name: "CallSet", linkageName: "_CCallSet.Main.a4a224ad0e73390f", scope: null, file: !35, line: 12, type: !53, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !77)
// CHECK:STDOUT: !70 = !DILocalVariable(arg: 1, scope: !69, type: !38)
// CHECK:STDOUT: !71 = !DILocalVariable(arg: 2, scope: !69, type: !6)
// CHECK:STDOUT: !74 = !DILocation(line: 13, column: 3, scope: !69)
// CHECK:STDOUT: !76 = !DILocation(line: 12, column: 1, scope: !69)
// CHECK:STDOUT: !77 = !{!70, !71}
// CHECK:STDOUT: !78 = distinct !DISubprogram(name: "Set", linkageName: "_CSet.V.Main.0f3e15a21cc8e963", scope: null, file: !35, line: 6, type: !53, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !86)
// CHECK:STDOUT: !79 = !DILocalVariable(arg: 1, scope: !78, type: !38)
// CHECK:STDOUT: !80 = !DILocalVariable(arg: 2, scope: !78, type: !6)
// CHECK:STDOUT: !83 = !DILocation(line: 7, column: 5, scope: !78)
// CHECK:STDOUT: !85 = !DILocation(line: 6, column: 3, scope: !78)
// CHECK:STDOUT: !86 = !{!79, !80}
// CHECK:STDOUT: !87 = distinct !DISubprogram(name: "Set", linkageName: "_CSet.V.Main.a4a224ad0e73390f", scope: null, file: !35, line: 6, type: !53, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !95)
// CHECK:STDOUT: !88 = !DILocalVariable(arg: 1, scope: !87, type: !38)
// CHECK:STDOUT: !89 = !DILocalVariable(arg: 2, scope: !87, type: !6)
// CHECK:STDOUT: !92 = !DILocation(line: 7, column: 5, scope: !87)
// CHECK:STDOUT: !94 = !DILocation(line: 6, column: 3, scope: !87)
// CHECK:STDOUT: !95 = !{!88, !89}
// CHECK:STDOUT:
