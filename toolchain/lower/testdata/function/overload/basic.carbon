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
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.call = call i64 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.84ba5eeca9f76da9"(i32 %n), !dbg !58
// CHECK:STDOUT:   %Pick.call = call i32 @"_CPick:overload0.Main"(i64 %From.as_type.as.ImplicitAs.impl.Convert.call), !dbg !61
// CHECK:STDOUT:   ret i32 %Pick.call, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.84ba5eeca9f76da9"(i32 %self) #0 !dbg !65 {
// CHECK:STDOUT:   %temp = alloca i32, align 4, !dbg !70
// CHECK:STDOUT:   %1 = call i32 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self), !dbg !70
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !70
// CHECK:STDOUT:   store i32 %1, ptr %temp, align 4, !dbg !70
// CHECK:STDOUT:   %2 = load i32, ptr %temp, align 4, !dbg !70
// CHECK:STDOUT:   %3 = sext i32 %2 to i64, !dbg !71
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %temp), !dbg !70
// CHECK:STDOUT:   ret i64 %3, !dbg !74
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self) #0 !dbg !76 {
// CHECK:STDOUT:   ret i32 %self, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %t) #0 !dbg !85 {
// CHECK:STDOUT:   ret void, !dbg !90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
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
// CHECK:STDOUT: !65 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.84ba5eeca9f76da9", scope: null, file: !64, line: 64, type: !60, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !75)
// CHECK:STDOUT: !66 = !DILocalVariable(arg: 1, scope: !65, type: !6)
// CHECK:STDOUT: !70 = !DILocation(line: 66, column: 17, scope: !65)
// CHECK:STDOUT: !71 = !DILocation(line: 66, column: 12, scope: !65)
// CHECK:STDOUT: !72 = !{null, !6}
// CHECK:STDOUT: !73 = !DISubroutineType(types: !72)
// CHECK:STDOUT: !74 = !DILocation(line: 66, column: 5, scope: !65)
// CHECK:STDOUT: !75 = !{!66}
// CHECK:STDOUT: !76 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8", scope: null, file: !64, line: 59, type: !8, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !83)
// CHECK:STDOUT: !77 = !DILocalVariable(arg: 1, scope: !76, type: !6)
// CHECK:STDOUT: !82 = !DILocation(line: 59, column: 28, scope: !76)
// CHECK:STDOUT: !83 = !{!77}
// CHECK:STDOUT: !84 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !85 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ff96e1fc24ffe9c2", scope: null, file: !84, line: 32, type: !73, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !91)
// CHECK:STDOUT: !86 = !DILocalVariable(arg: 1, scope: !85, type: !6)
// CHECK:STDOUT: !90 = !DILocation(line: 32, column: 1, scope: !85)
// CHECK:STDOUT: !91 = !{!86}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'arity_dispatch.carbon'
// CHECK:STDOUT: source_filename = "arity_dispatch.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CSum:overload0.Main"(i32 %a) #0 !dbg !96 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 %a, !dbg !102
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CSum:overload1.Main"(i32 %a, i32 %b) #0 !dbg !104 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %a, %b, !dbg !111
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !113
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !115 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Sum.call.loc7_31 = call i32 @"_CSum:overload0.Main"(i32 1), !dbg !118
// CHECK:STDOUT:   %Sum.call.loc7_43 = call i32 @"_CSum:overload1.Main"(i32 2, i32 3), !dbg !119
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %Sum.call.loc7_31, %Sum.call.loc7_43, !dbg !118
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !120
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!93}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{!6, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !12 = !{!6}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !92 = !DIFile(filename: "arity_dispatch.carbon", directory: "")
// CHECK:STDOUT: !93 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !92, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !94 = !{!6, !6, !6}
// CHECK:STDOUT: !95 = !DISubroutineType(types: !94)
// CHECK:STDOUT: !96 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum:overload0.Main", scope: null, file: !92, line: 4, type: !8, spFlags: DISPFlagDefinition, unit: !93, retainedNodes: !103)
// CHECK:STDOUT: !97 = !DILocalVariable(arg: 1, scope: !96, type: !6)
// CHECK:STDOUT: !102 = !DILocation(line: 4, column: 34, scope: !96)
// CHECK:STDOUT: !103 = !{!97}
// CHECK:STDOUT: !104 = distinct !DISubprogram(name: "Sum", linkageName: "_CSum:overload1.Main", scope: null, file: !92, line: 5, type: !95, spFlags: DISPFlagDefinition, unit: !93, retainedNodes: !114)
// CHECK:STDOUT: !105 = !DILocalVariable(arg: 1, scope: !104, type: !6)
// CHECK:STDOUT: !106 = !DILocalVariable(arg: 2, scope: !104, type: !6)
// CHECK:STDOUT: !111 = !DILocation(line: 5, column: 49, scope: !104)
// CHECK:STDOUT: !113 = !DILocation(line: 5, column: 42, scope: !104)
// CHECK:STDOUT: !114 = !{!105, !106}
// CHECK:STDOUT: !115 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !92, line: 7, type: !13, spFlags: DISPFlagDefinition, unit: !93)
// CHECK:STDOUT: !118 = !DILocation(line: 7, column: 26, scope: !115)
// CHECK:STDOUT: !119 = !DILocation(line: 7, column: 35, scope: !115)
// CHECK:STDOUT: !120 = !DILocation(line: 7, column: 19, scope: !115)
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
// CHECK:STDOUT: define void @"_CAdd:overload0.Acc.Main"(ptr %self, i32 %x) #0 !dbg !129 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_43.total = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !134
// CHECK:STDOUT:   %.loc6_56.1.total = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !135
// CHECK:STDOUT:   %.loc6_56.2 = load i32, ptr %.loc6_56.1.total, align 4, !dbg !135
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc6_56.2, %x, !dbg !135
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %.loc6_43.total, align 4, !dbg !134
// CHECK:STDOUT:   ret void, !dbg !137
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CAdd:overload1.Acc.Main"(ptr %self, i1 %flag) #0 !dbg !139 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   br i1 %flag, label %if.then, label %if.else, !dbg !145
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   %.loc8_21.total = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !146
// CHECK:STDOUT:   %.loc8_34.1.total = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !147
// CHECK:STDOUT:   %.loc8_34.2 = load i32, ptr %.loc8_34.1.total, align 4, !dbg !147
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc8_34.2, 100, !dbg !147
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %.loc8_21.total, align 4, !dbg !146
// CHECK:STDOUT:   br label %if.else, !dbg !148
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %if.then, %entry
// CHECK:STDOUT:   ret void, !dbg !149
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main() #0 !dbg !151 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.var = alloca { i32 }, align 4, !dbg !152
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %a.var), !dbg !152
// CHECK:STDOUT:   %.loc13_27.3.total = getelementptr inbounds nuw i8, ptr %a.var, i64 0, !dbg !153
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %a.var, ptr align 4 @Acc.val.loc13_3, i64 4, i1 false), !dbg !152
// CHECK:STDOUT:   call void @"_CAdd:overload0.Acc.Main"(ptr %a.var, i32 1), !dbg !155
// CHECK:STDOUT:   call void @"_CAdd:overload1.Acc.Main"(ptr %a.var, i1 true), !dbg !156
// CHECK:STDOUT:   ret void, !dbg !157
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!122}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !121 = !DIFile(filename: "method_set.carbon", directory: "")
// CHECK:STDOUT: !122 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !121, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !123 = !{null, !9, !6}
// CHECK:STDOUT: !124 = !DISubroutineType(types: !123)
// CHECK:STDOUT: !125 = !{null, !9, !9}
// CHECK:STDOUT: !126 = !DISubroutineType(types: !125)
// CHECK:STDOUT: !127 = !{null}
// CHECK:STDOUT: !128 = !DISubroutineType(types: !127)
// CHECK:STDOUT: !129 = distinct !DISubprogram(name: "Add", linkageName: "_CAdd:overload0.Acc.Main", scope: null, file: !121, line: 6, type: !124, spFlags: DISPFlagDefinition, unit: !122, retainedNodes: !138)
// CHECK:STDOUT: !130 = !DILocalVariable(arg: 1, scope: !129, type: !9)
// CHECK:STDOUT: !131 = !DILocalVariable(arg: 2, scope: !129, type: !6)
// CHECK:STDOUT: !134 = !DILocation(line: 6, column: 39, scope: !129)
// CHECK:STDOUT: !135 = !DILocation(line: 6, column: 52, scope: !129)
// CHECK:STDOUT: !137 = !DILocation(line: 6, column: 3, scope: !129)
// CHECK:STDOUT: !138 = !{!130, !131}
// CHECK:STDOUT: !139 = distinct !DISubprogram(name: "Add", linkageName: "_CAdd:overload1.Acc.Main", scope: null, file: !121, line: 7, type: !126, spFlags: DISPFlagDefinition, unit: !122, retainedNodes: !150)
// CHECK:STDOUT: !140 = !DILocalVariable(arg: 1, scope: !139, type: !9)
// CHECK:STDOUT: !141 = !DILocalVariable(arg: 2, scope: !139, type: !9)
// CHECK:STDOUT: !145 = !DILocation(line: 8, column: 8, scope: !139)
// CHECK:STDOUT: !146 = !DILocation(line: 8, column: 17, scope: !139)
// CHECK:STDOUT: !147 = !DILocation(line: 8, column: 30, scope: !139)
// CHECK:STDOUT: !148 = !DILocation(line: 8, column: 5, scope: !139)
// CHECK:STDOUT: !149 = !DILocation(line: 7, column: 3, scope: !139)
// CHECK:STDOUT: !150 = !{!140, !141}
// CHECK:STDOUT: !151 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !121, line: 12, type: !128, spFlags: DISPFlagDefinition, unit: !122)
// CHECK:STDOUT: !152 = !DILocation(line: 13, column: 3, scope: !151)
// CHECK:STDOUT: !153 = !DILocation(line: 13, column: 16, scope: !151)
// CHECK:STDOUT: !155 = !DILocation(line: 14, column: 3, scope: !151)
// CHECK:STDOUT: !156 = !DILocation(line: 15, column: 3, scope: !151)
// CHECK:STDOUT: !157 = !DILocation(line: 12, column: 1, scope: !151)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'alias_of_set.carbon'
// CHECK:STDOUT: source_filename = "alias_of_set.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CTwice:overload0.Main"(i32 %x) #0 !dbg !160 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.call = mul i32 %x, 2, !dbg !165
// CHECK:STDOUT:   ret i32 %Int.as.MulWith.impl.Op.call, !dbg !166
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CTwice:overload1.Main"(i1 %b) #0 !dbg !168 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   br i1 %b, label %if.then, label %if.else, !dbg !174
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   ret i32 2, !dbg !175
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   ret i32 0, !dbg !176
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !178 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Twice.call.loc9_34 = call i32 @"_CTwice:overload0.Main"(i32 1), !dbg !181
// CHECK:STDOUT:   %Twice.call.loc9_50 = call i32 @"_CTwice:overload1.Main"(i1 false), !dbg !182
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %Twice.call.loc9_34, %Twice.call.loc9_50, !dbg !181
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !183
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!159}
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
// CHECK:STDOUT: !158 = !DIFile(filename: "alias_of_set.carbon", directory: "")
// CHECK:STDOUT: !159 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !158, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !160 = distinct !DISubprogram(name: "Twice", linkageName: "_CTwice:overload0.Main", scope: null, file: !158, line: 4, type: !8, spFlags: DISPFlagDefinition, unit: !159, retainedNodes: !167)
// CHECK:STDOUT: !161 = !DILocalVariable(arg: 1, scope: !160, type: !6)
// CHECK:STDOUT: !165 = !DILocation(line: 4, column: 43, scope: !160)
// CHECK:STDOUT: !166 = !DILocation(line: 4, column: 36, scope: !160)
// CHECK:STDOUT: !167 = !{!161}
// CHECK:STDOUT: !168 = distinct !DISubprogram(name: "Twice", linkageName: "_CTwice:overload1.Main", scope: null, file: !158, line: 5, type: !11, spFlags: DISPFlagDefinition, unit: !159, retainedNodes: !177)
// CHECK:STDOUT: !169 = !DILocalVariable(arg: 1, scope: !168, type: !9)
// CHECK:STDOUT: !174 = !DILocation(line: 5, column: 40, scope: !168)
// CHECK:STDOUT: !175 = !DILocation(line: 5, column: 46, scope: !168)
// CHECK:STDOUT: !176 = !DILocation(line: 5, column: 58, scope: !168)
// CHECK:STDOUT: !177 = !{!169}
// CHECK:STDOUT: !178 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !158, line: 9, type: !13, spFlags: DISPFlagDefinition, unit: !159)
// CHECK:STDOUT: !181 = !DILocation(line: 9, column: 26, scope: !178)
// CHECK:STDOUT: !182 = !DILocation(line: 9, column: 38, scope: !178)
// CHECK:STDOUT: !183 = !DILocation(line: 9, column: 19, scope: !178)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'local_set.carbon'
// CHECK:STDOUT: source_filename = "local_set.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_COuter.Main() #0 !dbg !186 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %L.call = call i32 @"_CL:overload1:enclosed.686bb146a36280ab"(i1 true), !dbg !189
// CHECK:STDOUT:   ret i32 %L.call, !dbg !190
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CL:overload0:enclosed.03bc0924092a5663"(i32 %x) #0 !dbg !191 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !196
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CL:overload1:enclosed.686bb146a36280ab"(i1 %b) #0 !dbg !198 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !203
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!185}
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
// CHECK:STDOUT: !184 = !DIFile(filename: "local_set.carbon", directory: "")
// CHECK:STDOUT: !185 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !184, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !186 = distinct !DISubprogram(name: "Outer", linkageName: "_COuter.Main", scope: null, file: !184, line: 4, type: !13, spFlags: DISPFlagDefinition, unit: !185)
// CHECK:STDOUT: !189 = !DILocation(line: 7, column: 10, scope: !186)
// CHECK:STDOUT: !190 = !DILocation(line: 7, column: 3, scope: !186)
// CHECK:STDOUT: !191 = distinct !DISubprogram(name: "L", linkageName: "_CL:overload0:enclosed.03bc0924092a5663", scope: null, file: !184, line: 5, type: !8, spFlags: DISPFlagDefinition, unit: !185, retainedNodes: !197)
// CHECK:STDOUT: !192 = !DILocalVariable(arg: 1, scope: !191, type: !6)
// CHECK:STDOUT: !196 = !DILocation(line: 5, column: 41, scope: !191)
// CHECK:STDOUT: !197 = !{!192}
// CHECK:STDOUT: !198 = distinct !DISubprogram(name: "L", linkageName: "_CL:overload1:enclosed.686bb146a36280ab", scope: null, file: !184, line: 6, type: !11, spFlags: DISPFlagDefinition, unit: !185, retainedNodes: !204)
// CHECK:STDOUT: !199 = !DILocalVariable(arg: 1, scope: !198, type: !9)
// CHECK:STDOUT: !203 = !DILocation(line: 6, column: 42, scope: !198)
// CHECK:STDOUT: !204 = !{!199}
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
// CHECK:STDOUT: define void @_CG.Main(ptr sret({ i32 }) %return) #0 !dbg !209 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_29.3.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !212
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @C.val.loc11_30, i64 4, i1 false), !dbg !213
// CHECK:STDOUT:   ret void, !dbg !213
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CF:overload0.Main"(i1 %b) #0 !dbg !214 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !219
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CF:overload1.Main"(ptr %c) #0 !dbg !221 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_38.1.n = getelementptr inbounds nuw i8, ptr %c, i64 0, !dbg !226
// CHECK:STDOUT:   %.loc14_38.2 = load i32, ptr %.loc14_38.1.n, align 4, !dbg !226
// CHECK:STDOUT:   ret i32 %.loc14_38.2, !dbg !227
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !229 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_30.1.temp = alloca { i32 }, align 4, !dbg !232
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_30.1.temp), !dbg !232
// CHECK:STDOUT:   call void @_CG.Main(ptr %.loc16_30.1.temp), !dbg !232
// CHECK:STDOUT:   %F.call = call i32 @"_CF:overload1.Main"(ptr %.loc16_30.1.temp), !dbg !233
// CHECK:STDOUT:   ret i32 %F.call, !dbg !234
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!206}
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
// CHECK:STDOUT: !205 = !DIFile(filename: "init_arg.carbon", directory: "")
// CHECK:STDOUT: !206 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !205, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !207 = !{!9}
// CHECK:STDOUT: !208 = !DISubroutineType(types: !207)
// CHECK:STDOUT: !209 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main", scope: null, file: !205, line: 11, type: !208, spFlags: DISPFlagDefinition, unit: !206)
// CHECK:STDOUT: !212 = !DILocation(line: 11, column: 22, scope: !209)
// CHECK:STDOUT: !213 = !DILocation(line: 11, column: 15, scope: !209)
// CHECK:STDOUT: !214 = distinct !DISubprogram(name: "F", linkageName: "_CF:overload0.Main", scope: null, file: !205, line: 13, type: !11, spFlags: DISPFlagDefinition, unit: !206, retainedNodes: !220)
// CHECK:STDOUT: !215 = !DILocalVariable(arg: 1, scope: !214, type: !9)
// CHECK:STDOUT: !219 = !DILocation(line: 13, column: 40, scope: !214)
// CHECK:STDOUT: !220 = !{!215}
// CHECK:STDOUT: !221 = distinct !DISubprogram(name: "F", linkageName: "_CF:overload1.Main", scope: null, file: !205, line: 14, type: !11, spFlags: DISPFlagDefinition, unit: !206, retainedNodes: !228)
// CHECK:STDOUT: !222 = !DILocalVariable(arg: 1, scope: !221, type: !9)
// CHECK:STDOUT: !226 = !DILocation(line: 14, column: 37, scope: !221)
// CHECK:STDOUT: !227 = !DILocation(line: 14, column: 30, scope: !221)
// CHECK:STDOUT: !228 = !{!222}
// CHECK:STDOUT: !229 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !205, line: 16, type: !13, spFlags: DISPFlagDefinition, unit: !206)
// CHECK:STDOUT: !232 = !DILocation(line: 16, column: 28, scope: !229)
// CHECK:STDOUT: !233 = !DILocation(line: 16, column: 26, scope: !229)
// CHECK:STDOUT: !234 = !DILocation(line: 16, column: 19, scope: !229)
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
// CHECK:STDOUT: define void @"_COp.D.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !239 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !242
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeD.Main(ptr sret({ i32 }) %return) #0 !dbg !244 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_33.3.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !247
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @D.val.loc11_34, i64 4, i1 false), !dbg !248
// CHECK:STDOUT:   ret void, !dbg !248
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CF:overload0.Main"(i1 %b) #0 !dbg !249 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !254
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CF:overload1.Main"(ptr %d) #0 !dbg !256 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_38.1.n = getelementptr inbounds nuw i8, ptr %d, i64 0, !dbg !261
// CHECK:STDOUT:   %.loc14_38.2 = load i32, ptr %.loc14_38.1.n, align 4, !dbg !261
// CHECK:STDOUT:   ret i32 %.loc14_38.2, !dbg !262
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !264 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_34.1.temp = alloca { i32 }, align 4, !dbg !267
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_34.1.temp), !dbg !267
// CHECK:STDOUT:   call void @_CMakeD.Main(ptr %.loc16_34.1.temp), !dbg !267
// CHECK:STDOUT:   %F.call = call i32 @"_CF:overload1.Main"(ptr %.loc16_34.1.temp), !dbg !268
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.340eaccac037a4a9(ptr %.loc16_34.1.temp), !dbg !267
// CHECK:STDOUT:   ret i32 %F.call, !dbg !269
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.340eaccac037a4a9(ptr %t) #0 !dbg !270 {
// CHECK:STDOUT:   call void @"_COp.D.Main:DestroyImpl.Core"(ptr %t), !dbg !273
// CHECK:STDOUT:   ret void, !dbg !275
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!236}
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
// CHECK:STDOUT: !84 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !207 = !{!9}
// CHECK:STDOUT: !208 = !DISubroutineType(types: !207)
// CHECK:STDOUT: !235 = !DIFile(filename: "destroy_arg.carbon", directory: "")
// CHECK:STDOUT: !236 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !235, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !237 = !{null, !9}
// CHECK:STDOUT: !238 = !DISubroutineType(types: !237)
// CHECK:STDOUT: !239 = distinct !DISubprogram(name: "Op", linkageName: "_COp.D.Main:DestroyImpl.Core", scope: null, file: !235, line: 7, type: !238, spFlags: DISPFlagDefinition, unit: !236, retainedNodes: !243)
// CHECK:STDOUT: !240 = !DILocalVariable(arg: 1, scope: !239, type: !9)
// CHECK:STDOUT: !242 = !DILocation(line: 7, column: 5, scope: !239)
// CHECK:STDOUT: !243 = !{!240}
// CHECK:STDOUT: !244 = distinct !DISubprogram(name: "MakeD", linkageName: "_CMakeD.Main", scope: null, file: !235, line: 11, type: !208, spFlags: DISPFlagDefinition, unit: !236)
// CHECK:STDOUT: !247 = !DILocation(line: 11, column: 26, scope: !244)
// CHECK:STDOUT: !248 = !DILocation(line: 11, column: 19, scope: !244)
// CHECK:STDOUT: !249 = distinct !DISubprogram(name: "F", linkageName: "_CF:overload0.Main", scope: null, file: !235, line: 13, type: !11, spFlags: DISPFlagDefinition, unit: !236, retainedNodes: !255)
// CHECK:STDOUT: !250 = !DILocalVariable(arg: 1, scope: !249, type: !9)
// CHECK:STDOUT: !254 = !DILocation(line: 13, column: 40, scope: !249)
// CHECK:STDOUT: !255 = !{!250}
// CHECK:STDOUT: !256 = distinct !DISubprogram(name: "F", linkageName: "_CF:overload1.Main", scope: null, file: !235, line: 14, type: !11, spFlags: DISPFlagDefinition, unit: !236, retainedNodes: !263)
// CHECK:STDOUT: !257 = !DILocalVariable(arg: 1, scope: !256, type: !9)
// CHECK:STDOUT: !261 = !DILocation(line: 14, column: 37, scope: !256)
// CHECK:STDOUT: !262 = !DILocation(line: 14, column: 30, scope: !256)
// CHECK:STDOUT: !263 = !{!257}
// CHECK:STDOUT: !264 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !235, line: 16, type: !13, spFlags: DISPFlagDefinition, unit: !236)
// CHECK:STDOUT: !267 = !DILocation(line: 16, column: 28, scope: !264)
// CHECK:STDOUT: !268 = !DILocation(line: 16, column: 26, scope: !264)
// CHECK:STDOUT: !269 = !DILocation(line: 16, column: 19, scope: !264)
// CHECK:STDOUT: !270 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.340eaccac037a4a9", scope: null, file: !84, line: 32, type: !238, spFlags: DISPFlagDefinition, unit: !236, retainedNodes: !276)
// CHECK:STDOUT: !271 = !DILocalVariable(arg: 1, scope: !270, type: !9)
// CHECK:STDOUT: !273 = !DILocation(line: 33, column: 5, scope: !270)
// CHECK:STDOUT: !275 = !DILocation(line: 32, column: 1, scope: !270)
// CHECK:STDOUT: !276 = !{!271}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'literal_range.carbon'
// CHECK:STDOUT: source_filename = "literal_range.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CN:overload0.Main"(i8 %x) #0 !dbg !285 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !290
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CN:overload1.Main"(i32 %x) #0 !dbg !292 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !297
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CU:overload0.Main"(i8 %x) #0 !dbg !299 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !304
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CU:overload1.Main"(i32 %x) #0 !dbg !306 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !311
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !313 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %N.call = call i32 @"_CN:overload1.Main"(i32 300), !dbg !316
// CHECK:STDOUT:   %U.call = call i32 @"_CU:overload1.Main"(i32 -1), !dbg !317
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %N.call, %U.call, !dbg !316
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !318
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!278}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{!6, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !12 = !{!6}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !277 = !DIFile(filename: "literal_range.carbon", directory: "")
// CHECK:STDOUT: !278 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !277, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !279 = !DIBasicType(name: "int", size: 8, encoding: DW_ATE_signed)
// CHECK:STDOUT: !280 = !DIBasicType(name: "int", size: 8, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !281 = !{!6, !279}
// CHECK:STDOUT: !282 = !DISubroutineType(types: !281)
// CHECK:STDOUT: !283 = !{!6, !280}
// CHECK:STDOUT: !284 = !DISubroutineType(types: !283)
// CHECK:STDOUT: !285 = distinct !DISubprogram(name: "N", linkageName: "_CN:overload0.Main", scope: null, file: !277, line: 4, type: !282, spFlags: DISPFlagDefinition, unit: !278, retainedNodes: !291)
// CHECK:STDOUT: !286 = !DILocalVariable(arg: 1, scope: !285, type: !279)
// CHECK:STDOUT: !290 = !DILocation(line: 4, column: 38, scope: !285)
// CHECK:STDOUT: !291 = !{!286}
// CHECK:STDOUT: !292 = distinct !DISubprogram(name: "N", linkageName: "_CN:overload1.Main", scope: null, file: !277, line: 5, type: !8, spFlags: DISPFlagDefinition, unit: !278, retainedNodes: !298)
// CHECK:STDOUT: !293 = !DILocalVariable(arg: 1, scope: !292, type: !6)
// CHECK:STDOUT: !297 = !DILocation(line: 5, column: 39, scope: !292)
// CHECK:STDOUT: !298 = !{!293}
// CHECK:STDOUT: !299 = distinct !DISubprogram(name: "U", linkageName: "_CU:overload0.Main", scope: null, file: !277, line: 7, type: !284, spFlags: DISPFlagDefinition, unit: !278, retainedNodes: !305)
// CHECK:STDOUT: !300 = !DILocalVariable(arg: 1, scope: !299, type: !280)
// CHECK:STDOUT: !304 = !DILocation(line: 7, column: 38, scope: !299)
// CHECK:STDOUT: !305 = !{!300}
// CHECK:STDOUT: !306 = distinct !DISubprogram(name: "U", linkageName: "_CU:overload1.Main", scope: null, file: !277, line: 8, type: !8, spFlags: DISPFlagDefinition, unit: !278, retainedNodes: !312)
// CHECK:STDOUT: !307 = !DILocalVariable(arg: 1, scope: !306, type: !6)
// CHECK:STDOUT: !311 = !DILocation(line: 8, column: 39, scope: !306)
// CHECK:STDOUT: !312 = !{!307}
// CHECK:STDOUT: !313 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !277, line: 10, type: !13, spFlags: DISPFlagDefinition, unit: !278)
// CHECK:STDOUT: !316 = !DILocation(line: 10, column: 26, scope: !313)
// CHECK:STDOUT: !317 = !DILocation(line: 10, column: 35, scope: !313)
// CHECK:STDOUT: !318 = !DILocation(line: 10, column: 19, scope: !313)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'call_from_generic_body.carbon'
// CHECK:STDOUT: source_filename = "call_from_generic_body.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CP:overload0.Main"(i32 %x) #0 !dbg !322 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !327
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CP:overload1.Main"(i1 %b) #0 !dbg !329 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !334
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !336 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Gen.call = call i32 @_CGen.Main.6e90355fb9360022(i16 7), !dbg !339
// CHECK:STDOUT:   ret i32 %Gen.call, !dbg !342
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGen.Main.6e90355fb9360022(i16 %x) #0 !dbg !343 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.call = call i32 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.773f3288e556120b"(i16 %x), !dbg !348
// CHECK:STDOUT:   %P.call = call i32 @"_CP:overload0.Main"(i32 %ImplicitAs.WithSelf.Convert.call), !dbg !349
// CHECK:STDOUT:   ret i32 %P.call, !dbg !350
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.773f3288e556120b"(i16 %self) #0 !dbg !352 {
// CHECK:STDOUT:   %temp = alloca i16, align 2, !dbg !357
// CHECK:STDOUT:   %1 = call i16 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.cc6a1d911f1c2d3f"(i16 %self), !dbg !357
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !357
// CHECK:STDOUT:   store i16 %1, ptr %temp, align 2, !dbg !357
// CHECK:STDOUT:   %2 = load i16, ptr %temp, align 2, !dbg !357
// CHECK:STDOUT:   %3 = sext i16 %2 to i32, !dbg !360
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2628a58bf4d83ba3(ptr %temp), !dbg !357
// CHECK:STDOUT:   ret i32 %3, !dbg !363
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i16 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.cc6a1d911f1c2d3f"(i16 %self) #0 !dbg !365 {
// CHECK:STDOUT:   ret i16 %self, !dbg !371
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.2628a58bf4d83ba3(ptr %t) #0 !dbg !373 {
// CHECK:STDOUT:   ret void, !dbg !378
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!320}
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
// CHECK:STDOUT: !84 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !319 = !DIFile(filename: "call_from_generic_body.carbon", directory: "")
// CHECK:STDOUT: !320 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !319, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !321 = !DIBasicType(name: "int", size: 16, encoding: DW_ATE_signed)
// CHECK:STDOUT: !322 = distinct !DISubprogram(name: "P", linkageName: "_CP:overload0.Main", scope: null, file: !319, line: 4, type: !8, spFlags: DISPFlagDefinition, unit: !320, retainedNodes: !328)
// CHECK:STDOUT: !323 = !DILocalVariable(arg: 1, scope: !322, type: !6)
// CHECK:STDOUT: !327 = !DILocation(line: 4, column: 39, scope: !322)
// CHECK:STDOUT: !328 = !{!323}
// CHECK:STDOUT: !329 = distinct !DISubprogram(name: "P", linkageName: "_CP:overload1.Main", scope: null, file: !319, line: 5, type: !11, spFlags: DISPFlagDefinition, unit: !320, retainedNodes: !335)
// CHECK:STDOUT: !330 = !DILocalVariable(arg: 1, scope: !329, type: !9)
// CHECK:STDOUT: !334 = !DILocation(line: 5, column: 40, scope: !329)
// CHECK:STDOUT: !335 = !{!330}
// CHECK:STDOUT: !336 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !319, line: 9, type: !13, spFlags: DISPFlagDefinition, unit: !320)
// CHECK:STDOUT: !339 = !DILocation(line: 9, column: 26, scope: !336)
// CHECK:STDOUT: !340 = !{!6, !321}
// CHECK:STDOUT: !341 = !DISubroutineType(types: !340)
// CHECK:STDOUT: !342 = !DILocation(line: 9, column: 19, scope: !336)
// CHECK:STDOUT: !343 = distinct !DISubprogram(name: "Gen", linkageName: "_CGen.Main.6e90355fb9360022", scope: null, file: !319, line: 7, type: !341, spFlags: DISPFlagDefinition, unit: !320, retainedNodes: !351)
// CHECK:STDOUT: !344 = !DILocalVariable(arg: 1, scope: !343, type: !321)
// CHECK:STDOUT: !348 = !DILocation(line: 7, column: 57, scope: !343)
// CHECK:STDOUT: !349 = !DILocation(line: 7, column: 55, scope: !343)
// CHECK:STDOUT: !350 = !DILocation(line: 7, column: 48, scope: !343)
// CHECK:STDOUT: !351 = !{!344}
// CHECK:STDOUT: !352 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.773f3288e556120b", scope: null, file: !64, line: 64, type: !341, spFlags: DISPFlagDefinition, unit: !320, retainedNodes: !364)
// CHECK:STDOUT: !353 = !DILocalVariable(arg: 1, scope: !352, type: !321)
// CHECK:STDOUT: !357 = !DILocation(line: 66, column: 17, scope: !352)
// CHECK:STDOUT: !358 = !{!321, !321}
// CHECK:STDOUT: !359 = !DISubroutineType(types: !358)
// CHECK:STDOUT: !360 = !DILocation(line: 66, column: 12, scope: !352)
// CHECK:STDOUT: !361 = !{null, !321}
// CHECK:STDOUT: !362 = !DISubroutineType(types: !361)
// CHECK:STDOUT: !363 = !DILocation(line: 66, column: 5, scope: !352)
// CHECK:STDOUT: !364 = !{!353}
// CHECK:STDOUT: !365 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.cc6a1d911f1c2d3f", scope: null, file: !64, line: 59, type: !359, spFlags: DISPFlagDefinition, unit: !320, retainedNodes: !372)
// CHECK:STDOUT: !366 = !DILocalVariable(arg: 1, scope: !365, type: !321)
// CHECK:STDOUT: !371 = !DILocation(line: 59, column: 28, scope: !365)
// CHECK:STDOUT: !372 = !{!366}
// CHECK:STDOUT: !373 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.2628a58bf4d83ba3", scope: null, file: !84, line: 32, type: !362, spFlags: DISPFlagDefinition, unit: !320, retainedNodes: !379)
// CHECK:STDOUT: !374 = !DILocalVariable(arg: 1, scope: !373, type: !321)
// CHECK:STDOUT: !378 = !DILocation(line: 32, column: 1, scope: !373)
// CHECK:STDOUT: !379 = !{!374}
// CHECK:STDOUT:
