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
// CHECK:STDOUT:
// CHECK:STDOUT: @.879.loc16_22.5 = internal constant [3 x i64] [i64 1, i64 2, i64 3]
// CHECK:STDOUT: @.f15.loc16_36.3 = internal constant [0 x i64] zeroinitializer
// CHECK:STDOUT: @.a6d.loc16_53.5 = internal constant [2 x i64] [i64 4, i64 5]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main() #0 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Sum.call.loc16_29 = call i64 @_CSum.Main.935b24abbbc86de3(ptr @.879.loc16_22.5), !dbg !43
// CHECK:STDOUT:   %Sum.call.loc16_36 = call i64 @_CSum.Main.a950572c82f13f26(ptr @.f15.loc16_36.3), !dbg !47
// CHECK:STDOUT:   %Add.call.loc16_37 = add i64 %Sum.call.loc16_29, %Sum.call.loc16_36, !dbg !48
// CHECK:STDOUT:   %SumOfDoubles.call = call i64 @_CSumOfDoubles.Main.91a8a89714fbc21c(ptr @.a6d.loc16_53.5), !dbg !50
// CHECK:STDOUT:   %Add.call.loc16_58 = add i64 %Add.call.loc16_37, %SumOfDoubles.call, !dbg !51
// CHECK:STDOUT:   ret i64 %Add.call.loc16_58, !dbg !52
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSum.Main.935b24abbbc86de3(ptr %n) #0 !dbg !53 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %total.var = alloca i64, align 8, !dbg !58
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %total.var), !dbg !58
// CHECK:STDOUT:   store i64 0, ptr %total.var, align 8, !dbg !58
// CHECK:STDOUT:   %.loc7_26.2.pack.elem = getelementptr inbounds [3 x i64], ptr %n, i32 0, i32 0, !dbg !63
// CHECK:STDOUT:   %.loc7_26.2.pack.elem.load = load i64, ptr %.loc7_26.2.pack.elem, align 8, !dbg !63
// CHECK:STDOUT:   %.loc7_19 = load i64, ptr %total.var, align 8, !dbg !62
// CHECK:STDOUT:   %Add.call = add i64 %.loc7_19, %.loc7_26.2.pack.elem.load, !dbg !64
// CHECK:STDOUT:   store i64 %Add.call, ptr %total.var, align 8, !dbg !61
// CHECK:STDOUT:   %.loc7_26.2.pack.elem1 = getelementptr inbounds [3 x i64], ptr %n, i32 0, i32 1, !dbg !63
// CHECK:STDOUT:   %.loc7_26.2.pack.elem.load2 = load i64, ptr %.loc7_26.2.pack.elem1, align 8, !dbg !63
// CHECK:STDOUT:   %.loc7_193 = load i64, ptr %total.var, align 8, !dbg !62
// CHECK:STDOUT:   %Add.call4 = add i64 %.loc7_193, %.loc7_26.2.pack.elem.load2, !dbg !64
// CHECK:STDOUT:   store i64 %Add.call4, ptr %total.var, align 8, !dbg !61
// CHECK:STDOUT:   %.loc7_26.2.pack.elem5 = getelementptr inbounds [3 x i64], ptr %n, i32 0, i32 2, !dbg !63
// CHECK:STDOUT:   %.loc7_26.2.pack.elem.load6 = load i64, ptr %.loc7_26.2.pack.elem5, align 8, !dbg !63
// CHECK:STDOUT:   %.loc7_197 = load i64, ptr %total.var, align 8, !dbg !62
// CHECK:STDOUT:   %Add.call8 = add i64 %.loc7_197, %.loc7_26.2.pack.elem.load6, !dbg !64
// CHECK:STDOUT:   store i64 %Add.call8, ptr %total.var, align 8, !dbg !61
// CHECK:STDOUT:   %.loc8 = load i64, ptr %total.var, align 8, !dbg !65
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %total.var), !dbg !58
// CHECK:STDOUT:   ret i64 %.loc8, !dbg !68
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSum.Main.a950572c82f13f26(ptr %n) #0 !dbg !70 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %total.var = alloca i64, align 8, !dbg !75
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %total.var), !dbg !75
// CHECK:STDOUT:   store i64 0, ptr %total.var, align 8, !dbg !75
// CHECK:STDOUT:   %.loc8 = load i64, ptr %total.var, align 8, !dbg !78
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %total.var), !dbg !75
// CHECK:STDOUT:   ret i64 %.loc8, !dbg !79
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSumOfDoubles.Main.91a8a89714fbc21c(ptr %m) #0 !dbg !81 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_14.pack = alloca [2 x i64], align 8, !dbg !86
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc12_14.pack), !dbg !86
// CHECK:STDOUT:   %.loc12_22.2.pack.elem = getelementptr inbounds [2 x i64], ptr %m, i32 0, i32 0, !dbg !87
// CHECK:STDOUT:   %.loc12_22.2.pack.elem.load = load i64, ptr %.loc12_22.2.pack.elem, align 8, !dbg !87
// CHECK:STDOUT:   %.loc12_30.2.pack.elem = getelementptr inbounds [2 x i64], ptr %m, i32 0, i32 0, !dbg !88
// CHECK:STDOUT:   %.loc12_30.2.pack.elem.load = load i64, ptr %.loc12_30.2.pack.elem, align 8, !dbg !88
// CHECK:STDOUT:   %Add.call = add i64 %.loc12_22.2.pack.elem.load, %.loc12_30.2.pack.elem.load, !dbg !89
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds [2 x i64], ptr %.loc12_14.pack, i32 0, i32 0
// CHECK:STDOUT:   store i64 %Add.call, ptr %pack.elem, align 8
// CHECK:STDOUT:   %.loc12_22.2.pack.elem1 = getelementptr inbounds [2 x i64], ptr %m, i32 0, i32 1, !dbg !87
// CHECK:STDOUT:   %.loc12_22.2.pack.elem.load2 = load i64, ptr %.loc12_22.2.pack.elem1, align 8, !dbg !87
// CHECK:STDOUT:   %.loc12_30.2.pack.elem3 = getelementptr inbounds [2 x i64], ptr %m, i32 0, i32 1, !dbg !88
// CHECK:STDOUT:   %.loc12_30.2.pack.elem.load4 = load i64, ptr %.loc12_30.2.pack.elem3, align 8, !dbg !88
// CHECK:STDOUT:   %Add.call5 = add i64 %.loc12_22.2.pack.elem.load2, %.loc12_30.2.pack.elem.load4, !dbg !89
// CHECK:STDOUT:   %pack.elem6 = getelementptr inbounds [2 x i64], ptr %.loc12_14.pack, i32 0, i32 1
// CHECK:STDOUT:   store i64 %Add.call5, ptr %pack.elem6, align 8
// CHECK:STDOUT:   %Sum.call = call i64 @_CSum.Main.91a8a89714fbc21c(ptr %.loc12_14.pack), !dbg !90
// CHECK:STDOUT:   ret i64 %Sum.call, !dbg !91
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !93 {
// CHECK:STDOUT:   ret void, !dbg !98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSum.Main.91a8a89714fbc21c(ptr %n) #0 !dbg !100 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %total.var = alloca i64, align 8, !dbg !105
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %total.var), !dbg !105
// CHECK:STDOUT:   store i64 0, ptr %total.var, align 8, !dbg !105
// CHECK:STDOUT:   %.loc7_26.2.pack.elem = getelementptr inbounds [2 x i64], ptr %n, i32 0, i32 0, !dbg !110
// CHECK:STDOUT:   %.loc7_26.2.pack.elem.load = load i64, ptr %.loc7_26.2.pack.elem, align 8, !dbg !110
// CHECK:STDOUT:   %.loc7_19 = load i64, ptr %total.var, align 8, !dbg !109
// CHECK:STDOUT:   %Add.call = add i64 %.loc7_19, %.loc7_26.2.pack.elem.load, !dbg !111
// CHECK:STDOUT:   store i64 %Add.call, ptr %total.var, align 8, !dbg !108
// CHECK:STDOUT:   %.loc7_26.2.pack.elem1 = getelementptr inbounds [2 x i64], ptr %n, i32 0, i32 1, !dbg !110
// CHECK:STDOUT:   %.loc7_26.2.pack.elem.load2 = load i64, ptr %.loc7_26.2.pack.elem1, align 8, !dbg !110
// CHECK:STDOUT:   %.loc7_193 = load i64, ptr %total.var, align 8, !dbg !109
// CHECK:STDOUT:   %Add.call4 = add i64 %.loc7_193, %.loc7_26.2.pack.elem.load2, !dbg !111
// CHECK:STDOUT:   store i64 %Add.call4, ptr %total.var, align 8, !dbg !108
// CHECK:STDOUT:   %.loc8 = load i64, ptr %total.var, align 8, !dbg !112
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %total.var), !dbg !105
// CHECK:STDOUT:   ret i64 %.loc8, !dbg !113
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 3, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.7e9df21fc3951ad1, { 0, 2, 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!35}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !26 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !34 = !DIFile(filename: "sum.carbon", directory: "")
// CHECK:STDOUT: !35 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !34, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !36 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !37 = !{!36}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !34, line: 15, type: !38, spFlags: DISPFlagDefinition, unit: !35)
// CHECK:STDOUT: !43 = !DILocation(line: 16, column: 18, scope: !39)
// CHECK:STDOUT: !44 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !45 = !{!36, !44}
// CHECK:STDOUT: !46 = !DISubroutineType(types: !45)
// CHECK:STDOUT: !47 = !DILocation(line: 16, column: 32, scope: !39)
// CHECK:STDOUT: !48 = !DILocation(line: 16, column: 14, scope: !39)
// CHECK:STDOUT: !50 = !DILocation(line: 16, column: 40, scope: !39)
// CHECK:STDOUT: !51 = !DILocation(line: 16, column: 10, scope: !39)
// CHECK:STDOUT: !52 = !DILocation(line: 16, column: 3, scope: !39)
// CHECK:STDOUT: !53 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum.Main.935b24abbbc86de3", scope: null, file: !34, line: 5, type: !46, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !69)
// CHECK:STDOUT: !54 = !DILocalVariable(arg: 1, scope: !53, type: !44)
// CHECK:STDOUT: !58 = !DILocation(line: 6, column: 3, scope: !53)
// CHECK:STDOUT: !61 = !DILocation(line: 7, column: 7, scope: !53)
// CHECK:STDOUT: !62 = !DILocation(line: 7, column: 19, scope: !53)
// CHECK:STDOUT: !63 = !DILocation(line: 7, column: 26, scope: !53)
// CHECK:STDOUT: !64 = !DILocation(line: 7, column: 15, scope: !53)
// CHECK:STDOUT: !65 = !DILocation(line: 8, column: 10, scope: !53)
// CHECK:STDOUT: !66 = !{null, !36}
// CHECK:STDOUT: !67 = !DISubroutineType(types: !66)
// CHECK:STDOUT: !68 = !DILocation(line: 8, column: 3, scope: !53)
// CHECK:STDOUT: !69 = !{!54}
// CHECK:STDOUT: !70 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum.Main.a950572c82f13f26", scope: null, file: !34, line: 5, type: !46, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !80)
// CHECK:STDOUT: !71 = !DILocalVariable(arg: 1, scope: !70, type: !44)
// CHECK:STDOUT: !75 = !DILocation(line: 6, column: 3, scope: !70)
// CHECK:STDOUT: !78 = !DILocation(line: 8, column: 10, scope: !70)
// CHECK:STDOUT: !79 = !DILocation(line: 8, column: 3, scope: !70)
// CHECK:STDOUT: !80 = !{!71}
// CHECK:STDOUT: !81 = distinct !DISubprogram(name: "SumOfDoubles", linkageName: "_CSumOfDoubles.Main.91a8a89714fbc21c", scope: null, file: !34, line: 11, type: !46, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !92)
// CHECK:STDOUT: !82 = !DILocalVariable(arg: 1, scope: !81, type: !44)
// CHECK:STDOUT: !86 = !DILocation(line: 12, column: 14, scope: !81)
// CHECK:STDOUT: !87 = !DILocation(line: 12, column: 22, scope: !81)
// CHECK:STDOUT: !88 = !DILocation(line: 12, column: 30, scope: !81)
// CHECK:STDOUT: !89 = !DILocation(line: 12, column: 18, scope: !81)
// CHECK:STDOUT: !90 = !DILocation(line: 12, column: 10, scope: !81)
// CHECK:STDOUT: !91 = !DILocation(line: 12, column: 3, scope: !81)
// CHECK:STDOUT: !92 = !{!82}
// CHECK:STDOUT: !93 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !26, line: 32, type: !67, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !99)
// CHECK:STDOUT: !94 = !DILocalVariable(arg: 1, scope: !93, type: !36)
// CHECK:STDOUT: !98 = !DILocation(line: 32, column: 1, scope: !93)
// CHECK:STDOUT: !99 = !{!94}
// CHECK:STDOUT: !100 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum.Main.91a8a89714fbc21c", scope: null, file: !34, line: 5, type: !46, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !114)
// CHECK:STDOUT: !101 = !DILocalVariable(arg: 1, scope: !100, type: !44)
// CHECK:STDOUT: !105 = !DILocation(line: 6, column: 3, scope: !100)
// CHECK:STDOUT: !108 = !DILocation(line: 7, column: 7, scope: !100)
// CHECK:STDOUT: !109 = !DILocation(line: 7, column: 19, scope: !100)
// CHECK:STDOUT: !110 = !DILocation(line: 7, column: 26, scope: !100)
// CHECK:STDOUT: !111 = !DILocation(line: 7, column: 15, scope: !100)
// CHECK:STDOUT: !112 = !DILocation(line: 8, column: 10, scope: !100)
// CHECK:STDOUT: !113 = !DILocation(line: 8, column: 3, scope: !100)
// CHECK:STDOUT: !114 = !{!101}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'generic_element.carbon'
// CHECK:STDOUT: source_filename = "generic_element.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @.7dd.loc10_11.3 = internal constant [2 x i1] [i1 true, i1 false]
// CHECK:STDOUT: @.669.loc11_13.5 = internal constant [1 x i32] [i32 1]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !120 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CForEach.Main.97c5540954fa3159(ptr @.7dd.loc10_11.3), !dbg !122
// CHECK:STDOUT:   call void @_CForEach.Main.39e1d79c8c15ba24(ptr @.669.loc11_13.5), !dbg !126
// CHECK:STDOUT:   ret i32 0, !dbg !127
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CForEach.Main.97c5540954fa3159(ptr %x) #0 !dbg !128 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_15.2.pack.elem = getelementptr inbounds [2 x i1], ptr %x, i32 0, i32 0, !dbg !132
// CHECK:STDOUT:   %.loc6_15.2.pack.elem.load = load i8, ptr %.loc6_15.2.pack.elem, align 1, !dbg !132
// CHECK:STDOUT:   %.loc6_15.2 = trunc i8 %.loc6_15.2.pack.elem.load to i1, !dbg !132
// CHECK:STDOUT:   call void @_CConsume.Main.a4c7fafe8a72cac4(i1 %.loc6_15.2), !dbg !133
// CHECK:STDOUT:   %.loc6_15.2.pack.elem1 = getelementptr inbounds [2 x i1], ptr %x, i32 0, i32 1, !dbg !132
// CHECK:STDOUT:   %.loc6_15.2.pack.elem.load2 = load i8, ptr %.loc6_15.2.pack.elem1, align 1, !dbg !132
// CHECK:STDOUT:   %.loc6_15.23 = trunc i8 %.loc6_15.2.pack.elem.load2 to i1, !dbg !132
// CHECK:STDOUT:   call void @_CConsume.Main.a4c7fafe8a72cac4(i1 %.loc6_15.23), !dbg !133
// CHECK:STDOUT:   ret void, !dbg !134
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CForEach.Main.39e1d79c8c15ba24(ptr %x) #0 !dbg !136 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_15.2.pack.elem = getelementptr inbounds [1 x i32], ptr %x, i32 0, i32 0, !dbg !140
// CHECK:STDOUT:   %.loc6_15.2.pack.elem.load = load i32, ptr %.loc6_15.2.pack.elem, align 4, !dbg !140
// CHECK:STDOUT:   call void @_CConsume.Main.55456748a8a2eb70(i32 %.loc6_15.2.pack.elem.load), !dbg !141
// CHECK:STDOUT:   ret void, !dbg !144
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CConsume.Main.a4c7fafe8a72cac4(i1 %x) #0 !dbg !146 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !149
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CConsume.Main.55456748a8a2eb70(i32 %x) #0 !dbg !151 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !154
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CConsume.Main.a4c7fafe8a72cac4, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!116}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !44 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !115 = !DIFile(filename: "generic_element.carbon", directory: "")
// CHECK:STDOUT: !116 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !115, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !117 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !118 = !{!117}
// CHECK:STDOUT: !119 = !DISubroutineType(types: !118)
// CHECK:STDOUT: !120 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !115, line: 9, type: !119, spFlags: DISPFlagDefinition, unit: !116)
// CHECK:STDOUT: !122 = !DILocation(line: 10, column: 3, scope: !120)
// CHECK:STDOUT: !123 = !{null, !44}
// CHECK:STDOUT: !124 = !DISubroutineType(types: !123)
// CHECK:STDOUT: !126 = !DILocation(line: 11, column: 3, scope: !120)
// CHECK:STDOUT: !127 = !DILocation(line: 9, column: 1, scope: !120)
// CHECK:STDOUT: !128 = distinct !DISubprogram(name: "ForEach", linkageName: "_CForEach.Main.97c5540954fa3159", scope: null, file: !115, line: 5, type: !124, spFlags: DISPFlagDefinition, unit: !116, retainedNodes: !135)
// CHECK:STDOUT: !129 = !DILocalVariable(arg: 1, scope: !128, type: !44)
// CHECK:STDOUT: !132 = !DILocation(line: 6, column: 15, scope: !128)
// CHECK:STDOUT: !133 = !DILocation(line: 6, column: 7, scope: !128)
// CHECK:STDOUT: !134 = !DILocation(line: 5, column: 1, scope: !128)
// CHECK:STDOUT: !135 = !{!129}
// CHECK:STDOUT: !136 = distinct !DISubprogram(name: "ForEach", linkageName: "_CForEach.Main.39e1d79c8c15ba24", scope: null, file: !115, line: 5, type: !124, spFlags: DISPFlagDefinition, unit: !116, retainedNodes: !145)
// CHECK:STDOUT: !137 = !DILocalVariable(arg: 1, scope: !136, type: !44)
// CHECK:STDOUT: !140 = !DILocation(line: 6, column: 15, scope: !136)
// CHECK:STDOUT: !141 = !DILocation(line: 6, column: 7, scope: !136)
// CHECK:STDOUT: !142 = !{null, !117}
// CHECK:STDOUT: !143 = !DISubroutineType(types: !142)
// CHECK:STDOUT: !144 = !DILocation(line: 5, column: 1, scope: !136)
// CHECK:STDOUT: !145 = !{!137}
// CHECK:STDOUT: !146 = distinct !DISubprogram(name: "Consume", linkageName: "_CConsume.Main.a4c7fafe8a72cac4", scope: null, file: !115, line: 3, type: !124, spFlags: DISPFlagDefinition, unit: !116, retainedNodes: !150)
// CHECK:STDOUT: !147 = !DILocalVariable(arg: 1, scope: !146, type: !44)
// CHECK:STDOUT: !149 = !DILocation(line: 3, column: 1, scope: !146)
// CHECK:STDOUT: !150 = !{!147}
// CHECK:STDOUT: !151 = distinct !DISubprogram(name: "Consume", linkageName: "_CConsume.Main.55456748a8a2eb70", scope: null, file: !115, line: 3, type: !143, spFlags: DISPFlagDefinition, unit: !116, retainedNodes: !155)
// CHECK:STDOUT: !152 = !DILocalVariable(arg: 1, scope: !151, type: !117)
// CHECK:STDOUT: !154 = !DILocation(line: 3, column: 1, scope: !151)
// CHECK:STDOUT: !155 = !{!152}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'class_element.carbon'
// CHECK:STDOUT: source_filename = "class_element.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CGet.Main(ptr %c) #0 !dbg !160 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_11.1.a = getelementptr inbounds nuw { i64 }, ptr %c, i32 0, i32 0, !dbg !165
// CHECK:STDOUT:   %.loc10_11.2 = load i64, ptr %.loc10_11.1.a, align 8, !dbg !165
// CHECK:STDOUT:   ret i64 %.loc10_11.2, !dbg !166
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main(ptr %c, ptr %d) #0 !dbg !168 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_20.2.pack = alloca [2 x ptr], align 8, !dbg !175
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_20.2.pack), !dbg !175
// CHECK:STDOUT:   %.loc20_20.2.pack.elem = getelementptr inbounds [2 x ptr], ptr %.loc20_20.2.pack, i32 0, i32 0, !dbg !175
// CHECK:STDOUT:   store ptr %c, ptr %.loc20_20.2.pack.elem, align 8, !dbg !175
// CHECK:STDOUT:   %.loc20_20.2.pack.elem1 = getelementptr inbounds [2 x ptr], ptr %.loc20_20.2.pack, i32 0, i32 1, !dbg !175
// CHECK:STDOUT:   store ptr %d, ptr %.loc20_20.2.pack.elem1, align 8, !dbg !175
// CHECK:STDOUT:   %SumFields.call = call i64 @_CSumFields.Main.91a8a89714fbc21c(ptr %.loc20_20.2.pack), !dbg !177
// CHECK:STDOUT:   ret i64 %SumFields.call, !dbg !178
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSumFields.Main.91a8a89714fbc21c(ptr %c) #0 !dbg !180 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %total.var = alloca i64, align 8, !dbg !185
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %total.var), !dbg !185
// CHECK:STDOUT:   store i64 0, ptr %total.var, align 8, !dbg !185
// CHECK:STDOUT:   %.loc15_30.2.pack.elem = getelementptr inbounds [2 x ptr], ptr %c, i32 0, i32 0, !dbg !190
// CHECK:STDOUT:   %.loc15_30.2.pack.elem.load = load ptr, ptr %.loc15_30.2.pack.elem, align 8, !dbg !190
// CHECK:STDOUT:   %Get.call = call i64 @_CGet.Main(ptr %.loc15_30.2.pack.elem.load), !dbg !191
// CHECK:STDOUT:   %.loc15_19 = load i64, ptr %total.var, align 8, !dbg !189
// CHECK:STDOUT:   %Add.call = add i64 %.loc15_19, %Get.call, !dbg !192
// CHECK:STDOUT:   store i64 %Add.call, ptr %total.var, align 8, !dbg !188
// CHECK:STDOUT:   %.loc15_30.2.pack.elem1 = getelementptr inbounds [2 x ptr], ptr %c, i32 0, i32 1, !dbg !190
// CHECK:STDOUT:   %.loc15_30.2.pack.elem.load2 = load ptr, ptr %.loc15_30.2.pack.elem1, align 8, !dbg !190
// CHECK:STDOUT:   %Get.call3 = call i64 @_CGet.Main(ptr %.loc15_30.2.pack.elem.load2), !dbg !191
// CHECK:STDOUT:   %.loc15_194 = load i64, ptr %total.var, align 8, !dbg !189
// CHECK:STDOUT:   %Add.call5 = add i64 %.loc15_194, %Get.call3, !dbg !192
// CHECK:STDOUT:   store i64 %Add.call5, ptr %total.var, align 8, !dbg !188
// CHECK:STDOUT:   %.loc16 = load i64, ptr %total.var, align 8, !dbg !193
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %total.var), !dbg !185
// CHECK:STDOUT:   ret i64 %.loc16, !dbg !194
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !196 {
// CHECK:STDOUT:   ret void, !dbg !201
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!157}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !26 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !36 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !44 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !45 = !{!36, !44}
// CHECK:STDOUT: !46 = !DISubroutineType(types: !45)
// CHECK:STDOUT: !66 = !{null, !36}
// CHECK:STDOUT: !67 = !DISubroutineType(types: !66)
// CHECK:STDOUT: !156 = !DIFile(filename: "class_element.carbon", directory: "")
// CHECK:STDOUT: !157 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !156, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !158 = !{!36, !44, !44}
// CHECK:STDOUT: !159 = !DISubroutineType(types: !158)
// CHECK:STDOUT: !160 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Main", scope: null, file: !156, line: 9, type: !46, spFlags: DISPFlagDefinition, unit: !157, retainedNodes: !167)
// CHECK:STDOUT: !161 = !DILocalVariable(arg: 1, scope: !160, type: !44)
// CHECK:STDOUT: !165 = !DILocation(line: 10, column: 10, scope: !160)
// CHECK:STDOUT: !166 = !DILocation(line: 10, column: 3, scope: !160)
// CHECK:STDOUT: !167 = !{!161}
// CHECK:STDOUT: !168 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !156, line: 19, type: !159, spFlags: DISPFlagDefinition, unit: !157, retainedNodes: !179)
// CHECK:STDOUT: !169 = !DILocalVariable(arg: 1, scope: !168, type: !44)
// CHECK:STDOUT: !170 = !DILocalVariable(arg: 2, scope: !168, type: !44)
// CHECK:STDOUT: !175 = !DILocation(line: 20, column: 20, scope: !168)
// CHECK:STDOUT: !177 = !DILocation(line: 20, column: 10, scope: !168)
// CHECK:STDOUT: !178 = !DILocation(line: 20, column: 3, scope: !168)
// CHECK:STDOUT: !179 = !{!169, !170}
// CHECK:STDOUT: !180 = distinct !DISubprogram(name: "SumFields", linkageName: "_CSumFields.Main.91a8a89714fbc21c", scope: null, file: !156, line: 13, type: !46, spFlags: DISPFlagDefinition, unit: !157, retainedNodes: !195)
// CHECK:STDOUT: !181 = !DILocalVariable(arg: 1, scope: !180, type: !44)
// CHECK:STDOUT: !185 = !DILocation(line: 14, column: 3, scope: !180)
// CHECK:STDOUT: !188 = !DILocation(line: 15, column: 7, scope: !180)
// CHECK:STDOUT: !189 = !DILocation(line: 15, column: 19, scope: !180)
// CHECK:STDOUT: !190 = !DILocation(line: 15, column: 30, scope: !180)
// CHECK:STDOUT: !191 = !DILocation(line: 15, column: 26, scope: !180)
// CHECK:STDOUT: !192 = !DILocation(line: 15, column: 15, scope: !180)
// CHECK:STDOUT: !193 = !DILocation(line: 16, column: 10, scope: !180)
// CHECK:STDOUT: !194 = !DILocation(line: 16, column: 3, scope: !180)
// CHECK:STDOUT: !195 = !{!181}
// CHECK:STDOUT: !196 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !26, line: 32, type: !67, spFlags: DISPFlagDefinition, unit: !157, retainedNodes: !202)
// CHECK:STDOUT: !197 = !DILocalVariable(arg: 1, scope: !196, type: !36)
// CHECK:STDOUT: !201 = !DILocation(line: 32, column: 1, scope: !196)
// CHECK:STDOUT: !202 = !{!197}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'arg_order.carbon'
// CHECK:STDOUT: source_filename = "arg_order.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @.c4b.loc14_16.5 = internal constant [2 x i64] [i64 2, i64 3]
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @_CP.Main(i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main() #0 !dbg !207 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Plain.call = call i64 @_CPlain.Main.91a8a89714fbc21c(ptr @.c4b.loc14_16.5), !dbg !211
// CHECK:STDOUT:   ret i64 %Plain.call, !dbg !212
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CPlain.Main.91a8a89714fbc21c(ptr %x) #0 !dbg !213 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_23.pack = alloca [2 x i64], align 8, !dbg !219
// CHECK:STDOUT:   %P.call.loc10_20 = call i64 @_CP.Main(i64 1), !dbg !218
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc10_23.pack), !dbg !219
// CHECK:STDOUT:   %.loc10_29.2.pack.elem = getelementptr inbounds [2 x i64], ptr %x, i32 0, i32 0, !dbg !220
// CHECK:STDOUT:   %.loc10_29.2.pack.elem.load = load i64, ptr %.loc10_29.2.pack.elem, align 8, !dbg !220
// CHECK:STDOUT:   %P.call.loc10_35 = call i64 @_CP.Main(i64 %.loc10_29.2.pack.elem.load), !dbg !221
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds [2 x i64], ptr %.loc10_23.pack, i32 0, i32 0
// CHECK:STDOUT:   store i64 %P.call.loc10_35, ptr %pack.elem, align 8
// CHECK:STDOUT:   %.loc10_29.2.pack.elem1 = getelementptr inbounds [2 x i64], ptr %x, i32 0, i32 1, !dbg !220
// CHECK:STDOUT:   %.loc10_29.2.pack.elem.load2 = load i64, ptr %.loc10_29.2.pack.elem1, align 8, !dbg !220
// CHECK:STDOUT:   %P.call.loc10_353 = call i64 @_CP.Main(i64 %.loc10_29.2.pack.elem.load2), !dbg !221
// CHECK:STDOUT:   %pack.elem4 = getelementptr inbounds [2 x i64], ptr %.loc10_23.pack, i32 0, i32 1
// CHECK:STDOUT:   store i64 %P.call.loc10_353, ptr %pack.elem4, align 8
// CHECK:STDOUT:   %P.call.loc10_41 = call i64 @_CP.Main(i64 9), !dbg !222
// CHECK:STDOUT:   %Digits.call = call i64 @_CDigits.Main.91a8a89714fbc21c(i64 %P.call.loc10_20, ptr %.loc10_23.pack, i64 %P.call.loc10_41), !dbg !223
// CHECK:STDOUT:   ret i64 %Digits.call, !dbg !226
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CDigits.Main.91a8a89714fbc21c(i64 %first, ptr %mid, i64 %last) #0 !dbg !228 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 %first, !dbg !238
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!204}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !36 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !37 = !{!36}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !44 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !45 = !{!36, !44}
// CHECK:STDOUT: !46 = !DISubroutineType(types: !45)
// CHECK:STDOUT: !203 = !DIFile(filename: "arg_order.carbon", directory: "")
// CHECK:STDOUT: !204 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !203, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !207 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !203, line: 13, type: !38, spFlags: DISPFlagDefinition, unit: !204)
// CHECK:STDOUT: !211 = !DILocation(line: 14, column: 10, scope: !207)
// CHECK:STDOUT: !212 = !DILocation(line: 14, column: 3, scope: !207)
// CHECK:STDOUT: !213 = distinct !DISubprogram(name: "Plain", linkageName: "_CPlain.Main.91a8a89714fbc21c", scope: null, file: !203, line: 9, type: !46, spFlags: DISPFlagDefinition, unit: !204, retainedNodes: !227)
// CHECK:STDOUT: !214 = !DILocalVariable(arg: 1, scope: !213, type: !44)
// CHECK:STDOUT: !218 = !DILocation(line: 10, column: 17, scope: !213)
// CHECK:STDOUT: !219 = !DILocation(line: 10, column: 23, scope: !213)
// CHECK:STDOUT: !220 = !DILocation(line: 10, column: 29, scope: !213)
// CHECK:STDOUT: !221 = !DILocation(line: 10, column: 27, scope: !213)
// CHECK:STDOUT: !222 = !DILocation(line: 10, column: 38, scope: !213)
// CHECK:STDOUT: !223 = !DILocation(line: 10, column: 10, scope: !213)
// CHECK:STDOUT: !224 = !{!36, !36, !44, !36}
// CHECK:STDOUT: !225 = !DISubroutineType(types: !224)
// CHECK:STDOUT: !226 = !DILocation(line: 10, column: 3, scope: !213)
// CHECK:STDOUT: !227 = !{!214}
// CHECK:STDOUT: !228 = distinct !DISubprogram(name: "Digits", linkageName: "_CDigits.Main.91a8a89714fbc21c", scope: null, file: !203, line: 5, type: !225, spFlags: DISPFlagDefinition, unit: !204, retainedNodes: !239)
// CHECK:STDOUT: !229 = !DILocalVariable(arg: 1, scope: !228, type: !36)
// CHECK:STDOUT: !230 = !DILocalVariable(arg: 2, scope: !228, type: !44)
// CHECK:STDOUT: !231 = !DILocalVariable(arg: 3, scope: !228, type: !36)
// CHECK:STDOUT: !238 = !DILocation(line: 6, column: 3, scope: !228)
// CHECK:STDOUT: !239 = !{!229, !230, !231}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'forward_converted_field.carbon'
// CHECK:STDOUT: source_filename = "forward_converted_field.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @"_CConvert.Wrap.Main:ImplicitAs.91c23f20d9f8e694.Core"(ptr %self) #0 !dbg !242 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_40.1.n = getelementptr inbounds nuw { i64 }, ptr %self, i32 0, i32 0, !dbg !247
// CHECK:STDOUT:   %.loc8_40.2 = load i64, ptr %.loc8_40.1.n, align 8, !dbg !247
// CHECK:STDOUT:   ret i64 %.loc8_40.2, !dbg !248
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main(ptr %h, ptr %k) #0 !dbg !250 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc28_18.2.pack = alloca [2 x ptr], align 8, !dbg !257
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc28_18.2.pack), !dbg !257
// CHECK:STDOUT:   %.loc28_18.2.pack.elem = getelementptr inbounds [2 x ptr], ptr %.loc28_18.2.pack, i32 0, i32 0, !dbg !257
// CHECK:STDOUT:   store ptr %h, ptr %.loc28_18.2.pack.elem, align 8, !dbg !257
// CHECK:STDOUT:   %.loc28_18.2.pack.elem1 = getelementptr inbounds [2 x ptr], ptr %.loc28_18.2.pack, i32 0, i32 1, !dbg !257
// CHECK:STDOUT:   store ptr %k, ptr %.loc28_18.2.pack.elem1, align 8, !dbg !257
// CHECK:STDOUT:   %SumHeld.call = call i64 @_CSumHeld.Main.91a8a89714fbc21c(ptr %.loc28_18.2.pack), !dbg !259
// CHECK:STDOUT:   ret i64 %SumHeld.call, !dbg !260
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSumHeld.Main.91a8a89714fbc21c(ptr %h) #0 !dbg !262 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_14.1.pack = alloca [2 x ptr], align 8, !dbg !267
// CHECK:STDOUT:   %.loc24_14.2.pack = alloca [2 x i64], align 8, !dbg !267
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc24_14.1.pack), !dbg !267
// CHECK:STDOUT:   %.loc24_18.2.pack.elem = getelementptr inbounds [2 x ptr], ptr %h, i32 0, i32 0, !dbg !268
// CHECK:STDOUT:   %.loc24_18.2.pack.elem.load = load ptr, ptr %.loc24_18.2.pack.elem, align 8, !dbg !268
// CHECK:STDOUT:   %.loc24_24.1.w = getelementptr inbounds nuw { { i64 } }, ptr %.loc24_18.2.pack.elem.load, i32 0, i32 0, !dbg !268
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds [2 x ptr], ptr %.loc24_14.1.pack, i32 0, i32 0
// CHECK:STDOUT:   store ptr %.loc24_24.1.w, ptr %pack.elem, align 8
// CHECK:STDOUT:   %.loc24_18.2.pack.elem1 = getelementptr inbounds [2 x ptr], ptr %h, i32 0, i32 1, !dbg !268
// CHECK:STDOUT:   %.loc24_18.2.pack.elem.load2 = load ptr, ptr %.loc24_18.2.pack.elem1, align 8, !dbg !268
// CHECK:STDOUT:   %.loc24_24.1.w3 = getelementptr inbounds nuw { { i64 } }, ptr %.loc24_18.2.pack.elem.load2, i32 0, i32 0, !dbg !268
// CHECK:STDOUT:   %pack.elem4 = getelementptr inbounds [2 x ptr], ptr %.loc24_14.1.pack, i32 0, i32 1
// CHECK:STDOUT:   store ptr %.loc24_24.1.w3, ptr %pack.elem4, align 8
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc24_14.2.pack), !dbg !267
// CHECK:STDOUT:   %.loc24_14.5.pack.elem = getelementptr inbounds [2 x ptr], ptr %.loc24_14.1.pack, i32 0, i32 0, !dbg !267
// CHECK:STDOUT:   %.loc24_14.5.pack.elem.load = load ptr, ptr %.loc24_14.5.pack.elem, align 8, !dbg !267
// CHECK:STDOUT:   %Wrap.as.ImplicitAs.impl.Convert.call = call i64 @"_CConvert.Wrap.Main:ImplicitAs.91c23f20d9f8e694.Core"(ptr %.loc24_14.5.pack.elem.load), !dbg !267
// CHECK:STDOUT:   %pack.elem5 = getelementptr inbounds [2 x i64], ptr %.loc24_14.2.pack, i32 0, i32 0
// CHECK:STDOUT:   store i64 %Wrap.as.ImplicitAs.impl.Convert.call, ptr %pack.elem5, align 8
// CHECK:STDOUT:   %.loc24_14.5.pack.elem6 = getelementptr inbounds [2 x ptr], ptr %.loc24_14.1.pack, i32 0, i32 1, !dbg !267
// CHECK:STDOUT:   %.loc24_14.5.pack.elem.load7 = load ptr, ptr %.loc24_14.5.pack.elem6, align 8, !dbg !267
// CHECK:STDOUT:   %Wrap.as.ImplicitAs.impl.Convert.call8 = call i64 @"_CConvert.Wrap.Main:ImplicitAs.91c23f20d9f8e694.Core"(ptr %.loc24_14.5.pack.elem.load7), !dbg !267
// CHECK:STDOUT:   %pack.elem9 = getelementptr inbounds [2 x i64], ptr %.loc24_14.2.pack, i32 0, i32 1
// CHECK:STDOUT:   store i64 %Wrap.as.ImplicitAs.impl.Convert.call8, ptr %pack.elem9, align 8
// CHECK:STDOUT:   %Sum.call = call i64 @_CSum.Main.91a8a89714fbc21c(ptr %.loc24_14.2.pack), !dbg !269
// CHECK:STDOUT:   ret i64 %Sum.call, !dbg !270
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSum.Main.91a8a89714fbc21c(ptr %n) #0 !dbg !272 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %total.var = alloca i64, align 8, !dbg !277
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %total.var), !dbg !277
// CHECK:STDOUT:   store i64 0, ptr %total.var, align 8, !dbg !277
// CHECK:STDOUT:   %.loc19_26.2.pack.elem = getelementptr inbounds [2 x i64], ptr %n, i32 0, i32 0, !dbg !282
// CHECK:STDOUT:   %.loc19_26.2.pack.elem.load = load i64, ptr %.loc19_26.2.pack.elem, align 8, !dbg !282
// CHECK:STDOUT:   %.loc19_19 = load i64, ptr %total.var, align 8, !dbg !281
// CHECK:STDOUT:   %Add.call = add i64 %.loc19_19, %.loc19_26.2.pack.elem.load, !dbg !283
// CHECK:STDOUT:   store i64 %Add.call, ptr %total.var, align 8, !dbg !280
// CHECK:STDOUT:   %.loc19_26.2.pack.elem1 = getelementptr inbounds [2 x i64], ptr %n, i32 0, i32 1, !dbg !282
// CHECK:STDOUT:   %.loc19_26.2.pack.elem.load2 = load i64, ptr %.loc19_26.2.pack.elem1, align 8, !dbg !282
// CHECK:STDOUT:   %.loc19_193 = load i64, ptr %total.var, align 8, !dbg !281
// CHECK:STDOUT:   %Add.call4 = add i64 %.loc19_193, %.loc19_26.2.pack.elem.load2, !dbg !283
// CHECK:STDOUT:   store i64 %Add.call4, ptr %total.var, align 8, !dbg !280
// CHECK:STDOUT:   %.loc20 = load i64, ptr %total.var, align 8, !dbg !284
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %total.var), !dbg !277
// CHECK:STDOUT:   ret i64 %.loc20, !dbg !285
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !287 {
// CHECK:STDOUT:   ret void, !dbg !292
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!241}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !26 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !36 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !44 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !45 = !{!36, !44}
// CHECK:STDOUT: !46 = !DISubroutineType(types: !45)
// CHECK:STDOUT: !66 = !{null, !36}
// CHECK:STDOUT: !67 = !DISubroutineType(types: !66)
// CHECK:STDOUT: !158 = !{!36, !44, !44}
// CHECK:STDOUT: !159 = !DISubroutineType(types: !158)
// CHECK:STDOUT: !240 = !DIFile(filename: "forward_converted_field.carbon", directory: "")
// CHECK:STDOUT: !241 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !240, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !242 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.Wrap.Main:ImplicitAs.91c23f20d9f8e694.Core", scope: null, file: !240, line: 8, type: !46, spFlags: DISPFlagDefinition, unit: !241, retainedNodes: !249)
// CHECK:STDOUT: !243 = !DILocalVariable(arg: 1, scope: !242, type: !44)
// CHECK:STDOUT: !247 = !DILocation(line: 8, column: 36, scope: !242)
// CHECK:STDOUT: !248 = !DILocation(line: 8, column: 29, scope: !242)
// CHECK:STDOUT: !249 = !{!243}
// CHECK:STDOUT: !250 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !240, line: 27, type: !159, spFlags: DISPFlagDefinition, unit: !241, retainedNodes: !261)
// CHECK:STDOUT: !251 = !DILocalVariable(arg: 1, scope: !250, type: !44)
// CHECK:STDOUT: !252 = !DILocalVariable(arg: 2, scope: !250, type: !44)
// CHECK:STDOUT: !257 = !DILocation(line: 28, column: 18, scope: !250)
// CHECK:STDOUT: !259 = !DILocation(line: 28, column: 10, scope: !250)
// CHECK:STDOUT: !260 = !DILocation(line: 28, column: 3, scope: !250)
// CHECK:STDOUT: !261 = !{!251, !252}
// CHECK:STDOUT: !262 = distinct !DISubprogram(name: "SumHeld", linkageName: "_CSumHeld.Main.91a8a89714fbc21c", scope: null, file: !240, line: 23, type: !46, spFlags: DISPFlagDefinition, unit: !241, retainedNodes: !271)
// CHECK:STDOUT: !263 = !DILocalVariable(arg: 1, scope: !262, type: !44)
// CHECK:STDOUT: !267 = !DILocation(line: 24, column: 14, scope: !262)
// CHECK:STDOUT: !268 = !DILocation(line: 24, column: 18, scope: !262)
// CHECK:STDOUT: !269 = !DILocation(line: 24, column: 10, scope: !262)
// CHECK:STDOUT: !270 = !DILocation(line: 24, column: 3, scope: !262)
// CHECK:STDOUT: !271 = !{!263}
// CHECK:STDOUT: !272 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum.Main.91a8a89714fbc21c", scope: null, file: !240, line: 17, type: !46, spFlags: DISPFlagDefinition, unit: !241, retainedNodes: !286)
// CHECK:STDOUT: !273 = !DILocalVariable(arg: 1, scope: !272, type: !44)
// CHECK:STDOUT: !277 = !DILocation(line: 18, column: 3, scope: !272)
// CHECK:STDOUT: !280 = !DILocation(line: 19, column: 7, scope: !272)
// CHECK:STDOUT: !281 = !DILocation(line: 19, column: 19, scope: !272)
// CHECK:STDOUT: !282 = !DILocation(line: 19, column: 26, scope: !272)
// CHECK:STDOUT: !283 = !DILocation(line: 19, column: 15, scope: !272)
// CHECK:STDOUT: !284 = !DILocation(line: 20, column: 10, scope: !272)
// CHECK:STDOUT: !285 = !DILocation(line: 20, column: 3, scope: !272)
// CHECK:STDOUT: !286 = !{!273}
// CHECK:STDOUT: !287 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !26, line: 32, type: !67, spFlags: DISPFlagDefinition, unit: !241, retainedNodes: !293)
// CHECK:STDOUT: !288 = !DILocalVariable(arg: 1, scope: !287, type: !36)
// CHECK:STDOUT: !292 = !DILocation(line: 32, column: 1, scope: !287)
// CHECK:STDOUT: !293 = !{!288}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'padded_element.carbon'
// CHECK:STDOUT: source_filename = "padded_element.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Main(ptr sret(<{ i32, i1 }>) %return, i32 %a) #0 !dbg !298 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_67.2.a = getelementptr inbounds nuw <{ i32, i1 }>, ptr %return, i32 0, i32 0, !dbg !304
// CHECK:STDOUT:   store i32 %a, ptr %.loc7_67.2.a, align 4, !dbg !304
// CHECK:STDOUT:   %.loc7_67.4.b = getelementptr inbounds nuw <{ i32, i1 }>, ptr %return, i32 0, i32 1, !dbg !304
// CHECK:STDOUT:   store i8 1, ptr %.loc7_67.4.b, align 1, !dbg !304
// CHECK:STDOUT:   ret void, !dbg !305
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCall.Main() #0 !dbg !307 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_21.1.temp = alloca <{ i32, i1 }>, align 4, !dbg !310
// CHECK:STDOUT:   %.loc16_30.1.temp = alloca <{ i32, i1 }>, align 4, !dbg !311
// CHECK:STDOUT:   %.loc16_39.1.temp = alloca <{ i32, i1 }>, align 4, !dbg !312
// CHECK:STDOUT:   %struct.loc16_21 = alloca <{ i32, i1 }>, align 4, !dbg !310
// CHECK:STDOUT:   %struct.loc16_30 = alloca <{ i32, i1 }>, align 4, !dbg !311
// CHECK:STDOUT:   %struct.loc16_39 = alloca <{ i32, i1 }>, align 4, !dbg !312
// CHECK:STDOUT:   %.loc16_21.9.pack = alloca [3 x ptr], align 8, !dbg !310
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_21.1.temp), !dbg !310
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.loc16_21.1.temp, i32 1), !dbg !310
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_30.1.temp), !dbg !311
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.loc16_30.1.temp, i32 2), !dbg !311
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_39.1.temp), !dbg !312
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.loc16_39.1.temp, i32 4), !dbg !312
// CHECK:STDOUT:   %.loc16_21.4.a = getelementptr inbounds nuw <{ i32, i1 }>, ptr %.loc16_21.1.temp, i32 0, i32 0, !dbg !310
// CHECK:STDOUT:   %.loc16_21.5 = load i32, ptr %.loc16_21.4.a, align 4, !dbg !310
// CHECK:STDOUT:   %.loc16_21.6.b = getelementptr inbounds nuw <{ i32, i1 }>, ptr %.loc16_21.1.temp, i32 0, i32 1, !dbg !310
// CHECK:STDOUT:   %.loc16_21.7 = load i8, ptr %.loc16_21.6.b, align 1, !dbg !310
// CHECK:STDOUT:   %.loc16_21.71 = trunc i8 %.loc16_21.7 to i1, !dbg !310
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %struct.loc16_21), !dbg !310
// CHECK:STDOUT:   %struct.loc16_212 = getelementptr inbounds nuw <{ i32, i1 }>, ptr %struct.loc16_21, i32 0, i32 0, !dbg !310
// CHECK:STDOUT:   store i32 %.loc16_21.5, ptr %struct.loc16_212, align 4, !dbg !310
// CHECK:STDOUT:   %struct.loc16_213 = getelementptr inbounds nuw <{ i32, i1 }>, ptr %struct.loc16_21, i32 0, i32 1, !dbg !310
// CHECK:STDOUT:   %struct.loc16_214 = zext i1 %.loc16_21.71 to i8, !dbg !310
// CHECK:STDOUT:   store i8 %struct.loc16_214, ptr %struct.loc16_213, align 1, !dbg !310
// CHECK:STDOUT:   %.loc16_30.3.a = getelementptr inbounds nuw <{ i32, i1 }>, ptr %.loc16_30.1.temp, i32 0, i32 0, !dbg !311
// CHECK:STDOUT:   %.loc16_30.4 = load i32, ptr %.loc16_30.3.a, align 4, !dbg !311
// CHECK:STDOUT:   %.loc16_30.5.b = getelementptr inbounds nuw <{ i32, i1 }>, ptr %.loc16_30.1.temp, i32 0, i32 1, !dbg !311
// CHECK:STDOUT:   %.loc16_30.6 = load i8, ptr %.loc16_30.5.b, align 1, !dbg !311
// CHECK:STDOUT:   %.loc16_30.65 = trunc i8 %.loc16_30.6 to i1, !dbg !311
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %struct.loc16_30), !dbg !311
// CHECK:STDOUT:   %struct.loc16_306 = getelementptr inbounds nuw <{ i32, i1 }>, ptr %struct.loc16_30, i32 0, i32 0, !dbg !311
// CHECK:STDOUT:   store i32 %.loc16_30.4, ptr %struct.loc16_306, align 4, !dbg !311
// CHECK:STDOUT:   %struct.loc16_307 = getelementptr inbounds nuw <{ i32, i1 }>, ptr %struct.loc16_30, i32 0, i32 1, !dbg !311
// CHECK:STDOUT:   %struct.loc16_308 = zext i1 %.loc16_30.65 to i8, !dbg !311
// CHECK:STDOUT:   store i8 %struct.loc16_308, ptr %struct.loc16_307, align 1, !dbg !311
// CHECK:STDOUT:   %.loc16_39.3.a = getelementptr inbounds nuw <{ i32, i1 }>, ptr %.loc16_39.1.temp, i32 0, i32 0, !dbg !312
// CHECK:STDOUT:   %.loc16_39.4 = load i32, ptr %.loc16_39.3.a, align 4, !dbg !312
// CHECK:STDOUT:   %.loc16_39.5.b = getelementptr inbounds nuw <{ i32, i1 }>, ptr %.loc16_39.1.temp, i32 0, i32 1, !dbg !312
// CHECK:STDOUT:   %.loc16_39.6 = load i8, ptr %.loc16_39.5.b, align 1, !dbg !312
// CHECK:STDOUT:   %.loc16_39.69 = trunc i8 %.loc16_39.6 to i1, !dbg !312
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %struct.loc16_39), !dbg !312
// CHECK:STDOUT:   %struct.loc16_3910 = getelementptr inbounds nuw <{ i32, i1 }>, ptr %struct.loc16_39, i32 0, i32 0, !dbg !312
// CHECK:STDOUT:   store i32 %.loc16_39.4, ptr %struct.loc16_3910, align 4, !dbg !312
// CHECK:STDOUT:   %struct.loc16_3911 = getelementptr inbounds nuw <{ i32, i1 }>, ptr %struct.loc16_39, i32 0, i32 1, !dbg !312
// CHECK:STDOUT:   %struct.loc16_3912 = zext i1 %.loc16_39.69 to i8, !dbg !312
// CHECK:STDOUT:   store i8 %struct.loc16_3912, ptr %struct.loc16_3911, align 1, !dbg !312
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_21.9.pack), !dbg !310
// CHECK:STDOUT:   %.loc16_21.9.pack.elem = getelementptr inbounds [3 x ptr], ptr %.loc16_21.9.pack, i32 0, i32 0, !dbg !310
// CHECK:STDOUT:   store ptr %struct.loc16_21, ptr %.loc16_21.9.pack.elem, align 8, !dbg !310
// CHECK:STDOUT:   %.loc16_21.9.pack.elem13 = getelementptr inbounds [3 x ptr], ptr %.loc16_21.9.pack, i32 0, i32 1, !dbg !310
// CHECK:STDOUT:   store ptr %struct.loc16_30, ptr %.loc16_21.9.pack.elem13, align 8, !dbg !310
// CHECK:STDOUT:   %.loc16_21.9.pack.elem14 = getelementptr inbounds [3 x ptr], ptr %.loc16_21.9.pack, i32 0, i32 2, !dbg !310
// CHECK:STDOUT:   store ptr %struct.loc16_39, ptr %.loc16_21.9.pack.elem14, align 8, !dbg !310
// CHECK:STDOUT:   %SumA.call = call i32 @_CSumA.Main.935b24abbbc86de3(ptr %.loc16_21.9.pack), !dbg !313
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8428c86d3ba850cf(ptr %.loc16_39.1.temp), !dbg !312
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8428c86d3ba850cf(ptr %.loc16_30.1.temp), !dbg !311
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8428c86d3ba850cf(ptr %.loc16_21.1.temp), !dbg !310
// CHECK:STDOUT:   ret i32 %SumA.call, !dbg !316
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.2149b6c8690cc8bc:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !317 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_39.1.b = getelementptr inbounds nuw <{ i32, i1 }>, ptr %self, i32 0, i32 1, !dbg !319
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.29e6aa423646b61a(ptr %.loc16_39.1.b), !dbg !319
// CHECK:STDOUT:   %.loc16_39.4.a = getelementptr inbounds nuw <{ i32, i1 }>, ptr %self, i32 0, i32 0, !dbg !319
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc16_39.4.a), !dbg !319
// CHECK:STDOUT:   ret void, !dbg !319
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CSumA.Main.935b24abbbc86de3(ptr %x) #0 !dbg !321 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %total.var = alloca i32, align 4, !dbg !326
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %total.var), !dbg !326
// CHECK:STDOUT:   store i32 0, ptr %total.var, align 4, !dbg !326
// CHECK:STDOUT:   %.loc11_26.2.pack.elem = getelementptr inbounds [3 x ptr], ptr %x, i32 0, i32 0, !dbg !331
// CHECK:STDOUT:   %.loc11_26.2.pack.elem.load = load ptr, ptr %.loc11_26.2.pack.elem, align 8, !dbg !331
// CHECK:STDOUT:   %.loc11_32.a = getelementptr inbounds nuw <{ i32, i1 }>, ptr %.loc11_26.2.pack.elem.load, i32 0, i32 0, !dbg !331
// CHECK:STDOUT:   %.loc11_32.a.load = load i32, ptr %.loc11_32.a, align 4, !dbg !331
// CHECK:STDOUT:   %.loc11_19 = load i32, ptr %total.var, align 4, !dbg !330
// CHECK:STDOUT:   %Add.call = add i32 %.loc11_19, %.loc11_32.a.load, !dbg !332
// CHECK:STDOUT:   store i32 %Add.call, ptr %total.var, align 4, !dbg !329
// CHECK:STDOUT:   %.loc11_26.2.pack.elem1 = getelementptr inbounds [3 x ptr], ptr %x, i32 0, i32 1, !dbg !331
// CHECK:STDOUT:   %.loc11_26.2.pack.elem.load2 = load ptr, ptr %.loc11_26.2.pack.elem1, align 8, !dbg !331
// CHECK:STDOUT:   %.loc11_32.a3 = getelementptr inbounds nuw <{ i32, i1 }>, ptr %.loc11_26.2.pack.elem.load2, i32 0, i32 0, !dbg !331
// CHECK:STDOUT:   %.loc11_32.a.load4 = load i32, ptr %.loc11_32.a3, align 4, !dbg !331
// CHECK:STDOUT:   %.loc11_195 = load i32, ptr %total.var, align 4, !dbg !330
// CHECK:STDOUT:   %Add.call6 = add i32 %.loc11_195, %.loc11_32.a.load4, !dbg !332
// CHECK:STDOUT:   store i32 %Add.call6, ptr %total.var, align 4, !dbg !329
// CHECK:STDOUT:   %.loc11_26.2.pack.elem7 = getelementptr inbounds [3 x ptr], ptr %x, i32 0, i32 2, !dbg !331
// CHECK:STDOUT:   %.loc11_26.2.pack.elem.load8 = load ptr, ptr %.loc11_26.2.pack.elem7, align 8, !dbg !331
// CHECK:STDOUT:   %.loc11_32.a9 = getelementptr inbounds nuw <{ i32, i1 }>, ptr %.loc11_26.2.pack.elem.load8, i32 0, i32 0, !dbg !331
// CHECK:STDOUT:   %.loc11_32.a.load10 = load i32, ptr %.loc11_32.a9, align 4, !dbg !331
// CHECK:STDOUT:   %.loc11_1911 = load i32, ptr %total.var, align 4, !dbg !330
// CHECK:STDOUT:   %Add.call12 = add i32 %.loc11_1911, %.loc11_32.a.load10, !dbg !332
// CHECK:STDOUT:   store i32 %Add.call12, ptr %total.var, align 4, !dbg !329
// CHECK:STDOUT:   %.loc12 = load i32, ptr %total.var, align 4, !dbg !333
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %total.var), !dbg !326
// CHECK:STDOUT:   ret i32 %.loc12, !dbg !334
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.8428c86d3ba850cf(ptr %t) #0 !dbg !336 {
// CHECK:STDOUT:   call void @"_COp.2149b6c8690cc8bc:core.SubobjectDestroy.Core"(ptr %t), !dbg !340
// CHECK:STDOUT:   ret void, !dbg !341
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.29e6aa423646b61a(ptr %t) #0 !dbg !343 {
// CHECK:STDOUT:   ret void, !dbg !348
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !350 {
// CHECK:STDOUT:   ret void, !dbg !355
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 7, 6, 5, 4, 3, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.8428c86d3ba850cf, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!295}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !26 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !44 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !117 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !118 = !{!117}
// CHECK:STDOUT: !119 = !DISubroutineType(types: !118)
// CHECK:STDOUT: !123 = !{null, !44}
// CHECK:STDOUT: !124 = !DISubroutineType(types: !123)
// CHECK:STDOUT: !142 = !{null, !117}
// CHECK:STDOUT: !143 = !DISubroutineType(types: !142)
// CHECK:STDOUT: !294 = !DIFile(filename: "padded_element.carbon", directory: "")
// CHECK:STDOUT: !295 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !294, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !296 = !{!44, !117}
// CHECK:STDOUT: !297 = !DISubroutineType(types: !296)
// CHECK:STDOUT: !298 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main", scope: null, file: !294, line: 7, type: !297, spFlags: DISPFlagDefinition, unit: !295, retainedNodes: !306)
// CHECK:STDOUT: !299 = !DILocalVariable(arg: 1, scope: !298, type: !117)
// CHECK:STDOUT: !304 = !DILocation(line: 7, column: 49, scope: !298)
// CHECK:STDOUT: !305 = !DILocation(line: 7, column: 42, scope: !298)
// CHECK:STDOUT: !306 = !{!299}
// CHECK:STDOUT: !307 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !294, line: 15, type: !119, spFlags: DISPFlagDefinition, unit: !295)
// CHECK:STDOUT: !310 = !DILocation(line: 16, column: 15, scope: !307)
// CHECK:STDOUT: !311 = !DILocation(line: 16, column: 24, scope: !307)
// CHECK:STDOUT: !312 = !DILocation(line: 16, column: 33, scope: !307)
// CHECK:STDOUT: !313 = !DILocation(line: 16, column: 10, scope: !307)
// CHECK:STDOUT: !314 = !{!117, !44}
// CHECK:STDOUT: !315 = !DISubroutineType(types: !314)
// CHECK:STDOUT: !316 = !DILocation(line: 16, column: 3, scope: !307)
// CHECK:STDOUT: !317 = distinct !DISubprogram(name: "Op", linkageName: "_COp.2149b6c8690cc8bc:core.SubobjectDestroy.Core", scope: null, file: !294, line: 16, type: !124, spFlags: DISPFlagDefinition, unit: !295, retainedNodes: !320)
// CHECK:STDOUT: !318 = !DILocalVariable(arg: 1, scope: !317, type: !44)
// CHECK:STDOUT: !319 = !DILocation(line: 16, column: 33, scope: !317)
// CHECK:STDOUT: !320 = !{!318}
// CHECK:STDOUT: !321 = distinct !DISubprogram(name: "SumA", linkageName: "_CSumA.Main.935b24abbbc86de3", scope: null, file: !294, line: 9, type: !315, spFlags: DISPFlagDefinition, unit: !295, retainedNodes: !335)
// CHECK:STDOUT: !322 = !DILocalVariable(arg: 1, scope: !321, type: !44)
// CHECK:STDOUT: !326 = !DILocation(line: 10, column: 3, scope: !321)
// CHECK:STDOUT: !329 = !DILocation(line: 11, column: 7, scope: !321)
// CHECK:STDOUT: !330 = !DILocation(line: 11, column: 19, scope: !321)
// CHECK:STDOUT: !331 = !DILocation(line: 11, column: 26, scope: !321)
// CHECK:STDOUT: !332 = !DILocation(line: 11, column: 15, scope: !321)
// CHECK:STDOUT: !333 = !DILocation(line: 12, column: 10, scope: !321)
// CHECK:STDOUT: !334 = !DILocation(line: 12, column: 3, scope: !321)
// CHECK:STDOUT: !335 = !{!322}
// CHECK:STDOUT: !336 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.8428c86d3ba850cf", scope: null, file: !26, line: 32, type: !124, spFlags: DISPFlagDefinition, unit: !295, retainedNodes: !342)
// CHECK:STDOUT: !337 = !DILocalVariable(arg: 1, scope: !336, type: !44)
// CHECK:STDOUT: !340 = !DILocation(line: 34, column: 5, scope: !336)
// CHECK:STDOUT: !341 = !DILocation(line: 32, column: 1, scope: !336)
// CHECK:STDOUT: !342 = !{!337}
// CHECK:STDOUT: !343 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.29e6aa423646b61a", scope: null, file: !26, line: 32, type: !124, spFlags: DISPFlagDefinition, unit: !295, retainedNodes: !349)
// CHECK:STDOUT: !344 = !DILocalVariable(arg: 1, scope: !343, type: !44)
// CHECK:STDOUT: !348 = !DILocation(line: 32, column: 1, scope: !343)
// CHECK:STDOUT: !349 = !{!344}
// CHECK:STDOUT: !350 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !26, line: 32, type: !143, spFlags: DISPFlagDefinition, unit: !295, retainedNodes: !356)
// CHECK:STDOUT: !351 = !DILocalVariable(arg: 1, scope: !350, type: !117)
// CHECK:STDOUT: !355 = !DILocation(line: 32, column: 1, scope: !350)
// CHECK:STDOUT: !356 = !{!351}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'lib.carbon'
// CHECK:STDOUT: source_filename = "lib.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!358}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !357 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !358 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !357, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use.carbon'
// CHECK:STDOUT: source_filename = "use.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @.9c2.loc6_18.5 = internal constant [2 x i64] [i64 1, i64 2]
// CHECK:STDOUT: @.470.loc6_29.5 = internal constant [3 x i64] [i64 3, i64 4, i64 5]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCall.Main() #0 !dbg !361 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Sum.call.loc6_22 = call i64 @_CSum.Main.91a8a89714fbc21c(ptr @.9c2.loc6_18.5), !dbg !365
// CHECK:STDOUT:   %Sum.call.loc6_36 = call i64 @_CSum.Main.935b24abbbc86de3(ptr @.470.loc6_29.5), !dbg !367
// CHECK:STDOUT:   %Add.call = add i64 %Sum.call.loc6_22, %Sum.call.loc6_36, !dbg !368
// CHECK:STDOUT:   ret i64 %Add.call, !dbg !369
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSum.Main.91a8a89714fbc21c(ptr %n) #0 !dbg !370 {
// CHECK:STDOUT:   %1 = alloca i64, align 8, !dbg !375
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !375
// CHECK:STDOUT:   store i64 0, ptr %1, align 8, !dbg !375
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds [2 x i64], ptr %n, i32 0, i32 0, !dbg !380
// CHECK:STDOUT:   %pack.elem.load = load i64, ptr %pack.elem, align 8, !dbg !380
// CHECK:STDOUT:   %2 = load i64, ptr %1, align 8, !dbg !379
// CHECK:STDOUT:   %3 = add i64 %2, %pack.elem.load, !dbg !381
// CHECK:STDOUT:   store i64 %3, ptr %1, align 8, !dbg !378
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds [2 x i64], ptr %n, i32 0, i32 1, !dbg !380
// CHECK:STDOUT:   %pack.elem.load2 = load i64, ptr %pack.elem1, align 8, !dbg !380
// CHECK:STDOUT:   %4 = load i64, ptr %1, align 8, !dbg !379
// CHECK:STDOUT:   %5 = add i64 %4, %pack.elem.load2, !dbg !381
// CHECK:STDOUT:   store i64 %5, ptr %1, align 8, !dbg !378
// CHECK:STDOUT:   %6 = load i64, ptr %1, align 8, !dbg !382
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %1), !dbg !375
// CHECK:STDOUT:   ret i64 %6, !dbg !383
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSum.Main.935b24abbbc86de3(ptr %n) #0 !dbg !385 {
// CHECK:STDOUT:   %1 = alloca i64, align 8, !dbg !390
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !390
// CHECK:STDOUT:   store i64 0, ptr %1, align 8, !dbg !390
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds [3 x i64], ptr %n, i32 0, i32 0, !dbg !395
// CHECK:STDOUT:   %pack.elem.load = load i64, ptr %pack.elem, align 8, !dbg !395
// CHECK:STDOUT:   %2 = load i64, ptr %1, align 8, !dbg !394
// CHECK:STDOUT:   %3 = add i64 %2, %pack.elem.load, !dbg !396
// CHECK:STDOUT:   store i64 %3, ptr %1, align 8, !dbg !393
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds [3 x i64], ptr %n, i32 0, i32 1, !dbg !395
// CHECK:STDOUT:   %pack.elem.load2 = load i64, ptr %pack.elem1, align 8, !dbg !395
// CHECK:STDOUT:   %4 = load i64, ptr %1, align 8, !dbg !394
// CHECK:STDOUT:   %5 = add i64 %4, %pack.elem.load2, !dbg !396
// CHECK:STDOUT:   store i64 %5, ptr %1, align 8, !dbg !393
// CHECK:STDOUT:   %pack.elem3 = getelementptr inbounds [3 x i64], ptr %n, i32 0, i32 2, !dbg !395
// CHECK:STDOUT:   %pack.elem.load4 = load i64, ptr %pack.elem3, align 8, !dbg !395
// CHECK:STDOUT:   %6 = load i64, ptr %1, align 8, !dbg !394
// CHECK:STDOUT:   %7 = add i64 %6, %pack.elem.load4, !dbg !396
// CHECK:STDOUT:   store i64 %7, ptr %1, align 8, !dbg !393
// CHECK:STDOUT:   %8 = load i64, ptr %1, align 8, !dbg !397
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %1), !dbg !390
// CHECK:STDOUT:   ret i64 %8, !dbg !398
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !400 {
// CHECK:STDOUT:   ret void, !dbg !405
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.7e9df21fc3951ad1, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!360}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !26 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !36 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !37 = !{!36}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !44 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !45 = !{!36, !44}
// CHECK:STDOUT: !46 = !DISubroutineType(types: !45)
// CHECK:STDOUT: !66 = !{null, !36}
// CHECK:STDOUT: !67 = !DISubroutineType(types: !66)
// CHECK:STDOUT: !357 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !359 = !DIFile(filename: "use.carbon", directory: "")
// CHECK:STDOUT: !360 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !359, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !361 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !359, line: 5, type: !38, spFlags: DISPFlagDefinition, unit: !360)
// CHECK:STDOUT: !365 = !DILocation(line: 6, column: 14, scope: !361)
// CHECK:STDOUT: !367 = !DILocation(line: 6, column: 25, scope: !361)
// CHECK:STDOUT: !368 = !DILocation(line: 6, column: 10, scope: !361)
// CHECK:STDOUT: !369 = !DILocation(line: 6, column: 3, scope: !361)
// CHECK:STDOUT: !370 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum.Main.91a8a89714fbc21c", scope: null, file: !357, line: 5, type: !46, spFlags: DISPFlagDefinition, unit: !360, retainedNodes: !384)
// CHECK:STDOUT: !371 = !DILocalVariable(arg: 1, scope: !370, type: !44)
// CHECK:STDOUT: !375 = !DILocation(line: 6, column: 3, scope: !370)
// CHECK:STDOUT: !378 = !DILocation(line: 7, column: 7, scope: !370)
// CHECK:STDOUT: !379 = !DILocation(line: 7, column: 19, scope: !370)
// CHECK:STDOUT: !380 = !DILocation(line: 7, column: 26, scope: !370)
// CHECK:STDOUT: !381 = !DILocation(line: 7, column: 15, scope: !370)
// CHECK:STDOUT: !382 = !DILocation(line: 8, column: 10, scope: !370)
// CHECK:STDOUT: !383 = !DILocation(line: 8, column: 3, scope: !370)
// CHECK:STDOUT: !384 = !{!371}
// CHECK:STDOUT: !385 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum.Main.935b24abbbc86de3", scope: null, file: !357, line: 5, type: !46, spFlags: DISPFlagDefinition, unit: !360, retainedNodes: !399)
// CHECK:STDOUT: !386 = !DILocalVariable(arg: 1, scope: !385, type: !44)
// CHECK:STDOUT: !390 = !DILocation(line: 6, column: 3, scope: !385)
// CHECK:STDOUT: !393 = !DILocation(line: 7, column: 7, scope: !385)
// CHECK:STDOUT: !394 = !DILocation(line: 7, column: 19, scope: !385)
// CHECK:STDOUT: !395 = !DILocation(line: 7, column: 26, scope: !385)
// CHECK:STDOUT: !396 = !DILocation(line: 7, column: 15, scope: !385)
// CHECK:STDOUT: !397 = !DILocation(line: 8, column: 10, scope: !385)
// CHECK:STDOUT: !398 = !DILocation(line: 8, column: 3, scope: !385)
// CHECK:STDOUT: !399 = !{!386}
// CHECK:STDOUT: !400 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !26, line: 32, type: !67, spFlags: DISPFlagDefinition, unit: !360, retainedNodes: !406)
// CHECK:STDOUT: !401 = !DILocalVariable(arg: 1, scope: !400, type: !36)
// CHECK:STDOUT: !405 = !DILocation(line: 32, column: 1, scope: !400)
// CHECK:STDOUT: !406 = !{!401}
// CHECK:STDOUT:
