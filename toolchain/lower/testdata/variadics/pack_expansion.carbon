// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/variadics/pack_expansion.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/variadics/pack_expansion.carbon

// --- sum.carbon
library "[[@TEST_NAME]]";

fn Add(a: i64, b: i64) -> i64 = "int.sadd";

fn Sum(... each n: i64) -> i64 {
  var total: i64 = 0;
  ... total = Add(total, each n);
  return total;
}

fn SumOfDoubles(... each m: i64) -> i64 {
  return Sum(... Add(each m, each m));
}

fn Call() -> i64 {
  return Add(Add(Sum(1, 2, 3), Sum()), SumOfDoubles(4, 5));
}

// --- generic_element.carbon
library "[[@TEST_NAME]]";

fn Consume[T: type](unused x: T) {}

fn ForEach[T: type](... each x: T) {
  ... Consume(each x);
}

fn Run() {
  ForEach(true, false);
  ForEach(1 as i32);
}

// --- class_element.carbon
library "[[@TEST_NAME]]";

class C {
  var a: i64;
}

fn Add(a: i64, b: i64) -> i64 = "int.sadd";

fn Get(c: C) -> i64 {
  return c.a;
}

fn SumFields(... each c: C) -> i64 {
  var total: i64 = 0;
  ... total = Add(total, Get(each c));
  return total;
}

fn Call(c: C, d: C) -> i64 {
  return SumFields(c, d);
}

// --- arg_order.carbon
library "[[@TEST_NAME]]";

fn P(x: i64) -> i64;

fn Digits(first: i64, ... unused each mid: i64, unused last: i64) -> i64 {
  return first;
}

fn Plain(... each x: i64) -> i64 {
  return Digits(P(1), ... P(each x), P(9));
}

fn Call() -> i64 {
  return Plain(2, 3);
}

// --- forward_converted_field.carbon
library "[[@TEST_NAME]]";

class Wrap {
  var n: i64;
}

impl Wrap as Core.ImplicitAs(i64) {
  fn Convert(self) -> i64 { return self.n; }
}

class Holder {
  var w: Wrap;
}

fn Add(a: i64, b: i64) -> i64 = "int.sadd";

fn Sum(... each n: i64) -> i64 {
  var total: i64 = 0;
  ... total = Add(total, each n);
  return total;
}

fn SumHeld(... each h: Holder) -> i64 {
  return Sum(... each h.w);
}

fn Call(h: Holder, k: Holder) -> i64 {
  return SumHeld(h, k);
}

// --- padded_element.carbon
library "[[@TEST_NAME]]";

// W-368: a pack of an element whose LLVM type, a packed struct of 5 bytes, is
// smaller than its array stride, 8 bytes, is laid out at the stride.
fn Add(a: i32, b: i32) -> i32 = "int.sadd";

fn Make(a: i32) -> {.a: i32, .b: bool} { return {.a = a, .b = true}; }

fn SumA(... each x: {.a: i32, .b: bool}) -> i32 {
  var total: i32 = 0;
  ... total = Add(total, each x.a);
  return total;
}

fn Call() -> i32 {
  return SumA(Make(1), Make(2), Make(4));
}

// --- lib.carbon
library "[[@TEST_NAME]]";

fn Add(a: i64, b: i64) -> i64 = "int.sadd";

fn Sum(... each n: i64) -> i64 {
  var total: i64 = 0;
  ... total = Add(total, each n);
  return total;
}

// --- use.carbon
library "[[@TEST_NAME]]";

import library "lib";

fn Call() -> i64 {
  return Add(Sum(1, 2), Sum(3, 4, 5));
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'sum.carbon'
// CHECK:STDOUT: source_filename = "sum.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @.879.loc16_22.5 = internal constant [3 x i64] [i64 1, i64 2, i64 3]
// CHECK:STDOUT: @.f15.loc16_36.3 = internal constant [0 x i64] zeroinitializer
// CHECK:STDOUT: @.a6d.loc16_53.5 = internal constant [2 x i64] [i64 4, i64 5]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main() #0 !dbg !40 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Sum.call.loc16_29 = call i64 @_CSum.Main.935b24abbbc86de3(ptr @.879.loc16_22.5), !dbg !44
// CHECK:STDOUT:   %Sum.call.loc16_36 = call i64 @_CSum.Main.a950572c82f13f26(ptr @.f15.loc16_36.3), !dbg !48
// CHECK:STDOUT:   %Add.call.loc16_37 = add i64 %Sum.call.loc16_29, %Sum.call.loc16_36, !dbg !49
// CHECK:STDOUT:   %SumOfDoubles.call = call i64 @_CSumOfDoubles.Main.91a8a89714fbc21c(ptr @.a6d.loc16_53.5), !dbg !51
// CHECK:STDOUT:   %Add.call.loc16_58 = add i64 %Add.call.loc16_37, %SumOfDoubles.call, !dbg !52
// CHECK:STDOUT:   ret i64 %Add.call.loc16_58, !dbg !53
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSum.Main.935b24abbbc86de3(ptr %n) #0 !dbg !54 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %total.var = alloca i64, align 8, !dbg !59
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %total.var), !dbg !59
// CHECK:STDOUT:   store i64 0, ptr %total.var, align 8, !dbg !59
// CHECK:STDOUT:   %.loc7_26.2.pack.elem = getelementptr inbounds i8, ptr %n, i64 0, !dbg !64
// CHECK:STDOUT:   %.loc7_26.2.pack.elem.load = load i64, ptr %.loc7_26.2.pack.elem, align 8, !dbg !64
// CHECK:STDOUT:   %.loc7_19 = load i64, ptr %total.var, align 8, !dbg !63
// CHECK:STDOUT:   %Add.call = add i64 %.loc7_19, %.loc7_26.2.pack.elem.load, !dbg !65
// CHECK:STDOUT:   store i64 %Add.call, ptr %total.var, align 8, !dbg !62
// CHECK:STDOUT:   %.loc7_26.2.pack.elem1 = getelementptr inbounds i8, ptr %n, i64 8, !dbg !64
// CHECK:STDOUT:   %.loc7_26.2.pack.elem.load2 = load i64, ptr %.loc7_26.2.pack.elem1, align 8, !dbg !64
// CHECK:STDOUT:   %.loc7_193 = load i64, ptr %total.var, align 8, !dbg !63
// CHECK:STDOUT:   %Add.call4 = add i64 %.loc7_193, %.loc7_26.2.pack.elem.load2, !dbg !65
// CHECK:STDOUT:   store i64 %Add.call4, ptr %total.var, align 8, !dbg !62
// CHECK:STDOUT:   %.loc7_26.2.pack.elem5 = getelementptr inbounds i8, ptr %n, i64 16, !dbg !64
// CHECK:STDOUT:   %.loc7_26.2.pack.elem.load6 = load i64, ptr %.loc7_26.2.pack.elem5, align 8, !dbg !64
// CHECK:STDOUT:   %.loc7_197 = load i64, ptr %total.var, align 8, !dbg !63
// CHECK:STDOUT:   %Add.call8 = add i64 %.loc7_197, %.loc7_26.2.pack.elem.load6, !dbg !65
// CHECK:STDOUT:   store i64 %Add.call8, ptr %total.var, align 8, !dbg !62
// CHECK:STDOUT:   %.loc8 = load i64, ptr %total.var, align 8, !dbg !66
// CHECK:STDOUT:   ret i64 %.loc8, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSum.Main.a950572c82f13f26(ptr %n) #0 !dbg !69 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %total.var = alloca i64, align 8, !dbg !74
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %total.var), !dbg !74
// CHECK:STDOUT:   store i64 0, ptr %total.var, align 8, !dbg !74
// CHECK:STDOUT:   %.loc8 = load i64, ptr %total.var, align 8, !dbg !77
// CHECK:STDOUT:   ret i64 %.loc8, !dbg !78
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSumOfDoubles.Main.91a8a89714fbc21c(ptr %m) #0 !dbg !80 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_14.pack = alloca [2 x i64], align 8, !dbg !85
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc12_14.pack), !dbg !85
// CHECK:STDOUT:   %.loc12_22.2.pack.elem = getelementptr inbounds i8, ptr %m, i64 0, !dbg !86
// CHECK:STDOUT:   %.loc12_22.2.pack.elem.load = load i64, ptr %.loc12_22.2.pack.elem, align 8, !dbg !86
// CHECK:STDOUT:   %.loc12_30.2.pack.elem = getelementptr inbounds i8, ptr %m, i64 0, !dbg !87
// CHECK:STDOUT:   %.loc12_30.2.pack.elem.load = load i64, ptr %.loc12_30.2.pack.elem, align 8, !dbg !87
// CHECK:STDOUT:   %Add.call = add i64 %.loc12_22.2.pack.elem.load, %.loc12_30.2.pack.elem.load, !dbg !88
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds i8, ptr %.loc12_14.pack, i64 0
// CHECK:STDOUT:   store i64 %Add.call, ptr %pack.elem, align 8
// CHECK:STDOUT:   %.loc12_22.2.pack.elem1 = getelementptr inbounds i8, ptr %m, i64 8, !dbg !86
// CHECK:STDOUT:   %.loc12_22.2.pack.elem.load2 = load i64, ptr %.loc12_22.2.pack.elem1, align 8, !dbg !86
// CHECK:STDOUT:   %.loc12_30.2.pack.elem3 = getelementptr inbounds i8, ptr %m, i64 8, !dbg !87
// CHECK:STDOUT:   %.loc12_30.2.pack.elem.load4 = load i64, ptr %.loc12_30.2.pack.elem3, align 8, !dbg !87
// CHECK:STDOUT:   %Add.call5 = add i64 %.loc12_22.2.pack.elem.load2, %.loc12_30.2.pack.elem.load4, !dbg !88
// CHECK:STDOUT:   %pack.elem6 = getelementptr inbounds i8, ptr %.loc12_14.pack, i64 8
// CHECK:STDOUT:   store i64 %Add.call5, ptr %pack.elem6, align 8
// CHECK:STDOUT:   %Sum.call = call i64 @_CSum.Main.91a8a89714fbc21c(ptr %.loc12_14.pack), !dbg !89
// CHECK:STDOUT:   ret i64 %Sum.call, !dbg !90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSum.Main.91a8a89714fbc21c(ptr %n) #0 !dbg !92 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %total.var = alloca i64, align 8, !dbg !97
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %total.var), !dbg !97
// CHECK:STDOUT:   store i64 0, ptr %total.var, align 8, !dbg !97
// CHECK:STDOUT:   %.loc7_26.2.pack.elem = getelementptr inbounds i8, ptr %n, i64 0, !dbg !102
// CHECK:STDOUT:   %.loc7_26.2.pack.elem.load = load i64, ptr %.loc7_26.2.pack.elem, align 8, !dbg !102
// CHECK:STDOUT:   %.loc7_19 = load i64, ptr %total.var, align 8, !dbg !101
// CHECK:STDOUT:   %Add.call = add i64 %.loc7_19, %.loc7_26.2.pack.elem.load, !dbg !103
// CHECK:STDOUT:   store i64 %Add.call, ptr %total.var, align 8, !dbg !100
// CHECK:STDOUT:   %.loc7_26.2.pack.elem1 = getelementptr inbounds i8, ptr %n, i64 8, !dbg !102
// CHECK:STDOUT:   %.loc7_26.2.pack.elem.load2 = load i64, ptr %.loc7_26.2.pack.elem1, align 8, !dbg !102
// CHECK:STDOUT:   %.loc7_193 = load i64, ptr %total.var, align 8, !dbg !101
// CHECK:STDOUT:   %Add.call4 = add i64 %.loc7_193, %.loc7_26.2.pack.elem.load2, !dbg !103
// CHECK:STDOUT:   store i64 %Add.call4, ptr %total.var, align 8, !dbg !100
// CHECK:STDOUT:   %.loc8 = load i64, ptr %total.var, align 8, !dbg !104
// CHECK:STDOUT:   ret i64 %.loc8, !dbg !105
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 3, 2, 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!36}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !35 = !DIFile(filename: "sum.carbon", directory: "")
// CHECK:STDOUT: !36 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !35, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !37 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !38 = !{!37}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !40 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !35, line: 15, type: !39, spFlags: DISPFlagDefinition, unit: !36)
// CHECK:STDOUT: !44 = !DILocation(line: 16, column: 18, scope: !40)
// CHECK:STDOUT: !45 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !46 = !{!37, !45}
// CHECK:STDOUT: !47 = !DISubroutineType(types: !46)
// CHECK:STDOUT: !48 = !DILocation(line: 16, column: 32, scope: !40)
// CHECK:STDOUT: !49 = !DILocation(line: 16, column: 14, scope: !40)
// CHECK:STDOUT: !51 = !DILocation(line: 16, column: 40, scope: !40)
// CHECK:STDOUT: !52 = !DILocation(line: 16, column: 10, scope: !40)
// CHECK:STDOUT: !53 = !DILocation(line: 16, column: 3, scope: !40)
// CHECK:STDOUT: !54 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum.Main.935b24abbbc86de3", scope: null, file: !35, line: 5, type: !47, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !68)
// CHECK:STDOUT: !55 = !DILocalVariable(arg: 1, scope: !54, type: !45)
// CHECK:STDOUT: !59 = !DILocation(line: 6, column: 3, scope: !54)
// CHECK:STDOUT: !62 = !DILocation(line: 7, column: 7, scope: !54)
// CHECK:STDOUT: !63 = !DILocation(line: 7, column: 19, scope: !54)
// CHECK:STDOUT: !64 = !DILocation(line: 7, column: 26, scope: !54)
// CHECK:STDOUT: !65 = !DILocation(line: 7, column: 15, scope: !54)
// CHECK:STDOUT: !66 = !DILocation(line: 8, column: 10, scope: !54)
// CHECK:STDOUT: !67 = !DILocation(line: 8, column: 3, scope: !54)
// CHECK:STDOUT: !68 = !{!55}
// CHECK:STDOUT: !69 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum.Main.a950572c82f13f26", scope: null, file: !35, line: 5, type: !47, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !79)
// CHECK:STDOUT: !70 = !DILocalVariable(arg: 1, scope: !69, type: !45)
// CHECK:STDOUT: !74 = !DILocation(line: 6, column: 3, scope: !69)
// CHECK:STDOUT: !77 = !DILocation(line: 8, column: 10, scope: !69)
// CHECK:STDOUT: !78 = !DILocation(line: 8, column: 3, scope: !69)
// CHECK:STDOUT: !79 = !{!70}
// CHECK:STDOUT: !80 = distinct !DISubprogram(name: "SumOfDoubles", linkageName: "_CSumOfDoubles.Main.91a8a89714fbc21c", scope: null, file: !35, line: 11, type: !47, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !91)
// CHECK:STDOUT: !81 = !DILocalVariable(arg: 1, scope: !80, type: !45)
// CHECK:STDOUT: !85 = !DILocation(line: 12, column: 14, scope: !80)
// CHECK:STDOUT: !86 = !DILocation(line: 12, column: 22, scope: !80)
// CHECK:STDOUT: !87 = !DILocation(line: 12, column: 30, scope: !80)
// CHECK:STDOUT: !88 = !DILocation(line: 12, column: 18, scope: !80)
// CHECK:STDOUT: !89 = !DILocation(line: 12, column: 10, scope: !80)
// CHECK:STDOUT: !90 = !DILocation(line: 12, column: 3, scope: !80)
// CHECK:STDOUT: !91 = !{!81}
// CHECK:STDOUT: !92 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum.Main.91a8a89714fbc21c", scope: null, file: !35, line: 5, type: !47, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !106)
// CHECK:STDOUT: !93 = !DILocalVariable(arg: 1, scope: !92, type: !45)
// CHECK:STDOUT: !97 = !DILocation(line: 6, column: 3, scope: !92)
// CHECK:STDOUT: !100 = !DILocation(line: 7, column: 7, scope: !92)
// CHECK:STDOUT: !101 = !DILocation(line: 7, column: 19, scope: !92)
// CHECK:STDOUT: !102 = !DILocation(line: 7, column: 26, scope: !92)
// CHECK:STDOUT: !103 = !DILocation(line: 7, column: 15, scope: !92)
// CHECK:STDOUT: !104 = !DILocation(line: 8, column: 10, scope: !92)
// CHECK:STDOUT: !105 = !DILocation(line: 8, column: 3, scope: !92)
// CHECK:STDOUT: !106 = !{!93}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'generic_element.carbon'
// CHECK:STDOUT: source_filename = "generic_element.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @.7dd.loc10_11.3 = internal constant [2 x i1] [i1 true, i1 false]
// CHECK:STDOUT: @.669.loc11_13.5 = internal constant [1 x i32] [i32 1]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !111 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CForEach.Main.97c5540954fa3159(ptr @.7dd.loc10_11.3), !dbg !113
// CHECK:STDOUT:   call void @_CForEach.Main.39e1d79c8c15ba24(ptr @.669.loc11_13.5), !dbg !117
// CHECK:STDOUT:   ret i32 0, !dbg !118
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CForEach.Main.97c5540954fa3159(ptr %x) #0 !dbg !119 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_15.2.pack.elem = getelementptr inbounds i8, ptr %x, i64 0, !dbg !123
// CHECK:STDOUT:   %.loc6_15.2.pack.elem.load = load i8, ptr %.loc6_15.2.pack.elem, align 1, !dbg !123
// CHECK:STDOUT:   %.loc6_15.2 = trunc i8 %.loc6_15.2.pack.elem.load to i1, !dbg !123
// CHECK:STDOUT:   call void @_CConsume.Main.a4c7fafe8a72cac4(i1 %.loc6_15.2), !dbg !124
// CHECK:STDOUT:   %.loc6_15.2.pack.elem1 = getelementptr inbounds i8, ptr %x, i64 1, !dbg !123
// CHECK:STDOUT:   %.loc6_15.2.pack.elem.load2 = load i8, ptr %.loc6_15.2.pack.elem1, align 1, !dbg !123
// CHECK:STDOUT:   %.loc6_15.23 = trunc i8 %.loc6_15.2.pack.elem.load2 to i1, !dbg !123
// CHECK:STDOUT:   call void @_CConsume.Main.a4c7fafe8a72cac4(i1 %.loc6_15.23), !dbg !124
// CHECK:STDOUT:   ret void, !dbg !125
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CForEach.Main.39e1d79c8c15ba24(ptr %x) #0 !dbg !127 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_15.2.pack.elem = getelementptr inbounds i8, ptr %x, i64 0, !dbg !131
// CHECK:STDOUT:   %.loc6_15.2.pack.elem.load = load i32, ptr %.loc6_15.2.pack.elem, align 4, !dbg !131
// CHECK:STDOUT:   call void @_CConsume.Main.55456748a8a2eb70(i32 %.loc6_15.2.pack.elem.load), !dbg !132
// CHECK:STDOUT:   ret void, !dbg !135
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CConsume.Main.a4c7fafe8a72cac4(i1 %x) #0 !dbg !137 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !140
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CConsume.Main.55456748a8a2eb70(i32 %x) #0 !dbg !142 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !145
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CConsume.Main.a4c7fafe8a72cac4, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!108}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !45 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !107 = !DIFile(filename: "generic_element.carbon", directory: "")
// CHECK:STDOUT: !108 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !107, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !109 = !{!6}
// CHECK:STDOUT: !110 = !DISubroutineType(types: !109)
// CHECK:STDOUT: !111 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !107, line: 9, type: !110, spFlags: DISPFlagDefinition, unit: !108)
// CHECK:STDOUT: !113 = !DILocation(line: 10, column: 3, scope: !111)
// CHECK:STDOUT: !114 = !{null, !45}
// CHECK:STDOUT: !115 = !DISubroutineType(types: !114)
// CHECK:STDOUT: !117 = !DILocation(line: 11, column: 3, scope: !111)
// CHECK:STDOUT: !118 = !DILocation(line: 9, column: 1, scope: !111)
// CHECK:STDOUT: !119 = distinct !DISubprogram(name: "ForEach", linkageName: "_CForEach.Main.97c5540954fa3159", scope: null, file: !107, line: 5, type: !115, spFlags: DISPFlagDefinition, unit: !108, retainedNodes: !126)
// CHECK:STDOUT: !120 = !DILocalVariable(arg: 1, scope: !119, type: !45)
// CHECK:STDOUT: !123 = !DILocation(line: 6, column: 15, scope: !119)
// CHECK:STDOUT: !124 = !DILocation(line: 6, column: 7, scope: !119)
// CHECK:STDOUT: !125 = !DILocation(line: 5, column: 1, scope: !119)
// CHECK:STDOUT: !126 = !{!120}
// CHECK:STDOUT: !127 = distinct !DISubprogram(name: "ForEach", linkageName: "_CForEach.Main.39e1d79c8c15ba24", scope: null, file: !107, line: 5, type: !115, spFlags: DISPFlagDefinition, unit: !108, retainedNodes: !136)
// CHECK:STDOUT: !128 = !DILocalVariable(arg: 1, scope: !127, type: !45)
// CHECK:STDOUT: !131 = !DILocation(line: 6, column: 15, scope: !127)
// CHECK:STDOUT: !132 = !DILocation(line: 6, column: 7, scope: !127)
// CHECK:STDOUT: !133 = !{null, !6}
// CHECK:STDOUT: !134 = !DISubroutineType(types: !133)
// CHECK:STDOUT: !135 = !DILocation(line: 5, column: 1, scope: !127)
// CHECK:STDOUT: !136 = !{!128}
// CHECK:STDOUT: !137 = distinct !DISubprogram(name: "Consume", linkageName: "_CConsume.Main.a4c7fafe8a72cac4", scope: null, file: !107, line: 3, type: !115, spFlags: DISPFlagDefinition, unit: !108, retainedNodes: !141)
// CHECK:STDOUT: !138 = !DILocalVariable(arg: 1, scope: !137, type: !45)
// CHECK:STDOUT: !140 = !DILocation(line: 3, column: 1, scope: !137)
// CHECK:STDOUT: !141 = !{!138}
// CHECK:STDOUT: !142 = distinct !DISubprogram(name: "Consume", linkageName: "_CConsume.Main.55456748a8a2eb70", scope: null, file: !107, line: 3, type: !134, spFlags: DISPFlagDefinition, unit: !108, retainedNodes: !146)
// CHECK:STDOUT: !143 = !DILocalVariable(arg: 1, scope: !142, type: !6)
// CHECK:STDOUT: !145 = !DILocation(line: 3, column: 1, scope: !142)
// CHECK:STDOUT: !146 = !{!143}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'class_element.carbon'
// CHECK:STDOUT: source_filename = "class_element.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CGet.Main(ptr %c) #0 !dbg !151 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_11.1.a = getelementptr inbounds nuw i8, ptr %c, i64 0, !dbg !156
// CHECK:STDOUT:   %.loc10_11.2 = load i64, ptr %.loc10_11.1.a, align 8, !dbg !156
// CHECK:STDOUT:   ret i64 %.loc10_11.2, !dbg !157
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main(ptr %c, ptr %d) #0 !dbg !159 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_20.2.pack = alloca [2 x ptr], align 8, !dbg !166
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_20.2.pack), !dbg !166
// CHECK:STDOUT:   %.loc20_20.2.pack.elem = getelementptr inbounds i8, ptr %.loc20_20.2.pack, i64 0, !dbg !166
// CHECK:STDOUT:   store ptr %c, ptr %.loc20_20.2.pack.elem, align 8, !dbg !166
// CHECK:STDOUT:   %.loc20_20.2.pack.elem1 = getelementptr inbounds i8, ptr %.loc20_20.2.pack, i64 8, !dbg !166
// CHECK:STDOUT:   store ptr %d, ptr %.loc20_20.2.pack.elem1, align 8, !dbg !166
// CHECK:STDOUT:   %SumFields.call = call i64 @_CSumFields.Main.91a8a89714fbc21c(ptr %.loc20_20.2.pack), !dbg !168
// CHECK:STDOUT:   ret i64 %SumFields.call, !dbg !169
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSumFields.Main.91a8a89714fbc21c(ptr %c) #0 !dbg !171 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %total.var = alloca i64, align 8, !dbg !176
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %total.var), !dbg !176
// CHECK:STDOUT:   store i64 0, ptr %total.var, align 8, !dbg !176
// CHECK:STDOUT:   %.loc15_30.2.pack.elem = getelementptr inbounds i8, ptr %c, i64 0, !dbg !181
// CHECK:STDOUT:   %.loc15_30.2.pack.elem.load = load ptr, ptr %.loc15_30.2.pack.elem, align 8, !dbg !181
// CHECK:STDOUT:   %Get.call = call i64 @_CGet.Main(ptr %.loc15_30.2.pack.elem.load), !dbg !182
// CHECK:STDOUT:   %.loc15_19 = load i64, ptr %total.var, align 8, !dbg !180
// CHECK:STDOUT:   %Add.call = add i64 %.loc15_19, %Get.call, !dbg !183
// CHECK:STDOUT:   store i64 %Add.call, ptr %total.var, align 8, !dbg !179
// CHECK:STDOUT:   %.loc15_30.2.pack.elem1 = getelementptr inbounds i8, ptr %c, i64 8, !dbg !181
// CHECK:STDOUT:   %.loc15_30.2.pack.elem.load2 = load ptr, ptr %.loc15_30.2.pack.elem1, align 8, !dbg !181
// CHECK:STDOUT:   %Get.call3 = call i64 @_CGet.Main(ptr %.loc15_30.2.pack.elem.load2), !dbg !182
// CHECK:STDOUT:   %.loc15_194 = load i64, ptr %total.var, align 8, !dbg !180
// CHECK:STDOUT:   %Add.call5 = add i64 %.loc15_194, %Get.call3, !dbg !183
// CHECK:STDOUT:   store i64 %Add.call5, ptr %total.var, align 8, !dbg !179
// CHECK:STDOUT:   %.loc16 = load i64, ptr %total.var, align 8, !dbg !184
// CHECK:STDOUT:   ret i64 %.loc16, !dbg !185
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!148}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !37 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !45 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !46 = !{!37, !45}
// CHECK:STDOUT: !47 = !DISubroutineType(types: !46)
// CHECK:STDOUT: !147 = !DIFile(filename: "class_element.carbon", directory: "")
// CHECK:STDOUT: !148 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !147, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !149 = !{!37, !45, !45}
// CHECK:STDOUT: !150 = !DISubroutineType(types: !149)
// CHECK:STDOUT: !151 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Main", scope: null, file: !147, line: 9, type: !47, spFlags: DISPFlagDefinition, unit: !148, retainedNodes: !158)
// CHECK:STDOUT: !152 = !DILocalVariable(arg: 1, scope: !151, type: !45)
// CHECK:STDOUT: !156 = !DILocation(line: 10, column: 10, scope: !151)
// CHECK:STDOUT: !157 = !DILocation(line: 10, column: 3, scope: !151)
// CHECK:STDOUT: !158 = !{!152}
// CHECK:STDOUT: !159 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !147, line: 19, type: !150, spFlags: DISPFlagDefinition, unit: !148, retainedNodes: !170)
// CHECK:STDOUT: !160 = !DILocalVariable(arg: 1, scope: !159, type: !45)
// CHECK:STDOUT: !161 = !DILocalVariable(arg: 2, scope: !159, type: !45)
// CHECK:STDOUT: !166 = !DILocation(line: 20, column: 20, scope: !159)
// CHECK:STDOUT: !168 = !DILocation(line: 20, column: 10, scope: !159)
// CHECK:STDOUT: !169 = !DILocation(line: 20, column: 3, scope: !159)
// CHECK:STDOUT: !170 = !{!160, !161}
// CHECK:STDOUT: !171 = distinct !DISubprogram(name: "SumFields", linkageName: "_CSumFields.Main.91a8a89714fbc21c", scope: null, file: !147, line: 13, type: !47, spFlags: DISPFlagDefinition, unit: !148, retainedNodes: !186)
// CHECK:STDOUT: !172 = !DILocalVariable(arg: 1, scope: !171, type: !45)
// CHECK:STDOUT: !176 = !DILocation(line: 14, column: 3, scope: !171)
// CHECK:STDOUT: !179 = !DILocation(line: 15, column: 7, scope: !171)
// CHECK:STDOUT: !180 = !DILocation(line: 15, column: 19, scope: !171)
// CHECK:STDOUT: !181 = !DILocation(line: 15, column: 30, scope: !171)
// CHECK:STDOUT: !182 = !DILocation(line: 15, column: 26, scope: !171)
// CHECK:STDOUT: !183 = !DILocation(line: 15, column: 15, scope: !171)
// CHECK:STDOUT: !184 = !DILocation(line: 16, column: 10, scope: !171)
// CHECK:STDOUT: !185 = !DILocation(line: 16, column: 3, scope: !171)
// CHECK:STDOUT: !186 = !{!172}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'arg_order.carbon'
// CHECK:STDOUT: source_filename = "arg_order.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @.c4b.loc14_16.5 = internal constant [2 x i64] [i64 2, i64 3]
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @_CP.Main(i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main() #0 !dbg !191 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Plain.call = call i64 @_CPlain.Main.91a8a89714fbc21c(ptr @.c4b.loc14_16.5), !dbg !195
// CHECK:STDOUT:   ret i64 %Plain.call, !dbg !196
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CPlain.Main.91a8a89714fbc21c(ptr %x) #0 !dbg !197 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_23.pack = alloca [2 x i64], align 8, !dbg !203
// CHECK:STDOUT:   %P.call.loc10_20 = call i64 @_CP.Main(i64 1), !dbg !202
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc10_23.pack), !dbg !203
// CHECK:STDOUT:   %.loc10_29.2.pack.elem = getelementptr inbounds i8, ptr %x, i64 0, !dbg !204
// CHECK:STDOUT:   %.loc10_29.2.pack.elem.load = load i64, ptr %.loc10_29.2.pack.elem, align 8, !dbg !204
// CHECK:STDOUT:   %P.call.loc10_35 = call i64 @_CP.Main(i64 %.loc10_29.2.pack.elem.load), !dbg !205
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds i8, ptr %.loc10_23.pack, i64 0
// CHECK:STDOUT:   store i64 %P.call.loc10_35, ptr %pack.elem, align 8
// CHECK:STDOUT:   %.loc10_29.2.pack.elem1 = getelementptr inbounds i8, ptr %x, i64 8, !dbg !204
// CHECK:STDOUT:   %.loc10_29.2.pack.elem.load2 = load i64, ptr %.loc10_29.2.pack.elem1, align 8, !dbg !204
// CHECK:STDOUT:   %P.call.loc10_353 = call i64 @_CP.Main(i64 %.loc10_29.2.pack.elem.load2), !dbg !205
// CHECK:STDOUT:   %pack.elem4 = getelementptr inbounds i8, ptr %.loc10_23.pack, i64 8
// CHECK:STDOUT:   store i64 %P.call.loc10_353, ptr %pack.elem4, align 8
// CHECK:STDOUT:   %P.call.loc10_41 = call i64 @_CP.Main(i64 9), !dbg !206
// CHECK:STDOUT:   %Digits.call = call i64 @_CDigits.Main.91a8a89714fbc21c(i64 %P.call.loc10_20, ptr %.loc10_23.pack, i64 %P.call.loc10_41), !dbg !207
// CHECK:STDOUT:   ret i64 %Digits.call, !dbg !210
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CDigits.Main.91a8a89714fbc21c(i64 %first, ptr %mid, i64 %last) #0 !dbg !212 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 %first, !dbg !222
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!188}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !37 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !38 = !{!37}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !45 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !46 = !{!37, !45}
// CHECK:STDOUT: !47 = !DISubroutineType(types: !46)
// CHECK:STDOUT: !187 = !DIFile(filename: "arg_order.carbon", directory: "")
// CHECK:STDOUT: !188 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !187, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !191 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !187, line: 13, type: !39, spFlags: DISPFlagDefinition, unit: !188)
// CHECK:STDOUT: !195 = !DILocation(line: 14, column: 10, scope: !191)
// CHECK:STDOUT: !196 = !DILocation(line: 14, column: 3, scope: !191)
// CHECK:STDOUT: !197 = distinct !DISubprogram(name: "Plain", linkageName: "_CPlain.Main.91a8a89714fbc21c", scope: null, file: !187, line: 9, type: !47, spFlags: DISPFlagDefinition, unit: !188, retainedNodes: !211)
// CHECK:STDOUT: !198 = !DILocalVariable(arg: 1, scope: !197, type: !45)
// CHECK:STDOUT: !202 = !DILocation(line: 10, column: 17, scope: !197)
// CHECK:STDOUT: !203 = !DILocation(line: 10, column: 23, scope: !197)
// CHECK:STDOUT: !204 = !DILocation(line: 10, column: 29, scope: !197)
// CHECK:STDOUT: !205 = !DILocation(line: 10, column: 27, scope: !197)
// CHECK:STDOUT: !206 = !DILocation(line: 10, column: 38, scope: !197)
// CHECK:STDOUT: !207 = !DILocation(line: 10, column: 10, scope: !197)
// CHECK:STDOUT: !208 = !{!37, !37, !45, !37}
// CHECK:STDOUT: !209 = !DISubroutineType(types: !208)
// CHECK:STDOUT: !210 = !DILocation(line: 10, column: 3, scope: !197)
// CHECK:STDOUT: !211 = !{!198}
// CHECK:STDOUT: !212 = distinct !DISubprogram(name: "Digits", linkageName: "_CDigits.Main.91a8a89714fbc21c", scope: null, file: !187, line: 5, type: !209, spFlags: DISPFlagDefinition, unit: !188, retainedNodes: !223)
// CHECK:STDOUT: !213 = !DILocalVariable(arg: 1, scope: !212, type: !37)
// CHECK:STDOUT: !214 = !DILocalVariable(arg: 2, scope: !212, type: !45)
// CHECK:STDOUT: !215 = !DILocalVariable(arg: 3, scope: !212, type: !37)
// CHECK:STDOUT: !222 = !DILocation(line: 6, column: 3, scope: !212)
// CHECK:STDOUT: !223 = !{!213, !214, !215}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'forward_converted_field.carbon'
// CHECK:STDOUT: source_filename = "forward_converted_field.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CConvert.Wrap.Main:ImplicitAs.91c23f20d9f8e694.Core"(ptr %self) #0 !dbg !226 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_40.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !231
// CHECK:STDOUT:   %.loc8_40.2 = load i64, ptr %.loc8_40.1.n, align 8, !dbg !231
// CHECK:STDOUT:   ret i64 %.loc8_40.2, !dbg !232
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main(ptr %h, ptr %k) #0 !dbg !234 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc28_18.2.pack = alloca [2 x ptr], align 8, !dbg !241
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc28_18.2.pack), !dbg !241
// CHECK:STDOUT:   %.loc28_18.2.pack.elem = getelementptr inbounds i8, ptr %.loc28_18.2.pack, i64 0, !dbg !241
// CHECK:STDOUT:   store ptr %h, ptr %.loc28_18.2.pack.elem, align 8, !dbg !241
// CHECK:STDOUT:   %.loc28_18.2.pack.elem1 = getelementptr inbounds i8, ptr %.loc28_18.2.pack, i64 8, !dbg !241
// CHECK:STDOUT:   store ptr %k, ptr %.loc28_18.2.pack.elem1, align 8, !dbg !241
// CHECK:STDOUT:   %SumHeld.call = call i64 @_CSumHeld.Main.91a8a89714fbc21c(ptr %.loc28_18.2.pack), !dbg !243
// CHECK:STDOUT:   ret i64 %SumHeld.call, !dbg !244
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSumHeld.Main.91a8a89714fbc21c(ptr %h) #0 !dbg !246 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_14.1.pack = alloca [2 x ptr], align 8, !dbg !251
// CHECK:STDOUT:   %.loc24_14.2.pack = alloca [2 x i64], align 8, !dbg !251
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc24_14.1.pack), !dbg !251
// CHECK:STDOUT:   %.loc24_18.2.pack.elem = getelementptr inbounds i8, ptr %h, i64 0, !dbg !252
// CHECK:STDOUT:   %.loc24_18.2.pack.elem.load = load ptr, ptr %.loc24_18.2.pack.elem, align 8, !dbg !252
// CHECK:STDOUT:   %.loc24_24.1.w = getelementptr inbounds nuw i8, ptr %.loc24_18.2.pack.elem.load, i64 0, !dbg !252
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds i8, ptr %.loc24_14.1.pack, i64 0
// CHECK:STDOUT:   store ptr %.loc24_24.1.w, ptr %pack.elem, align 8
// CHECK:STDOUT:   %.loc24_18.2.pack.elem1 = getelementptr inbounds i8, ptr %h, i64 8, !dbg !252
// CHECK:STDOUT:   %.loc24_18.2.pack.elem.load2 = load ptr, ptr %.loc24_18.2.pack.elem1, align 8, !dbg !252
// CHECK:STDOUT:   %.loc24_24.1.w3 = getelementptr inbounds nuw i8, ptr %.loc24_18.2.pack.elem.load2, i64 0, !dbg !252
// CHECK:STDOUT:   %pack.elem4 = getelementptr inbounds i8, ptr %.loc24_14.1.pack, i64 8
// CHECK:STDOUT:   store ptr %.loc24_24.1.w3, ptr %pack.elem4, align 8
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc24_14.2.pack), !dbg !251
// CHECK:STDOUT:   %.loc24_14.5.pack.elem = getelementptr inbounds i8, ptr %.loc24_14.1.pack, i64 0, !dbg !251
// CHECK:STDOUT:   %.loc24_14.5.pack.elem.load = load ptr, ptr %.loc24_14.5.pack.elem, align 8, !dbg !251
// CHECK:STDOUT:   %Wrap.as.ImplicitAs.impl.Convert.call = call i64 @"_CConvert.Wrap.Main:ImplicitAs.91c23f20d9f8e694.Core"(ptr %.loc24_14.5.pack.elem.load), !dbg !251
// CHECK:STDOUT:   %pack.elem5 = getelementptr inbounds i8, ptr %.loc24_14.2.pack, i64 0
// CHECK:STDOUT:   store i64 %Wrap.as.ImplicitAs.impl.Convert.call, ptr %pack.elem5, align 8
// CHECK:STDOUT:   %.loc24_14.5.pack.elem6 = getelementptr inbounds i8, ptr %.loc24_14.1.pack, i64 8, !dbg !251
// CHECK:STDOUT:   %.loc24_14.5.pack.elem.load7 = load ptr, ptr %.loc24_14.5.pack.elem6, align 8, !dbg !251
// CHECK:STDOUT:   %Wrap.as.ImplicitAs.impl.Convert.call8 = call i64 @"_CConvert.Wrap.Main:ImplicitAs.91c23f20d9f8e694.Core"(ptr %.loc24_14.5.pack.elem.load7), !dbg !251
// CHECK:STDOUT:   %pack.elem9 = getelementptr inbounds i8, ptr %.loc24_14.2.pack, i64 8
// CHECK:STDOUT:   store i64 %Wrap.as.ImplicitAs.impl.Convert.call8, ptr %pack.elem9, align 8
// CHECK:STDOUT:   %Sum.call = call i64 @_CSum.Main.91a8a89714fbc21c(ptr %.loc24_14.2.pack), !dbg !253
// CHECK:STDOUT:   ret i64 %Sum.call, !dbg !254
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSum.Main.91a8a89714fbc21c(ptr %n) #0 !dbg !256 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %total.var = alloca i64, align 8, !dbg !261
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %total.var), !dbg !261
// CHECK:STDOUT:   store i64 0, ptr %total.var, align 8, !dbg !261
// CHECK:STDOUT:   %.loc19_26.2.pack.elem = getelementptr inbounds i8, ptr %n, i64 0, !dbg !266
// CHECK:STDOUT:   %.loc19_26.2.pack.elem.load = load i64, ptr %.loc19_26.2.pack.elem, align 8, !dbg !266
// CHECK:STDOUT:   %.loc19_19 = load i64, ptr %total.var, align 8, !dbg !265
// CHECK:STDOUT:   %Add.call = add i64 %.loc19_19, %.loc19_26.2.pack.elem.load, !dbg !267
// CHECK:STDOUT:   store i64 %Add.call, ptr %total.var, align 8, !dbg !264
// CHECK:STDOUT:   %.loc19_26.2.pack.elem1 = getelementptr inbounds i8, ptr %n, i64 8, !dbg !266
// CHECK:STDOUT:   %.loc19_26.2.pack.elem.load2 = load i64, ptr %.loc19_26.2.pack.elem1, align 8, !dbg !266
// CHECK:STDOUT:   %.loc19_193 = load i64, ptr %total.var, align 8, !dbg !265
// CHECK:STDOUT:   %Add.call4 = add i64 %.loc19_193, %.loc19_26.2.pack.elem.load2, !dbg !267
// CHECK:STDOUT:   store i64 %Add.call4, ptr %total.var, align 8, !dbg !264
// CHECK:STDOUT:   %.loc20 = load i64, ptr %total.var, align 8, !dbg !268
// CHECK:STDOUT:   ret i64 %.loc20, !dbg !269
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!225}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !37 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !45 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !46 = !{!37, !45}
// CHECK:STDOUT: !47 = !DISubroutineType(types: !46)
// CHECK:STDOUT: !149 = !{!37, !45, !45}
// CHECK:STDOUT: !150 = !DISubroutineType(types: !149)
// CHECK:STDOUT: !224 = !DIFile(filename: "forward_converted_field.carbon", directory: "")
// CHECK:STDOUT: !225 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !224, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !226 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.Wrap.Main:ImplicitAs.91c23f20d9f8e694.Core", scope: null, file: !224, line: 8, type: !47, spFlags: DISPFlagDefinition, unit: !225, retainedNodes: !233)
// CHECK:STDOUT: !227 = !DILocalVariable(arg: 1, scope: !226, type: !45)
// CHECK:STDOUT: !231 = !DILocation(line: 8, column: 36, scope: !226)
// CHECK:STDOUT: !232 = !DILocation(line: 8, column: 29, scope: !226)
// CHECK:STDOUT: !233 = !{!227}
// CHECK:STDOUT: !234 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !224, line: 27, type: !150, spFlags: DISPFlagDefinition, unit: !225, retainedNodes: !245)
// CHECK:STDOUT: !235 = !DILocalVariable(arg: 1, scope: !234, type: !45)
// CHECK:STDOUT: !236 = !DILocalVariable(arg: 2, scope: !234, type: !45)
// CHECK:STDOUT: !241 = !DILocation(line: 28, column: 18, scope: !234)
// CHECK:STDOUT: !243 = !DILocation(line: 28, column: 10, scope: !234)
// CHECK:STDOUT: !244 = !DILocation(line: 28, column: 3, scope: !234)
// CHECK:STDOUT: !245 = !{!235, !236}
// CHECK:STDOUT: !246 = distinct !DISubprogram(name: "SumHeld", linkageName: "_CSumHeld.Main.91a8a89714fbc21c", scope: null, file: !224, line: 23, type: !47, spFlags: DISPFlagDefinition, unit: !225, retainedNodes: !255)
// CHECK:STDOUT: !247 = !DILocalVariable(arg: 1, scope: !246, type: !45)
// CHECK:STDOUT: !251 = !DILocation(line: 24, column: 14, scope: !246)
// CHECK:STDOUT: !252 = !DILocation(line: 24, column: 18, scope: !246)
// CHECK:STDOUT: !253 = !DILocation(line: 24, column: 10, scope: !246)
// CHECK:STDOUT: !254 = !DILocation(line: 24, column: 3, scope: !246)
// CHECK:STDOUT: !255 = !{!247}
// CHECK:STDOUT: !256 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum.Main.91a8a89714fbc21c", scope: null, file: !224, line: 17, type: !47, spFlags: DISPFlagDefinition, unit: !225, retainedNodes: !270)
// CHECK:STDOUT: !257 = !DILocalVariable(arg: 1, scope: !256, type: !45)
// CHECK:STDOUT: !261 = !DILocation(line: 18, column: 3, scope: !256)
// CHECK:STDOUT: !264 = !DILocation(line: 19, column: 7, scope: !256)
// CHECK:STDOUT: !265 = !DILocation(line: 19, column: 19, scope: !256)
// CHECK:STDOUT: !266 = !DILocation(line: 19, column: 26, scope: !256)
// CHECK:STDOUT: !267 = !DILocation(line: 19, column: 15, scope: !256)
// CHECK:STDOUT: !268 = !DILocation(line: 20, column: 10, scope: !256)
// CHECK:STDOUT: !269 = !DILocation(line: 20, column: 3, scope: !256)
// CHECK:STDOUT: !270 = !{!257}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'padded_element.carbon'
// CHECK:STDOUT: source_filename = "padded_element.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Main(ptr sret(<{ i32, i1 }>) %return, i32 %a) #0 !dbg !275 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_67.2.a = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !281
// CHECK:STDOUT:   store i32 %a, ptr %.loc7_67.2.a, align 4, !dbg !281
// CHECK:STDOUT:   %.loc7_67.4.b = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !281
// CHECK:STDOUT:   store i8 1, ptr %.loc7_67.4.b, align 1, !dbg !281
// CHECK:STDOUT:   ret void, !dbg !282
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCall.Main() #0 !dbg !284 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_21.1.temp = alloca <{ i32, i1 }>, align 4, !dbg !287
// CHECK:STDOUT:   %.loc16_30.1.temp = alloca <{ i32, i1 }>, align 4, !dbg !288
// CHECK:STDOUT:   %.loc16_39.1.temp = alloca <{ i32, i1 }>, align 4, !dbg !289
// CHECK:STDOUT:   %struct.loc16_21 = alloca <{ i32, i1 }>, align 4, !dbg !287
// CHECK:STDOUT:   %struct.loc16_30 = alloca <{ i32, i1 }>, align 4, !dbg !288
// CHECK:STDOUT:   %struct.loc16_39 = alloca <{ i32, i1 }>, align 4, !dbg !289
// CHECK:STDOUT:   %.loc16_21.9.pack = alloca [3 x ptr], align 8, !dbg !287
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_21.1.temp), !dbg !287
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.loc16_21.1.temp, i32 1), !dbg !287
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_30.1.temp), !dbg !288
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.loc16_30.1.temp, i32 2), !dbg !288
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_39.1.temp), !dbg !289
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.loc16_39.1.temp, i32 4), !dbg !289
// CHECK:STDOUT:   %.loc16_21.4.a = getelementptr inbounds nuw i8, ptr %.loc16_21.1.temp, i64 0, !dbg !287
// CHECK:STDOUT:   %.loc16_21.5 = load i32, ptr %.loc16_21.4.a, align 4, !dbg !287
// CHECK:STDOUT:   %.loc16_21.6.b = getelementptr inbounds nuw i8, ptr %.loc16_21.1.temp, i64 4, !dbg !287
// CHECK:STDOUT:   %.loc16_21.7 = load i8, ptr %.loc16_21.6.b, align 1, !dbg !287
// CHECK:STDOUT:   %.loc16_21.71 = trunc i8 %.loc16_21.7 to i1, !dbg !287
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %struct.loc16_21), !dbg !287
// CHECK:STDOUT:   %struct.loc16_212 = getelementptr inbounds nuw i8, ptr %struct.loc16_21, i64 0, !dbg !287
// CHECK:STDOUT:   store i32 %.loc16_21.5, ptr %struct.loc16_212, align 4, !dbg !287
// CHECK:STDOUT:   %struct.loc16_213 = getelementptr inbounds nuw i8, ptr %struct.loc16_21, i64 4, !dbg !287
// CHECK:STDOUT:   %struct.loc16_214 = zext i1 %.loc16_21.71 to i8, !dbg !287
// CHECK:STDOUT:   store i8 %struct.loc16_214, ptr %struct.loc16_213, align 1, !dbg !287
// CHECK:STDOUT:   %.loc16_30.3.a = getelementptr inbounds nuw i8, ptr %.loc16_30.1.temp, i64 0, !dbg !288
// CHECK:STDOUT:   %.loc16_30.4 = load i32, ptr %.loc16_30.3.a, align 4, !dbg !288
// CHECK:STDOUT:   %.loc16_30.5.b = getelementptr inbounds nuw i8, ptr %.loc16_30.1.temp, i64 4, !dbg !288
// CHECK:STDOUT:   %.loc16_30.6 = load i8, ptr %.loc16_30.5.b, align 1, !dbg !288
// CHECK:STDOUT:   %.loc16_30.65 = trunc i8 %.loc16_30.6 to i1, !dbg !288
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %struct.loc16_30), !dbg !288
// CHECK:STDOUT:   %struct.loc16_306 = getelementptr inbounds nuw i8, ptr %struct.loc16_30, i64 0, !dbg !288
// CHECK:STDOUT:   store i32 %.loc16_30.4, ptr %struct.loc16_306, align 4, !dbg !288
// CHECK:STDOUT:   %struct.loc16_307 = getelementptr inbounds nuw i8, ptr %struct.loc16_30, i64 4, !dbg !288
// CHECK:STDOUT:   %struct.loc16_308 = zext i1 %.loc16_30.65 to i8, !dbg !288
// CHECK:STDOUT:   store i8 %struct.loc16_308, ptr %struct.loc16_307, align 1, !dbg !288
// CHECK:STDOUT:   %.loc16_39.3.a = getelementptr inbounds nuw i8, ptr %.loc16_39.1.temp, i64 0, !dbg !289
// CHECK:STDOUT:   %.loc16_39.4 = load i32, ptr %.loc16_39.3.a, align 4, !dbg !289
// CHECK:STDOUT:   %.loc16_39.5.b = getelementptr inbounds nuw i8, ptr %.loc16_39.1.temp, i64 4, !dbg !289
// CHECK:STDOUT:   %.loc16_39.6 = load i8, ptr %.loc16_39.5.b, align 1, !dbg !289
// CHECK:STDOUT:   %.loc16_39.69 = trunc i8 %.loc16_39.6 to i1, !dbg !289
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %struct.loc16_39), !dbg !289
// CHECK:STDOUT:   %struct.loc16_3910 = getelementptr inbounds nuw i8, ptr %struct.loc16_39, i64 0, !dbg !289
// CHECK:STDOUT:   store i32 %.loc16_39.4, ptr %struct.loc16_3910, align 4, !dbg !289
// CHECK:STDOUT:   %struct.loc16_3911 = getelementptr inbounds nuw i8, ptr %struct.loc16_39, i64 4, !dbg !289
// CHECK:STDOUT:   %struct.loc16_3912 = zext i1 %.loc16_39.69 to i8, !dbg !289
// CHECK:STDOUT:   store i8 %struct.loc16_3912, ptr %struct.loc16_3911, align 1, !dbg !289
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_21.9.pack), !dbg !287
// CHECK:STDOUT:   %.loc16_21.9.pack.elem = getelementptr inbounds i8, ptr %.loc16_21.9.pack, i64 0, !dbg !287
// CHECK:STDOUT:   store ptr %struct.loc16_21, ptr %.loc16_21.9.pack.elem, align 8, !dbg !287
// CHECK:STDOUT:   %.loc16_21.9.pack.elem13 = getelementptr inbounds i8, ptr %.loc16_21.9.pack, i64 8, !dbg !287
// CHECK:STDOUT:   store ptr %struct.loc16_30, ptr %.loc16_21.9.pack.elem13, align 8, !dbg !287
// CHECK:STDOUT:   %.loc16_21.9.pack.elem14 = getelementptr inbounds i8, ptr %.loc16_21.9.pack, i64 16, !dbg !287
// CHECK:STDOUT:   store ptr %struct.loc16_39, ptr %.loc16_21.9.pack.elem14, align 8, !dbg !287
// CHECK:STDOUT:   %SumA.call = call i32 @_CSumA.Main.935b24abbbc86de3(ptr %.loc16_21.9.pack), !dbg !290
// CHECK:STDOUT:   ret i32 %SumA.call, !dbg !293
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CSumA.Main.935b24abbbc86de3(ptr %x) #0 !dbg !294 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %total.var = alloca i32, align 4, !dbg !299
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %total.var), !dbg !299
// CHECK:STDOUT:   store i32 0, ptr %total.var, align 4, !dbg !299
// CHECK:STDOUT:   %.loc11_26.2.pack.elem = getelementptr inbounds i8, ptr %x, i64 0, !dbg !304
// CHECK:STDOUT:   %.loc11_26.2.pack.elem.load = load ptr, ptr %.loc11_26.2.pack.elem, align 8, !dbg !304
// CHECK:STDOUT:   %.loc11_32.a = getelementptr inbounds nuw i8, ptr %.loc11_26.2.pack.elem.load, i64 0, !dbg !304
// CHECK:STDOUT:   %.loc11_32.a.load = load i32, ptr %.loc11_32.a, align 4, !dbg !304
// CHECK:STDOUT:   %.loc11_19 = load i32, ptr %total.var, align 4, !dbg !303
// CHECK:STDOUT:   %Add.call = add i32 %.loc11_19, %.loc11_32.a.load, !dbg !305
// CHECK:STDOUT:   store i32 %Add.call, ptr %total.var, align 4, !dbg !302
// CHECK:STDOUT:   %.loc11_26.2.pack.elem1 = getelementptr inbounds i8, ptr %x, i64 8, !dbg !304
// CHECK:STDOUT:   %.loc11_26.2.pack.elem.load2 = load ptr, ptr %.loc11_26.2.pack.elem1, align 8, !dbg !304
// CHECK:STDOUT:   %.loc11_32.a3 = getelementptr inbounds nuw i8, ptr %.loc11_26.2.pack.elem.load2, i64 0, !dbg !304
// CHECK:STDOUT:   %.loc11_32.a.load4 = load i32, ptr %.loc11_32.a3, align 4, !dbg !304
// CHECK:STDOUT:   %.loc11_195 = load i32, ptr %total.var, align 4, !dbg !303
// CHECK:STDOUT:   %Add.call6 = add i32 %.loc11_195, %.loc11_32.a.load4, !dbg !305
// CHECK:STDOUT:   store i32 %Add.call6, ptr %total.var, align 4, !dbg !302
// CHECK:STDOUT:   %.loc11_26.2.pack.elem7 = getelementptr inbounds i8, ptr %x, i64 16, !dbg !304
// CHECK:STDOUT:   %.loc11_26.2.pack.elem.load8 = load ptr, ptr %.loc11_26.2.pack.elem7, align 8, !dbg !304
// CHECK:STDOUT:   %.loc11_32.a9 = getelementptr inbounds nuw i8, ptr %.loc11_26.2.pack.elem.load8, i64 0, !dbg !304
// CHECK:STDOUT:   %.loc11_32.a.load10 = load i32, ptr %.loc11_32.a9, align 4, !dbg !304
// CHECK:STDOUT:   %.loc11_1911 = load i32, ptr %total.var, align 4, !dbg !303
// CHECK:STDOUT:   %Add.call12 = add i32 %.loc11_1911, %.loc11_32.a.load10, !dbg !305
// CHECK:STDOUT:   store i32 %Add.call12, ptr %total.var, align 4, !dbg !302
// CHECK:STDOUT:   %.loc12 = load i32, ptr %total.var, align 4, !dbg !306
// CHECK:STDOUT:   ret i32 %.loc12, !dbg !307
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 7, 6, 5, 4, 3, 2, 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!272}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !45 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !109 = !{!6}
// CHECK:STDOUT: !110 = !DISubroutineType(types: !109)
// CHECK:STDOUT: !271 = !DIFile(filename: "padded_element.carbon", directory: "")
// CHECK:STDOUT: !272 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !271, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !273 = !{!45, !6}
// CHECK:STDOUT: !274 = !DISubroutineType(types: !273)
// CHECK:STDOUT: !275 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main", scope: null, file: !271, line: 7, type: !274, spFlags: DISPFlagDefinition, unit: !272, retainedNodes: !283)
// CHECK:STDOUT: !276 = !DILocalVariable(arg: 1, scope: !275, type: !6)
// CHECK:STDOUT: !281 = !DILocation(line: 7, column: 49, scope: !275)
// CHECK:STDOUT: !282 = !DILocation(line: 7, column: 42, scope: !275)
// CHECK:STDOUT: !283 = !{!276}
// CHECK:STDOUT: !284 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !271, line: 15, type: !110, spFlags: DISPFlagDefinition, unit: !272)
// CHECK:STDOUT: !287 = !DILocation(line: 16, column: 15, scope: !284)
// CHECK:STDOUT: !288 = !DILocation(line: 16, column: 24, scope: !284)
// CHECK:STDOUT: !289 = !DILocation(line: 16, column: 33, scope: !284)
// CHECK:STDOUT: !290 = !DILocation(line: 16, column: 10, scope: !284)
// CHECK:STDOUT: !291 = !{!6, !45}
// CHECK:STDOUT: !292 = !DISubroutineType(types: !291)
// CHECK:STDOUT: !293 = !DILocation(line: 16, column: 3, scope: !284)
// CHECK:STDOUT: !294 = distinct !DISubprogram(name: "SumA", linkageName: "_CSumA.Main.935b24abbbc86de3", scope: null, file: !271, line: 9, type: !292, spFlags: DISPFlagDefinition, unit: !272, retainedNodes: !308)
// CHECK:STDOUT: !295 = !DILocalVariable(arg: 1, scope: !294, type: !45)
// CHECK:STDOUT: !299 = !DILocation(line: 10, column: 3, scope: !294)
// CHECK:STDOUT: !302 = !DILocation(line: 11, column: 7, scope: !294)
// CHECK:STDOUT: !303 = !DILocation(line: 11, column: 19, scope: !294)
// CHECK:STDOUT: !304 = !DILocation(line: 11, column: 26, scope: !294)
// CHECK:STDOUT: !305 = !DILocation(line: 11, column: 15, scope: !294)
// CHECK:STDOUT: !306 = !DILocation(line: 12, column: 10, scope: !294)
// CHECK:STDOUT: !307 = !DILocation(line: 12, column: 3, scope: !294)
// CHECK:STDOUT: !308 = !{!295}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'lib.carbon'
// CHECK:STDOUT: source_filename = "lib.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!310}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !309 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !310 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !309, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use.carbon'
// CHECK:STDOUT: source_filename = "use.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @.9c2.loc6_18.5 = internal constant [2 x i64] [i64 1, i64 2]
// CHECK:STDOUT: @.470.loc6_29.5 = internal constant [3 x i64] [i64 3, i64 4, i64 5]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main() #0 !dbg !313 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Sum.call.loc6_22 = call i64 @_CSum.Main.91a8a89714fbc21c(ptr @.9c2.loc6_18.5), !dbg !317
// CHECK:STDOUT:   %Sum.call.loc6_36 = call i64 @_CSum.Main.935b24abbbc86de3(ptr @.470.loc6_29.5), !dbg !319
// CHECK:STDOUT:   %Add.call = add i64 %Sum.call.loc6_22, %Sum.call.loc6_36, !dbg !320
// CHECK:STDOUT:   ret i64 %Add.call, !dbg !321
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSum.Main.91a8a89714fbc21c(ptr %n) #0 !dbg !322 {
// CHECK:STDOUT:   %1 = alloca i64, align 8, !dbg !327
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !327
// CHECK:STDOUT:   store i64 0, ptr %1, align 8, !dbg !327
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds i8, ptr %n, i64 0, !dbg !332
// CHECK:STDOUT:   %pack.elem.load = load i64, ptr %pack.elem, align 8, !dbg !332
// CHECK:STDOUT:   %2 = load i64, ptr %1, align 8, !dbg !331
// CHECK:STDOUT:   %3 = add i64 %2, %pack.elem.load, !dbg !333
// CHECK:STDOUT:   store i64 %3, ptr %1, align 8, !dbg !330
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds i8, ptr %n, i64 8, !dbg !332
// CHECK:STDOUT:   %pack.elem.load2 = load i64, ptr %pack.elem1, align 8, !dbg !332
// CHECK:STDOUT:   %4 = load i64, ptr %1, align 8, !dbg !331
// CHECK:STDOUT:   %5 = add i64 %4, %pack.elem.load2, !dbg !333
// CHECK:STDOUT:   store i64 %5, ptr %1, align 8, !dbg !330
// CHECK:STDOUT:   %6 = load i64, ptr %1, align 8, !dbg !334
// CHECK:STDOUT:   ret i64 %6, !dbg !335
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSum.Main.935b24abbbc86de3(ptr %n) #0 !dbg !337 {
// CHECK:STDOUT:   %1 = alloca i64, align 8, !dbg !342
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !342
// CHECK:STDOUT:   store i64 0, ptr %1, align 8, !dbg !342
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds i8, ptr %n, i64 0, !dbg !347
// CHECK:STDOUT:   %pack.elem.load = load i64, ptr %pack.elem, align 8, !dbg !347
// CHECK:STDOUT:   %2 = load i64, ptr %1, align 8, !dbg !346
// CHECK:STDOUT:   %3 = add i64 %2, %pack.elem.load, !dbg !348
// CHECK:STDOUT:   store i64 %3, ptr %1, align 8, !dbg !345
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds i8, ptr %n, i64 8, !dbg !347
// CHECK:STDOUT:   %pack.elem.load2 = load i64, ptr %pack.elem1, align 8, !dbg !347
// CHECK:STDOUT:   %4 = load i64, ptr %1, align 8, !dbg !346
// CHECK:STDOUT:   %5 = add i64 %4, %pack.elem.load2, !dbg !348
// CHECK:STDOUT:   store i64 %5, ptr %1, align 8, !dbg !345
// CHECK:STDOUT:   %pack.elem3 = getelementptr inbounds i8, ptr %n, i64 16, !dbg !347
// CHECK:STDOUT:   %pack.elem.load4 = load i64, ptr %pack.elem3, align 8, !dbg !347
// CHECK:STDOUT:   %6 = load i64, ptr %1, align 8, !dbg !346
// CHECK:STDOUT:   %7 = add i64 %6, %pack.elem.load4, !dbg !348
// CHECK:STDOUT:   store i64 %7, ptr %1, align 8, !dbg !345
// CHECK:STDOUT:   %8 = load i64, ptr %1, align 8, !dbg !349
// CHECK:STDOUT:   ret i64 %8, !dbg !350
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!312}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !37 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !38 = !{!37}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !45 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !46 = !{!37, !45}
// CHECK:STDOUT: !47 = !DISubroutineType(types: !46)
// CHECK:STDOUT: !309 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !311 = !DIFile(filename: "use.carbon", directory: "")
// CHECK:STDOUT: !312 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !311, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !313 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !311, line: 5, type: !39, spFlags: DISPFlagDefinition, unit: !312)
// CHECK:STDOUT: !317 = !DILocation(line: 6, column: 14, scope: !313)
// CHECK:STDOUT: !319 = !DILocation(line: 6, column: 25, scope: !313)
// CHECK:STDOUT: !320 = !DILocation(line: 6, column: 10, scope: !313)
// CHECK:STDOUT: !321 = !DILocation(line: 6, column: 3, scope: !313)
// CHECK:STDOUT: !322 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum.Main.91a8a89714fbc21c", scope: null, file: !309, line: 5, type: !47, spFlags: DISPFlagDefinition, unit: !312, retainedNodes: !336)
// CHECK:STDOUT: !323 = !DILocalVariable(arg: 1, scope: !322, type: !45)
// CHECK:STDOUT: !327 = !DILocation(line: 6, column: 3, scope: !322)
// CHECK:STDOUT: !330 = !DILocation(line: 7, column: 7, scope: !322)
// CHECK:STDOUT: !331 = !DILocation(line: 7, column: 19, scope: !322)
// CHECK:STDOUT: !332 = !DILocation(line: 7, column: 26, scope: !322)
// CHECK:STDOUT: !333 = !DILocation(line: 7, column: 15, scope: !322)
// CHECK:STDOUT: !334 = !DILocation(line: 8, column: 10, scope: !322)
// CHECK:STDOUT: !335 = !DILocation(line: 8, column: 3, scope: !322)
// CHECK:STDOUT: !336 = !{!323}
// CHECK:STDOUT: !337 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum.Main.935b24abbbc86de3", scope: null, file: !309, line: 5, type: !47, spFlags: DISPFlagDefinition, unit: !312, retainedNodes: !351)
// CHECK:STDOUT: !338 = !DILocalVariable(arg: 1, scope: !337, type: !45)
// CHECK:STDOUT: !342 = !DILocation(line: 6, column: 3, scope: !337)
// CHECK:STDOUT: !345 = !DILocation(line: 7, column: 7, scope: !337)
// CHECK:STDOUT: !346 = !DILocation(line: 7, column: 19, scope: !337)
// CHECK:STDOUT: !347 = !DILocation(line: 7, column: 26, scope: !337)
// CHECK:STDOUT: !348 = !DILocation(line: 7, column: 15, scope: !337)
// CHECK:STDOUT: !349 = !DILocation(line: 8, column: 10, scope: !337)
// CHECK:STDOUT: !350 = !DILocation(line: 8, column: 3, scope: !337)
// CHECK:STDOUT: !351 = !{!338}
// CHECK:STDOUT:
