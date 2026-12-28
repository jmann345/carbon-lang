// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/function/overload/basic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/function/overload/basic.carbon

// Every member of an `overload fn` set lowers to its own definition, mangled
// with its set-relative index (`:overload<N>`, D-OV-5); a resolved call names
// the selected member's symbol directly.

// --- two_members.carbon

library "[[@TEST_NAME]]";

overload fn Describe(unused n: i32) -> i32 { return 1; }
overload fn Describe(unused b: bool) -> i32 { return 2; }

fn Use() -> i32 { return Describe(7) + Describe(true); }

// --- first_match_order.carbon

library "[[@TEST_NAME]]";

overload fn Pick(unused x: i64) -> i32 { return 1; }
overload fn Pick(unused x: i32) -> i32 { return 2; }

fn Use(n: i32) -> i32 { return Pick(n); }

// --- arity_dispatch.carbon

library "[[@TEST_NAME]]";

overload fn Sum(a: i32) -> i32 { return a; }
overload fn Sum(a: i32, b: i32) -> i32 { return a + b; }

fn Use() -> i32 { return Sum(1) + Sum(2, 3); }

// --- method_set.carbon

library "[[@TEST_NAME]]";

class Acc {
  var total: i32;
  overload fn Add(ref self, x: i32) { self.total = self.total + x; }
  overload fn Add(ref self, flag: bool) {
    if (flag) { self.total = self.total + 100; }
  }
}

fn Use() {
  var a: Acc = {.total = 0};
  a.Add(1);
  a.Add(true);
}

// --- alias_of_set.carbon

library "[[@TEST_NAME]]";

overload fn Twice(x: i32) -> i32 { return x * 2; }
overload fn Twice(b: bool) -> i32 { if (b) { return 2; } return 0; }

alias Double = Twice;

fn Use() -> i32 { return Double(1) + Double(false); }

// --- local_set.carbon

library "[[@TEST_NAME]]";

fn Outer() -> i32 {
  overload fn L(unused x: i32) -> i32 { return 1; }
  overload fn L(unused b: bool) -> i32 { return 2; }
  return L(true);
}

// --- init_arg.carbon

library "[[@TEST_NAME]]";

// One temporary for the argument, one call to `G` storing into it, one call
// to the selected member, and one cleanup: the rejected probe of the first
// member leaks nothing.
class C {
  var n: i32;
}

fn G() -> C { return {.n = 1}; }

overload fn F(unused b: bool) -> i32 { return 1; }
overload fn F(c: C) -> i32 { return c.n; }

fn Use() -> i32 { return F(G()); }

// --- destroy_arg.carbon

library "[[@TEST_NAME]]";

class D {
  var n: i32;
  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

fn MakeD() -> D { return {.n = 1}; }

overload fn F(unused b: bool) -> i32 { return 1; }
overload fn F(d: D) -> i32 { return d.n; }

fn Use() -> i32 { return F(MakeD()); }

// --- literal_range.carbon

library "[[@TEST_NAME]]";

overload fn N(unused x: i8) -> i32 { return 1; }
overload fn N(unused x: i32) -> i32 { return 2; }

overload fn U(unused x: u8) -> i32 { return 1; }
overload fn U(unused x: i32) -> i32 { return 2; }

fn Use() -> i32 { return N(300) + U(-1); }

// --- call_from_generic_body.carbon

library "[[@TEST_NAME]]";

overload fn P(unused x: i32) -> i32 { return 1; }
overload fn P(unused b: bool) -> i32 { return 2; }

fn Gen[T: Core.ImplicitAs(i32)](x: T) -> i32 { return P(x); }

fn Use() -> i32 { return Gen(7 as i16); }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'two_members.carbon'
// CHECK:STDOUT: source_filename = "two_members.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CDescribe:overload0.Main"(i32 %n) #0 !dbg !14 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !19
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CDescribe:overload1.Main"(i1 %b) #0 !dbg !21 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !26
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !28 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Describe.call.loc7_36 = call i32 @"_CDescribe:overload0.Main"(i32 7), !dbg !31
// CHECK:STDOUT:   %Describe.call.loc7_53 = call i32 @"_CDescribe:overload1.Main"(i1 true), !dbg !32
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %Describe.call.loc7_36, %Describe.call.loc7_53, !dbg !31
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !33
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "two_members.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{!6, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!6, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!6}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = distinct !DISubprogram(name: "Describe", linkageName: "_CDescribe:overload0.Main", scope: null, file: !4, line: 4, type: !8, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !20)
// CHECK:STDOUT: !15 = !DILocalVariable(arg: 1, scope: !14, type: !6)
// CHECK:STDOUT: !19 = !DILocation(line: 4, column: 46, scope: !14)
// CHECK:STDOUT: !20 = !{!15}
// CHECK:STDOUT: !21 = distinct !DISubprogram(name: "Describe", linkageName: "_CDescribe:overload1.Main", scope: null, file: !4, line: 5, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !27)
// CHECK:STDOUT: !22 = !DILocalVariable(arg: 1, scope: !21, type: !9)
// CHECK:STDOUT: !26 = !DILocation(line: 5, column: 47, scope: !21)
// CHECK:STDOUT: !27 = !{!22}
// CHECK:STDOUT: !28 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !4, line: 7, type: !13, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !31 = !DILocation(line: 7, column: 26, scope: !28)
// CHECK:STDOUT: !32 = !DILocation(line: 7, column: 40, scope: !28)
// CHECK:STDOUT: !33 = !DILocation(line: 7, column: 19, scope: !28)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'first_match_order.carbon'
// CHECK:STDOUT: source_filename = "first_match_order.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CPick:overload0.Main"(i64 %x) #0 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !44
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CPick:overload1.Main"(i32 %x) #0 !dbg !46 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !51
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(i32 %n) #0 !dbg !53 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.call = call i64 @"_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.b62afc135ca3c0cd"(i32 %n), !dbg !58
// CHECK:STDOUT:   %Pick.call = call i32 @"_CPick:overload0.Main"(i64 %From.as_type.as.ImplicitAs.impl.Convert.call), !dbg !61
// CHECK:STDOUT:   ret i32 %Pick.call, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.b62afc135ca3c0cd"(i32 %self) #0 !dbg !65 {
// CHECK:STDOUT:   %1 = call i32 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self), !dbg !70
// CHECK:STDOUT:   %2 = sext i32 %1 to i64, !dbg !71
// CHECK:STDOUT:   ret i64 %2, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self) #0 !dbg !74 {
// CHECK:STDOUT:   ret i32 %self, !dbg !80
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!35}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{!6, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !34 = !DIFile(filename: "first_match_order.carbon", directory: "")
// CHECK:STDOUT: !35 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !34, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !36 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !37 = !{!6, !36}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "Pick", linkageName: "_CPick:overload0.Main", scope: null, file: !34, line: 4, type: !38, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !45)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !36)
// CHECK:STDOUT: !44 = !DILocation(line: 4, column: 42, scope: !39)
// CHECK:STDOUT: !45 = !{!40}
// CHECK:STDOUT: !46 = distinct !DISubprogram(name: "Pick", linkageName: "_CPick:overload1.Main", scope: null, file: !34, line: 5, type: !8, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !52)
// CHECK:STDOUT: !47 = !DILocalVariable(arg: 1, scope: !46, type: !6)
// CHECK:STDOUT: !51 = !DILocation(line: 5, column: 42, scope: !46)
// CHECK:STDOUT: !52 = !{!47}
// CHECK:STDOUT: !53 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !34, line: 7, type: !8, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !63)
// CHECK:STDOUT: !54 = !DILocalVariable(arg: 1, scope: !53, type: !6)
// CHECK:STDOUT: !58 = !DILocation(line: 7, column: 37, scope: !53)
// CHECK:STDOUT: !59 = !{!36, !6}
// CHECK:STDOUT: !60 = !DISubroutineType(types: !59)
// CHECK:STDOUT: !61 = !DILocation(line: 7, column: 32, scope: !53)
// CHECK:STDOUT: !62 = !DILocation(line: 7, column: 25, scope: !53)
// CHECK:STDOUT: !63 = !{!54}
// CHECK:STDOUT: !64 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !65 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.b62afc135ca3c0cd", scope: null, file: !64, line: 64, type: !60, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !73)
// CHECK:STDOUT: !66 = !DILocalVariable(arg: 1, scope: !65, type: !6)
// CHECK:STDOUT: !70 = !DILocation(line: 66, column: 17, scope: !65)
// CHECK:STDOUT: !71 = !DILocation(line: 66, column: 12, scope: !65)
// CHECK:STDOUT: !72 = !DILocation(line: 66, column: 5, scope: !65)
// CHECK:STDOUT: !73 = !{!66}
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8", scope: null, file: !64, line: 59, type: !8, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !81)
// CHECK:STDOUT: !75 = !DILocalVariable(arg: 1, scope: !74, type: !6)
// CHECK:STDOUT: !80 = !DILocation(line: 59, column: 28, scope: !74)
// CHECK:STDOUT: !81 = !{!75}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'arity_dispatch.carbon'
// CHECK:STDOUT: source_filename = "arity_dispatch.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CSum:overload0.Main"(i32 %a) #0 !dbg !86 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 %a, !dbg !92
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CSum:overload1.Main"(i32 %a, i32 %b) #0 !dbg !94 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %a, %b, !dbg !101
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !103
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !105 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Sum.call.loc7_31 = call i32 @"_CSum:overload0.Main"(i32 1), !dbg !108
// CHECK:STDOUT:   %Sum.call.loc7_43 = call i32 @"_CSum:overload1.Main"(i32 2, i32 3), !dbg !109
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %Sum.call.loc7_31, %Sum.call.loc7_43, !dbg !108
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !110
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!83}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{!6, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !12 = !{!6}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !82 = !DIFile(filename: "arity_dispatch.carbon", directory: "")
// CHECK:STDOUT: !83 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !82, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !84 = !{!6, !6, !6}
// CHECK:STDOUT: !85 = !DISubroutineType(types: !84)
// CHECK:STDOUT: !86 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum:overload0.Main", scope: null, file: !82, line: 4, type: !8, spFlags: DISPFlagDefinition, unit: !83, retainedNodes: !93)
// CHECK:STDOUT: !87 = !DILocalVariable(arg: 1, scope: !86, type: !6)
// CHECK:STDOUT: !92 = !DILocation(line: 4, column: 34, scope: !86)
// CHECK:STDOUT: !93 = !{!87}
// CHECK:STDOUT: !94 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum:overload1.Main", scope: null, file: !82, line: 5, type: !85, spFlags: DISPFlagDefinition, unit: !83, retainedNodes: !104)
// CHECK:STDOUT: !95 = !DILocalVariable(arg: 1, scope: !94, type: !6)
// CHECK:STDOUT: !96 = !DILocalVariable(arg: 2, scope: !94, type: !6)
// CHECK:STDOUT: !101 = !DILocation(line: 5, column: 49, scope: !94)
// CHECK:STDOUT: !103 = !DILocation(line: 5, column: 42, scope: !94)
// CHECK:STDOUT: !104 = !{!95, !96}
// CHECK:STDOUT: !105 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !82, line: 7, type: !13, spFlags: DISPFlagDefinition, unit: !83)
// CHECK:STDOUT: !108 = !DILocation(line: 7, column: 26, scope: !105)
// CHECK:STDOUT: !109 = !DILocation(line: 7, column: 35, scope: !105)
// CHECK:STDOUT: !110 = !DILocation(line: 7, column: 19, scope: !105)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'method_set.carbon'
// CHECK:STDOUT: source_filename = "method_set.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Acc.val.loc13_3 = internal constant { i32 } zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CAdd:overload0.Acc.Main"(ptr %self, i32 %x) #0 !dbg !119 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_43.total = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !124
// CHECK:STDOUT:   %.loc6_56.1.total = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !125
// CHECK:STDOUT:   %.loc6_56.2 = load i32, ptr %.loc6_56.1.total, align 4, !dbg !125
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc6_56.2, %x, !dbg !125
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %.loc6_43.total, align 4, !dbg !124
// CHECK:STDOUT:   ret void, !dbg !127
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CAdd:overload1.Acc.Main"(ptr %self, i1 %flag) #0 !dbg !129 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   br i1 %flag, label %if.then, label %if.else, !dbg !135
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   %.loc8_21.total = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !136
// CHECK:STDOUT:   %.loc8_34.1.total = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !137
// CHECK:STDOUT:   %.loc8_34.2 = load i32, ptr %.loc8_34.1.total, align 4, !dbg !137
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc8_34.2, 100, !dbg !137
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %.loc8_21.total, align 4, !dbg !136
// CHECK:STDOUT:   br label %if.else, !dbg !138
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %if.then, %entry
// CHECK:STDOUT:   ret void, !dbg !139
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main() #0 !dbg !141 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.var = alloca { i32 }, align 4, !dbg !142
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %a.var), !dbg !142
// CHECK:STDOUT:   %.loc13_27.3.total = getelementptr inbounds nuw i8, ptr %a.var, i64 0, !dbg !143
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %a.var, ptr align 4 @Acc.val.loc13_3, i64 4, i1 false), !dbg !142
// CHECK:STDOUT:   call void @"_CAdd:overload0.Acc.Main"(ptr %a.var, i32 1), !dbg !145
// CHECK:STDOUT:   call void @"_CAdd:overload1.Acc.Main"(ptr %a.var, i1 true), !dbg !146
// CHECK:STDOUT:   ret void, !dbg !147
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!112}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !111 = !DIFile(filename: "method_set.carbon", directory: "")
// CHECK:STDOUT: !112 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !111, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !113 = !{null, !9, !6}
// CHECK:STDOUT: !114 = !DISubroutineType(types: !113)
// CHECK:STDOUT: !115 = !{null, !9, !9}
// CHECK:STDOUT: !116 = !DISubroutineType(types: !115)
// CHECK:STDOUT: !117 = !{null}
// CHECK:STDOUT: !118 = !DISubroutineType(types: !117)
// CHECK:STDOUT: !119 = distinct !DISubprogram(name: "Add", linkageName: "_CAdd:overload0.Acc.Main", scope: null, file: !111, line: 6, type: !114, spFlags: DISPFlagDefinition, unit: !112, retainedNodes: !128)
// CHECK:STDOUT: !120 = !DILocalVariable(arg: 1, scope: !119, type: !9)
// CHECK:STDOUT: !121 = !DILocalVariable(arg: 2, scope: !119, type: !6)
// CHECK:STDOUT: !124 = !DILocation(line: 6, column: 39, scope: !119)
// CHECK:STDOUT: !125 = !DILocation(line: 6, column: 52, scope: !119)
// CHECK:STDOUT: !127 = !DILocation(line: 6, column: 3, scope: !119)
// CHECK:STDOUT: !128 = !{!120, !121}
// CHECK:STDOUT: !129 = distinct !DISubprogram(name: "Add", linkageName: "_CAdd:overload1.Acc.Main", scope: null, file: !111, line: 7, type: !116, spFlags: DISPFlagDefinition, unit: !112, retainedNodes: !140)
// CHECK:STDOUT: !130 = !DILocalVariable(arg: 1, scope: !129, type: !9)
// CHECK:STDOUT: !131 = !DILocalVariable(arg: 2, scope: !129, type: !9)
// CHECK:STDOUT: !135 = !DILocation(line: 8, column: 8, scope: !129)
// CHECK:STDOUT: !136 = !DILocation(line: 8, column: 17, scope: !129)
// CHECK:STDOUT: !137 = !DILocation(line: 8, column: 30, scope: !129)
// CHECK:STDOUT: !138 = !DILocation(line: 8, column: 5, scope: !129)
// CHECK:STDOUT: !139 = !DILocation(line: 7, column: 3, scope: !129)
// CHECK:STDOUT: !140 = !{!130, !131}
// CHECK:STDOUT: !141 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !111, line: 12, type: !118, spFlags: DISPFlagDefinition, unit: !112)
// CHECK:STDOUT: !142 = !DILocation(line: 13, column: 3, scope: !141)
// CHECK:STDOUT: !143 = !DILocation(line: 13, column: 16, scope: !141)
// CHECK:STDOUT: !145 = !DILocation(line: 14, column: 3, scope: !141)
// CHECK:STDOUT: !146 = !DILocation(line: 15, column: 3, scope: !141)
// CHECK:STDOUT: !147 = !DILocation(line: 12, column: 1, scope: !141)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'alias_of_set.carbon'
// CHECK:STDOUT: source_filename = "alias_of_set.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CTwice:overload0.Main"(i32 %x) #0 !dbg !150 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.call = mul i32 %x, 2, !dbg !155
// CHECK:STDOUT:   ret i32 %Int.as.MulWith.impl.Op.call, !dbg !156
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CTwice:overload1.Main"(i1 %b) #0 !dbg !158 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   br i1 %b, label %if.then, label %if.else, !dbg !164
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   ret i32 2, !dbg !165
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   ret i32 0, !dbg !166
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !168 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Twice.call.loc9_34 = call i32 @"_CTwice:overload0.Main"(i32 1), !dbg !171
// CHECK:STDOUT:   %Twice.call.loc9_50 = call i32 @"_CTwice:overload1.Main"(i1 false), !dbg !172
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %Twice.call.loc9_34, %Twice.call.loc9_50, !dbg !171
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !173
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!149}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{!6, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!6, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!6}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !148 = !DIFile(filename: "alias_of_set.carbon", directory: "")
// CHECK:STDOUT: !149 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !148, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !150 = distinct !DISubprogram(name: "Twice", linkageName: "_CTwice:overload0.Main", scope: null, file: !148, line: 4, type: !8, spFlags: DISPFlagDefinition, unit: !149, retainedNodes: !157)
// CHECK:STDOUT: !151 = !DILocalVariable(arg: 1, scope: !150, type: !6)
// CHECK:STDOUT: !155 = !DILocation(line: 4, column: 43, scope: !150)
// CHECK:STDOUT: !156 = !DILocation(line: 4, column: 36, scope: !150)
// CHECK:STDOUT: !157 = !{!151}
// CHECK:STDOUT: !158 = distinct !DISubprogram(name: "Twice", linkageName: "_CTwice:overload1.Main", scope: null, file: !148, line: 5, type: !11, spFlags: DISPFlagDefinition, unit: !149, retainedNodes: !167)
// CHECK:STDOUT: !159 = !DILocalVariable(arg: 1, scope: !158, type: !9)
// CHECK:STDOUT: !164 = !DILocation(line: 5, column: 40, scope: !158)
// CHECK:STDOUT: !165 = !DILocation(line: 5, column: 46, scope: !158)
// CHECK:STDOUT: !166 = !DILocation(line: 5, column: 58, scope: !158)
// CHECK:STDOUT: !167 = !{!159}
// CHECK:STDOUT: !168 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !148, line: 9, type: !13, spFlags: DISPFlagDefinition, unit: !149)
// CHECK:STDOUT: !171 = !DILocation(line: 9, column: 26, scope: !168)
// CHECK:STDOUT: !172 = !DILocation(line: 9, column: 38, scope: !168)
// CHECK:STDOUT: !173 = !DILocation(line: 9, column: 19, scope: !168)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'local_set.carbon'
// CHECK:STDOUT: source_filename = "local_set.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_COuter.Main() #0 !dbg !176 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %L.call = call i32 @"_CL:overload1:enclosed.686bb146a36280ab"(i1 true), !dbg !179
// CHECK:STDOUT:   ret i32 %L.call, !dbg !180
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CL:overload0:enclosed.03bc0924092a5663"(i32 %x) #0 !dbg !181 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !186
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CL:overload1:enclosed.686bb146a36280ab"(i1 %b) #0 !dbg !188 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !193
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!175}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{!6, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!6, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!6}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !174 = !DIFile(filename: "local_set.carbon", directory: "")
// CHECK:STDOUT: !175 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !174, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !176 = distinct !DISubprogram(name: "Outer", linkageName: "_COuter.Main", scope: null, file: !174, line: 4, type: !13, spFlags: DISPFlagDefinition, unit: !175)
// CHECK:STDOUT: !179 = !DILocation(line: 7, column: 10, scope: !176)
// CHECK:STDOUT: !180 = !DILocation(line: 7, column: 3, scope: !176)
// CHECK:STDOUT: !181 = distinct !DISubprogram(name: "L", linkageName: "_CL:overload0:enclosed.03bc0924092a5663", scope: null, file: !174, line: 5, type: !8, spFlags: DISPFlagDefinition, unit: !175, retainedNodes: !187)
// CHECK:STDOUT: !182 = !DILocalVariable(arg: 1, scope: !181, type: !6)
// CHECK:STDOUT: !186 = !DILocation(line: 5, column: 41, scope: !181)
// CHECK:STDOUT: !187 = !{!182}
// CHECK:STDOUT: !188 = distinct !DISubprogram(name: "L", linkageName: "_CL:overload1:enclosed.686bb146a36280ab", scope: null, file: !174, line: 6, type: !11, spFlags: DISPFlagDefinition, unit: !175, retainedNodes: !194)
// CHECK:STDOUT: !189 = !DILocalVariable(arg: 1, scope: !188, type: !9)
// CHECK:STDOUT: !193 = !DILocation(line: 6, column: 42, scope: !188)
// CHECK:STDOUT: !194 = !{!189}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'init_arg.carbon'
// CHECK:STDOUT: source_filename = "init_arg.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val.loc11_30 = internal constant { i32 } { i32 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CG.Main(ptr sret({ i32 }) %return) #0 !dbg !199 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_29.3.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !202
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @C.val.loc11_30, i64 4, i1 false), !dbg !203
// CHECK:STDOUT:   ret void, !dbg !203
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CF:overload0.Main"(i1 %b) #0 !dbg !204 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !209
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CF:overload1.Main"(ptr %c) #0 !dbg !211 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_38.1.n = getelementptr inbounds nuw i8, ptr %c, i64 0, !dbg !216
// CHECK:STDOUT:   %.loc14_38.2 = load i32, ptr %.loc14_38.1.n, align 4, !dbg !216
// CHECK:STDOUT:   ret i32 %.loc14_38.2, !dbg !217
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !219 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_30.1.temp = alloca { i32 }, align 4, !dbg !222
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_30.1.temp), !dbg !222
// CHECK:STDOUT:   call void @_CG.Main(ptr %.loc16_30.1.temp), !dbg !222
// CHECK:STDOUT:   %F.call = call i32 @"_CF:overload1.Main"(ptr %.loc16_30.1.temp), !dbg !223
// CHECK:STDOUT:   ret i32 %F.call, !dbg !224
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!196}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!6, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!6}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !195 = !DIFile(filename: "init_arg.carbon", directory: "")
// CHECK:STDOUT: !196 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !195, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !197 = !{!9}
// CHECK:STDOUT: !198 = !DISubroutineType(types: !197)
// CHECK:STDOUT: !199 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main", scope: null, file: !195, line: 11, type: !198, spFlags: DISPFlagDefinition, unit: !196)
// CHECK:STDOUT: !202 = !DILocation(line: 11, column: 22, scope: !199)
// CHECK:STDOUT: !203 = !DILocation(line: 11, column: 15, scope: !199)
// CHECK:STDOUT: !204 = distinct !DISubprogram(name: "F", linkageName: "_CF:overload0.Main", scope: null, file: !195, line: 13, type: !11, spFlags: DISPFlagDefinition, unit: !196, retainedNodes: !210)
// CHECK:STDOUT: !205 = !DILocalVariable(arg: 1, scope: !204, type: !9)
// CHECK:STDOUT: !209 = !DILocation(line: 13, column: 40, scope: !204)
// CHECK:STDOUT: !210 = !{!205}
// CHECK:STDOUT: !211 = distinct !DISubprogram(name: "F", linkageName: "_CF:overload1.Main", scope: null, file: !195, line: 14, type: !11, spFlags: DISPFlagDefinition, unit: !196, retainedNodes: !218)
// CHECK:STDOUT: !212 = !DILocalVariable(arg: 1, scope: !211, type: !9)
// CHECK:STDOUT: !216 = !DILocation(line: 14, column: 37, scope: !211)
// CHECK:STDOUT: !217 = !DILocation(line: 14, column: 30, scope: !211)
// CHECK:STDOUT: !218 = !{!212}
// CHECK:STDOUT: !219 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !195, line: 16, type: !13, spFlags: DISPFlagDefinition, unit: !196)
// CHECK:STDOUT: !222 = !DILocation(line: 16, column: 28, scope: !219)
// CHECK:STDOUT: !223 = !DILocation(line: 16, column: 26, scope: !219)
// CHECK:STDOUT: !224 = !DILocation(line: 16, column: 19, scope: !219)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'destroy_arg.carbon'
// CHECK:STDOUT: source_filename = "destroy_arg.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @D.val.loc11_34 = internal constant { i32 } { i32 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.D.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !229 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !232
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeD.Main(ptr sret({ i32 }) %return) #0 !dbg !234 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_33.3.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !237
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @D.val.loc11_34, i64 4, i1 false), !dbg !238
// CHECK:STDOUT:   ret void, !dbg !238
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CF:overload0.Main"(i1 %b) #0 !dbg !239 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !244
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CF:overload1.Main"(ptr %d) #0 !dbg !246 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_38.1.n = getelementptr inbounds nuw i8, ptr %d, i64 0, !dbg !251
// CHECK:STDOUT:   %.loc14_38.2 = load i32, ptr %.loc14_38.1.n, align 4, !dbg !251
// CHECK:STDOUT:   ret i32 %.loc14_38.2, !dbg !252
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !254 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_34.1.temp = alloca { i32 }, align 4, !dbg !257
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_34.1.temp), !dbg !257
// CHECK:STDOUT:   call void @_CMakeD.Main(ptr %.loc16_34.1.temp), !dbg !257
// CHECK:STDOUT:   %F.call = call i32 @"_CF:overload1.Main"(ptr %.loc16_34.1.temp), !dbg !258
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ba6567d6c659b121(ptr %.loc16_34.1.temp), !dbg !257
// CHECK:STDOUT:   ret i32 %F.call, !dbg !259
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ba6567d6c659b121(ptr %t) #0 !dbg !261 {
// CHECK:STDOUT:   call void @"_COp.D.Main:DestroyImpl.Core"(ptr %t), !dbg !264
// CHECK:STDOUT:   ret void, !dbg !266
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!226}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!6, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!6}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !197 = !{!9}
// CHECK:STDOUT: !198 = !DISubroutineType(types: !197)
// CHECK:STDOUT: !225 = !DIFile(filename: "destroy_arg.carbon", directory: "")
// CHECK:STDOUT: !226 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !225, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !227 = !{null, !9}
// CHECK:STDOUT: !228 = !DISubroutineType(types: !227)
// CHECK:STDOUT: !229 = distinct !DISubprogram(name: "Op", linkageName: "_COp.D.Main:DestroyImpl.Core", scope: null, file: !225, line: 7, type: !228, spFlags: DISPFlagDefinition, unit: !226, retainedNodes: !233)
// CHECK:STDOUT: !230 = !DILocalVariable(arg: 1, scope: !229, type: !9)
// CHECK:STDOUT: !232 = !DILocation(line: 7, column: 5, scope: !229)
// CHECK:STDOUT: !233 = !{!230}
// CHECK:STDOUT: !234 = distinct !DISubprogram(name: "MakeD", linkageName: "_CMakeD.Main", scope: null, file: !225, line: 11, type: !198, spFlags: DISPFlagDefinition, unit: !226)
// CHECK:STDOUT: !237 = !DILocation(line: 11, column: 26, scope: !234)
// CHECK:STDOUT: !238 = !DILocation(line: 11, column: 19, scope: !234)
// CHECK:STDOUT: !239 = distinct !DISubprogram(name: "F", linkageName: "_CF:overload0.Main", scope: null, file: !225, line: 13, type: !11, spFlags: DISPFlagDefinition, unit: !226, retainedNodes: !245)
// CHECK:STDOUT: !240 = !DILocalVariable(arg: 1, scope: !239, type: !9)
// CHECK:STDOUT: !244 = !DILocation(line: 13, column: 40, scope: !239)
// CHECK:STDOUT: !245 = !{!240}
// CHECK:STDOUT: !246 = distinct !DISubprogram(name: "F", linkageName: "_CF:overload1.Main", scope: null, file: !225, line: 14, type: !11, spFlags: DISPFlagDefinition, unit: !226, retainedNodes: !253)
// CHECK:STDOUT: !247 = !DILocalVariable(arg: 1, scope: !246, type: !9)
// CHECK:STDOUT: !251 = !DILocation(line: 14, column: 37, scope: !246)
// CHECK:STDOUT: !252 = !DILocation(line: 14, column: 30, scope: !246)
// CHECK:STDOUT: !253 = !{!247}
// CHECK:STDOUT: !254 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !225, line: 16, type: !13, spFlags: DISPFlagDefinition, unit: !226)
// CHECK:STDOUT: !257 = !DILocation(line: 16, column: 28, scope: !254)
// CHECK:STDOUT: !258 = !DILocation(line: 16, column: 26, scope: !254)
// CHECK:STDOUT: !259 = !DILocation(line: 16, column: 19, scope: !254)
// CHECK:STDOUT: !260 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !261 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ba6567d6c659b121", scope: null, file: !260, line: 32, type: !228, spFlags: DISPFlagDefinition, unit: !226, retainedNodes: !267)
// CHECK:STDOUT: !262 = !DILocalVariable(arg: 1, scope: !261, type: !9)
// CHECK:STDOUT: !264 = !DILocation(line: 33, column: 5, scope: !261)
// CHECK:STDOUT: !266 = !DILocation(line: 32, column: 1, scope: !261)
// CHECK:STDOUT: !267 = !{!262}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'literal_range.carbon'
// CHECK:STDOUT: source_filename = "literal_range.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CN:overload0.Main"(i8 %x) #0 !dbg !276 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !281
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CN:overload1.Main"(i32 %x) #0 !dbg !283 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !288
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CU:overload0.Main"(i8 %x) #0 !dbg !290 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !295
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CU:overload1.Main"(i32 %x) #0 !dbg !297 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !302
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !304 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %N.call = call i32 @"_CN:overload1.Main"(i32 300), !dbg !307
// CHECK:STDOUT:   %U.call = call i32 @"_CU:overload1.Main"(i32 -1), !dbg !308
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %N.call, %U.call, !dbg !307
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !309
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!269}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{!6, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !12 = !{!6}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !268 = !DIFile(filename: "literal_range.carbon", directory: "")
// CHECK:STDOUT: !269 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !268, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !270 = !DIBasicType(name: "int", size: 8, encoding: DW_ATE_signed)
// CHECK:STDOUT: !271 = !DIBasicType(name: "int", size: 8, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !272 = !{!6, !270}
// CHECK:STDOUT: !273 = !DISubroutineType(types: !272)
// CHECK:STDOUT: !274 = !{!6, !271}
// CHECK:STDOUT: !275 = !DISubroutineType(types: !274)
// CHECK:STDOUT: !276 = distinct !DISubprogram(name: "N", linkageName: "_CN:overload0.Main", scope: null, file: !268, line: 4, type: !273, spFlags: DISPFlagDefinition, unit: !269, retainedNodes: !282)
// CHECK:STDOUT: !277 = !DILocalVariable(arg: 1, scope: !276, type: !270)
// CHECK:STDOUT: !281 = !DILocation(line: 4, column: 38, scope: !276)
// CHECK:STDOUT: !282 = !{!277}
// CHECK:STDOUT: !283 = distinct !DISubprogram(name: "N", linkageName: "_CN:overload1.Main", scope: null, file: !268, line: 5, type: !8, spFlags: DISPFlagDefinition, unit: !269, retainedNodes: !289)
// CHECK:STDOUT: !284 = !DILocalVariable(arg: 1, scope: !283, type: !6)
// CHECK:STDOUT: !288 = !DILocation(line: 5, column: 39, scope: !283)
// CHECK:STDOUT: !289 = !{!284}
// CHECK:STDOUT: !290 = distinct !DISubprogram(name: "U", linkageName: "_CU:overload0.Main", scope: null, file: !268, line: 7, type: !275, spFlags: DISPFlagDefinition, unit: !269, retainedNodes: !296)
// CHECK:STDOUT: !291 = !DILocalVariable(arg: 1, scope: !290, type: !271)
// CHECK:STDOUT: !295 = !DILocation(line: 7, column: 38, scope: !290)
// CHECK:STDOUT: !296 = !{!291}
// CHECK:STDOUT: !297 = distinct !DISubprogram(name: "U", linkageName: "_CU:overload1.Main", scope: null, file: !268, line: 8, type: !8, spFlags: DISPFlagDefinition, unit: !269, retainedNodes: !303)
// CHECK:STDOUT: !298 = !DILocalVariable(arg: 1, scope: !297, type: !6)
// CHECK:STDOUT: !302 = !DILocation(line: 8, column: 39, scope: !297)
// CHECK:STDOUT: !303 = !{!298}
// CHECK:STDOUT: !304 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !268, line: 10, type: !13, spFlags: DISPFlagDefinition, unit: !269)
// CHECK:STDOUT: !307 = !DILocation(line: 10, column: 26, scope: !304)
// CHECK:STDOUT: !308 = !DILocation(line: 10, column: 35, scope: !304)
// CHECK:STDOUT: !309 = !DILocation(line: 10, column: 19, scope: !304)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'call_from_generic_body.carbon'
// CHECK:STDOUT: source_filename = "call_from_generic_body.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CP:overload0.Main"(i32 %x) #0 !dbg !313 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !318
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CP:overload1.Main"(i1 %b) #0 !dbg !320 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !325
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !327 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Gen.call = call i32 @_CGen.Main.080775752dd24fdc(i16 7), !dbg !330
// CHECK:STDOUT:   ret i32 %Gen.call, !dbg !333
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGen.Main.080775752dd24fdc(i16 %x) #0 !dbg !334 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.call = call i32 @"_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.c94b76c477ad60c3"(i16 %x), !dbg !339
// CHECK:STDOUT:   %P.call = call i32 @"_CP:overload0.Main"(i32 %ImplicitAs.WithSelf.Convert.call), !dbg !340
// CHECK:STDOUT:   ret i32 %P.call, !dbg !341
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.c94b76c477ad60c3"(i16 %self) #0 !dbg !343 {
// CHECK:STDOUT:   %1 = call i16 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.cc6a1d911f1c2d3f"(i16 %self), !dbg !348
// CHECK:STDOUT:   %2 = sext i16 %1 to i32, !dbg !351
// CHECK:STDOUT:   ret i32 %2, !dbg !352
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i16 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.cc6a1d911f1c2d3f"(i16 %self) #0 !dbg !354 {
// CHECK:STDOUT:   ret i16 %self, !dbg !360
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!311}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{!6, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!6, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!6}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !64 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !310 = !DIFile(filename: "call_from_generic_body.carbon", directory: "")
// CHECK:STDOUT: !311 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !310, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !312 = !DIBasicType(name: "int", size: 16, encoding: DW_ATE_signed)
// CHECK:STDOUT: !313 = distinct !DISubprogram(name: "P", linkageName: "_CP:overload0.Main", scope: null, file: !310, line: 4, type: !8, spFlags: DISPFlagDefinition, unit: !311, retainedNodes: !319)
// CHECK:STDOUT: !314 = !DILocalVariable(arg: 1, scope: !313, type: !6)
// CHECK:STDOUT: !318 = !DILocation(line: 4, column: 39, scope: !313)
// CHECK:STDOUT: !319 = !{!314}
// CHECK:STDOUT: !320 = distinct !DISubprogram(name: "P", linkageName: "_CP:overload1.Main", scope: null, file: !310, line: 5, type: !11, spFlags: DISPFlagDefinition, unit: !311, retainedNodes: !326)
// CHECK:STDOUT: !321 = !DILocalVariable(arg: 1, scope: !320, type: !9)
// CHECK:STDOUT: !325 = !DILocation(line: 5, column: 40, scope: !320)
// CHECK:STDOUT: !326 = !{!321}
// CHECK:STDOUT: !327 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !310, line: 9, type: !13, spFlags: DISPFlagDefinition, unit: !311)
// CHECK:STDOUT: !330 = !DILocation(line: 9, column: 26, scope: !327)
// CHECK:STDOUT: !331 = !{!6, !312}
// CHECK:STDOUT: !332 = !DISubroutineType(types: !331)
// CHECK:STDOUT: !333 = !DILocation(line: 9, column: 19, scope: !327)
// CHECK:STDOUT: !334 = distinct !DISubprogram(name: "Gen", linkageName: "_CGen.Main.080775752dd24fdc", scope: null, file: !310, line: 7, type: !332, spFlags: DISPFlagDefinition, unit: !311, retainedNodes: !342)
// CHECK:STDOUT: !335 = !DILocalVariable(arg: 1, scope: !334, type: !312)
// CHECK:STDOUT: !339 = !DILocation(line: 7, column: 57, scope: !334)
// CHECK:STDOUT: !340 = !DILocation(line: 7, column: 55, scope: !334)
// CHECK:STDOUT: !341 = !DILocation(line: 7, column: 48, scope: !334)
// CHECK:STDOUT: !342 = !{!335}
// CHECK:STDOUT: !343 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.c94b76c477ad60c3", scope: null, file: !64, line: 64, type: !332, spFlags: DISPFlagDefinition, unit: !311, retainedNodes: !353)
// CHECK:STDOUT: !344 = !DILocalVariable(arg: 1, scope: !343, type: !312)
// CHECK:STDOUT: !348 = !DILocation(line: 66, column: 17, scope: !343)
// CHECK:STDOUT: !349 = !{!312, !312}
// CHECK:STDOUT: !350 = !DISubroutineType(types: !349)
// CHECK:STDOUT: !351 = !DILocation(line: 66, column: 12, scope: !343)
// CHECK:STDOUT: !352 = !DILocation(line: 66, column: 5, scope: !343)
// CHECK:STDOUT: !353 = !{!344}
// CHECK:STDOUT: !354 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.cc6a1d911f1c2d3f", scope: null, file: !64, line: 59, type: !350, spFlags: DISPFlagDefinition, unit: !311, retainedNodes: !361)
// CHECK:STDOUT: !355 = !DILocalVariable(arg: 1, scope: !354, type: !312)
// CHECK:STDOUT: !360 = !DILocation(line: 59, column: 28, scope: !354)
// CHECK:STDOUT: !361 = !{!355}
// CHECK:STDOUT:
