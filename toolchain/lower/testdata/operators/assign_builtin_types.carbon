// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/operators/assign_builtin_types.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/operators/assign_builtin_types.carbon

// An assignment to a built-in type from the same type calls `Op` of the
// `final` impl of `Core.AssignWith`, which is the builtin
// `"primitive_assign"`. A call of a builtin is expanded in place: each of
// these five functions is one `store` to `%a`, with no call.

fn AssignI32(ref a: i32, b: i32) { a = b; }

fn AssignU8(ref a: u8, b: u8) { a = b; }

fn AssignF64(ref a: f64, b: f64) { a = b; }

fn AssignBool(ref a: bool, b: bool) { a = b; }

fn AssignPointer(ref a: i32*, b: i32*) { a = b; }

// The right operand is converted to `i64` where the assignment is written,
// and the result is stored.
fn AssignWider(ref a: i64, b: i32) { a = b; }

// The specific for `i32` calls the same builtin.
fn AssignSame[T: Core.Assign](ref dst: T, src: T) { dst = src; }

fn CallAssignSame(ref a: i32, b: i32) { AssignSame(ref a, b); }

// The specific for `i16` calls `Op` of the impl for a right operand that
// converts implicitly, which converts `u` and stores the result.
fn AssignFrom[U: Core.ImplicitAs(i32)](ref n: i32, u: U) { n = u; }

fn CallAssignFrom(ref n: i32, small: i16) { AssignFrom(ref n, small); }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'assign_builtin_types.carbon'
// CHECK:STDOUT: source_filename = "assign_builtin_types.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CAssignI32.Main(ptr %a, i32 %b) #0 !dbg !21 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store i32 %b, ptr %a, align 4, !dbg !26
// CHECK:STDOUT:   ret void, !dbg !28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CAssignU8.Main(ptr %a, i8 %b) #0 !dbg !30 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store i8 %b, ptr %a, align 1, !dbg !35
// CHECK:STDOUT:   ret void, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CAssignF64.Main(ptr %a, double %b) #0 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store double %b, ptr %a, align 8, !dbg !44
// CHECK:STDOUT:   ret void, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CAssignBool.Main(ptr %a, i1 %b) #0 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %bool.as.AssignWith.impl.Op.call = zext i1 %b to i8, !dbg !53
// CHECK:STDOUT:   store i8 %bool.as.AssignWith.impl.Op.call, ptr %a, align 1, !dbg !53
// CHECK:STDOUT:   ret void, !dbg !55
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CAssignPointer.Main(ptr %a, ptr %b) #0 !dbg !57 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store ptr %b, ptr %a, align 8, !dbg !62
// CHECK:STDOUT:   ret void, !dbg !64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CAssignWider.Main(ptr %a, i32 %b) #0 !dbg !66 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.call = call i64 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.84ba5eeca9f76da9"(i32 %b), !dbg !72
// CHECK:STDOUT:   store i64 %From.as_type.as.ImplicitAs.impl.Convert.call, ptr %a, align 8, !dbg !71
// CHECK:STDOUT:   ret void, !dbg !75
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallAssignSame.Main(ptr %a, i32 %b) #0 !dbg !77 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CAssignSame.Main.578e9ca352851bb7(ptr %a, i32 %b), !dbg !85
// CHECK:STDOUT:   ret void, !dbg !86
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallAssignFrom.Main(ptr %n, i16 %small) #0 !dbg !88 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CAssignFrom.Main.6e90355fb9360022(ptr %n, i16 %small), !dbg !96
// CHECK:STDOUT:   ret void, !dbg !97
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.84ba5eeca9f76da9"(i32 %self) #0 !dbg !100 {
// CHECK:STDOUT:   %temp = alloca i32, align 4, !dbg !105
// CHECK:STDOUT:   %1 = call i32 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self), !dbg !105
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !105
// CHECK:STDOUT:   store i32 %1, ptr %temp, align 4, !dbg !105
// CHECK:STDOUT:   %2 = load i32, ptr %temp, align 4, !dbg !105
// CHECK:STDOUT:   %3 = sext i32 %2 to i64, !dbg !108
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %temp), !dbg !105
// CHECK:STDOUT:   ret i64 %3, !dbg !111
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAssignSame.Main.578e9ca352851bb7(ptr %dst, i32 %src) #0 !dbg !113 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store i32 %src, ptr %dst, align 4, !dbg !118
// CHECK:STDOUT:   ret void, !dbg !120
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAssignFrom.Main.6e90355fb9360022(ptr %n, i16 %u) #0 !dbg !122 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp:thunk:AssignWith.da1a362d8cc2f1b2.Core:Int.e1be0ef58f3b95bf.Core:AssignWith.c0162510fe42c563.Core.7a108166e66da689"(ptr %n, i16 %u), !dbg !127
// CHECK:STDOUT:   ret void, !dbg !129
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self) #0 !dbg !131 {
// CHECK:STDOUT:   ret i32 %self, !dbg !137
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %t) #0 !dbg !140 {
// CHECK:STDOUT:   ret void, !dbg !145
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp:thunk:AssignWith.da1a362d8cc2f1b2.Core:Int.e1be0ef58f3b95bf.Core:AssignWith.c0162510fe42c563.Core.7a108166e66da689"(ptr %self, i16 %other) #2 !dbg !147 {
// CHECK:STDOUT:   %temp = alloca i32, align 4, !dbg !151
// CHECK:STDOUT:   %1 = call i32 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.773f3288e556120b"(i16 %other), !dbg !151
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !151
// CHECK:STDOUT:   store i32 %1, ptr %temp, align 4, !dbg !151
// CHECK:STDOUT:   %2 = load i32, ptr %temp, align 4, !dbg !151
// CHECK:STDOUT:   store i32 %2, ptr %self, align 4, !dbg !151
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %temp), !dbg !151
// CHECK:STDOUT:   ret void, !dbg !151
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.773f3288e556120b"(i16 %self) #0 !dbg !155 {
// CHECK:STDOUT:   %temp = alloca i16, align 2, !dbg !160
// CHECK:STDOUT:   %1 = call i16 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.cc6a1d911f1c2d3f"(i16 %self), !dbg !160
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !160
// CHECK:STDOUT:   store i16 %1, ptr %temp, align 2, !dbg !160
// CHECK:STDOUT:   %2 = load i16, ptr %temp, align 2, !dbg !160
// CHECK:STDOUT:   %3 = sext i16 %2 to i32, !dbg !163
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2628a58bf4d83ba3(ptr %temp), !dbg !160
// CHECK:STDOUT:   ret i32 %3, !dbg !166
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i16 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.cc6a1d911f1c2d3f"(i16 %self) #0 !dbg !168 {
// CHECK:STDOUT:   ret i16 %self, !dbg !174
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.2628a58bf4d83ba3(ptr %t) #0 !dbg !176 {
// CHECK:STDOUT:   ret void, !dbg !181
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "assign_builtin_types.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 8, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !8 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIBasicType(name: "int", size: 16, encoding: DW_ATE_signed)
// CHECK:STDOUT: !10 = !{null, !6, !6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !7, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !15 = !{null, !14, !14}
// CHECK:STDOUT: !16 = !DISubroutineType(types: !15)
// CHECK:STDOUT: !17 = !{null, !8, !6}
// CHECK:STDOUT: !18 = !DISubroutineType(types: !17)
// CHECK:STDOUT: !19 = !{null, !6, !9}
// CHECK:STDOUT: !20 = !DISubroutineType(types: !19)
// CHECK:STDOUT: !21 = distinct !DISubprogram(name: "AssignI32", linkageName: "_CAssignI32.Main", scope: null, file: !4, line: 18, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !29)
// CHECK:STDOUT: !22 = !DILocalVariable(arg: 1, scope: !21, type: !6)
// CHECK:STDOUT: !23 = !DILocalVariable(arg: 2, scope: !21, type: !6)
// CHECK:STDOUT: !26 = !DILocation(line: 18, column: 36, scope: !21)
// CHECK:STDOUT: !28 = !DILocation(line: 18, column: 1, scope: !21)
// CHECK:STDOUT: !29 = !{!22, !23}
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "AssignU8", linkageName: "_CAssignU8.Main", scope: null, file: !4, line: 20, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !38)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 1, scope: !30, type: !7)
// CHECK:STDOUT: !32 = !DILocalVariable(arg: 2, scope: !30, type: !7)
// CHECK:STDOUT: !35 = !DILocation(line: 20, column: 33, scope: !30)
// CHECK:STDOUT: !37 = !DILocation(line: 20, column: 1, scope: !30)
// CHECK:STDOUT: !38 = !{!31, !32}
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "AssignF64", linkageName: "_CAssignF64.Main", scope: null, file: !4, line: 22, type: !16, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !47)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !14)
// CHECK:STDOUT: !41 = !DILocalVariable(arg: 2, scope: !39, type: !14)
// CHECK:STDOUT: !44 = !DILocation(line: 22, column: 36, scope: !39)
// CHECK:STDOUT: !46 = !DILocation(line: 22, column: 1, scope: !39)
// CHECK:STDOUT: !47 = !{!40, !41}
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "AssignBool", linkageName: "_CAssignBool.Main", scope: null, file: !4, line: 24, type: !16, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !56)
// CHECK:STDOUT: !49 = !DILocalVariable(arg: 1, scope: !48, type: !14)
// CHECK:STDOUT: !50 = !DILocalVariable(arg: 2, scope: !48, type: !14)
// CHECK:STDOUT: !53 = !DILocation(line: 24, column: 39, scope: !48)
// CHECK:STDOUT: !55 = !DILocation(line: 24, column: 1, scope: !48)
// CHECK:STDOUT: !56 = !{!49, !50}
// CHECK:STDOUT: !57 = distinct !DISubprogram(name: "AssignPointer", linkageName: "_CAssignPointer.Main", scope: null, file: !4, line: 26, type: !16, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !65)
// CHECK:STDOUT: !58 = !DILocalVariable(arg: 1, scope: !57, type: !14)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 2, scope: !57, type: !14)
// CHECK:STDOUT: !62 = !DILocation(line: 26, column: 42, scope: !57)
// CHECK:STDOUT: !64 = !DILocation(line: 26, column: 1, scope: !57)
// CHECK:STDOUT: !65 = !{!58, !59}
// CHECK:STDOUT: !66 = distinct !DISubprogram(name: "AssignWider", linkageName: "_CAssignWider.Main", scope: null, file: !4, line: 30, type: !18, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !76)
// CHECK:STDOUT: !67 = !DILocalVariable(arg: 1, scope: !66, type: !8)
// CHECK:STDOUT: !68 = !DILocalVariable(arg: 2, scope: !66, type: !6)
// CHECK:STDOUT: !71 = !DILocation(line: 30, column: 38, scope: !66)
// CHECK:STDOUT: !72 = !DILocation(line: 30, column: 42, scope: !66)
// CHECK:STDOUT: !73 = !{!8, !6}
// CHECK:STDOUT: !74 = !DISubroutineType(types: !73)
// CHECK:STDOUT: !75 = !DILocation(line: 30, column: 1, scope: !66)
// CHECK:STDOUT: !76 = !{!67, !68}
// CHECK:STDOUT: !77 = distinct !DISubprogram(name: "CallAssignSame", linkageName: "_CCallAssignSame.Main", scope: null, file: !4, line: 35, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !87)
// CHECK:STDOUT: !78 = !DILocalVariable(arg: 1, scope: !77, type: !6)
// CHECK:STDOUT: !79 = !DILocalVariable(arg: 2, scope: !77, type: !6)
// CHECK:STDOUT: !85 = !DILocation(line: 35, column: 41, scope: !77)
// CHECK:STDOUT: !86 = !DILocation(line: 35, column: 1, scope: !77)
// CHECK:STDOUT: !87 = !{!78, !79}
// CHECK:STDOUT: !88 = distinct !DISubprogram(name: "CallAssignFrom", linkageName: "_CCallAssignFrom.Main", scope: null, file: !4, line: 41, type: !20, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !98)
// CHECK:STDOUT: !89 = !DILocalVariable(arg: 1, scope: !88, type: !6)
// CHECK:STDOUT: !90 = !DILocalVariable(arg: 2, scope: !88, type: !9)
// CHECK:STDOUT: !96 = !DILocation(line: 41, column: 45, scope: !88)
// CHECK:STDOUT: !97 = !DILocation(line: 41, column: 1, scope: !88)
// CHECK:STDOUT: !98 = !{!89, !90}
// CHECK:STDOUT: !99 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !100 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.84ba5eeca9f76da9", scope: null, file: !99, line: 64, type: !74, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !112)
// CHECK:STDOUT: !101 = !DILocalVariable(arg: 1, scope: !100, type: !6)
// CHECK:STDOUT: !105 = !DILocation(line: 66, column: 17, scope: !100)
// CHECK:STDOUT: !106 = !{!6, !6}
// CHECK:STDOUT: !107 = !DISubroutineType(types: !106)
// CHECK:STDOUT: !108 = !DILocation(line: 66, column: 12, scope: !100)
// CHECK:STDOUT: !109 = !{null, !6}
// CHECK:STDOUT: !110 = !DISubroutineType(types: !109)
// CHECK:STDOUT: !111 = !DILocation(line: 66, column: 5, scope: !100)
// CHECK:STDOUT: !112 = !{!101}
// CHECK:STDOUT: !113 = distinct !DISubprogram(name: "AssignSame", linkageName: "_CAssignSame.Main.578e9ca352851bb7", scope: null, file: !4, line: 33, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !121)
// CHECK:STDOUT: !114 = !DILocalVariable(arg: 1, scope: !113, type: !6)
// CHECK:STDOUT: !115 = !DILocalVariable(arg: 2, scope: !113, type: !6)
// CHECK:STDOUT: !118 = !DILocation(line: 33, column: 53, scope: !113)
// CHECK:STDOUT: !120 = !DILocation(line: 33, column: 1, scope: !113)
// CHECK:STDOUT: !121 = !{!114, !115}
// CHECK:STDOUT: !122 = distinct !DISubprogram(name: "AssignFrom", linkageName: "_CAssignFrom.Main.6e90355fb9360022", scope: null, file: !4, line: 39, type: !20, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !130)
// CHECK:STDOUT: !123 = !DILocalVariable(arg: 1, scope: !122, type: !6)
// CHECK:STDOUT: !124 = !DILocalVariable(arg: 2, scope: !122, type: !9)
// CHECK:STDOUT: !127 = !DILocation(line: 39, column: 60, scope: !122)
// CHECK:STDOUT: !129 = !DILocation(line: 39, column: 1, scope: !122)
// CHECK:STDOUT: !130 = !{!123, !124}
// CHECK:STDOUT: !131 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8", scope: null, file: !99, line: 59, type: !107, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !138)
// CHECK:STDOUT: !132 = !DILocalVariable(arg: 1, scope: !131, type: !6)
// CHECK:STDOUT: !137 = !DILocation(line: 59, column: 28, scope: !131)
// CHECK:STDOUT: !138 = !{!132}
// CHECK:STDOUT: !139 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !140 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ff96e1fc24ffe9c2", scope: null, file: !139, line: 32, type: !110, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !146)
// CHECK:STDOUT: !141 = !DILocalVariable(arg: 1, scope: !140, type: !6)
// CHECK:STDOUT: !145 = !DILocation(line: 32, column: 1, scope: !140)
// CHECK:STDOUT: !146 = !{!141}
// CHECK:STDOUT: !147 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:AssignWith.da1a362d8cc2f1b2.Core:Int.e1be0ef58f3b95bf.Core:AssignWith.c0162510fe42c563.Core.7a108166e66da689", scope: null, file: !99, line: 411, type: !20, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !154)
// CHECK:STDOUT: !148 = !DILocalVariable(arg: 1, scope: !147, type: !6)
// CHECK:STDOUT: !149 = !DILocalVariable(arg: 2, scope: !147, type: !9)
// CHECK:STDOUT: !151 = !DILocation(line: 411, column: 3, scope: !147)
// CHECK:STDOUT: !152 = !{!6, !9}
// CHECK:STDOUT: !153 = !DISubroutineType(types: !152)
// CHECK:STDOUT: !154 = !{!148, !149}
// CHECK:STDOUT: !155 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.773f3288e556120b", scope: null, file: !99, line: 64, type: !153, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !167)
// CHECK:STDOUT: !156 = !DILocalVariable(arg: 1, scope: !155, type: !9)
// CHECK:STDOUT: !160 = !DILocation(line: 66, column: 17, scope: !155)
// CHECK:STDOUT: !161 = !{!9, !9}
// CHECK:STDOUT: !162 = !DISubroutineType(types: !161)
// CHECK:STDOUT: !163 = !DILocation(line: 66, column: 12, scope: !155)
// CHECK:STDOUT: !164 = !{null, !9}
// CHECK:STDOUT: !165 = !DISubroutineType(types: !164)
// CHECK:STDOUT: !166 = !DILocation(line: 66, column: 5, scope: !155)
// CHECK:STDOUT: !167 = !{!156}
// CHECK:STDOUT: !168 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.cc6a1d911f1c2d3f", scope: null, file: !99, line: 59, type: !162, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !175)
// CHECK:STDOUT: !169 = !DILocalVariable(arg: 1, scope: !168, type: !9)
// CHECK:STDOUT: !174 = !DILocation(line: 59, column: 28, scope: !168)
// CHECK:STDOUT: !175 = !{!169}
// CHECK:STDOUT: !176 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.2628a58bf4d83ba3", scope: null, file: !139, line: 32, type: !165, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !182)
// CHECK:STDOUT: !177 = !DILocalVariable(arg: 1, scope: !176, type: !9)
// CHECK:STDOUT: !181 = !DILocation(line: 32, column: 1, scope: !176)
// CHECK:STDOUT: !182 = !{!177}
// CHECK:STDOUT:
