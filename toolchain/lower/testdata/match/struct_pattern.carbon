// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/match/struct_pattern.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/match/struct_pattern.carbon

// Struct case patterns lower with ZERO lower-side code (W-077): the check
// layer desugars an arm to `struct_access` field reads (already lowered),
// `icmp` compares folded into one arm condition, and the landed dispatch
// CFG, with the arm's bindings re-extracted in the arm's body block. A
// subset+`_` arm reads only the fields it names; the trailing all-binding
// arm discharges exhaustiveness, so `Dispatch` needs no `default`.

fn Dispatch(p: {.tag: i32, .value: i32}) -> i32 {
  match (p) {
    case {.tag = 1, _} => { return 100; }
    case {.tag = 2, .value = v: i32} => { return v; }
    case {tag: i32, value: i32} => { return tag + value; }
  }
  return -2;
}

fn VarScrutinee() -> i32 {
  var s: {.a: i32, .b: i32} = {.a = 1, .b = 2};
  match (s) {
    case {.a = 1, b: i32} => { return b; }
    default => { return -1; }
  }
  return -2;
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'struct_pattern.carbon'
// CHECK:STDOUT: source_filename = "struct_pattern.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @struct.940.loc30_3 = internal constant { i32, i32 } { i32 1, i32 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CDispatch.Main(ptr %p) #0 !dbg !12 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_10.1.tag = getelementptr inbounds nuw i8, ptr %p, i64 0, !dbg !17
// CHECK:STDOUT:   %.loc21_10.1.tag.load = load i32, ptr %.loc21_10.1.tag, align 4, !dbg !17
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.call.loc22 = icmp eq i32 1, %.loc21_10.1.tag.load, !dbg !18
// CHECK:STDOUT:   br i1 %T.as_type.as.EqWith.impl.Equal.call.loc22, label %match.case.then.loc22, label %match.case.else.loc22, !dbg !18
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc22:                            ; preds = %entry
// CHECK:STDOUT:   ret i32 100, !dbg !19
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc22:                            ; preds = %entry
// CHECK:STDOUT:   %.loc21_10.2.tag = getelementptr inbounds nuw i8, ptr %p, i64 0, !dbg !17
// CHECK:STDOUT:   %.loc21_10.2.tag.load = load i32, ptr %.loc21_10.2.tag, align 4, !dbg !17
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.call.loc23 = icmp eq i32 2, %.loc21_10.2.tag.load, !dbg !20
// CHECK:STDOUT:   br i1 %T.as_type.as.EqWith.impl.Equal.call.loc23, label %match.case.then.loc23, label %match.case.else.loc23, !dbg !20
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc23:                            ; preds = %match.case.else.loc22
// CHECK:STDOUT:   %.loc21_10.3.value = getelementptr inbounds nuw i8, ptr %p, i64 4, !dbg !17
// CHECK:STDOUT:   %.loc21_10.3.value.load = load i32, ptr %.loc21_10.3.value, align 4, !dbg !17
// CHECK:STDOUT:   ret i32 %.loc21_10.3.value.load, !dbg !23
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc23:                            ; preds = %match.case.else.loc22
// CHECK:STDOUT:   br i1 true, label %match.case.then.loc24, label %match.case.else.loc24, !dbg !24
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc24:                            ; preds = %match.case.else.loc24, %match.case.else.loc23
// CHECK:STDOUT:   %.loc21_10.4.tag = getelementptr inbounds nuw i8, ptr %p, i64 0, !dbg !17
// CHECK:STDOUT:   %.loc21_10.4.tag.load = load i32, ptr %.loc21_10.4.tag, align 4, !dbg !17
// CHECK:STDOUT:   %.loc21_10.5.value = getelementptr inbounds nuw i8, ptr %p, i64 4, !dbg !17
// CHECK:STDOUT:   %.loc21_10.5.value.load = load i32, ptr %.loc21_10.5.value, align 4, !dbg !17
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc21_10.4.tag.load, %.loc21_10.5.value.load, !dbg !27
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !29
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc24:                            ; preds = %match.case.else.loc23
// CHECK:STDOUT:   br label %match.case.then.loc24, !dbg !30
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CVarScrutinee.Main() #0 !dbg !32 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %s.var = alloca { i32, i32 }, align 4, !dbg !35
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %s.var), !dbg !35
// CHECK:STDOUT:   %.loc30_46.3.a = getelementptr inbounds nuw i8, ptr %s.var, i64 0, !dbg !36
// CHECK:STDOUT:   %.loc30_46.6.b = getelementptr inbounds nuw i8, ptr %s.var, i64 4, !dbg !36
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %s.var, ptr align 4 @struct.940.loc30_3, i64 8, i1 false), !dbg !35
// CHECK:STDOUT:   %.loc31_10.1.a = getelementptr inbounds nuw i8, ptr %s.var, i64 0, !dbg !38
// CHECK:STDOUT:   %.loc31_10.2 = load i32, ptr %.loc31_10.1.a, align 4, !dbg !38
// CHECK:STDOUT:   %T.as_type.as.EqWith.impl.Equal.call = icmp eq i32 1, %.loc31_10.2, !dbg !39
// CHECK:STDOUT:   br i1 %T.as_type.as.EqWith.impl.Equal.call, label %match.case.then, label %match.case.else, !dbg !39
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then:                                  ; preds = %entry
// CHECK:STDOUT:   %.loc31_10.3.b = getelementptr inbounds nuw i8, ptr %s.var, i64 4, !dbg !38
// CHECK:STDOUT:   %.loc31_10.4 = load i32, ptr %.loc31_10.3.b, align 4, !dbg !38
// CHECK:STDOUT:   ret i32 %.loc31_10.4, !dbg !42
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 -1, !dbg !43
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "struct_pattern.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!6, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = distinct !DISubprogram(name: "Dispatch", linkageName: "_CDispatch.Main", scope: null, file: !4, line: 20, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !31)
// CHECK:STDOUT: !13 = !DILocalVariable(arg: 1, scope: !12, type: !7)
// CHECK:STDOUT: !17 = !DILocation(line: 21, column: 10, scope: !12)
// CHECK:STDOUT: !18 = !DILocation(line: 22, column: 5, scope: !12)
// CHECK:STDOUT: !19 = !DILocation(line: 22, column: 29, scope: !12)
// CHECK:STDOUT: !20 = !DILocation(line: 23, column: 5, scope: !12)
// CHECK:STDOUT: !23 = !DILocation(line: 23, column: 43, scope: !12)
// CHECK:STDOUT: !24 = !DILocation(line: 24, column: 5, scope: !12)
// CHECK:STDOUT: !27 = !DILocation(line: 24, column: 45, scope: !12)
// CHECK:STDOUT: !29 = !DILocation(line: 24, column: 38, scope: !12)
// CHECK:STDOUT: !30 = !DILocation(line: 21, column: 3, scope: !12)
// CHECK:STDOUT: !31 = !{!13}
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "VarScrutinee", linkageName: "_CVarScrutinee.Main", scope: null, file: !4, line: 29, type: !11, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !35 = !DILocation(line: 30, column: 3, scope: !32)
// CHECK:STDOUT: !36 = !DILocation(line: 30, column: 31, scope: !32)
// CHECK:STDOUT: !38 = !DILocation(line: 31, column: 10, scope: !32)
// CHECK:STDOUT: !39 = !DILocation(line: 32, column: 5, scope: !32)
// CHECK:STDOUT: !42 = !DILocation(line: 32, column: 32, scope: !32)
// CHECK:STDOUT: !43 = !DILocation(line: 33, column: 18, scope: !32)
// CHECK:STDOUT:
