// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/variadics/expansion_if.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/variadics/expansion_if.carbon

// --- first.carbon
library "[[@TEST_NAME]]";

fn Consume(x: i64);

fn First(... each b: bool) -> i64 {
  ... if (each b) {
    return 1;
  } else {
    Consume(0);
  }
  return 0;
}

fn Call() -> i64 {
  return First(false, true, false);
}

// --- min.carbon
library "[[@TEST_NAME]]";

fn Less(a: i64, b: i64) -> bool = "int.less";

fn Min(first: i64, ... each next: i64) -> i64 {
  var result: i64 = first;
  ... if (Less(each next, result)) {
    result = each next;
  }
  return result;
}

fn Call() -> i64 {
  return Min(3, 1, 2);
}

// --- padded_element.carbon
library "[[@TEST_NAME]]";

fn Consume(x: i64);

fn Each(... each x: {.a: i64, .b: bool}) {
  ... if (each x.b) {
    Consume(each x.a);
  }
}

fn Call(y: {.a: i64, .b: bool}) {
  Each(y, y);
}

fn CallConstants() {
  Each({.a = 1, .b = true}, {.a = 2, .b = false});
}

// --- aggregate_constants.carbon
library "[[@TEST_NAME]]";

fn Consume(x: i64);

fn Less(a: i64, b: i64) -> bool = "int.less";

interface Get {
  fn Value(self: Self) -> i64;
}

impl (i64, i64) as Get {
  fn Value(self: Self) -> i64 { return self.1; }
}

impl {.a: i64, .b: bool} as Get {
  fn Value(self: Self) -> i64 { return self.a; }
}

fn Each[... each T: Get](... each x: each T) {
  ... if (Less(0, each x.Value())) {
    Consume(each x.Value());
  }
}

fn Call() {
  Each((1 as i64, 2 as i64), {.a = 3 as i64, .b = true});
}

// --- and_condition.carbon
library "[[@TEST_NAME]]";

fn Consume(x: i64);

fn Small(x: i64) -> bool;

fn Odd(x: i64) -> bool;

fn Each(... each x: i64) {
  ... if (Small(each x) and Odd(each x)) {
    Consume(each x);
  }
}

fn Call() {
  Each(1, 2);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'first.carbon'
// CHECK:STDOUT: source_filename = "first.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @.3e0.loc15_16.3 = internal constant [3 x i1] [i1 false, i1 true, i1 false]
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CConsume.Main(i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main() #0 !dbg !41 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %First.call = call i64 @_CFirst.Main.935b24abbbc86de3(ptr @.3e0.loc15_16.3), !dbg !45
// CHECK:STDOUT:   ret i64 %First.call, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CFirst.Main.935b24abbbc86de3(ptr %b) #0 !dbg !50 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_11.2.pack.elem = getelementptr inbounds [3 x i1], ptr %b, i32 0, i32 0, !dbg !56
// CHECK:STDOUT:   %.loc6_11.2.pack.elem.load = load i8, ptr %.loc6_11.2.pack.elem, align 1, !dbg !56
// CHECK:STDOUT:   %.loc6_11.2 = trunc i8 %.loc6_11.2.pack.elem.load to i1, !dbg !56
// CHECK:STDOUT:   br i1 %.loc6_11.2, label %if.then, label %if.else, !dbg !57
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   ret i64 1, !dbg !58
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CConsume.Main(i64 0), !dbg !59
// CHECK:STDOUT:   br label %if.done, !dbg !60
// CHECK:STDOUT:
// CHECK:STDOUT: if.done:                                          ; preds = %if.else
// CHECK:STDOUT:   br label %pack.next, !dbg !55
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next:                                        ; preds = %if.done
// CHECK:STDOUT:   %.loc6_11.2.pack.elem2 = getelementptr inbounds [3 x i1], ptr %b, i32 0, i32 1, !dbg !56
// CHECK:STDOUT:   %.loc6_11.2.pack.elem.load3 = load i8, ptr %.loc6_11.2.pack.elem2, align 1, !dbg !56
// CHECK:STDOUT:   %.loc6_11.24 = trunc i8 %.loc6_11.2.pack.elem.load3 to i1, !dbg !56
// CHECK:STDOUT:   br i1 %.loc6_11.24, label %if.then5, label %if.else6, !dbg !57
// CHECK:STDOUT:
// CHECK:STDOUT: if.then5:                                         ; preds = %pack.next
// CHECK:STDOUT:   ret i64 1, !dbg !58
// CHECK:STDOUT:
// CHECK:STDOUT: if.else6:                                         ; preds = %pack.next
// CHECK:STDOUT:   call void @_CConsume.Main(i64 0), !dbg !59
// CHECK:STDOUT:   br label %if.done7, !dbg !60
// CHECK:STDOUT:
// CHECK:STDOUT: if.done7:                                         ; preds = %if.else6
// CHECK:STDOUT:   br label %pack.next1, !dbg !55
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next1:                                       ; preds = %if.done7
// CHECK:STDOUT:   %.loc6_11.2.pack.elem9 = getelementptr inbounds [3 x i1], ptr %b, i32 0, i32 2, !dbg !56
// CHECK:STDOUT:   %.loc6_11.2.pack.elem.load10 = load i8, ptr %.loc6_11.2.pack.elem9, align 1, !dbg !56
// CHECK:STDOUT:   %.loc6_11.211 = trunc i8 %.loc6_11.2.pack.elem.load10 to i1, !dbg !56
// CHECK:STDOUT:   br i1 %.loc6_11.211, label %if.then12, label %if.else13, !dbg !57
// CHECK:STDOUT:
// CHECK:STDOUT: if.then12:                                        ; preds = %pack.next1
// CHECK:STDOUT:   ret i64 1, !dbg !58
// CHECK:STDOUT:
// CHECK:STDOUT: if.else13:                                        ; preds = %pack.next1
// CHECK:STDOUT:   call void @_CConsume.Main(i64 0), !dbg !59
// CHECK:STDOUT:   br label %if.done14, !dbg !60
// CHECK:STDOUT:
// CHECK:STDOUT: if.done14:                                        ; preds = %if.else13
// CHECK:STDOUT:   br label %pack.next8, !dbg !55
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next8:                                       ; preds = %if.done14
// CHECK:STDOUT:   ret i64 0, !dbg !61
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!35}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !34 = !DIFile(filename: "first.carbon", directory: "")
// CHECK:STDOUT: !35 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !34, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !36 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !39 = !{!36}
// CHECK:STDOUT: !40 = !DISubroutineType(types: !39)
// CHECK:STDOUT: !41 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !34, line: 14, type: !40, spFlags: DISPFlagDefinition, unit: !35)
// CHECK:STDOUT: !45 = !DILocation(line: 15, column: 10, scope: !41)
// CHECK:STDOUT: !46 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !47 = !{!36, !46}
// CHECK:STDOUT: !48 = !DISubroutineType(types: !47)
// CHECK:STDOUT: !49 = !DILocation(line: 15, column: 3, scope: !41)
// CHECK:STDOUT: !50 = distinct !DISubprogram(name: "First", linkageName: "_CFirst.Main.935b24abbbc86de3", scope: null, file: !34, line: 5, type: !48, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !62)
// CHECK:STDOUT: !51 = !DILocalVariable(arg: 1, scope: !50, type: !46)
// CHECK:STDOUT: !55 = !DILocation(line: 6, column: 3, scope: !50)
// CHECK:STDOUT: !56 = !DILocation(line: 6, column: 11, scope: !50)
// CHECK:STDOUT: !57 = !DILocation(line: 6, column: 10, scope: !50)
// CHECK:STDOUT: !58 = !DILocation(line: 7, column: 5, scope: !50)
// CHECK:STDOUT: !59 = !DILocation(line: 9, column: 5, scope: !50)
// CHECK:STDOUT: !60 = !DILocation(line: 6, column: 7, scope: !50)
// CHECK:STDOUT: !61 = !DILocation(line: 11, column: 3, scope: !50)
// CHECK:STDOUT: !62 = !{!51}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'min.carbon'
// CHECK:STDOUT: source_filename = "min.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @.9c2.loc14_17.5 = internal constant [2 x i64] [i64 1, i64 2]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main() #0 !dbg !65 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Min.call = call i64 @_CMin.Main.91a8a89714fbc21c(i64 3, ptr @.9c2.loc14_17.5), !dbg !69
// CHECK:STDOUT:   ret i64 %Min.call, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CMin.Main.91a8a89714fbc21c(i64 %first, ptr %next) #0 !dbg !73 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %result.var = alloca i64, align 8, !dbg !80
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %result.var), !dbg !80
// CHECK:STDOUT:   store i64 %first, ptr %result.var, align 8, !dbg !80
// CHECK:STDOUT:   %.loc7_16.2.pack.elem = getelementptr inbounds [2 x i64], ptr %next, i32 0, i32 0, !dbg !84
// CHECK:STDOUT:   %.loc7_16.2.pack.elem.load = load i64, ptr %.loc7_16.2.pack.elem, align 8, !dbg !84
// CHECK:STDOUT:   %.loc7_27 = load i64, ptr %result.var, align 8, !dbg !85
// CHECK:STDOUT:   %Less.call = icmp slt i64 %.loc7_16.2.pack.elem.load, %.loc7_27, !dbg !86
// CHECK:STDOUT:   br i1 %Less.call, label %if.then, label %if.else, !dbg !87
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   %.loc8_14.2.pack.elem = getelementptr inbounds [2 x i64], ptr %next, i32 0, i32 0, !dbg !89
// CHECK:STDOUT:   %.loc8_14.2.pack.elem.load = load i64, ptr %.loc8_14.2.pack.elem, align 8, !dbg !89
// CHECK:STDOUT:   store i64 %.loc8_14.2.pack.elem.load, ptr %result.var, align 8, !dbg !88
// CHECK:STDOUT:   br label %if.else, !dbg !90
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %if.then, %entry
// CHECK:STDOUT:   br label %pack.next, !dbg !83
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next:                                        ; preds = %if.else
// CHECK:STDOUT:   %.loc7_16.2.pack.elem2 = getelementptr inbounds [2 x i64], ptr %next, i32 0, i32 1, !dbg !84
// CHECK:STDOUT:   %.loc7_16.2.pack.elem.load3 = load i64, ptr %.loc7_16.2.pack.elem2, align 8, !dbg !84
// CHECK:STDOUT:   %.loc7_274 = load i64, ptr %result.var, align 8, !dbg !85
// CHECK:STDOUT:   %Less.call5 = icmp slt i64 %.loc7_16.2.pack.elem.load3, %.loc7_274, !dbg !86
// CHECK:STDOUT:   br i1 %Less.call5, label %if.then6, label %if.else7, !dbg !87
// CHECK:STDOUT:
// CHECK:STDOUT: if.then6:                                         ; preds = %pack.next
// CHECK:STDOUT:   %.loc8_14.2.pack.elem8 = getelementptr inbounds [2 x i64], ptr %next, i32 0, i32 1, !dbg !89
// CHECK:STDOUT:   %.loc8_14.2.pack.elem.load9 = load i64, ptr %.loc8_14.2.pack.elem8, align 8, !dbg !89
// CHECK:STDOUT:   store i64 %.loc8_14.2.pack.elem.load9, ptr %result.var, align 8, !dbg !88
// CHECK:STDOUT:   br label %if.else7, !dbg !90
// CHECK:STDOUT:
// CHECK:STDOUT: if.else7:                                         ; preds = %if.then6, %pack.next
// CHECK:STDOUT:   br label %pack.next1, !dbg !83
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next1:                                       ; preds = %if.else7
// CHECK:STDOUT:   %.loc10 = load i64, ptr %result.var, align 8, !dbg !91
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %result.var), !dbg !80
// CHECK:STDOUT:   ret i64 %.loc10, !dbg !92
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !94 {
// CHECK:STDOUT:   ret void, !dbg !99
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!64}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !26 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !36 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !37 = !{null, !36}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !39 = !{!36}
// CHECK:STDOUT: !40 = !DISubroutineType(types: !39)
// CHECK:STDOUT: !46 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !63 = !DIFile(filename: "min.carbon", directory: "")
// CHECK:STDOUT: !64 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !63, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !65 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !63, line: 13, type: !40, spFlags: DISPFlagDefinition, unit: !64)
// CHECK:STDOUT: !69 = !DILocation(line: 14, column: 10, scope: !65)
// CHECK:STDOUT: !70 = !{!36, !36, !46}
// CHECK:STDOUT: !71 = !DISubroutineType(types: !70)
// CHECK:STDOUT: !72 = !DILocation(line: 14, column: 3, scope: !65)
// CHECK:STDOUT: !73 = distinct !DISubprogram(name: "Min", linkageName: "_CMin.Main.91a8a89714fbc21c", scope: null, file: !63, line: 5, type: !71, spFlags: DISPFlagDefinition, unit: !64, retainedNodes: !93)
// CHECK:STDOUT: !74 = !DILocalVariable(arg: 1, scope: !73, type: !36)
// CHECK:STDOUT: !75 = !DILocalVariable(arg: 2, scope: !73, type: !46)
// CHECK:STDOUT: !80 = !DILocation(line: 6, column: 3, scope: !73)
// CHECK:STDOUT: !83 = !DILocation(line: 7, column: 3, scope: !73)
// CHECK:STDOUT: !84 = !DILocation(line: 7, column: 16, scope: !73)
// CHECK:STDOUT: !85 = !DILocation(line: 7, column: 27, scope: !73)
// CHECK:STDOUT: !86 = !DILocation(line: 7, column: 11, scope: !73)
// CHECK:STDOUT: !87 = !DILocation(line: 7, column: 10, scope: !73)
// CHECK:STDOUT: !88 = !DILocation(line: 8, column: 5, scope: !73)
// CHECK:STDOUT: !89 = !DILocation(line: 8, column: 14, scope: !73)
// CHECK:STDOUT: !90 = !DILocation(line: 7, column: 7, scope: !73)
// CHECK:STDOUT: !91 = !DILocation(line: 10, column: 10, scope: !73)
// CHECK:STDOUT: !92 = !DILocation(line: 10, column: 3, scope: !73)
// CHECK:STDOUT: !93 = !{!74, !75}
// CHECK:STDOUT: !94 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !26, line: 32, type: !38, spFlags: DISPFlagDefinition, unit: !64, retainedNodes: !100)
// CHECK:STDOUT: !95 = !DILocalVariable(arg: 1, scope: !94, type: !36)
// CHECK:STDOUT: !99 = !DILocation(line: 32, column: 1, scope: !94)
// CHECK:STDOUT: !100 = !{!95}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'padded_element.carbon'
// CHECK:STDOUT: source_filename = "padded_element.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @struct.efc.loc16_26.7 = internal constant <{ i64, i1 }> <{ i64 1, i1 true }>
// CHECK:STDOUT: @struct.3a2.loc16_26.7 = internal constant <{ i64, i1 }> <{ i64 2, i1 false }>
// CHECK:STDOUT: @.131.loc16_26.7 = internal constant [2 x ptr] [ptr @struct.efc.loc16_26.7, ptr @struct.3a2.loc16_26.7]
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CConsume.Main(i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr %y) #0 !dbg !107 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_8.2.pack = alloca [2 x ptr], align 8, !dbg !110
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc12_8.2.pack), !dbg !110
// CHECK:STDOUT:   %.loc12_8.2.pack.elem = getelementptr inbounds [2 x ptr], ptr %.loc12_8.2.pack, i32 0, i32 0, !dbg !110
// CHECK:STDOUT:   store ptr %y, ptr %.loc12_8.2.pack.elem, align 8, !dbg !110
// CHECK:STDOUT:   %.loc12_8.2.pack.elem1 = getelementptr inbounds [2 x ptr], ptr %.loc12_8.2.pack, i32 0, i32 1, !dbg !110
// CHECK:STDOUT:   store ptr %y, ptr %.loc12_8.2.pack.elem1, align 8, !dbg !110
// CHECK:STDOUT:   call void @_CEach.Main.91a8a89714fbc21c(ptr %.loc12_8.2.pack), !dbg !112
// CHECK:STDOUT:   ret void, !dbg !113
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallConstants.Main() #0 !dbg !115 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CEach.Main.91a8a89714fbc21c(ptr @.131.loc16_26.7), !dbg !117
// CHECK:STDOUT:   ret void, !dbg !118
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CEach.Main.91a8a89714fbc21c(ptr %x) #0 !dbg !119 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_11.2.pack.elem = getelementptr inbounds [2 x ptr], ptr %x, i32 0, i32 0, !dbg !123
// CHECK:STDOUT:   %.loc6_11.2.pack.elem.load = load ptr, ptr %.loc6_11.2.pack.elem, align 8, !dbg !123
// CHECK:STDOUT:   %.loc6_17.b = getelementptr inbounds nuw <{ i64, i1 }>, ptr %.loc6_11.2.pack.elem.load, i32 0, i32 1, !dbg !123
// CHECK:STDOUT:   %.loc6_17.b.load = load i8, ptr %.loc6_17.b, align 1, !dbg !123
// CHECK:STDOUT:   %.loc6_17 = trunc i8 %.loc6_17.b.load to i1, !dbg !123
// CHECK:STDOUT:   br i1 %.loc6_17, label %if.then, label %if.else, !dbg !124
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   %.loc7_13.2.pack.elem = getelementptr inbounds [2 x ptr], ptr %x, i32 0, i32 0, !dbg !125
// CHECK:STDOUT:   %.loc7_13.2.pack.elem.load = load ptr, ptr %.loc7_13.2.pack.elem, align 8, !dbg !125
// CHECK:STDOUT:   %.loc7_19.a = getelementptr inbounds nuw <{ i64, i1 }>, ptr %.loc7_13.2.pack.elem.load, i32 0, i32 0, !dbg !125
// CHECK:STDOUT:   %.loc7_19.a.load = load i64, ptr %.loc7_19.a, align 8, !dbg !125
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %.loc7_19.a.load), !dbg !126
// CHECK:STDOUT:   br label %if.else, !dbg !127
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %if.then, %entry
// CHECK:STDOUT:   br label %pack.next, !dbg !122
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next:                                        ; preds = %if.else
// CHECK:STDOUT:   %.loc6_11.2.pack.elem2 = getelementptr inbounds [2 x ptr], ptr %x, i32 0, i32 1, !dbg !123
// CHECK:STDOUT:   %.loc6_11.2.pack.elem.load3 = load ptr, ptr %.loc6_11.2.pack.elem2, align 8, !dbg !123
// CHECK:STDOUT:   %.loc6_17.b4 = getelementptr inbounds nuw <{ i64, i1 }>, ptr %.loc6_11.2.pack.elem.load3, i32 0, i32 1, !dbg !123
// CHECK:STDOUT:   %.loc6_17.b.load5 = load i8, ptr %.loc6_17.b4, align 1, !dbg !123
// CHECK:STDOUT:   %.loc6_176 = trunc i8 %.loc6_17.b.load5 to i1, !dbg !123
// CHECK:STDOUT:   br i1 %.loc6_176, label %if.then7, label %if.else8, !dbg !124
// CHECK:STDOUT:
// CHECK:STDOUT: if.then7:                                         ; preds = %pack.next
// CHECK:STDOUT:   %.loc7_13.2.pack.elem9 = getelementptr inbounds [2 x ptr], ptr %x, i32 0, i32 1, !dbg !125
// CHECK:STDOUT:   %.loc7_13.2.pack.elem.load10 = load ptr, ptr %.loc7_13.2.pack.elem9, align 8, !dbg !125
// CHECK:STDOUT:   %.loc7_19.a11 = getelementptr inbounds nuw <{ i64, i1 }>, ptr %.loc7_13.2.pack.elem.load10, i32 0, i32 0, !dbg !125
// CHECK:STDOUT:   %.loc7_19.a.load12 = load i64, ptr %.loc7_19.a11, align 8, !dbg !125
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %.loc7_19.a.load12), !dbg !126
// CHECK:STDOUT:   br label %if.else8, !dbg !127
// CHECK:STDOUT:
// CHECK:STDOUT: if.else8:                                         ; preds = %if.then7, %pack.next
// CHECK:STDOUT:   br label %pack.next1, !dbg !122
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next1:                                       ; preds = %if.else8
// CHECK:STDOUT:   ret void, !dbg !128
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CEach.Main.91a8a89714fbc21c, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!102}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !46 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !101 = !DIFile(filename: "padded_element.carbon", directory: "")
// CHECK:STDOUT: !102 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !101, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !103 = !{null, !46}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !105 = !{null}
// CHECK:STDOUT: !106 = !DISubroutineType(types: !105)
// CHECK:STDOUT: !107 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !101, line: 11, type: !104, spFlags: DISPFlagDefinition, unit: !102, retainedNodes: !114)
// CHECK:STDOUT: !108 = !DILocalVariable(arg: 1, scope: !107, type: !46)
// CHECK:STDOUT: !110 = !DILocation(line: 12, column: 8, scope: !107)
// CHECK:STDOUT: !112 = !DILocation(line: 12, column: 3, scope: !107)
// CHECK:STDOUT: !113 = !DILocation(line: 11, column: 1, scope: !107)
// CHECK:STDOUT: !114 = !{!108}
// CHECK:STDOUT: !115 = distinct !DISubprogram(name: "CallConstants", linkageName: "_CCallConstants.Main", scope: null, file: !101, line: 15, type: !106, spFlags: DISPFlagDefinition, unit: !102)
// CHECK:STDOUT: !117 = !DILocation(line: 16, column: 3, scope: !115)
// CHECK:STDOUT: !118 = !DILocation(line: 15, column: 1, scope: !115)
// CHECK:STDOUT: !119 = distinct !DISubprogram(name: "Each", linkageName: "_CEach.Main.91a8a89714fbc21c", scope: null, file: !101, line: 5, type: !104, spFlags: DISPFlagDefinition, unit: !102, retainedNodes: !129)
// CHECK:STDOUT: !120 = !DILocalVariable(arg: 1, scope: !119, type: !46)
// CHECK:STDOUT: !122 = !DILocation(line: 6, column: 3, scope: !119)
// CHECK:STDOUT: !123 = !DILocation(line: 6, column: 11, scope: !119)
// CHECK:STDOUT: !124 = !DILocation(line: 6, column: 10, scope: !119)
// CHECK:STDOUT: !125 = !DILocation(line: 7, column: 13, scope: !119)
// CHECK:STDOUT: !126 = !DILocation(line: 7, column: 5, scope: !119)
// CHECK:STDOUT: !127 = !DILocation(line: 6, column: 7, scope: !119)
// CHECK:STDOUT: !128 = !DILocation(line: 5, column: 1, scope: !119)
// CHECK:STDOUT: !129 = !{!120}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'aggregate_constants.carbon'
// CHECK:STDOUT: source_filename = "aggregate_constants.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @tuple.0c8.loc26_27.6 = internal constant { i64, i64 } { i64 1, i64 2 }
// CHECK:STDOUT: @struct.loc26_27.6 = internal constant <{ i64, i1 }> <{ i64 3, i1 true }>
// CHECK:STDOUT: @.9279.loc26_27.6 = internal constant { ptr, ptr } { ptr @tuple.0c8.loc26_27.6, ptr @struct.loc26_27.6 }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CConsume.Main(i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CValue.fc15717ff86e8f89:Get.Main"(ptr %self) #0 !dbg !132 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i64, i64 }, ptr %self, i32 0, i32 1, !dbg !137
// CHECK:STDOUT:   %tuple.elem1.tuple.elem.load = load i64, ptr %tuple.elem1.tuple.elem, align 8, !dbg !137
// CHECK:STDOUT:   ret i64 %tuple.elem1.tuple.elem.load, !dbg !138
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CValue.5b5ec200a94d7087:Get.Main"(ptr %self) #0 !dbg !140 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_44.a = getelementptr inbounds nuw <{ i64, i1 }>, ptr %self, i32 0, i32 0, !dbg !145
// CHECK:STDOUT:   %.loc16_44.a.load = load i64, ptr %.loc16_44.a, align 8, !dbg !145
// CHECK:STDOUT:   ret i64 %.loc16_44.a.load, !dbg !146
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main() #0 !dbg !148 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CEach.Main.7a541a25a5beaf3d(ptr @.9279.loc26_27.6), !dbg !150
// CHECK:STDOUT:   ret void, !dbg !151
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CEach.Main.7a541a25a5beaf3d(ptr %x) #0 !dbg !152 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_19.5.pack.elem = getelementptr inbounds { ptr, ptr }, ptr %x, i32 0, i32 0, !dbg !156
// CHECK:STDOUT:   %.loc20_19.5.pack.elem.load = load ptr, ptr %.loc20_19.5.pack.elem, align 8, !dbg !156
// CHECK:STDOUT:   %Get.WithSelf.Value.call.loc20 = call i64 @"_CValue.fc15717ff86e8f89:Get.Main"(ptr %.loc20_19.5.pack.elem.load), !dbg !156
// CHECK:STDOUT:   %Less.call = icmp slt i64 0, %Get.WithSelf.Value.call.loc20, !dbg !157
// CHECK:STDOUT:   br i1 %Less.call, label %if.then, label %if.else, !dbg !158
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   %.loc21_13.5.pack.elem = getelementptr inbounds { ptr, ptr }, ptr %x, i32 0, i32 0, !dbg !159
// CHECK:STDOUT:   %.loc21_13.5.pack.elem.load = load ptr, ptr %.loc21_13.5.pack.elem, align 8, !dbg !159
// CHECK:STDOUT:   %Get.WithSelf.Value.call.loc21 = call i64 @"_CValue.fc15717ff86e8f89:Get.Main"(ptr %.loc21_13.5.pack.elem.load), !dbg !159
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %Get.WithSelf.Value.call.loc21), !dbg !160
// CHECK:STDOUT:   br label %if.else, !dbg !161
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %if.then, %entry
// CHECK:STDOUT:   br label %pack.next, !dbg !155
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next:                                        ; preds = %if.else
// CHECK:STDOUT:   %.loc20_19.5.pack.elem2 = getelementptr inbounds { ptr, ptr }, ptr %x, i32 0, i32 1, !dbg !156
// CHECK:STDOUT:   %.loc20_19.5.pack.elem.load3 = load ptr, ptr %.loc20_19.5.pack.elem2, align 8, !dbg !156
// CHECK:STDOUT:   %Get.WithSelf.Value.call.loc204 = call i64 @"_CValue.5b5ec200a94d7087:Get.Main"(ptr %.loc20_19.5.pack.elem.load3), !dbg !156
// CHECK:STDOUT:   %Less.call5 = icmp slt i64 0, %Get.WithSelf.Value.call.loc204, !dbg !157
// CHECK:STDOUT:   br i1 %Less.call5, label %if.then6, label %if.else7, !dbg !158
// CHECK:STDOUT:
// CHECK:STDOUT: if.then6:                                         ; preds = %pack.next
// CHECK:STDOUT:   %.loc21_13.5.pack.elem8 = getelementptr inbounds { ptr, ptr }, ptr %x, i32 0, i32 1, !dbg !159
// CHECK:STDOUT:   %.loc21_13.5.pack.elem.load9 = load ptr, ptr %.loc21_13.5.pack.elem8, align 8, !dbg !159
// CHECK:STDOUT:   %Get.WithSelf.Value.call.loc2110 = call i64 @"_CValue.5b5ec200a94d7087:Get.Main"(ptr %.loc21_13.5.pack.elem.load9), !dbg !159
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %Get.WithSelf.Value.call.loc2110), !dbg !160
// CHECK:STDOUT:   br label %if.else7, !dbg !161
// CHECK:STDOUT:
// CHECK:STDOUT: if.else7:                                         ; preds = %if.then6, %pack.next
// CHECK:STDOUT:   br label %pack.next1, !dbg !155
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next1:                                       ; preds = %if.else7
// CHECK:STDOUT:   ret void, !dbg !162
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!131}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !36 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !46 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !47 = !{!36, !46}
// CHECK:STDOUT: !48 = !DISubroutineType(types: !47)
// CHECK:STDOUT: !103 = !{null, !46}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !105 = !{null}
// CHECK:STDOUT: !106 = !DISubroutineType(types: !105)
// CHECK:STDOUT: !130 = !DIFile(filename: "aggregate_constants.carbon", directory: "")
// CHECK:STDOUT: !131 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !130, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !132 = distinct !DISubprogram(name: "Value", linkageName: "_CValue.fc15717ff86e8f89:Get.Main", scope: null, file: !130, line: 12, type: !48, spFlags: DISPFlagDefinition, unit: !131, retainedNodes: !139)
// CHECK:STDOUT: !133 = !DILocalVariable(arg: 1, scope: !132, type: !46)
// CHECK:STDOUT: !137 = !DILocation(line: 12, column: 40, scope: !132)
// CHECK:STDOUT: !138 = !DILocation(line: 12, column: 33, scope: !132)
// CHECK:STDOUT: !139 = !{!133}
// CHECK:STDOUT: !140 = distinct !DISubprogram(name: "Value", linkageName: "_CValue.5b5ec200a94d7087:Get.Main", scope: null, file: !130, line: 16, type: !48, spFlags: DISPFlagDefinition, unit: !131, retainedNodes: !147)
// CHECK:STDOUT: !141 = !DILocalVariable(arg: 1, scope: !140, type: !46)
// CHECK:STDOUT: !145 = !DILocation(line: 16, column: 40, scope: !140)
// CHECK:STDOUT: !146 = !DILocation(line: 16, column: 33, scope: !140)
// CHECK:STDOUT: !147 = !{!141}
// CHECK:STDOUT: !148 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !130, line: 25, type: !106, spFlags: DISPFlagDefinition, unit: !131)
// CHECK:STDOUT: !150 = !DILocation(line: 26, column: 3, scope: !148)
// CHECK:STDOUT: !151 = !DILocation(line: 25, column: 1, scope: !148)
// CHECK:STDOUT: !152 = distinct !DISubprogram(name: "Each", linkageName: "_CEach.Main.7a541a25a5beaf3d", scope: null, file: !130, line: 19, type: !104, spFlags: DISPFlagDefinition, unit: !131, retainedNodes: !163)
// CHECK:STDOUT: !153 = !DILocalVariable(arg: 1, scope: !152, type: !46)
// CHECK:STDOUT: !155 = !DILocation(line: 20, column: 3, scope: !152)
// CHECK:STDOUT: !156 = !DILocation(line: 20, column: 19, scope: !152)
// CHECK:STDOUT: !157 = !DILocation(line: 20, column: 11, scope: !152)
// CHECK:STDOUT: !158 = !DILocation(line: 20, column: 10, scope: !152)
// CHECK:STDOUT: !159 = !DILocation(line: 21, column: 13, scope: !152)
// CHECK:STDOUT: !160 = !DILocation(line: 21, column: 5, scope: !152)
// CHECK:STDOUT: !161 = !DILocation(line: 20, column: 7, scope: !152)
// CHECK:STDOUT: !162 = !DILocation(line: 19, column: 1, scope: !152)
// CHECK:STDOUT: !163 = !{!153}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'and_condition.carbon'
// CHECK:STDOUT: source_filename = "and_condition.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @.9c2.loc16_8.5 = internal constant [2 x i64] [i64 1, i64 2]
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CConsume.Main(i64)
// CHECK:STDOUT:
// CHECK:STDOUT: declare i1 @_CSmall.Main(i64)
// CHECK:STDOUT:
// CHECK:STDOUT: declare i1 @_COdd.Main(i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main() #0 !dbg !168 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CEach.Main.91a8a89714fbc21c(ptr @.9c2.loc16_8.5), !dbg !170
// CHECK:STDOUT:   ret void, !dbg !171
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CEach.Main.91a8a89714fbc21c(ptr %x) #0 !dbg !172 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_17.2.pack.elem = getelementptr inbounds [2 x i64], ptr %x, i32 0, i32 0, !dbg !176
// CHECK:STDOUT:   %.loc10_17.2.pack.elem.load = load i64, ptr %.loc10_17.2.pack.elem, align 8, !dbg !176
// CHECK:STDOUT:   %Small.call = call i1 @_CSmall.Main(i64 %.loc10_17.2.pack.elem.load), !dbg !177
// CHECK:STDOUT:   br i1 %Small.call, label %and.rhs, label %and.result, !dbg !177
// CHECK:STDOUT:
// CHECK:STDOUT: and.rhs:                                          ; preds = %entry
// CHECK:STDOUT:   %.loc10_33.2.pack.elem = getelementptr inbounds [2 x i64], ptr %x, i32 0, i32 0, !dbg !178
// CHECK:STDOUT:   %.loc10_33.2.pack.elem.load = load i64, ptr %.loc10_33.2.pack.elem, align 8, !dbg !178
// CHECK:STDOUT:   %Odd.call = call i1 @_COdd.Main(i64 %.loc10_33.2.pack.elem.load), !dbg !179
// CHECK:STDOUT:   br label %and.result, !dbg !177
// CHECK:STDOUT:
// CHECK:STDOUT: and.result:                                       ; preds = %and.rhs, %entry
// CHECK:STDOUT:   %0 = phi i1 [ false, %entry ], [ %Odd.call, %and.rhs ]
// CHECK:STDOUT:   br i1 %0, label %if.then, label %if.else, !dbg !180
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %and.result
// CHECK:STDOUT:   %.loc11_13.2.pack.elem = getelementptr inbounds [2 x i64], ptr %x, i32 0, i32 0, !dbg !181
// CHECK:STDOUT:   %.loc11_13.2.pack.elem.load = load i64, ptr %.loc11_13.2.pack.elem, align 8, !dbg !181
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %.loc11_13.2.pack.elem.load), !dbg !182
// CHECK:STDOUT:   br label %if.else, !dbg !183
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %if.then, %and.result
// CHECK:STDOUT:   br label %pack.next, !dbg !175
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next:                                        ; preds = %if.else
// CHECK:STDOUT:   %.loc10_17.2.pack.elem2 = getelementptr inbounds [2 x i64], ptr %x, i32 0, i32 1, !dbg !176
// CHECK:STDOUT:   %.loc10_17.2.pack.elem.load3 = load i64, ptr %.loc10_17.2.pack.elem2, align 8, !dbg !176
// CHECK:STDOUT:   %Small.call4 = call i1 @_CSmall.Main(i64 %.loc10_17.2.pack.elem.load3), !dbg !177
// CHECK:STDOUT:   br i1 %Small.call4, label %and.rhs5, label %and.result6, !dbg !177
// CHECK:STDOUT:
// CHECK:STDOUT: and.rhs5:                                         ; preds = %pack.next
// CHECK:STDOUT:   %.loc10_33.2.pack.elem7 = getelementptr inbounds [2 x i64], ptr %x, i32 0, i32 1, !dbg !178
// CHECK:STDOUT:   %.loc10_33.2.pack.elem.load8 = load i64, ptr %.loc10_33.2.pack.elem7, align 8, !dbg !178
// CHECK:STDOUT:   %Odd.call9 = call i1 @_COdd.Main(i64 %.loc10_33.2.pack.elem.load8), !dbg !179
// CHECK:STDOUT:   br label %and.result6, !dbg !177
// CHECK:STDOUT:
// CHECK:STDOUT: and.result6:                                      ; preds = %and.rhs5, %pack.next
// CHECK:STDOUT:   %1 = phi i1 [ false, %pack.next ], [ %Odd.call9, %and.rhs5 ]
// CHECK:STDOUT:   br i1 %1, label %if.then10, label %if.else11, !dbg !180
// CHECK:STDOUT:
// CHECK:STDOUT: if.then10:                                        ; preds = %and.result6
// CHECK:STDOUT:   %.loc11_13.2.pack.elem12 = getelementptr inbounds [2 x i64], ptr %x, i32 0, i32 1, !dbg !181
// CHECK:STDOUT:   %.loc11_13.2.pack.elem.load13 = load i64, ptr %.loc11_13.2.pack.elem12, align 8, !dbg !181
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %.loc11_13.2.pack.elem.load13), !dbg !182
// CHECK:STDOUT:   br label %if.else11, !dbg !183
// CHECK:STDOUT:
// CHECK:STDOUT: if.else11:                                        ; preds = %if.then10, %and.result6
// CHECK:STDOUT:   br label %pack.next1, !dbg !175
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next1:                                       ; preds = %if.else11
// CHECK:STDOUT:   ret void, !dbg !184
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!165}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !46 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !103 = !{null, !46}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !105 = !{null}
// CHECK:STDOUT: !106 = !DISubroutineType(types: !105)
// CHECK:STDOUT: !164 = !DIFile(filename: "and_condition.carbon", directory: "")
// CHECK:STDOUT: !165 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !164, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !168 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !164, line: 15, type: !106, spFlags: DISPFlagDefinition, unit: !165)
// CHECK:STDOUT: !170 = !DILocation(line: 16, column: 3, scope: !168)
// CHECK:STDOUT: !171 = !DILocation(line: 15, column: 1, scope: !168)
// CHECK:STDOUT: !172 = distinct !DISubprogram(name: "Each", linkageName: "_CEach.Main.91a8a89714fbc21c", scope: null, file: !164, line: 9, type: !104, spFlags: DISPFlagDefinition, unit: !165, retainedNodes: !185)
// CHECK:STDOUT: !173 = !DILocalVariable(arg: 1, scope: !172, type: !46)
// CHECK:STDOUT: !175 = !DILocation(line: 10, column: 3, scope: !172)
// CHECK:STDOUT: !176 = !DILocation(line: 10, column: 17, scope: !172)
// CHECK:STDOUT: !177 = !DILocation(line: 10, column: 11, scope: !172)
// CHECK:STDOUT: !178 = !DILocation(line: 10, column: 33, scope: !172)
// CHECK:STDOUT: !179 = !DILocation(line: 10, column: 29, scope: !172)
// CHECK:STDOUT: !180 = !DILocation(line: 10, column: 10, scope: !172)
// CHECK:STDOUT: !181 = !DILocation(line: 11, column: 13, scope: !172)
// CHECK:STDOUT: !182 = !DILocation(line: 11, column: 5, scope: !172)
// CHECK:STDOUT: !183 = !DILocation(line: 10, column: 7, scope: !172)
// CHECK:STDOUT: !184 = !DILocation(line: 9, column: 1, scope: !172)
// CHECK:STDOUT: !185 = !{!173}
// CHECK:STDOUT:
