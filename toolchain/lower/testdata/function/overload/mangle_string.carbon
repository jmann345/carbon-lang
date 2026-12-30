// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// EXTRA-ARGS: --mangle-string-fingerprint
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/function/overload/mangle_string.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/function/overload/mangle_string.carbon

// Members are mangled by set-relative index, not by a fingerprint (D-OV-5), so
// the string-fingerprint mode changes nothing about the `:overload<N>` names.

// --- first_match_order.carbon

library "[[@TEST_NAME]]";

overload fn Pick(unused x: i64) -> i32 { return 1; }
overload fn Pick(unused x: i32) -> i32 { return 2; }

fn Use(n: i32) -> i32 { return Pick(n); }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'first_match_order.carbon'
// CHECK:STDOUT: source_filename = "first_match_order.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CPick:overload0.Main"(i64 %x) #0 !dbg !12 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CPick:overload1.Main"(i32 %x) #0 !dbg !19 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(i32 %n) #0 !dbg !26 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %From.as_type.as.ImplicitAs.impl.Convert.call = call i64 @"_CConvert.{facet_access_type,{symbolic_binding,{facet_type,2,IntFitsIn,Core,<package root>,{interface_decl,{generic_interface_type,IntFitsIn,Core,<package root>,!invalid},IntFitsIn,Core,<package root>},1,{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{symbolic_binding,{Core.IntLiteral},0,!invalid},0},0,AnyInt,Core,<package root>,<library>,prelude/types/int,!invalid,0,0,0,0,0,0,0},1,!invalid}}:ImplicitAs.{1,{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{symbolic_binding,{Core.IntLiteral},0,!invalid},0}}.Core.{2,{int_value,{Core.IntLiteral},64},{facet_value,{facet_type,2,IntFitsIn,Core,<package root>,{interface_decl,{generic_interface_type,IntFitsIn,Core,<package root>,!invalid},IntFitsIn,Core,<package root>},1,{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{int_value,{Core.IntLiteral},64},0},0,AnyInt,Core,<package root>,<library>,prelude/types/int,!invalid,0,0,0,0,0,0,0},{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{int_value,{Core.IntLiteral},32},0},2,{custom_witness,{<witness>},0,IntFitsIn,Core,<package root>,{interface_decl,{generic_interface_type,IntFitsIn,Core,<package root>,!invalid},IntFitsIn,Core,<package root>},1,{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{int_value,{Core.IntLiteral},64},0},0},{impl_witness,{<witness>},{impl_witness_table,!invalid,{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{symbolic_binding,{Core.IntLiteral},0,!invalid},0},{facet_type,1,AnyInt,Core,<package root>,<library>,prelude/types/int,!invalid,0,0,0,0,0,0,0},Core,<package root>},{impl_decl,!invalid,{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{symbolic_binding,{Core.IntLiteral},0,!invalid},0},{facet_type,1,AnyInt,Core,<package root>,<library>,prelude/types/int,!invalid,0,0,0,0,0,0,0},Core,<package root>},1,{int_value,{Core.IntLiteral},32},0}}}"(i32 %n), !dbg !31
// CHECK:STDOUT:   %Pick.call = call i32 @"_CPick:overload0.Main"(i64 %From.as_type.as.ImplicitAs.impl.Convert.call), !dbg !34
// CHECK:STDOUT:   ret i32 %Pick.call, !dbg !35
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CConvert.{facet_access_type,{symbolic_binding,{facet_type,2,IntFitsIn,Core,<package root>,{interface_decl,{generic_interface_type,IntFitsIn,Core,<package root>,!invalid},IntFitsIn,Core,<package root>},1,{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{symbolic_binding,{Core.IntLiteral},0,!invalid},0},0,AnyInt,Core,<package root>,<library>,prelude/types/int,!invalid,0,0,0,0,0,0,0},1,!invalid}}:ImplicitAs.{1,{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{symbolic_binding,{Core.IntLiteral},0,!invalid},0}}.Core.{2,{int_value,{Core.IntLiteral},64},{facet_value,{facet_type,2,IntFitsIn,Core,<package root>,{interface_decl,{generic_interface_type,IntFitsIn,Core,<package root>,!invalid},IntFitsIn,Core,<package root>},1,{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{int_value,{Core.IntLiteral},64},0},0,AnyInt,Core,<package root>,<library>,prelude/types/int,!invalid,0,0,0,0,0,0,0},{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{int_value,{Core.IntLiteral},32},0},2,{custom_witness,{<witness>},0,IntFitsIn,Core,<package root>,{interface_decl,{generic_interface_type,IntFitsIn,Core,<package root>,!invalid},IntFitsIn,Core,<package root>},1,{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{int_value,{Core.IntLiteral},64},0},0},{impl_witness,{<witness>},{impl_witness_table,!invalid,{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{symbolic_binding,{Core.IntLiteral},0,!invalid},0},{facet_type,1,AnyInt,Core,<package root>,<library>,prelude/types/int,!invalid,0,0,0,0,0,0,0},Core,<package root>},{impl_decl,!invalid,{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{symbolic_binding,{Core.IntLiteral},0,!invalid},0},{facet_type,1,AnyInt,Core,<package root>,<library>,prelude/types/int,!invalid,0,0,0,0,0,0,0},Core,<package root>},1,{int_value,{Core.IntLiteral},32},0}}}"(i32 %self) #0 !dbg !38 {
// CHECK:STDOUT:   %temp = alloca i32, align 4, !dbg !43
// CHECK:STDOUT:   %1 = call i32 @"_CAsInt.Int.{1,{symbolic_binding,{Core.IntLiteral},0,!invalid}}.Core:AnyInt.{interface_decl,AnyInt,Core,<package root>,<library>,prelude/types/int}.Core.{1,{int_value,{Core.IntLiteral},32}}"(i32 %self), !dbg !43
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !43
// CHECK:STDOUT:   store i32 %1, ptr %temp, align 4, !dbg !43
// CHECK:STDOUT:   %2 = load i32, ptr %temp, align 4, !dbg !43
// CHECK:STDOUT:   %3 = sext i32 %2 to i64, !dbg !44
// CHECK:STDOUT:   call void @"_CSelfDestruct.Core.{1,{facet_value,{facet_type,0,0,1,Destroy,Core,<package root>,!invalid,0,0,0,0,0},{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{int_value,{Core.IntLiteral},32},0},2,{custom_witness,{<witness>},1,{struct_value,{fn_type,Op,{interface_with_self_decl,!invalid,SubobjectDestroy,Core,<package root>},!invalid},0},SubobjectDestroy,Core,<package root>,!invalid},{impl_witness,{<witness>},{impl_witness_table,!invalid,{facet_access_type,{symbolic_binding,{facet_type,1,SubobjectDestroy,Core,<package root>,!invalid,0,0,0,0,0,0,0},0,!invalid}},{facet_type,1,DestroyImpl,Core,<package root>,!invalid,0,0,0,0,0,0,0},Core,<package root>},{impl_decl,!invalid,{facet_access_type,{symbolic_binding,{facet_type,1,SubobjectDestroy,Core,<package root>,!invalid,0,0,0,0,0,0,0},0,!invalid}},{facet_type,1,DestroyImpl,Core,<package root>,!invalid,0,0,0,0,0,0,0},Core,<package root>},1,{facet_value,{facet_type,1,SubobjectDestroy,Core,<package root>,!invalid,0,0,0,0,0,0,0},{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{int_value,{Core.IntLiteral},32},0},1,{custom_witness,{<witness>},1,{struct_value,{fn_type,Op,{interface_with_self_decl,!invalid,SubobjectDestroy,Core,<package root>},!invalid},0},SubobjectDestroy,Core,<package root>,!invalid}},0}}}"(ptr %temp), !dbg !43
// CHECK:STDOUT:   ret i64 %3, !dbg !47
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CAsInt.Int.{1,{symbolic_binding,{Core.IntLiteral},0,!invalid}}.Core:AnyInt.{interface_decl,AnyInt,Core,<package root>,<library>,prelude/types/int}.Core.{1,{int_value,{Core.IntLiteral},32}}"(i32 %self) #0 !dbg !49 {
// CHECK:STDOUT:   ret i32 %self, !dbg !55
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CSelfDestruct.Core.{1,{facet_value,{facet_type,0,0,1,Destroy,Core,<package root>,!invalid,0,0,0,0,0},{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{int_value,{Core.IntLiteral},32},0},2,{custom_witness,{<witness>},1,{struct_value,{fn_type,Op,{interface_with_self_decl,!invalid,SubobjectDestroy,Core,<package root>},!invalid},0},SubobjectDestroy,Core,<package root>,!invalid},{impl_witness,{<witness>},{impl_witness_table,!invalid,{facet_access_type,{symbolic_binding,{facet_type,1,SubobjectDestroy,Core,<package root>,!invalid,0,0,0,0,0,0,0},0,!invalid}},{facet_type,1,DestroyImpl,Core,<package root>,!invalid,0,0,0,0,0,0,0},Core,<package root>},{impl_decl,!invalid,{facet_access_type,{symbolic_binding,{facet_type,1,SubobjectDestroy,Core,<package root>,!invalid,0,0,0,0,0,0,0},0,!invalid}},{facet_type,1,DestroyImpl,Core,<package root>,!invalid,0,0,0,0,0,0,0},Core,<package root>},1,{facet_value,{facet_type,1,SubobjectDestroy,Core,<package root>,!invalid,0,0,0,0,0,0,0},{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{int_value,{Core.IntLiteral},32},0},1,{custom_witness,{<witness>},1,{struct_value,{fn_type,Op,{interface_with_self_decl,!invalid,SubobjectDestroy,Core,<package root>},!invalid},0},SubobjectDestroy,Core,<package root>,!invalid}},0}}}"(ptr %t) #0 !dbg !58 {
// CHECK:STDOUT:   ret void, !dbg !63
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "first_match_order.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !{!7, !6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!7, !7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = distinct !DISubprogram(name: "Pick", linkageName: "_CPick:overload0.Main", scope: null, file: !4, line: 4, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !18)
// CHECK:STDOUT: !13 = !DILocalVariable(arg: 1, scope: !12, type: !6)
// CHECK:STDOUT: !17 = !DILocation(line: 4, column: 42, scope: !12)
// CHECK:STDOUT: !18 = !{!13}
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "Pick", linkageName: "_CPick:overload1.Main", scope: null, file: !4, line: 5, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !25)
// CHECK:STDOUT: !20 = !DILocalVariable(arg: 1, scope: !19, type: !7)
// CHECK:STDOUT: !24 = !DILocation(line: 5, column: 42, scope: !19)
// CHECK:STDOUT: !25 = !{!20}
// CHECK:STDOUT: !26 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !4, line: 7, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !36)
// CHECK:STDOUT: !27 = !DILocalVariable(arg: 1, scope: !26, type: !7)
// CHECK:STDOUT: !31 = !DILocation(line: 7, column: 37, scope: !26)
// CHECK:STDOUT: !32 = !{!6, !7}
// CHECK:STDOUT: !33 = !DISubroutineType(types: !32)
// CHECK:STDOUT: !34 = !DILocation(line: 7, column: 32, scope: !26)
// CHECK:STDOUT: !35 = !DILocation(line: 7, column: 25, scope: !26)
// CHECK:STDOUT: !36 = !{!27}
// CHECK:STDOUT: !37 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !38 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.{facet_access_type,{symbolic_binding,{facet_type,2,IntFitsIn,Core,<package root>,{interface_decl,{generic_interface_type,IntFitsIn,Core,<package root>,!invalid},IntFitsIn,Core,<package root>},1,{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{symbolic_binding,{Core.IntLiteral},0,!invalid},0},0,AnyInt,Core,<package root>,<library>,prelude/types/int,!invalid,0,0,0,0,0,0,0},1,!invalid}}:ImplicitAs.{1,{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{symbolic_binding,{Core.IntLiteral},0,!invalid},0}}.Core.{2,{int_value,{Core.IntLiteral},64},{facet_value,{facet_type,2,IntFitsIn,Core,<package root>,{interface_decl,{generic_interface_type,IntFitsIn,Core,<package root>,!invalid},IntFitsIn,Core,<package root>},1,{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{int_value,{Core.IntLiteral},64},0},0,AnyInt,Core,<package root>,<library>,prelude/types/int,!invalid,0,0,0,0,0,0,0},{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{int_value,{Core.IntLiteral},32},0},2,{custom_witness,{<witness>},0,IntFitsIn,Core,<package root>,{interface_decl,{generic_interface_type,IntFitsIn,Core,<package root>,!invalid},IntFitsIn,Core,<package root>},1,{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{int_value,{Core.IntLiteral},64},0},0},{impl_witness,{<witness>},{impl_witness_table,!invalid,{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{symbolic_binding,{Core.IntLiteral},0,!invalid},0},{facet_type,1,AnyInt,Core,<package root>,<library>,prelude/types/int,!invalid,0,0,0,0,0,0,0},Core,<package root>},{impl_decl,!invalid,{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{symbolic_binding,{Core.IntLiteral},0,!invalid},0},{facet_type,1,AnyInt,Core,<package root>,<library>,prelude/types/int,!invalid,0,0,0,0,0,0,0},Core,<package root>},1,{int_value,{Core.IntLiteral},32},0}}}", scope: null, file: !37, line: 64, type: !33, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !48)
// CHECK:STDOUT: !39 = !DILocalVariable(arg: 1, scope: !38, type: !7)
// CHECK:STDOUT: !43 = !DILocation(line: 66, column: 17, scope: !38)
// CHECK:STDOUT: !44 = !DILocation(line: 66, column: 12, scope: !38)
// CHECK:STDOUT: !45 = !{null, !7}
// CHECK:STDOUT: !46 = !DISubroutineType(types: !45)
// CHECK:STDOUT: !47 = !DILocation(line: 66, column: 5, scope: !38)
// CHECK:STDOUT: !48 = !{!39}
// CHECK:STDOUT: !49 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.{1,{symbolic_binding,{Core.IntLiteral},0,!invalid}}.Core:AnyInt.{interface_decl,AnyInt,Core,<package root>,<library>,prelude/types/int}.Core.{1,{int_value,{Core.IntLiteral},32}}", scope: null, file: !37, line: 59, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !56)
// CHECK:STDOUT: !50 = !DILocalVariable(arg: 1, scope: !49, type: !7)
// CHECK:STDOUT: !55 = !DILocation(line: 59, column: 28, scope: !49)
// CHECK:STDOUT: !56 = !{!50}
// CHECK:STDOUT: !57 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.{1,{facet_value,{facet_type,0,0,1,Destroy,Core,<package root>,!invalid,0,0,0,0,0},{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{int_value,{Core.IntLiteral},32},0},2,{custom_witness,{<witness>},1,{struct_value,{fn_type,Op,{interface_with_self_decl,!invalid,SubobjectDestroy,Core,<package root>},!invalid},0},SubobjectDestroy,Core,<package root>,!invalid},{impl_witness,{<witness>},{impl_witness_table,!invalid,{facet_access_type,{symbolic_binding,{facet_type,1,SubobjectDestroy,Core,<package root>,!invalid,0,0,0,0,0,0,0},0,!invalid}},{facet_type,1,DestroyImpl,Core,<package root>,!invalid,0,0,0,0,0,0,0},Core,<package root>},{impl_decl,!invalid,{facet_access_type,{symbolic_binding,{facet_type,1,SubobjectDestroy,Core,<package root>,!invalid,0,0,0,0,0,0,0},0,!invalid}},{facet_type,1,DestroyImpl,Core,<package root>,!invalid,0,0,0,0,0,0,0},Core,<package root>},1,{facet_value,{facet_type,1,SubobjectDestroy,Core,<package root>,!invalid,0,0,0,0,0,0,0},{class_type,Int,Core,<package root>,!invalid,{class_decl,{parameterized_class_name_type,Int,Core,<package root>,!invalid,!invalid},Int,Core,<package root>,!invalid},1,{int_value,{Core.IntLiteral},32},0},1,{custom_witness,{<witness>},1,{struct_value,{fn_type,Op,{interface_with_self_decl,!invalid,SubobjectDestroy,Core,<package root>},!invalid},0},SubobjectDestroy,Core,<package root>,!invalid}},0}}}", scope: null, file: !57, line: 32, type: !46, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !64)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 1, scope: !58, type: !7)
// CHECK:STDOUT: !63 = !DILocation(line: 32, column: 1, scope: !58)
// CHECK:STDOUT: !64 = !{!59}
// CHECK:STDOUT:
