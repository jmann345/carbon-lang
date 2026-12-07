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
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.call = call i64 @"_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.561eac337305980b"(i32 %n), !dbg !58
// CHECK:STDOUT:   %Pick.call = call i32 @"_CPick:overload0.Main"(i64 %From.as_type.as.ImplicitAs.impl.Convert.call), !dbg !61
// CHECK:STDOUT:   ret i32 %Pick.call, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.561eac337305980b"(i32 %self) #0 !dbg !65 {
// CHECK:STDOUT:   %1 = call i32 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.be1e879c1ad406d8"(i32 %self), !dbg !70
// CHECK:STDOUT:   %2 = sext i32 %1 to i64, !dbg !71
// CHECK:STDOUT:   ret i64 %2, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.be1e879c1ad406d8"(i32 %self) #0 !dbg !74 {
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
// CHECK:STDOUT: !65 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.561eac337305980b", scope: null, file: !64, line: 64, type: !60, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !73)
// CHECK:STDOUT: !66 = !DILocalVariable(arg: 1, scope: !65, type: !6)
// CHECK:STDOUT: !70 = !DILocation(line: 66, column: 17, scope: !65)
// CHECK:STDOUT: !71 = !DILocation(line: 66, column: 12, scope: !65)
// CHECK:STDOUT: !72 = !DILocation(line: 66, column: 5, scope: !65)
// CHECK:STDOUT: !73 = !{!66}
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.be1e879c1ad406d8", scope: null, file: !64, line: 59, type: !8, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !81)
// CHECK:STDOUT: !75 = !DILocalVariable(arg: 1, scope: !74, type: !6)
// CHECK:STDOUT: !80 = !DILocation(line: 59, column: 28, scope: !74)
// CHECK:STDOUT: !81 = !{!75}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'arity_dispatch.carbon'
// CHECK:STDOUT: source_filename = "arity_dispatch.carbon"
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
// CHECK:STDOUT:
// CHECK:STDOUT: @Acc.val.loc13_3.1 = internal constant { i32 } zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CAdd:overload0.Acc.Main"(ptr %self, i32 %x) #0 !dbg !121 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_43.total = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !126
// CHECK:STDOUT:   %.loc6_56.1.total = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !127
// CHECK:STDOUT:   %.loc6_56.2 = load i32, ptr %.loc6_56.1.total, align 4, !dbg !127
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc6_56.2, %x, !dbg !127
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %.loc6_43.total, align 4, !dbg !126
// CHECK:STDOUT:   ret void, !dbg !129
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CAdd:overload1.Acc.Main"(ptr %self, i1 %flag) #0 !dbg !131 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   br i1 %flag, label %if.then, label %if.else, !dbg !137
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   %.loc8_21.total = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !138
// CHECK:STDOUT:   %.loc8_34.1.total = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !139
// CHECK:STDOUT:   %.loc8_34.2 = load i32, ptr %.loc8_34.1.total, align 4, !dbg !139
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc8_34.2, 100, !dbg !139
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %.loc8_21.total, align 4, !dbg !138
// CHECK:STDOUT:   br label %if.else, !dbg !140
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %if.then, %entry
// CHECK:STDOUT:   ret void, !dbg !141
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main() #0 !dbg !143 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.var = alloca { i32 }, align 4, !dbg !144
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %a.var), !dbg !144
// CHECK:STDOUT:   %.loc13_27.3.total = getelementptr inbounds nuw { i32 }, ptr %a.var, i32 0, i32 0, !dbg !145
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %a.var, ptr align 4 @Acc.val.loc13_3.1, i64 4, i1 false), !dbg !144
// CHECK:STDOUT:   call void @"_CAdd:overload0.Acc.Main"(ptr %a.var, i32 1), !dbg !147
// CHECK:STDOUT:   call void @"_CAdd:overload1.Acc.Main"(ptr %a.var, i1 true), !dbg !148
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.d6fb1dfa69d433b9(ptr %a.var), !dbg !144
// CHECK:STDOUT:   ret void, !dbg !149
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.43a448ddbe11ab84:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !150 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_3.1.total = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !152
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc13_3.1.total), !dbg !152
// CHECK:STDOUT:   ret void, !dbg !152
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.015df1832b8bc891:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !156 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_3.1.total = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !158
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc13_3.1.total), !dbg !158
// CHECK:STDOUT:   ret void, !dbg !158
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.d6fb1dfa69d433b9(ptr %t) #0 !dbg !161 {
// CHECK:STDOUT:   call void @"_COp.015df1832b8bc891:core.SubobjectDestroy.Core"(ptr %t), !dbg !165
// CHECK:STDOUT:   ret void, !dbg !166
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !168 {
// CHECK:STDOUT:   ret void, !dbg !173
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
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
// CHECK:STDOUT: !119 = !{null, !9}
// CHECK:STDOUT: !120 = !DISubroutineType(types: !119)
// CHECK:STDOUT: !121 = distinct !DISubprogram(name: "Add", linkageName: "_CAdd:overload0.Acc.Main", scope: null, file: !111, line: 6, type: !114, spFlags: DISPFlagDefinition, unit: !112, retainedNodes: !130)
// CHECK:STDOUT: !122 = !DILocalVariable(arg: 1, scope: !121, type: !9)
// CHECK:STDOUT: !123 = !DILocalVariable(arg: 2, scope: !121, type: !6)
// CHECK:STDOUT: !126 = !DILocation(line: 6, column: 39, scope: !121)
// CHECK:STDOUT: !127 = !DILocation(line: 6, column: 52, scope: !121)
// CHECK:STDOUT: !129 = !DILocation(line: 6, column: 3, scope: !121)
// CHECK:STDOUT: !130 = !{!122, !123}
// CHECK:STDOUT: !131 = distinct !DISubprogram(name: "Add", linkageName: "_CAdd:overload1.Acc.Main", scope: null, file: !111, line: 7, type: !116, spFlags: DISPFlagDefinition, unit: !112, retainedNodes: !142)
// CHECK:STDOUT: !132 = !DILocalVariable(arg: 1, scope: !131, type: !9)
// CHECK:STDOUT: !133 = !DILocalVariable(arg: 2, scope: !131, type: !9)
// CHECK:STDOUT: !137 = !DILocation(line: 8, column: 8, scope: !131)
// CHECK:STDOUT: !138 = !DILocation(line: 8, column: 17, scope: !131)
// CHECK:STDOUT: !139 = !DILocation(line: 8, column: 30, scope: !131)
// CHECK:STDOUT: !140 = !DILocation(line: 8, column: 5, scope: !131)
// CHECK:STDOUT: !141 = !DILocation(line: 7, column: 3, scope: !131)
// CHECK:STDOUT: !142 = !{!132, !133}
// CHECK:STDOUT: !143 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !111, line: 12, type: !118, spFlags: DISPFlagDefinition, unit: !112)
// CHECK:STDOUT: !144 = !DILocation(line: 13, column: 3, scope: !143)
// CHECK:STDOUT: !145 = !DILocation(line: 13, column: 16, scope: !143)
// CHECK:STDOUT: !147 = !DILocation(line: 14, column: 3, scope: !143)
// CHECK:STDOUT: !148 = !DILocation(line: 15, column: 3, scope: !143)
// CHECK:STDOUT: !149 = !DILocation(line: 12, column: 1, scope: !143)
// CHECK:STDOUT: !150 = distinct !DISubprogram(name: "Op", linkageName: "_COp.43a448ddbe11ab84:core.SubobjectDestroy.Core", scope: null, file: !111, line: 13, type: !120, spFlags: DISPFlagDefinition, unit: !112, retainedNodes: !155)
// CHECK:STDOUT: !151 = !DILocalVariable(arg: 1, scope: !150, type: !9)
// CHECK:STDOUT: !152 = !DILocation(line: 13, column: 3, scope: !150)
// CHECK:STDOUT: !153 = !{null, !6}
// CHECK:STDOUT: !154 = !DISubroutineType(types: !153)
// CHECK:STDOUT: !155 = !{!151}
// CHECK:STDOUT: !156 = distinct !DISubprogram(name: "Op", linkageName: "_COp.015df1832b8bc891:core.SubobjectDestroy.Core", scope: null, file: !111, line: 13, type: !120, spFlags: DISPFlagDefinition, unit: !112, retainedNodes: !159)
// CHECK:STDOUT: !157 = !DILocalVariable(arg: 1, scope: !156, type: !9)
// CHECK:STDOUT: !158 = !DILocation(line: 13, column: 3, scope: !156)
// CHECK:STDOUT: !159 = !{!157}
// CHECK:STDOUT: !160 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !161 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.d6fb1dfa69d433b9", scope: null, file: !160, line: 36, type: !120, spFlags: DISPFlagDefinition, unit: !112, retainedNodes: !167)
// CHECK:STDOUT: !162 = !DILocalVariable(arg: 1, scope: !161, type: !9)
// CHECK:STDOUT: !165 = !DILocation(line: 38, column: 5, scope: !161)
// CHECK:STDOUT: !166 = !DILocation(line: 36, column: 1, scope: !161)
// CHECK:STDOUT: !167 = !{!162}
// CHECK:STDOUT: !168 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !160, line: 36, type: !154, spFlags: DISPFlagDefinition, unit: !112, retainedNodes: !174)
// CHECK:STDOUT: !169 = !DILocalVariable(arg: 1, scope: !168, type: !6)
// CHECK:STDOUT: !173 = !DILocation(line: 36, column: 1, scope: !168)
// CHECK:STDOUT: !174 = !{!169}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'alias_of_set.carbon'
// CHECK:STDOUT: source_filename = "alias_of_set.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CTwice:overload0.Main"(i32 %x) #0 !dbg !177 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.call = mul i32 %x, 2, !dbg !182
// CHECK:STDOUT:   ret i32 %Int.as.MulWith.impl.Op.call, !dbg !183
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CTwice:overload1.Main"(i1 %b) #0 !dbg !185 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   br i1 %b, label %if.then, label %if.else, !dbg !191
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   ret i32 2, !dbg !192
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   ret i32 0, !dbg !193
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !195 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Twice.call.loc9_34 = call i32 @"_CTwice:overload0.Main"(i32 1), !dbg !198
// CHECK:STDOUT:   %Twice.call.loc9_50 = call i32 @"_CTwice:overload1.Main"(i1 false), !dbg !199
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %Twice.call.loc9_34, %Twice.call.loc9_50, !dbg !198
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !200
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!176}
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
// CHECK:STDOUT: !175 = !DIFile(filename: "alias_of_set.carbon", directory: "")
// CHECK:STDOUT: !176 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !175, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !177 = distinct !DISubprogram(name: "Twice", linkageName: "_CTwice:overload0.Main", scope: null, file: !175, line: 4, type: !8, spFlags: DISPFlagDefinition, unit: !176, retainedNodes: !184)
// CHECK:STDOUT: !178 = !DILocalVariable(arg: 1, scope: !177, type: !6)
// CHECK:STDOUT: !182 = !DILocation(line: 4, column: 43, scope: !177)
// CHECK:STDOUT: !183 = !DILocation(line: 4, column: 36, scope: !177)
// CHECK:STDOUT: !184 = !{!178}
// CHECK:STDOUT: !185 = distinct !DISubprogram(name: "Twice", linkageName: "_CTwice:overload1.Main", scope: null, file: !175, line: 5, type: !11, spFlags: DISPFlagDefinition, unit: !176, retainedNodes: !194)
// CHECK:STDOUT: !186 = !DILocalVariable(arg: 1, scope: !185, type: !9)
// CHECK:STDOUT: !191 = !DILocation(line: 5, column: 40, scope: !185)
// CHECK:STDOUT: !192 = !DILocation(line: 5, column: 46, scope: !185)
// CHECK:STDOUT: !193 = !DILocation(line: 5, column: 58, scope: !185)
// CHECK:STDOUT: !194 = !{!186}
// CHECK:STDOUT: !195 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !175, line: 9, type: !13, spFlags: DISPFlagDefinition, unit: !176)
// CHECK:STDOUT: !198 = !DILocation(line: 9, column: 26, scope: !195)
// CHECK:STDOUT: !199 = !DILocation(line: 9, column: 38, scope: !195)
// CHECK:STDOUT: !200 = !DILocation(line: 9, column: 19, scope: !195)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'local_set.carbon'
// CHECK:STDOUT: source_filename = "local_set.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_COuter.Main() #0 !dbg !203 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %L.call = call i32 @"_CL:overload1:enclosed"(i1 true), !dbg !206
// CHECK:STDOUT:   ret i32 %L.call, !dbg !207
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CL:overload0:enclosed"(i32 %x) #0 !dbg !208 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !213
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CL:overload1:enclosed"(i1 %b) #0 !dbg !215 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !220
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!202}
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
// CHECK:STDOUT: !201 = !DIFile(filename: "local_set.carbon", directory: "")
// CHECK:STDOUT: !202 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !201, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !203 = distinct !DISubprogram(name: "Outer", linkageName: "_COuter.Main", scope: null, file: !201, line: 4, type: !13, spFlags: DISPFlagDefinition, unit: !202)
// CHECK:STDOUT: !206 = !DILocation(line: 7, column: 10, scope: !203)
// CHECK:STDOUT: !207 = !DILocation(line: 7, column: 3, scope: !203)
// CHECK:STDOUT: !208 = distinct !DISubprogram(name: "L", linkageName: "_CL:overload0:enclosed", scope: null, file: !201, line: 5, type: !8, spFlags: DISPFlagDefinition, unit: !202, retainedNodes: !214)
// CHECK:STDOUT: !209 = !DILocalVariable(arg: 1, scope: !208, type: !6)
// CHECK:STDOUT: !213 = !DILocation(line: 5, column: 41, scope: !208)
// CHECK:STDOUT: !214 = !{!209}
// CHECK:STDOUT: !215 = distinct !DISubprogram(name: "L", linkageName: "_CL:overload1:enclosed", scope: null, file: !201, line: 6, type: !11, spFlags: DISPFlagDefinition, unit: !202, retainedNodes: !221)
// CHECK:STDOUT: !216 = !DILocalVariable(arg: 1, scope: !215, type: !9)
// CHECK:STDOUT: !220 = !DILocation(line: 6, column: 42, scope: !215)
// CHECK:STDOUT: !221 = !{!216}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'init_arg.carbon'
// CHECK:STDOUT: source_filename = "init_arg.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val.loc11_30 = internal constant { i32 } { i32 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CG.Main(ptr sret({ i32 }) %return) #0 !dbg !226 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_29.3.n = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !229
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @C.val.loc11_30, i64 4, i1 false), !dbg !230
// CHECK:STDOUT:   ret void, !dbg !230
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CF:overload0.Main"(i1 %b) #0 !dbg !231 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !236
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CF:overload1.Main"(ptr %c) #0 !dbg !238 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_38.1.n = getelementptr inbounds nuw { i32 }, ptr %c, i32 0, i32 0, !dbg !243
// CHECK:STDOUT:   %.loc14_38.2 = load i32, ptr %.loc14_38.1.n, align 4, !dbg !243
// CHECK:STDOUT:   ret i32 %.loc14_38.2, !dbg !244
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !246 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_30.1.temp = alloca { i32 }, align 4, !dbg !249
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_30.1.temp), !dbg !249
// CHECK:STDOUT:   call void @_CG.Main(ptr %.loc16_30.1.temp), !dbg !249
// CHECK:STDOUT:   %F.call = call i32 @"_CF:overload1.Main"(ptr %.loc16_30.1.temp), !dbg !250
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.356af3b6aef18564(ptr %.loc16_30.1.temp), !dbg !249
// CHECK:STDOUT:   ret i32 %F.call, !dbg !251
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.4d465ab19434f81c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !252 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_30.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !254
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc16_30.1.n), !dbg !254
// CHECK:STDOUT:   ret void, !dbg !254
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.08d9e38b928ba575:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !256 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_30.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !258
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc16_30.1.n), !dbg !258
// CHECK:STDOUT:   ret void, !dbg !258
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.356af3b6aef18564(ptr %t) #0 !dbg !260 {
// CHECK:STDOUT:   call void @"_COp.08d9e38b928ba575:core.SubobjectDestroy.Core"(ptr %t), !dbg !264
// CHECK:STDOUT:   ret void, !dbg !265
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !267 {
// CHECK:STDOUT:   ret void, !dbg !272
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!223}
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
// CHECK:STDOUT: !119 = !{null, !9}
// CHECK:STDOUT: !120 = !DISubroutineType(types: !119)
// CHECK:STDOUT: !153 = !{null, !6}
// CHECK:STDOUT: !154 = !DISubroutineType(types: !153)
// CHECK:STDOUT: !160 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !222 = !DIFile(filename: "init_arg.carbon", directory: "")
// CHECK:STDOUT: !223 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !222, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !224 = !{!9}
// CHECK:STDOUT: !225 = !DISubroutineType(types: !224)
// CHECK:STDOUT: !226 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main", scope: null, file: !222, line: 11, type: !225, spFlags: DISPFlagDefinition, unit: !223)
// CHECK:STDOUT: !229 = !DILocation(line: 11, column: 22, scope: !226)
// CHECK:STDOUT: !230 = !DILocation(line: 11, column: 15, scope: !226)
// CHECK:STDOUT: !231 = distinct !DISubprogram(name: "F", linkageName: "_CF:overload0.Main", scope: null, file: !222, line: 13, type: !11, spFlags: DISPFlagDefinition, unit: !223, retainedNodes: !237)
// CHECK:STDOUT: !232 = !DILocalVariable(arg: 1, scope: !231, type: !9)
// CHECK:STDOUT: !236 = !DILocation(line: 13, column: 40, scope: !231)
// CHECK:STDOUT: !237 = !{!232}
// CHECK:STDOUT: !238 = distinct !DISubprogram(name: "F", linkageName: "_CF:overload1.Main", scope: null, file: !222, line: 14, type: !11, spFlags: DISPFlagDefinition, unit: !223, retainedNodes: !245)
// CHECK:STDOUT: !239 = !DILocalVariable(arg: 1, scope: !238, type: !9)
// CHECK:STDOUT: !243 = !DILocation(line: 14, column: 37, scope: !238)
// CHECK:STDOUT: !244 = !DILocation(line: 14, column: 30, scope: !238)
// CHECK:STDOUT: !245 = !{!239}
// CHECK:STDOUT: !246 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !222, line: 16, type: !13, spFlags: DISPFlagDefinition, unit: !223)
// CHECK:STDOUT: !249 = !DILocation(line: 16, column: 28, scope: !246)
// CHECK:STDOUT: !250 = !DILocation(line: 16, column: 26, scope: !246)
// CHECK:STDOUT: !251 = !DILocation(line: 16, column: 19, scope: !246)
// CHECK:STDOUT: !252 = distinct !DISubprogram(name: "Op", linkageName: "_COp.4d465ab19434f81c:core.SubobjectDestroy.Core", scope: null, file: !222, line: 16, type: !120, spFlags: DISPFlagDefinition, unit: !223, retainedNodes: !255)
// CHECK:STDOUT: !253 = !DILocalVariable(arg: 1, scope: !252, type: !9)
// CHECK:STDOUT: !254 = !DILocation(line: 16, column: 28, scope: !252)
// CHECK:STDOUT: !255 = !{!253}
// CHECK:STDOUT: !256 = distinct !DISubprogram(name: "Op", linkageName: "_COp.08d9e38b928ba575:core.SubobjectDestroy.Core", scope: null, file: !222, line: 16, type: !120, spFlags: DISPFlagDefinition, unit: !223, retainedNodes: !259)
// CHECK:STDOUT: !257 = !DILocalVariable(arg: 1, scope: !256, type: !9)
// CHECK:STDOUT: !258 = !DILocation(line: 16, column: 28, scope: !256)
// CHECK:STDOUT: !259 = !{!257}
// CHECK:STDOUT: !260 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.356af3b6aef18564", scope: null, file: !160, line: 36, type: !120, spFlags: DISPFlagDefinition, unit: !223, retainedNodes: !266)
// CHECK:STDOUT: !261 = !DILocalVariable(arg: 1, scope: !260, type: !9)
// CHECK:STDOUT: !264 = !DILocation(line: 38, column: 5, scope: !260)
// CHECK:STDOUT: !265 = !DILocation(line: 36, column: 1, scope: !260)
// CHECK:STDOUT: !266 = !{!261}
// CHECK:STDOUT: !267 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !160, line: 36, type: !154, spFlags: DISPFlagDefinition, unit: !223, retainedNodes: !273)
// CHECK:STDOUT: !268 = !DILocalVariable(arg: 1, scope: !267, type: !6)
// CHECK:STDOUT: !272 = !DILocation(line: 36, column: 1, scope: !267)
// CHECK:STDOUT: !273 = !{!268}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'destroy_arg.carbon'
// CHECK:STDOUT: source_filename = "destroy_arg.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @D.val.loc11_34 = internal constant { i32 } { i32 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.D.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !276 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !279
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeD.Main(ptr sret({ i32 }) %return) #0 !dbg !281 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_33.3.n = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !284
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @D.val.loc11_34, i64 4, i1 false), !dbg !285
// CHECK:STDOUT:   ret void, !dbg !285
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CF:overload0.Main"(i1 %b) #0 !dbg !286 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !291
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CF:overload1.Main"(ptr %d) #0 !dbg !293 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_38.1.n = getelementptr inbounds nuw { i32 }, ptr %d, i32 0, i32 0, !dbg !298
// CHECK:STDOUT:   %.loc14_38.2 = load i32, ptr %.loc14_38.1.n, align 4, !dbg !298
// CHECK:STDOUT:   ret i32 %.loc14_38.2, !dbg !299
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !301 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_34.1.temp = alloca { i32 }, align 4, !dbg !304
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_34.1.temp), !dbg !304
// CHECK:STDOUT:   call void @_CMakeD.Main(ptr %.loc16_34.1.temp), !dbg !304
// CHECK:STDOUT:   %F.call = call i32 @"_CF:overload1.Main"(ptr %.loc16_34.1.temp), !dbg !305
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5cb302b7e1c19481(ptr %.loc16_34.1.temp), !dbg !304
// CHECK:STDOUT:   ret i32 %F.call, !dbg !306
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.4d465ab19434f81c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !307 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_34.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !309
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc16_34.1.n), !dbg !309
// CHECK:STDOUT:   ret void, !dbg !309
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a50fd899f969e609:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !311 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_34.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !313
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc16_34.1.n), !dbg !313
// CHECK:STDOUT:   ret void, !dbg !313
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.5cb302b7e1c19481(ptr %t) #0 !dbg !315 {
// CHECK:STDOUT:   call void @"_COp.D.Main:DestroyImpl.Core"(ptr %t), !dbg !318
// CHECK:STDOUT:   call void @"_COp.a50fd899f969e609:core.SubobjectDestroy.Core"(ptr %t), !dbg !319
// CHECK:STDOUT:   ret void, !dbg !320
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !322 {
// CHECK:STDOUT:   ret void, !dbg !327
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!275}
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
// CHECK:STDOUT: !119 = !{null, !9}
// CHECK:STDOUT: !120 = !DISubroutineType(types: !119)
// CHECK:STDOUT: !153 = !{null, !6}
// CHECK:STDOUT: !154 = !DISubroutineType(types: !153)
// CHECK:STDOUT: !160 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !224 = !{!9}
// CHECK:STDOUT: !225 = !DISubroutineType(types: !224)
// CHECK:STDOUT: !274 = !DIFile(filename: "destroy_arg.carbon", directory: "")
// CHECK:STDOUT: !275 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !274, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !276 = distinct !DISubprogram(name: "Op", linkageName: "_COp.D.Main:DestroyImpl.Core", scope: null, file: !274, line: 7, type: !120, spFlags: DISPFlagDefinition, unit: !275, retainedNodes: !280)
// CHECK:STDOUT: !277 = !DILocalVariable(arg: 1, scope: !276, type: !9)
// CHECK:STDOUT: !279 = !DILocation(line: 7, column: 5, scope: !276)
// CHECK:STDOUT: !280 = !{!277}
// CHECK:STDOUT: !281 = distinct !DISubprogram(name: "MakeD", linkageName: "_CMakeD.Main", scope: null, file: !274, line: 11, type: !225, spFlags: DISPFlagDefinition, unit: !275)
// CHECK:STDOUT: !284 = !DILocation(line: 11, column: 26, scope: !281)
// CHECK:STDOUT: !285 = !DILocation(line: 11, column: 19, scope: !281)
// CHECK:STDOUT: !286 = distinct !DISubprogram(name: "F", linkageName: "_CF:overload0.Main", scope: null, file: !274, line: 13, type: !11, spFlags: DISPFlagDefinition, unit: !275, retainedNodes: !292)
// CHECK:STDOUT: !287 = !DILocalVariable(arg: 1, scope: !286, type: !9)
// CHECK:STDOUT: !291 = !DILocation(line: 13, column: 40, scope: !286)
// CHECK:STDOUT: !292 = !{!287}
// CHECK:STDOUT: !293 = distinct !DISubprogram(name: "F", linkageName: "_CF:overload1.Main", scope: null, file: !274, line: 14, type: !11, spFlags: DISPFlagDefinition, unit: !275, retainedNodes: !300)
// CHECK:STDOUT: !294 = !DILocalVariable(arg: 1, scope: !293, type: !9)
// CHECK:STDOUT: !298 = !DILocation(line: 14, column: 37, scope: !293)
// CHECK:STDOUT: !299 = !DILocation(line: 14, column: 30, scope: !293)
// CHECK:STDOUT: !300 = !{!294}
// CHECK:STDOUT: !301 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !274, line: 16, type: !13, spFlags: DISPFlagDefinition, unit: !275)
// CHECK:STDOUT: !304 = !DILocation(line: 16, column: 28, scope: !301)
// CHECK:STDOUT: !305 = !DILocation(line: 16, column: 26, scope: !301)
// CHECK:STDOUT: !306 = !DILocation(line: 16, column: 19, scope: !301)
// CHECK:STDOUT: !307 = distinct !DISubprogram(name: "Op", linkageName: "_COp.4d465ab19434f81c:core.SubobjectDestroy.Core", scope: null, file: !274, line: 16, type: !120, spFlags: DISPFlagDefinition, unit: !275, retainedNodes: !310)
// CHECK:STDOUT: !308 = !DILocalVariable(arg: 1, scope: !307, type: !9)
// CHECK:STDOUT: !309 = !DILocation(line: 16, column: 28, scope: !307)
// CHECK:STDOUT: !310 = !{!308}
// CHECK:STDOUT: !311 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a50fd899f969e609:core.SubobjectDestroy.Core", scope: null, file: !274, line: 16, type: !120, spFlags: DISPFlagDefinition, unit: !275, retainedNodes: !314)
// CHECK:STDOUT: !312 = !DILocalVariable(arg: 1, scope: !311, type: !9)
// CHECK:STDOUT: !313 = !DILocation(line: 16, column: 28, scope: !311)
// CHECK:STDOUT: !314 = !{!312}
// CHECK:STDOUT: !315 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.5cb302b7e1c19481", scope: null, file: !160, line: 36, type: !120, spFlags: DISPFlagDefinition, unit: !275, retainedNodes: !321)
// CHECK:STDOUT: !316 = !DILocalVariable(arg: 1, scope: !315, type: !9)
// CHECK:STDOUT: !318 = !DILocation(line: 37, column: 5, scope: !315)
// CHECK:STDOUT: !319 = !DILocation(line: 38, column: 5, scope: !315)
// CHECK:STDOUT: !320 = !DILocation(line: 36, column: 1, scope: !315)
// CHECK:STDOUT: !321 = !{!316}
// CHECK:STDOUT: !322 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !160, line: 36, type: !154, spFlags: DISPFlagDefinition, unit: !275, retainedNodes: !328)
// CHECK:STDOUT: !323 = !DILocalVariable(arg: 1, scope: !322, type: !6)
// CHECK:STDOUT: !327 = !DILocation(line: 36, column: 1, scope: !322)
// CHECK:STDOUT: !328 = !{!323}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'literal_range.carbon'
// CHECK:STDOUT: source_filename = "literal_range.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CN:overload0.Main"(i8 %x) #0 !dbg !337 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !342
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CN:overload1.Main"(i32 %x) #0 !dbg !344 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !349
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CU:overload0.Main"(i8 %x) #0 !dbg !351 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !356
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CU:overload1.Main"(i32 %x) #0 !dbg !358 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !363
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !365 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %N.call = call i32 @"_CN:overload1.Main"(i32 300), !dbg !368
// CHECK:STDOUT:   %U.call = call i32 @"_CU:overload1.Main"(i32 -1), !dbg !369
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %N.call, %U.call, !dbg !368
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !370
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!330}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{!6, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !12 = !{!6}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !329 = !DIFile(filename: "literal_range.carbon", directory: "")
// CHECK:STDOUT: !330 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !329, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !331 = !DIBasicType(name: "int", size: 8, encoding: DW_ATE_signed)
// CHECK:STDOUT: !332 = !DIBasicType(name: "int", size: 8, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !333 = !{!6, !331}
// CHECK:STDOUT: !334 = !DISubroutineType(types: !333)
// CHECK:STDOUT: !335 = !{!6, !332}
// CHECK:STDOUT: !336 = !DISubroutineType(types: !335)
// CHECK:STDOUT: !337 = distinct !DISubprogram(name: "N", linkageName: "_CN:overload0.Main", scope: null, file: !329, line: 4, type: !334, spFlags: DISPFlagDefinition, unit: !330, retainedNodes: !343)
// CHECK:STDOUT: !338 = !DILocalVariable(arg: 1, scope: !337, type: !331)
// CHECK:STDOUT: !342 = !DILocation(line: 4, column: 38, scope: !337)
// CHECK:STDOUT: !343 = !{!338}
// CHECK:STDOUT: !344 = distinct !DISubprogram(name: "N", linkageName: "_CN:overload1.Main", scope: null, file: !329, line: 5, type: !8, spFlags: DISPFlagDefinition, unit: !330, retainedNodes: !350)
// CHECK:STDOUT: !345 = !DILocalVariable(arg: 1, scope: !344, type: !6)
// CHECK:STDOUT: !349 = !DILocation(line: 5, column: 39, scope: !344)
// CHECK:STDOUT: !350 = !{!345}
// CHECK:STDOUT: !351 = distinct !DISubprogram(name: "U", linkageName: "_CU:overload0.Main", scope: null, file: !329, line: 7, type: !336, spFlags: DISPFlagDefinition, unit: !330, retainedNodes: !357)
// CHECK:STDOUT: !352 = !DILocalVariable(arg: 1, scope: !351, type: !332)
// CHECK:STDOUT: !356 = !DILocation(line: 7, column: 38, scope: !351)
// CHECK:STDOUT: !357 = !{!352}
// CHECK:STDOUT: !358 = distinct !DISubprogram(name: "U", linkageName: "_CU:overload1.Main", scope: null, file: !329, line: 8, type: !8, spFlags: DISPFlagDefinition, unit: !330, retainedNodes: !364)
// CHECK:STDOUT: !359 = !DILocalVariable(arg: 1, scope: !358, type: !6)
// CHECK:STDOUT: !363 = !DILocation(line: 8, column: 39, scope: !358)
// CHECK:STDOUT: !364 = !{!359}
// CHECK:STDOUT: !365 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !329, line: 10, type: !13, spFlags: DISPFlagDefinition, unit: !330)
// CHECK:STDOUT: !368 = !DILocation(line: 10, column: 26, scope: !365)
// CHECK:STDOUT: !369 = !DILocation(line: 10, column: 35, scope: !365)
// CHECK:STDOUT: !370 = !DILocation(line: 10, column: 19, scope: !365)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'call_from_generic_body.carbon'
// CHECK:STDOUT: source_filename = "call_from_generic_body.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CP:overload0.Main"(i32 %x) #0 !dbg !374 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !379
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CP:overload1.Main"(i1 %b) #0 !dbg !381 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !386
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !388 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Gen.call = call i32 @_CGen.Main.e526b79b9af1ce7d(i16 7), !dbg !391
// CHECK:STDOUT:   ret i32 %Gen.call, !dbg !394
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGen.Main.e526b79b9af1ce7d(i16 %x) #0 !dbg !395 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %ImplicitAs.WithSelf.Convert.call = call i32 @"_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.c8aeda51bb0d804a"(i16 %x), !dbg !400
// CHECK:STDOUT:   %P.call = call i32 @"_CP:overload0.Main"(i32 %ImplicitAs.WithSelf.Convert.call), !dbg !401
// CHECK:STDOUT:   ret i32 %P.call, !dbg !402
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.c8aeda51bb0d804a"(i16 %self) #0 !dbg !404 {
// CHECK:STDOUT:   %1 = call i16 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.cc6a1d911f1c2d3f"(i16 %self), !dbg !409
// CHECK:STDOUT:   %2 = sext i16 %1 to i32, !dbg !412
// CHECK:STDOUT:   ret i32 %2, !dbg !413
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i16 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.cc6a1d911f1c2d3f"(i16 %self) #0 !dbg !415 {
// CHECK:STDOUT:   ret i16 %self, !dbg !421
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!372}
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
// CHECK:STDOUT: !371 = !DIFile(filename: "call_from_generic_body.carbon", directory: "")
// CHECK:STDOUT: !372 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !371, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !373 = !DIBasicType(name: "int", size: 16, encoding: DW_ATE_signed)
// CHECK:STDOUT: !374 = distinct !DISubprogram(name: "P", linkageName: "_CP:overload0.Main", scope: null, file: !371, line: 4, type: !8, spFlags: DISPFlagDefinition, unit: !372, retainedNodes: !380)
// CHECK:STDOUT: !375 = !DILocalVariable(arg: 1, scope: !374, type: !6)
// CHECK:STDOUT: !379 = !DILocation(line: 4, column: 39, scope: !374)
// CHECK:STDOUT: !380 = !{!375}
// CHECK:STDOUT: !381 = distinct !DISubprogram(name: "P", linkageName: "_CP:overload1.Main", scope: null, file: !371, line: 5, type: !11, spFlags: DISPFlagDefinition, unit: !372, retainedNodes: !387)
// CHECK:STDOUT: !382 = !DILocalVariable(arg: 1, scope: !381, type: !9)
// CHECK:STDOUT: !386 = !DILocation(line: 5, column: 40, scope: !381)
// CHECK:STDOUT: !387 = !{!382}
// CHECK:STDOUT: !388 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !371, line: 9, type: !13, spFlags: DISPFlagDefinition, unit: !372)
// CHECK:STDOUT: !391 = !DILocation(line: 9, column: 26, scope: !388)
// CHECK:STDOUT: !392 = !{!6, !373}
// CHECK:STDOUT: !393 = !DISubroutineType(types: !392)
// CHECK:STDOUT: !394 = !DILocation(line: 9, column: 19, scope: !388)
// CHECK:STDOUT: !395 = distinct !DISubprogram(name: "Gen", linkageName: "_CGen.Main.e526b79b9af1ce7d", scope: null, file: !371, line: 7, type: !393, spFlags: DISPFlagDefinition, unit: !372, retainedNodes: !403)
// CHECK:STDOUT: !396 = !DILocalVariable(arg: 1, scope: !395, type: !373)
// CHECK:STDOUT: !400 = !DILocation(line: 7, column: 57, scope: !395)
// CHECK:STDOUT: !401 = !DILocation(line: 7, column: 55, scope: !395)
// CHECK:STDOUT: !402 = !DILocation(line: 7, column: 48, scope: !395)
// CHECK:STDOUT: !403 = !{!396}
// CHECK:STDOUT: !404 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.c8aeda51bb0d804a", scope: null, file: !64, line: 64, type: !393, spFlags: DISPFlagDefinition, unit: !372, retainedNodes: !414)
// CHECK:STDOUT: !405 = !DILocalVariable(arg: 1, scope: !404, type: !373)
// CHECK:STDOUT: !409 = !DILocation(line: 66, column: 17, scope: !404)
// CHECK:STDOUT: !410 = !{!373, !373}
// CHECK:STDOUT: !411 = !DISubroutineType(types: !410)
// CHECK:STDOUT: !412 = !DILocation(line: 66, column: 12, scope: !404)
// CHECK:STDOUT: !413 = !DILocation(line: 66, column: 5, scope: !404)
// CHECK:STDOUT: !414 = !{!405}
// CHECK:STDOUT: !415 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.cc6a1d911f1c2d3f", scope: null, file: !64, line: 59, type: !411, spFlags: DISPFlagDefinition, unit: !372, retainedNodes: !422)
// CHECK:STDOUT: !416 = !DILocalVariable(arg: 1, scope: !415, type: !373)
// CHECK:STDOUT: !421 = !DILocation(line: 59, column: 28, scope: !415)
// CHECK:STDOUT: !422 = !{!416}
// CHECK:STDOUT:
