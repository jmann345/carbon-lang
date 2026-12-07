// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/function/overload/default_values.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/function/overload/default_values.carbon

// The committed call to a defaulted `overload fn` member passes the default
// value for the omitted argument (fork/overload/ov4-plan.md OV-4): the lowered
// call to member 0 receives the constant `10`, and a class-typed default is
// initialized in the caller as the ordinary call initializes it. In a
// template's specific, the deferred call is resolved and filled the same way.

// --- omitted_and_supplied.carbon

library "[[@TEST_NAME]]";

overload fn Scale(x: i32, factor: i32 = 10) -> i32 { return x * factor; }
overload fn Scale(unused b: bool) -> i32 { return 0; }

fn Use() -> i32 { return Scale(1) + Scale(2, 3); }

// --- class_default.carbon

library "[[@TEST_NAME]]";

class C { var v: i32; }
fn MakeC() -> C { return {.v = 7}; }

overload fn F(c: C, d: C = {.v = 3}) -> i32 { return c.v * 10 + d.v; }
overload fn F(unused b: bool) -> i32 { return -1; }

fn Use() -> i32 { return F(MakeC()) + F(MakeC(), MakeC()); }

// --- template_dependent_default.carbon

library "[[@TEST_NAME]]";

overload fn F(x: i32, y: i32 = 2) -> i32 { return x * 10 + y; }
overload fn F(unused b: bool) -> i32 { return -1; }

// Each specific of `T` resolves its deferred call: `T(i32)` calls member 0
// with the default `2` filled, and `T(bool)` calls member 1.
fn T(template U: type, u: U) -> i32 { return F(u); }

fn Use() -> i32 { return T(i32, 1) + T(bool, true); }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'omitted_and_supplied.carbon'
// CHECK:STDOUT: source_filename = "omitted_and_supplied.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CScale:overload0.Main"(i32 %x, i32 %factor) #0 !dbg !14 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.call = mul i32 %x, %factor, !dbg !21
// CHECK:STDOUT:   ret i32 %Int.as.MulWith.impl.Op.call, !dbg !23
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CScale:overload1.Main"(i1 %b) #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 0, !dbg !30
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !32 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Scale.call.loc7_33 = call i32 @"_CScale:overload0.Main"(i32 1, i32 10), !dbg !35
// CHECK:STDOUT:   %Scale.call.loc7_47 = call i32 @"_CScale:overload0.Main"(i32 2, i32 3), !dbg !36
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %Scale.call.loc7_33, %Scale.call.loc7_47, !dbg !35
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "omitted_and_supplied.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{!6, !6, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!6, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!6}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = distinct !DISubprogram(name: "Scale", linkageName: "_CScale:overload0.Main", scope: null, file: !4, line: 4, type: !8, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !24)
// CHECK:STDOUT: !15 = !DILocalVariable(arg: 1, scope: !14, type: !6)
// CHECK:STDOUT: !16 = !DILocalVariable(arg: 2, scope: !14, type: !6)
// CHECK:STDOUT: !21 = !DILocation(line: 4, column: 61, scope: !14)
// CHECK:STDOUT: !23 = !DILocation(line: 4, column: 54, scope: !14)
// CHECK:STDOUT: !24 = !{!15, !16}
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "Scale", linkageName: "_CScale:overload1.Main", scope: null, file: !4, line: 5, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !31)
// CHECK:STDOUT: !26 = !DILocalVariable(arg: 1, scope: !25, type: !9)
// CHECK:STDOUT: !30 = !DILocation(line: 5, column: 44, scope: !25)
// CHECK:STDOUT: !31 = !{!26}
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !4, line: 7, type: !13, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !35 = !DILocation(line: 7, column: 26, scope: !32)
// CHECK:STDOUT: !36 = !DILocation(line: 7, column: 37, scope: !32)
// CHECK:STDOUT: !37 = !DILocation(line: 7, column: 19, scope: !32)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'class_default.carbon'
// CHECK:STDOUT: source_filename = "class_default.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val.6f4 = internal constant { i32 } { i32 3 }
// CHECK:STDOUT: @C.val.6e9.loc5_34 = internal constant { i32 } { i32 7 }
// CHECK:STDOUT: @C.val.6f4.loc7_35.9 = internal constant { i32 } { i32 3 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeC.Main(ptr sret({ i32 }) %return) #0 !dbg !46 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_33.3.v = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !49
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @C.val.6e9.loc5_34, i64 4, i1 false), !dbg !50
// CHECK:STDOUT:   ret void, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CF:overload0.Main"(ptr %c, ptr %d) #0 !dbg !51 {
// CHECK:STDOUT:   %.loc7_35.3.temp = alloca { i32 }, align 4, !dbg !54
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc7_35.3.temp), !dbg !54
// CHECK:STDOUT:   %.loc7_35.4.v = getelementptr inbounds nuw { i32 }, ptr %.loc7_35.3.temp, i32 0, i32 0, !dbg !54
// CHECK:STDOUT:   br label %entry
// CHECK:STDOUT:
// CHECK:STDOUT: entry:                                            ; preds = %0
// CHECK:STDOUT:   %.loc7_55.1.v = getelementptr inbounds nuw { i32 }, ptr %c, i32 0, i32 0, !dbg !59
// CHECK:STDOUT:   %.loc7_55.2 = load i32, ptr %.loc7_55.1.v, align 4, !dbg !59
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.call = mul i32 %.loc7_55.2, 10, !dbg !59
// CHECK:STDOUT:   %.loc7_66.1.v = getelementptr inbounds nuw { i32 }, ptr %d, i32 0, i32 0, !dbg !60
// CHECK:STDOUT:   %.loc7_66.2 = load i32, ptr %.loc7_66.1.v, align 4, !dbg !60
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %Int.as.MulWith.impl.Op.call, %.loc7_66.2, !dbg !59
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !61
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CF:overload1.Main"(i1 %b) #0 !dbg !63 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 -1, !dbg !68
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !70 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_34.1.temp = alloca { i32 }, align 4, !dbg !73
// CHECK:STDOUT:   %.loc10_47.1.temp = alloca { i32 }, align 4, !dbg !75
// CHECK:STDOUT:   %.loc10_56.1.temp = alloca { i32 }, align 4, !dbg !76
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc10_34.1.temp), !dbg !73
// CHECK:STDOUT:   call void @_CMakeC.Main(ptr %.loc10_34.1.temp), !dbg !73
// CHECK:STDOUT:   %F.call.loc10_35 = call i32 @"_CF:overload0.Main"(ptr %.loc10_34.1.temp, ptr @C.val.6f4.loc7_35.9), !dbg !74
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc10_47.1.temp), !dbg !75
// CHECK:STDOUT:   call void @_CMakeC.Main(ptr %.loc10_47.1.temp), !dbg !75
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc10_56.1.temp), !dbg !76
// CHECK:STDOUT:   call void @_CMakeC.Main(ptr %.loc10_56.1.temp), !dbg !76
// CHECK:STDOUT:   %F.call.loc10_57 = call i32 @"_CF:overload0.Main"(ptr %.loc10_47.1.temp, ptr %.loc10_56.1.temp), !dbg !77
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %F.call.loc10_35, %F.call.loc10_57, !dbg !74
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.356af3b6aef18564(ptr %.loc10_56.1.temp), !dbg !76
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.356af3b6aef18564(ptr %.loc10_47.1.temp), !dbg !75
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.356af3b6aef18564(ptr %.loc10_34.1.temp), !dbg !73
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !78
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.8ce97e948e8f3b32:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !79 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_56.1.v = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !81
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc10_56.1.v), !dbg !81
// CHECK:STDOUT:   ret void, !dbg !81
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.08d9e38b928ba575:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !85 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_56.1.v = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !87
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc10_56.1.v), !dbg !87
// CHECK:STDOUT:   ret void, !dbg !87
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.356af3b6aef18564(ptr %t) #0 !dbg !90 {
// CHECK:STDOUT:   call void @"_COp.08d9e38b928ba575:core.SubobjectDestroy.Core"(ptr %t), !dbg !94
// CHECK:STDOUT:   ret void, !dbg !95
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !97 {
// CHECK:STDOUT:   ret void, !dbg !102
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.356af3b6aef18564, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!39}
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
// CHECK:STDOUT: !38 = !DIFile(filename: "class_default.carbon", directory: "")
// CHECK:STDOUT: !39 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !38, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !40 = !{!9}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !42 = !{!6, !9, !9}
// CHECK:STDOUT: !43 = !DISubroutineType(types: !42)
// CHECK:STDOUT: !44 = !{null, !9}
// CHECK:STDOUT: !45 = !DISubroutineType(types: !44)
// CHECK:STDOUT: !46 = distinct !DISubprogram(name: "MakeC", linkageName: "_CMakeC.Main", scope: null, file: !38, line: 5, type: !41, spFlags: DISPFlagDefinition, unit: !39)
// CHECK:STDOUT: !49 = !DILocation(line: 5, column: 26, scope: !46)
// CHECK:STDOUT: !50 = !DILocation(line: 5, column: 19, scope: !46)
// CHECK:STDOUT: !51 = distinct !DISubprogram(name: "F", linkageName: "_CF:overload0.Main", scope: null, file: !38, line: 7, type: !43, spFlags: DISPFlagDefinition, unit: !39, retainedNodes: !62)
// CHECK:STDOUT: !52 = !DILocalVariable(arg: 1, scope: !51, type: !9)
// CHECK:STDOUT: !53 = !DILocalVariable(arg: 2, scope: !51, type: !9)
// CHECK:STDOUT: !54 = !DILocation(line: 7, column: 28, scope: !51)
// CHECK:STDOUT: !59 = !DILocation(line: 7, column: 54, scope: !51)
// CHECK:STDOUT: !60 = !DILocation(line: 7, column: 65, scope: !51)
// CHECK:STDOUT: !61 = !DILocation(line: 7, column: 47, scope: !51)
// CHECK:STDOUT: !62 = !{!52, !53}
// CHECK:STDOUT: !63 = distinct !DISubprogram(name: "F", linkageName: "_CF:overload1.Main", scope: null, file: !38, line: 8, type: !11, spFlags: DISPFlagDefinition, unit: !39, retainedNodes: !69)
// CHECK:STDOUT: !64 = !DILocalVariable(arg: 1, scope: !63, type: !9)
// CHECK:STDOUT: !68 = !DILocation(line: 8, column: 40, scope: !63)
// CHECK:STDOUT: !69 = !{!64}
// CHECK:STDOUT: !70 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !38, line: 10, type: !13, spFlags: DISPFlagDefinition, unit: !39)
// CHECK:STDOUT: !73 = !DILocation(line: 10, column: 28, scope: !70)
// CHECK:STDOUT: !74 = !DILocation(line: 10, column: 26, scope: !70)
// CHECK:STDOUT: !75 = !DILocation(line: 10, column: 41, scope: !70)
// CHECK:STDOUT: !76 = !DILocation(line: 10, column: 50, scope: !70)
// CHECK:STDOUT: !77 = !DILocation(line: 10, column: 39, scope: !70)
// CHECK:STDOUT: !78 = !DILocation(line: 10, column: 19, scope: !70)
// CHECK:STDOUT: !79 = distinct !DISubprogram(name: "Op", linkageName: "_COp.8ce97e948e8f3b32:core.SubobjectDestroy.Core", scope: null, file: !38, line: 10, type: !45, spFlags: DISPFlagDefinition, unit: !39, retainedNodes: !84)
// CHECK:STDOUT: !80 = !DILocalVariable(arg: 1, scope: !79, type: !9)
// CHECK:STDOUT: !81 = !DILocation(line: 10, column: 50, scope: !79)
// CHECK:STDOUT: !82 = !{null, !6}
// CHECK:STDOUT: !83 = !DISubroutineType(types: !82)
// CHECK:STDOUT: !84 = !{!80}
// CHECK:STDOUT: !85 = distinct !DISubprogram(name: "Op", linkageName: "_COp.08d9e38b928ba575:core.SubobjectDestroy.Core", scope: null, file: !38, line: 10, type: !45, spFlags: DISPFlagDefinition, unit: !39, retainedNodes: !88)
// CHECK:STDOUT: !86 = !DILocalVariable(arg: 1, scope: !85, type: !9)
// CHECK:STDOUT: !87 = !DILocation(line: 10, column: 50, scope: !85)
// CHECK:STDOUT: !88 = !{!86}
// CHECK:STDOUT: !89 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !90 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.356af3b6aef18564", scope: null, file: !89, line: 36, type: !45, spFlags: DISPFlagDefinition, unit: !39, retainedNodes: !96)
// CHECK:STDOUT: !91 = !DILocalVariable(arg: 1, scope: !90, type: !9)
// CHECK:STDOUT: !94 = !DILocation(line: 38, column: 5, scope: !90)
// CHECK:STDOUT: !95 = !DILocation(line: 36, column: 1, scope: !90)
// CHECK:STDOUT: !96 = !{!91}
// CHECK:STDOUT: !97 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !89, line: 36, type: !83, spFlags: DISPFlagDefinition, unit: !39, retainedNodes: !103)
// CHECK:STDOUT: !98 = !DILocalVariable(arg: 1, scope: !97, type: !6)
// CHECK:STDOUT: !102 = !DILocation(line: 36, column: 1, scope: !97)
// CHECK:STDOUT: !103 = !{!98}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'template_dependent_default.carbon'
// CHECK:STDOUT: source_filename = "template_dependent_default.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CF:overload0.Main"(i32 %x, i32 %y) #0 !dbg !106 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.call = mul i32 %x, 10, !dbg !113
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %Int.as.MulWith.impl.Op.call, %y, !dbg !113
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !115
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CF:overload1.Main"(i1 %b) #0 !dbg !117 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 -1, !dbg !122
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !124 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %T.call.loc11_34 = call i32 @_CT.Main.55456748a8a2eb70(i32 1), !dbg !127
// CHECK:STDOUT:   %T.call.loc11_50 = call i32 @_CT.Main.a4c7fafe8a72cac4(i1 true), !dbg !130
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %T.call.loc11_34, %T.call.loc11_50, !dbg !127
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !131
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CT.Main.55456748a8a2eb70(i32 %u) #0 !dbg !132 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %F.call.8bc = call i32 @"_CF:overload0.Main"(i32 %u, i32 2), !dbg !138
// CHECK:STDOUT:   ret i32 %F.call.8bc, !dbg !139
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CT.Main.a4c7fafe8a72cac4(i1 %u) #0 !dbg !141 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %F.call.dea = call i32 @"_CF:overload1.Main"(i1 %u), !dbg !147
// CHECK:STDOUT:   ret i32 %F.call.dea, !dbg !148
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!105}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{!6, !6, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!6, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!6}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !104 = !DIFile(filename: "template_dependent_default.carbon", directory: "")
// CHECK:STDOUT: !105 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !104, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !106 = distinct !DISubprogram(name: "F", linkageName: "_CF:overload0.Main", scope: null, file: !104, line: 4, type: !8, spFlags: DISPFlagDefinition, unit: !105, retainedNodes: !116)
// CHECK:STDOUT: !107 = !DILocalVariable(arg: 1, scope: !106, type: !6)
// CHECK:STDOUT: !108 = !DILocalVariable(arg: 2, scope: !106, type: !6)
// CHECK:STDOUT: !113 = !DILocation(line: 4, column: 51, scope: !106)
// CHECK:STDOUT: !115 = !DILocation(line: 4, column: 44, scope: !106)
// CHECK:STDOUT: !116 = !{!107, !108}
// CHECK:STDOUT: !117 = distinct !DISubprogram(name: "F", linkageName: "_CF:overload1.Main", scope: null, file: !104, line: 5, type: !11, spFlags: DISPFlagDefinition, unit: !105, retainedNodes: !123)
// CHECK:STDOUT: !118 = !DILocalVariable(arg: 1, scope: !117, type: !9)
// CHECK:STDOUT: !122 = !DILocation(line: 5, column: 40, scope: !117)
// CHECK:STDOUT: !123 = !{!118}
// CHECK:STDOUT: !124 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !104, line: 11, type: !13, spFlags: DISPFlagDefinition, unit: !105)
// CHECK:STDOUT: !127 = !DILocation(line: 11, column: 26, scope: !124)
// CHECK:STDOUT: !128 = !{!6, !6}
// CHECK:STDOUT: !129 = !DISubroutineType(types: !128)
// CHECK:STDOUT: !130 = !DILocation(line: 11, column: 38, scope: !124)
// CHECK:STDOUT: !131 = !DILocation(line: 11, column: 19, scope: !124)
// CHECK:STDOUT: !132 = distinct !DISubprogram(name: "T", linkageName: "_CT.Main.55456748a8a2eb70", scope: null, file: !104, line: 9, type: !129, spFlags: DISPFlagDefinition, unit: !105, retainedNodes: !140)
// CHECK:STDOUT: !133 = !DILocalVariable(arg: 1, scope: !132, type: !6)
// CHECK:STDOUT: !138 = !DILocation(line: 9, column: 46, scope: !132)
// CHECK:STDOUT: !139 = !DILocation(line: 9, column: 39, scope: !132)
// CHECK:STDOUT: !140 = !{!133}
// CHECK:STDOUT: !141 = distinct !DISubprogram(name: "T", linkageName: "_CT.Main.a4c7fafe8a72cac4", scope: null, file: !104, line: 9, type: !11, spFlags: DISPFlagDefinition, unit: !105, retainedNodes: !149)
// CHECK:STDOUT: !142 = !DILocalVariable(arg: 1, scope: !141, type: !9)
// CHECK:STDOUT: !147 = !DILocation(line: 9, column: 46, scope: !141)
// CHECK:STDOUT: !148 = !DILocation(line: 9, column: 39, scope: !141)
// CHECK:STDOUT: !149 = !{!142}
// CHECK:STDOUT:
