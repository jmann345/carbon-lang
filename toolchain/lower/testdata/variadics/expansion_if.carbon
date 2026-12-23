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
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @.3e0.loc15_16.3 = internal constant [3 x i1] [i1 false, i1 true, i1 false]
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CConsume.Main(i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main() #0 !dbg !42 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %First.call = call i64 @_CFirst.Main.935b24abbbc86de3(ptr @.3e0.loc15_16.3), !dbg !46
// CHECK:STDOUT:   ret i64 %First.call, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CFirst.Main.935b24abbbc86de3(ptr %b) #0 !dbg !51 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_11.2.pack.elem = getelementptr inbounds i8, ptr %b, i64 0, !dbg !57
// CHECK:STDOUT:   %.loc6_11.2.pack.elem.load = load i8, ptr %.loc6_11.2.pack.elem, align 1, !dbg !57
// CHECK:STDOUT:   %.loc6_11.2 = trunc i8 %.loc6_11.2.pack.elem.load to i1, !dbg !57
// CHECK:STDOUT:   br i1 %.loc6_11.2, label %if.then, label %if.else, !dbg !58
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   ret i64 1, !dbg !59
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CConsume.Main(i64 0), !dbg !60
// CHECK:STDOUT:   br label %if.done, !dbg !61
// CHECK:STDOUT:
// CHECK:STDOUT: if.done:                                          ; preds = %if.else
// CHECK:STDOUT:   br label %pack.next, !dbg !56
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next:                                        ; preds = %if.done
// CHECK:STDOUT:   %.loc6_11.2.pack.elem2 = getelementptr inbounds i8, ptr %b, i64 1, !dbg !57
// CHECK:STDOUT:   %.loc6_11.2.pack.elem.load3 = load i8, ptr %.loc6_11.2.pack.elem2, align 1, !dbg !57
// CHECK:STDOUT:   %.loc6_11.24 = trunc i8 %.loc6_11.2.pack.elem.load3 to i1, !dbg !57
// CHECK:STDOUT:   br i1 %.loc6_11.24, label %if.then5, label %if.else6, !dbg !58
// CHECK:STDOUT:
// CHECK:STDOUT: if.then5:                                         ; preds = %pack.next
// CHECK:STDOUT:   ret i64 1, !dbg !59
// CHECK:STDOUT:
// CHECK:STDOUT: if.else6:                                         ; preds = %pack.next
// CHECK:STDOUT:   call void @_CConsume.Main(i64 0), !dbg !60
// CHECK:STDOUT:   br label %if.done7, !dbg !61
// CHECK:STDOUT:
// CHECK:STDOUT: if.done7:                                         ; preds = %if.else6
// CHECK:STDOUT:   br label %pack.next1, !dbg !56
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next1:                                       ; preds = %if.done7
// CHECK:STDOUT:   %.loc6_11.2.pack.elem9 = getelementptr inbounds i8, ptr %b, i64 2, !dbg !57
// CHECK:STDOUT:   %.loc6_11.2.pack.elem.load10 = load i8, ptr %.loc6_11.2.pack.elem9, align 1, !dbg !57
// CHECK:STDOUT:   %.loc6_11.211 = trunc i8 %.loc6_11.2.pack.elem.load10 to i1, !dbg !57
// CHECK:STDOUT:   br i1 %.loc6_11.211, label %if.then12, label %if.else13, !dbg !58
// CHECK:STDOUT:
// CHECK:STDOUT: if.then12:                                        ; preds = %pack.next1
// CHECK:STDOUT:   ret i64 1, !dbg !59
// CHECK:STDOUT:
// CHECK:STDOUT: if.else13:                                        ; preds = %pack.next1
// CHECK:STDOUT:   call void @_CConsume.Main(i64 0), !dbg !60
// CHECK:STDOUT:   br label %if.done14, !dbg !61
// CHECK:STDOUT:
// CHECK:STDOUT: if.done14:                                        ; preds = %if.else13
// CHECK:STDOUT:   br label %pack.next8, !dbg !56
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next8:                                       ; preds = %if.done14
// CHECK:STDOUT:   ret i64 0, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!36}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !35 = !DIFile(filename: "first.carbon", directory: "")
// CHECK:STDOUT: !36 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !35, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !37 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !40 = !{!37}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !35, line: 14, type: !41, spFlags: DISPFlagDefinition, unit: !36)
// CHECK:STDOUT: !46 = !DILocation(line: 15, column: 10, scope: !42)
// CHECK:STDOUT: !47 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !48 = !{!37, !47}
// CHECK:STDOUT: !49 = !DISubroutineType(types: !48)
// CHECK:STDOUT: !50 = !DILocation(line: 15, column: 3, scope: !42)
// CHECK:STDOUT: !51 = distinct !DISubprogram(name: "First", linkageName: "_CFirst.Main.935b24abbbc86de3", scope: null, file: !35, line: 5, type: !49, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !63)
// CHECK:STDOUT: !52 = !DILocalVariable(arg: 1, scope: !51, type: !47)
// CHECK:STDOUT: !56 = !DILocation(line: 6, column: 3, scope: !51)
// CHECK:STDOUT: !57 = !DILocation(line: 6, column: 11, scope: !51)
// CHECK:STDOUT: !58 = !DILocation(line: 6, column: 10, scope: !51)
// CHECK:STDOUT: !59 = !DILocation(line: 7, column: 5, scope: !51)
// CHECK:STDOUT: !60 = !DILocation(line: 9, column: 5, scope: !51)
// CHECK:STDOUT: !61 = !DILocation(line: 6, column: 7, scope: !51)
// CHECK:STDOUT: !62 = !DILocation(line: 11, column: 3, scope: !51)
// CHECK:STDOUT: !63 = !{!52}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'min.carbon'
// CHECK:STDOUT: source_filename = "min.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @.9c2.loc14_17.5 = internal constant [2 x i64] [i64 1, i64 2]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main() #0 !dbg !66 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Min.call = call i64 @_CMin.Main.91a8a89714fbc21c(i64 3, ptr @.9c2.loc14_17.5), !dbg !70
// CHECK:STDOUT:   ret i64 %Min.call, !dbg !73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CMin.Main.91a8a89714fbc21c(i64 %first, ptr %next) #0 !dbg !74 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %result.var = alloca i64, align 8, !dbg !81
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %result.var), !dbg !81
// CHECK:STDOUT:   store i64 %first, ptr %result.var, align 8, !dbg !81
// CHECK:STDOUT:   %.loc7_16.2.pack.elem = getelementptr inbounds i8, ptr %next, i64 0, !dbg !85
// CHECK:STDOUT:   %.loc7_16.2.pack.elem.load = load i64, ptr %.loc7_16.2.pack.elem, align 8, !dbg !85
// CHECK:STDOUT:   %.loc7_27 = load i64, ptr %result.var, align 8, !dbg !86
// CHECK:STDOUT:   %Less.call = icmp slt i64 %.loc7_16.2.pack.elem.load, %.loc7_27, !dbg !87
// CHECK:STDOUT:   br i1 %Less.call, label %if.then, label %if.else, !dbg !88
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   %.loc8_14.2.pack.elem = getelementptr inbounds i8, ptr %next, i64 0, !dbg !90
// CHECK:STDOUT:   %.loc8_14.2.pack.elem.load = load i64, ptr %.loc8_14.2.pack.elem, align 8, !dbg !90
// CHECK:STDOUT:   store i64 %.loc8_14.2.pack.elem.load, ptr %result.var, align 8, !dbg !89
// CHECK:STDOUT:   br label %if.else, !dbg !91
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %if.then, %entry
// CHECK:STDOUT:   br label %pack.next, !dbg !84
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next:                                        ; preds = %if.else
// CHECK:STDOUT:   %.loc7_16.2.pack.elem2 = getelementptr inbounds i8, ptr %next, i64 8, !dbg !85
// CHECK:STDOUT:   %.loc7_16.2.pack.elem.load3 = load i64, ptr %.loc7_16.2.pack.elem2, align 8, !dbg !85
// CHECK:STDOUT:   %.loc7_274 = load i64, ptr %result.var, align 8, !dbg !86
// CHECK:STDOUT:   %Less.call5 = icmp slt i64 %.loc7_16.2.pack.elem.load3, %.loc7_274, !dbg !87
// CHECK:STDOUT:   br i1 %Less.call5, label %if.then6, label %if.else7, !dbg !88
// CHECK:STDOUT:
// CHECK:STDOUT: if.then6:                                         ; preds = %pack.next
// CHECK:STDOUT:   %.loc8_14.2.pack.elem8 = getelementptr inbounds i8, ptr %next, i64 8, !dbg !90
// CHECK:STDOUT:   %.loc8_14.2.pack.elem.load9 = load i64, ptr %.loc8_14.2.pack.elem8, align 8, !dbg !90
// CHECK:STDOUT:   store i64 %.loc8_14.2.pack.elem.load9, ptr %result.var, align 8, !dbg !89
// CHECK:STDOUT:   br label %if.else7, !dbg !91
// CHECK:STDOUT:
// CHECK:STDOUT: if.else7:                                         ; preds = %if.then6, %pack.next
// CHECK:STDOUT:   br label %pack.next1, !dbg !84
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next1:                                       ; preds = %if.else7
// CHECK:STDOUT:   %.loc10 = load i64, ptr %result.var, align 8, !dbg !92
// CHECK:STDOUT:   ret i64 %.loc10, !dbg !93
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!65}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !37 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !40 = !{!37}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !47 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !64 = !DIFile(filename: "min.carbon", directory: "")
// CHECK:STDOUT: !65 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !64, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !66 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !64, line: 13, type: !41, spFlags: DISPFlagDefinition, unit: !65)
// CHECK:STDOUT: !70 = !DILocation(line: 14, column: 10, scope: !66)
// CHECK:STDOUT: !71 = !{!37, !37, !47}
// CHECK:STDOUT: !72 = !DISubroutineType(types: !71)
// CHECK:STDOUT: !73 = !DILocation(line: 14, column: 3, scope: !66)
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "Min", linkageName: "_CMin.Main.91a8a89714fbc21c", scope: null, file: !64, line: 5, type: !72, spFlags: DISPFlagDefinition, unit: !65, retainedNodes: !94)
// CHECK:STDOUT: !75 = !DILocalVariable(arg: 1, scope: !74, type: !37)
// CHECK:STDOUT: !76 = !DILocalVariable(arg: 2, scope: !74, type: !47)
// CHECK:STDOUT: !81 = !DILocation(line: 6, column: 3, scope: !74)
// CHECK:STDOUT: !84 = !DILocation(line: 7, column: 3, scope: !74)
// CHECK:STDOUT: !85 = !DILocation(line: 7, column: 16, scope: !74)
// CHECK:STDOUT: !86 = !DILocation(line: 7, column: 27, scope: !74)
// CHECK:STDOUT: !87 = !DILocation(line: 7, column: 11, scope: !74)
// CHECK:STDOUT: !88 = !DILocation(line: 7, column: 10, scope: !74)
// CHECK:STDOUT: !89 = !DILocation(line: 8, column: 5, scope: !74)
// CHECK:STDOUT: !90 = !DILocation(line: 8, column: 14, scope: !74)
// CHECK:STDOUT: !91 = !DILocation(line: 7, column: 7, scope: !74)
// CHECK:STDOUT: !92 = !DILocation(line: 10, column: 10, scope: !74)
// CHECK:STDOUT: !93 = !DILocation(line: 10, column: 3, scope: !74)
// CHECK:STDOUT: !94 = !{!75, !76}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'padded_element.carbon'
// CHECK:STDOUT: source_filename = "padded_element.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @struct.efc.loc16_26.7 = internal constant <{ i64, i1 }> <{ i64 1, i1 true }>
// CHECK:STDOUT: @struct.3a2.loc16_26.7 = internal constant <{ i64, i1 }> <{ i64 2, i1 false }>
// CHECK:STDOUT: @.131.loc16_26.7 = internal constant [2 x ptr] [ptr @struct.efc.loc16_26.7, ptr @struct.3a2.loc16_26.7]
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CConsume.Main(i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr %y) #0 !dbg !101 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_8.2.pack = alloca [2 x ptr], align 8, !dbg !104
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc12_8.2.pack), !dbg !104
// CHECK:STDOUT:   %.loc12_8.2.pack.elem = getelementptr inbounds i8, ptr %.loc12_8.2.pack, i64 0, !dbg !104
// CHECK:STDOUT:   store ptr %y, ptr %.loc12_8.2.pack.elem, align 8, !dbg !104
// CHECK:STDOUT:   %.loc12_8.2.pack.elem1 = getelementptr inbounds i8, ptr %.loc12_8.2.pack, i64 8, !dbg !104
// CHECK:STDOUT:   store ptr %y, ptr %.loc12_8.2.pack.elem1, align 8, !dbg !104
// CHECK:STDOUT:   call void @_CEach.Main.91a8a89714fbc21c(ptr %.loc12_8.2.pack), !dbg !106
// CHECK:STDOUT:   ret void, !dbg !107
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallConstants.Main() #0 !dbg !109 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CEach.Main.91a8a89714fbc21c(ptr @.131.loc16_26.7), !dbg !111
// CHECK:STDOUT:   ret void, !dbg !112
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CEach.Main.91a8a89714fbc21c(ptr %x) #0 !dbg !113 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_11.2.pack.elem = getelementptr inbounds i8, ptr %x, i64 0, !dbg !117
// CHECK:STDOUT:   %.loc6_11.2.pack.elem.load = load ptr, ptr %.loc6_11.2.pack.elem, align 8, !dbg !117
// CHECK:STDOUT:   %.loc6_17.b = getelementptr inbounds nuw i8, ptr %.loc6_11.2.pack.elem.load, i64 8, !dbg !117
// CHECK:STDOUT:   %.loc6_17.b.load = load i8, ptr %.loc6_17.b, align 1, !dbg !117
// CHECK:STDOUT:   %.loc6_17 = trunc i8 %.loc6_17.b.load to i1, !dbg !117
// CHECK:STDOUT:   br i1 %.loc6_17, label %if.then, label %if.else, !dbg !118
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   %.loc7_13.2.pack.elem = getelementptr inbounds i8, ptr %x, i64 0, !dbg !119
// CHECK:STDOUT:   %.loc7_13.2.pack.elem.load = load ptr, ptr %.loc7_13.2.pack.elem, align 8, !dbg !119
// CHECK:STDOUT:   %.loc7_19.a = getelementptr inbounds nuw i8, ptr %.loc7_13.2.pack.elem.load, i64 0, !dbg !119
// CHECK:STDOUT:   %.loc7_19.a.load = load i64, ptr %.loc7_19.a, align 8, !dbg !119
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %.loc7_19.a.load), !dbg !120
// CHECK:STDOUT:   br label %if.else, !dbg !121
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %if.then, %entry
// CHECK:STDOUT:   br label %pack.next, !dbg !116
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next:                                        ; preds = %if.else
// CHECK:STDOUT:   %.loc6_11.2.pack.elem2 = getelementptr inbounds i8, ptr %x, i64 8, !dbg !117
// CHECK:STDOUT:   %.loc6_11.2.pack.elem.load3 = load ptr, ptr %.loc6_11.2.pack.elem2, align 8, !dbg !117
// CHECK:STDOUT:   %.loc6_17.b4 = getelementptr inbounds nuw i8, ptr %.loc6_11.2.pack.elem.load3, i64 8, !dbg !117
// CHECK:STDOUT:   %.loc6_17.b.load5 = load i8, ptr %.loc6_17.b4, align 1, !dbg !117
// CHECK:STDOUT:   %.loc6_176 = trunc i8 %.loc6_17.b.load5 to i1, !dbg !117
// CHECK:STDOUT:   br i1 %.loc6_176, label %if.then7, label %if.else8, !dbg !118
// CHECK:STDOUT:
// CHECK:STDOUT: if.then7:                                         ; preds = %pack.next
// CHECK:STDOUT:   %.loc7_13.2.pack.elem9 = getelementptr inbounds i8, ptr %x, i64 8, !dbg !119
// CHECK:STDOUT:   %.loc7_13.2.pack.elem.load10 = load ptr, ptr %.loc7_13.2.pack.elem9, align 8, !dbg !119
// CHECK:STDOUT:   %.loc7_19.a11 = getelementptr inbounds nuw i8, ptr %.loc7_13.2.pack.elem.load10, i64 0, !dbg !119
// CHECK:STDOUT:   %.loc7_19.a.load12 = load i64, ptr %.loc7_19.a11, align 8, !dbg !119
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %.loc7_19.a.load12), !dbg !120
// CHECK:STDOUT:   br label %if.else8, !dbg !121
// CHECK:STDOUT:
// CHECK:STDOUT: if.else8:                                         ; preds = %if.then7, %pack.next
// CHECK:STDOUT:   br label %pack.next1, !dbg !116
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next1:                                       ; preds = %if.else8
// CHECK:STDOUT:   ret void, !dbg !122
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CEach.Main.91a8a89714fbc21c, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!96}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !47 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !95 = !DIFile(filename: "padded_element.carbon", directory: "")
// CHECK:STDOUT: !96 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !95, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !97 = !{null, !47}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !99 = !{null}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !101 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !95, line: 11, type: !98, spFlags: DISPFlagDefinition, unit: !96, retainedNodes: !108)
// CHECK:STDOUT: !102 = !DILocalVariable(arg: 1, scope: !101, type: !47)
// CHECK:STDOUT: !104 = !DILocation(line: 12, column: 8, scope: !101)
// CHECK:STDOUT: !106 = !DILocation(line: 12, column: 3, scope: !101)
// CHECK:STDOUT: !107 = !DILocation(line: 11, column: 1, scope: !101)
// CHECK:STDOUT: !108 = !{!102}
// CHECK:STDOUT: !109 = distinct !DISubprogram(name: "CallConstants", linkageName: "_CCallConstants.Main", scope: null, file: !95, line: 15, type: !100, spFlags: DISPFlagDefinition, unit: !96)
// CHECK:STDOUT: !111 = !DILocation(line: 16, column: 3, scope: !109)
// CHECK:STDOUT: !112 = !DILocation(line: 15, column: 1, scope: !109)
// CHECK:STDOUT: !113 = distinct !DISubprogram(name: "Each", linkageName: "_CEach.Main.91a8a89714fbc21c", scope: null, file: !95, line: 5, type: !98, spFlags: DISPFlagDefinition, unit: !96, retainedNodes: !123)
// CHECK:STDOUT: !114 = !DILocalVariable(arg: 1, scope: !113, type: !47)
// CHECK:STDOUT: !116 = !DILocation(line: 6, column: 3, scope: !113)
// CHECK:STDOUT: !117 = !DILocation(line: 6, column: 11, scope: !113)
// CHECK:STDOUT: !118 = !DILocation(line: 6, column: 10, scope: !113)
// CHECK:STDOUT: !119 = !DILocation(line: 7, column: 13, scope: !113)
// CHECK:STDOUT: !120 = !DILocation(line: 7, column: 5, scope: !113)
// CHECK:STDOUT: !121 = !DILocation(line: 6, column: 7, scope: !113)
// CHECK:STDOUT: !122 = !DILocation(line: 5, column: 1, scope: !113)
// CHECK:STDOUT: !123 = !{!114}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'aggregate_constants.carbon'
// CHECK:STDOUT: source_filename = "aggregate_constants.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @tuple.0c8.loc26_27.6 = internal constant { i64, i64 } { i64 1, i64 2 }
// CHECK:STDOUT: @struct.loc26_27.6 = internal constant <{ i64, i1 }> <{ i64 3, i1 true }>
// CHECK:STDOUT: @.e66.loc26_27.6 = internal constant { ptr, ptr } { ptr @tuple.0c8.loc26_27.6, ptr @struct.loc26_27.6 }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CConsume.Main(i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CValue.fc15717ff86e8f89:Get.Main"(ptr %self) #0 !dbg !126 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !131
// CHECK:STDOUT:   %tuple.elem1.tuple.elem.load = load i64, ptr %tuple.elem1.tuple.elem, align 8, !dbg !131
// CHECK:STDOUT:   ret i64 %tuple.elem1.tuple.elem.load, !dbg !132
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CValue.5b5ec200a94d7087:Get.Main"(ptr %self) #0 !dbg !134 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_44.a = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !139
// CHECK:STDOUT:   %.loc16_44.a.load = load i64, ptr %.loc16_44.a, align 8, !dbg !139
// CHECK:STDOUT:   ret i64 %.loc16_44.a.load, !dbg !140
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main() #0 !dbg !142 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CEach.Main.18e2c828dcd26afe(ptr @.e66.loc26_27.6), !dbg !144
// CHECK:STDOUT:   ret void, !dbg !145
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CEach.Main.18e2c828dcd26afe(ptr %x) #0 !dbg !146 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_19.5.pack.elem = getelementptr inbounds i8, ptr %x, i64 0, !dbg !150
// CHECK:STDOUT:   %.loc20_19.5.pack.elem.load = load ptr, ptr %.loc20_19.5.pack.elem, align 8, !dbg !150
// CHECK:STDOUT:   %Get.WithSelf.Value.call.loc20 = call i64 @"_CValue.fc15717ff86e8f89:Get.Main"(ptr %.loc20_19.5.pack.elem.load), !dbg !150
// CHECK:STDOUT:   %Less.call = icmp slt i64 0, %Get.WithSelf.Value.call.loc20, !dbg !151
// CHECK:STDOUT:   br i1 %Less.call, label %if.then, label %if.else, !dbg !152
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   %.loc21_13.5.pack.elem = getelementptr inbounds i8, ptr %x, i64 0, !dbg !153
// CHECK:STDOUT:   %.loc21_13.5.pack.elem.load = load ptr, ptr %.loc21_13.5.pack.elem, align 8, !dbg !153
// CHECK:STDOUT:   %Get.WithSelf.Value.call.loc21 = call i64 @"_CValue.fc15717ff86e8f89:Get.Main"(ptr %.loc21_13.5.pack.elem.load), !dbg !153
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %Get.WithSelf.Value.call.loc21), !dbg !154
// CHECK:STDOUT:   br label %if.else, !dbg !155
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %if.then, %entry
// CHECK:STDOUT:   br label %pack.next, !dbg !149
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next:                                        ; preds = %if.else
// CHECK:STDOUT:   %.loc20_19.5.pack.elem2 = getelementptr inbounds i8, ptr %x, i64 8, !dbg !150
// CHECK:STDOUT:   %.loc20_19.5.pack.elem.load3 = load ptr, ptr %.loc20_19.5.pack.elem2, align 8, !dbg !150
// CHECK:STDOUT:   %Get.WithSelf.Value.call.loc204 = call i64 @"_CValue.5b5ec200a94d7087:Get.Main"(ptr %.loc20_19.5.pack.elem.load3), !dbg !150
// CHECK:STDOUT:   %Less.call5 = icmp slt i64 0, %Get.WithSelf.Value.call.loc204, !dbg !151
// CHECK:STDOUT:   br i1 %Less.call5, label %if.then6, label %if.else7, !dbg !152
// CHECK:STDOUT:
// CHECK:STDOUT: if.then6:                                         ; preds = %pack.next
// CHECK:STDOUT:   %.loc21_13.5.pack.elem8 = getelementptr inbounds i8, ptr %x, i64 8, !dbg !153
// CHECK:STDOUT:   %.loc21_13.5.pack.elem.load9 = load ptr, ptr %.loc21_13.5.pack.elem8, align 8, !dbg !153
// CHECK:STDOUT:   %Get.WithSelf.Value.call.loc2110 = call i64 @"_CValue.5b5ec200a94d7087:Get.Main"(ptr %.loc21_13.5.pack.elem.load9), !dbg !153
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %Get.WithSelf.Value.call.loc2110), !dbg !154
// CHECK:STDOUT:   br label %if.else7, !dbg !155
// CHECK:STDOUT:
// CHECK:STDOUT: if.else7:                                         ; preds = %if.then6, %pack.next
// CHECK:STDOUT:   br label %pack.next1, !dbg !149
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next1:                                       ; preds = %if.else7
// CHECK:STDOUT:   ret void, !dbg !156
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!125}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !37 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !47 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !48 = !{!37, !47}
// CHECK:STDOUT: !49 = !DISubroutineType(types: !48)
// CHECK:STDOUT: !97 = !{null, !47}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !99 = !{null}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !124 = !DIFile(filename: "aggregate_constants.carbon", directory: "")
// CHECK:STDOUT: !125 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !124, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !126 = distinct !DISubprogram(name: "Value", linkageName: "_CValue.fc15717ff86e8f89:Get.Main", scope: null, file: !124, line: 12, type: !49, spFlags: DISPFlagDefinition, unit: !125, retainedNodes: !133)
// CHECK:STDOUT: !127 = !DILocalVariable(arg: 1, scope: !126, type: !47)
// CHECK:STDOUT: !131 = !DILocation(line: 12, column: 40, scope: !126)
// CHECK:STDOUT: !132 = !DILocation(line: 12, column: 33, scope: !126)
// CHECK:STDOUT: !133 = !{!127}
// CHECK:STDOUT: !134 = distinct !DISubprogram(name: "Value", linkageName: "_CValue.5b5ec200a94d7087:Get.Main", scope: null, file: !124, line: 16, type: !49, spFlags: DISPFlagDefinition, unit: !125, retainedNodes: !141)
// CHECK:STDOUT: !135 = !DILocalVariable(arg: 1, scope: !134, type: !47)
// CHECK:STDOUT: !139 = !DILocation(line: 16, column: 40, scope: !134)
// CHECK:STDOUT: !140 = !DILocation(line: 16, column: 33, scope: !134)
// CHECK:STDOUT: !141 = !{!135}
// CHECK:STDOUT: !142 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !124, line: 25, type: !100, spFlags: DISPFlagDefinition, unit: !125)
// CHECK:STDOUT: !144 = !DILocation(line: 26, column: 3, scope: !142)
// CHECK:STDOUT: !145 = !DILocation(line: 25, column: 1, scope: !142)
// CHECK:STDOUT: !146 = distinct !DISubprogram(name: "Each", linkageName: "_CEach.Main.18e2c828dcd26afe", scope: null, file: !124, line: 19, type: !98, spFlags: DISPFlagDefinition, unit: !125, retainedNodes: !157)
// CHECK:STDOUT: !147 = !DILocalVariable(arg: 1, scope: !146, type: !47)
// CHECK:STDOUT: !149 = !DILocation(line: 20, column: 3, scope: !146)
// CHECK:STDOUT: !150 = !DILocation(line: 20, column: 19, scope: !146)
// CHECK:STDOUT: !151 = !DILocation(line: 20, column: 11, scope: !146)
// CHECK:STDOUT: !152 = !DILocation(line: 20, column: 10, scope: !146)
// CHECK:STDOUT: !153 = !DILocation(line: 21, column: 13, scope: !146)
// CHECK:STDOUT: !154 = !DILocation(line: 21, column: 5, scope: !146)
// CHECK:STDOUT: !155 = !DILocation(line: 20, column: 7, scope: !146)
// CHECK:STDOUT: !156 = !DILocation(line: 19, column: 1, scope: !146)
// CHECK:STDOUT: !157 = !{!147}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'and_condition.carbon'
// CHECK:STDOUT: source_filename = "and_condition.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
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
// CHECK:STDOUT: define void @_CCall.Main() #0 !dbg !162 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CEach.Main.91a8a89714fbc21c(ptr @.9c2.loc16_8.5), !dbg !164
// CHECK:STDOUT:   ret void, !dbg !165
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CEach.Main.91a8a89714fbc21c(ptr %x) #0 !dbg !166 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_17.2.pack.elem = getelementptr inbounds i8, ptr %x, i64 0, !dbg !170
// CHECK:STDOUT:   %.loc10_17.2.pack.elem.load = load i64, ptr %.loc10_17.2.pack.elem, align 8, !dbg !170
// CHECK:STDOUT:   %Small.call = call i1 @_CSmall.Main(i64 %.loc10_17.2.pack.elem.load), !dbg !171
// CHECK:STDOUT:   br i1 %Small.call, label %and.rhs, label %and.result, !dbg !171
// CHECK:STDOUT:
// CHECK:STDOUT: and.rhs:                                          ; preds = %entry
// CHECK:STDOUT:   %.loc10_33.2.pack.elem = getelementptr inbounds i8, ptr %x, i64 0, !dbg !172
// CHECK:STDOUT:   %.loc10_33.2.pack.elem.load = load i64, ptr %.loc10_33.2.pack.elem, align 8, !dbg !172
// CHECK:STDOUT:   %Odd.call = call i1 @_COdd.Main(i64 %.loc10_33.2.pack.elem.load), !dbg !173
// CHECK:STDOUT:   br label %and.result, !dbg !171
// CHECK:STDOUT:
// CHECK:STDOUT: and.result:                                       ; preds = %and.rhs, %entry
// CHECK:STDOUT:   %0 = phi i1 [ false, %entry ], [ %Odd.call, %and.rhs ]
// CHECK:STDOUT:   br i1 %0, label %if.then, label %if.else, !dbg !174
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %and.result
// CHECK:STDOUT:   %.loc11_13.2.pack.elem = getelementptr inbounds i8, ptr %x, i64 0, !dbg !175
// CHECK:STDOUT:   %.loc11_13.2.pack.elem.load = load i64, ptr %.loc11_13.2.pack.elem, align 8, !dbg !175
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %.loc11_13.2.pack.elem.load), !dbg !176
// CHECK:STDOUT:   br label %if.else, !dbg !177
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %if.then, %and.result
// CHECK:STDOUT:   br label %pack.next, !dbg !169
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next:                                        ; preds = %if.else
// CHECK:STDOUT:   %.loc10_17.2.pack.elem2 = getelementptr inbounds i8, ptr %x, i64 8, !dbg !170
// CHECK:STDOUT:   %.loc10_17.2.pack.elem.load3 = load i64, ptr %.loc10_17.2.pack.elem2, align 8, !dbg !170
// CHECK:STDOUT:   %Small.call4 = call i1 @_CSmall.Main(i64 %.loc10_17.2.pack.elem.load3), !dbg !171
// CHECK:STDOUT:   br i1 %Small.call4, label %and.rhs5, label %and.result6, !dbg !171
// CHECK:STDOUT:
// CHECK:STDOUT: and.rhs5:                                         ; preds = %pack.next
// CHECK:STDOUT:   %.loc10_33.2.pack.elem7 = getelementptr inbounds i8, ptr %x, i64 8, !dbg !172
// CHECK:STDOUT:   %.loc10_33.2.pack.elem.load8 = load i64, ptr %.loc10_33.2.pack.elem7, align 8, !dbg !172
// CHECK:STDOUT:   %Odd.call9 = call i1 @_COdd.Main(i64 %.loc10_33.2.pack.elem.load8), !dbg !173
// CHECK:STDOUT:   br label %and.result6, !dbg !171
// CHECK:STDOUT:
// CHECK:STDOUT: and.result6:                                      ; preds = %and.rhs5, %pack.next
// CHECK:STDOUT:   %1 = phi i1 [ false, %pack.next ], [ %Odd.call9, %and.rhs5 ]
// CHECK:STDOUT:   br i1 %1, label %if.then10, label %if.else11, !dbg !174
// CHECK:STDOUT:
// CHECK:STDOUT: if.then10:                                        ; preds = %and.result6
// CHECK:STDOUT:   %.loc11_13.2.pack.elem12 = getelementptr inbounds i8, ptr %x, i64 8, !dbg !175
// CHECK:STDOUT:   %.loc11_13.2.pack.elem.load13 = load i64, ptr %.loc11_13.2.pack.elem12, align 8, !dbg !175
// CHECK:STDOUT:   call void @_CConsume.Main(i64 %.loc11_13.2.pack.elem.load13), !dbg !176
// CHECK:STDOUT:   br label %if.else11, !dbg !177
// CHECK:STDOUT:
// CHECK:STDOUT: if.else11:                                        ; preds = %if.then10, %and.result6
// CHECK:STDOUT:   br label %pack.next1, !dbg !169
// CHECK:STDOUT:
// CHECK:STDOUT: pack.next1:                                       ; preds = %if.else11
// CHECK:STDOUT:   ret void, !dbg !178
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!159}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !47 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !97 = !{null, !47}
// CHECK:STDOUT: !98 = !DISubroutineType(types: !97)
// CHECK:STDOUT: !99 = !{null}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !158 = !DIFile(filename: "and_condition.carbon", directory: "")
// CHECK:STDOUT: !159 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !158, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !162 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !158, line: 15, type: !100, spFlags: DISPFlagDefinition, unit: !159)
// CHECK:STDOUT: !164 = !DILocation(line: 16, column: 3, scope: !162)
// CHECK:STDOUT: !165 = !DILocation(line: 15, column: 1, scope: !162)
// CHECK:STDOUT: !166 = distinct !DISubprogram(name: "Each", linkageName: "_CEach.Main.91a8a89714fbc21c", scope: null, file: !158, line: 9, type: !98, spFlags: DISPFlagDefinition, unit: !159, retainedNodes: !179)
// CHECK:STDOUT: !167 = !DILocalVariable(arg: 1, scope: !166, type: !47)
// CHECK:STDOUT: !169 = !DILocation(line: 10, column: 3, scope: !166)
// CHECK:STDOUT: !170 = !DILocation(line: 10, column: 17, scope: !166)
// CHECK:STDOUT: !171 = !DILocation(line: 10, column: 11, scope: !166)
// CHECK:STDOUT: !172 = !DILocation(line: 10, column: 33, scope: !166)
// CHECK:STDOUT: !173 = !DILocation(line: 10, column: 29, scope: !166)
// CHECK:STDOUT: !174 = !DILocation(line: 10, column: 10, scope: !166)
// CHECK:STDOUT: !175 = !DILocation(line: 11, column: 13, scope: !166)
// CHECK:STDOUT: !176 = !DILocation(line: 11, column: 5, scope: !166)
// CHECK:STDOUT: !177 = !DILocation(line: 10, column: 7, scope: !166)
// CHECK:STDOUT: !178 = !DILocation(line: 9, column: 1, scope: !166)
// CHECK:STDOUT: !179 = !{!167}
// CHECK:STDOUT:
