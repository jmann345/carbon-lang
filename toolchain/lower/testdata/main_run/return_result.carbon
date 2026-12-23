// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/main_run/return_result.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/main_run/return_result.carbon

// The `Result`-returning entry point, lowered (decision D10 of docs/design/
// error_handling.md, "Entry point"; fork/eh/plan.md §2.A.5): `define i32
// @main()` with ZERO parameters (no `sret`, no `ptr` — the SemIR return
// parameter is ignored, not lowered), the `Core.Result` return slot as a
// local `alloca` in the entry block, and at every `return` the epilogue:
// `load i8` of the discriminant, `icmp eq ... 0`, a branch to `run.result.success`
// (`ret i32 0` for `Success(())`, the `i32` payload load for `Success(code)`) or
// `run.result.failure` (`call i64 @write(i32 2, ptr @main.result.failure.message,
// i64 <len>)` — `declare i64 @write(i32, ptr, i64)` — then `ret i32 1`). The
// `?` in `unit_success` adds a second `return` sharing the one message global.

// --- unit_success.carbon
library "[[@TEST_NAME]]";

fn Fails(n: i32) -> Core.Result((), i32) {
  return Core.Result((), i32).Failure(n);
}

fn Run() -> Core.Result((), i32) {
  Fails(7)?;
  return Core.Result((), i32).Success(());
}

// --- i32_success.carbon
library "[[@TEST_NAME]]";

fn Run() -> Core.Result(i32, i32) {
  return Core.Result(i32, i32).Success(3);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'unit_success.carbon'
// CHECK:STDOUT: source_filename = "unit_success.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @main.result.failure.message = private unnamed_addr constant [75 x i8] c"carbon: `Main.Run` returned `.Failure` of type `i32`; exiting with code 1\0A\00", align 1
// CHECK:STDOUT: @Result.val.6b5.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @Result.val.3f0.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.544.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.ea2.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CFails.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %n) #0 !dbg !13 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CFailure.Result.Core.e1061524bf6d3ff6(ptr %return, i32 %n), !dbg !19
// CHECK:STDOUT:   ret void, !dbg !20
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !22 {
// CHECK:STDOUT:   %return = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4
// CHECK:STDOUT:   %.loc8_10.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !25
// CHECK:STDOUT:   %.loc8_11.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !25
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %return)
// CHECK:STDOUT:   br label %entry
// CHECK:STDOUT:
// CHECK:STDOUT: entry:                                            ; preds = %0
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc8_10.1.temp), !dbg !25
// CHECK:STDOUT:   call void @_CFails.Main(ptr %.loc8_10.1.temp, i32 7), !dbg !25
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc8_11.1.temp), !dbg !25
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.e1061524bf6d3ff6"(ptr %.loc8_11.1.temp, ptr %.loc8_10.1.temp), !dbg !25
// CHECK:STDOUT:   %.loc8_11.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc8_11.1.temp, i64 0, !dbg !25
// CHECK:STDOUT:   %.loc8_11.6 = load i8, ptr %.loc8_11.5.discriminant, align 1, !dbg !25
// CHECK:STDOUT:   %.loc8_11.61 = trunc i8 %.loc8_11.6 to i1, !dbg !25
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc8_11.61, !dbg !25
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc8_11.1, label %.loc8_11.2, !dbg !25
// CHECK:STDOUT:
// CHECK:STDOUT: .loc8_11.1:                                       ; preds = %entry
// CHECK:STDOUT:   %.loc8_11.9.payload = getelementptr inbounds nuw i8, ptr %.loc8_11.1.temp, i64 4, !dbg !25
// CHECK:STDOUT:   %.loc8_11.10.Break = getelementptr inbounds nuw i8, ptr %.loc8_11.9.payload, i64 0, !dbg !25
// CHECK:STDOUT:   %tuple.elem0.loc8_11.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc8_11.10.Break, i64 0, !dbg !25
// CHECK:STDOUT:   %.loc8_11.11 = load i32, ptr %tuple.elem0.loc8_11.1.tuple.elem, align 4, !dbg !25
// CHECK:STDOUT:   call void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.e1061524bf6d3ff6"(ptr %return, i32 %.loc8_11.11), !dbg !25
// CHECK:STDOUT:   %run.result.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !25
// CHECK:STDOUT:   %run.result.disc = load i8, ptr %run.result.discriminant, align 1, !dbg !25
// CHECK:STDOUT:   %run.result.is_success = icmp eq i8 %run.result.disc, 0, !dbg !25
// CHECK:STDOUT:   br i1 %run.result.is_success, label %run.result.success, label %run.result.failure, !dbg !25
// CHECK:STDOUT:
// CHECK:STDOUT: run.result.success:                               ; preds = %.loc8_11.1
// CHECK:STDOUT:   ret i32 0, !dbg !25
// CHECK:STDOUT:
// CHECK:STDOUT: run.result.failure:                               ; preds = %.loc8_11.1
// CHECK:STDOUT:   %1 = call i64 @write(i32 2, ptr @main.result.failure.message, i64 74), !dbg !25
// CHECK:STDOUT:   ret i32 1, !dbg !25
// CHECK:STDOUT:
// CHECK:STDOUT: .loc8_11.2:                                       ; preds = %entry
// CHECK:STDOUT:   %.loc8_11.13.payload = getelementptr inbounds nuw i8, ptr %.loc8_11.1.temp, i64 4, !dbg !25
// CHECK:STDOUT:   %.loc8_11.14.Continue = getelementptr inbounds nuw i8, ptr %.loc8_11.13.payload, i64 0, !dbg !25
// CHECK:STDOUT:   %tuple.elem0.loc8_11.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc8_11.14.Continue, i64 0, !dbg !25
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.e1061524bf6d3ff6(ptr %return), !dbg !28
// CHECK:STDOUT:   %run.result.discriminant2 = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !31
// CHECK:STDOUT:   %run.result.disc3 = load i8, ptr %run.result.discriminant2, align 1, !dbg !31
// CHECK:STDOUT:   %run.result.is_success4 = icmp eq i8 %run.result.disc3, 0, !dbg !31
// CHECK:STDOUT:   br i1 %run.result.is_success4, label %run.result.success5, label %run.result.failure6, !dbg !31
// CHECK:STDOUT:
// CHECK:STDOUT: run.result.success5:                              ; preds = %.loc8_11.2
// CHECK:STDOUT:   ret i32 0, !dbg !31
// CHECK:STDOUT:
// CHECK:STDOUT: run.result.failure6:                              ; preds = %.loc8_11.2
// CHECK:STDOUT:   %2 = call i64 @write(i32 2, ptr @main.result.failure.message, i64 74), !dbg !31
// CHECK:STDOUT:   ret i32 1, !dbg !31
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.Result.Core.e1061524bf6d3ff6(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !33 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !35
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !35
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !35
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !35
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Result.val.6b5.anon, i64 8, i1 false), !dbg !35
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Failure, align 4, !dbg !35
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !35
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !35
// CHECK:STDOUT:   ret void, !dbg !35
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.e1061524bf6d3ff6"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %self) #0 !dbg !37 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !43
// CHECK:STDOUT:   %1 = load i8, ptr %discriminant, align 1, !dbg !43
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !43
// CHECK:STDOUT:   %3 = icmp eq i1 false, %2, !dbg !43
// CHECK:STDOUT:   br i1 %3, label %4, label %5, !dbg !43
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !43
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !43
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Success, i64 0, !dbg !43
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.e1061524bf6d3ff6(ptr %return), !dbg !46
// CHECK:STDOUT:   ret void, !dbg !47
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %0
// CHECK:STDOUT:   %discriminant1 = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !48
// CHECK:STDOUT:   %6 = load i8, ptr %discriminant1, align 1, !dbg !48
// CHECK:STDOUT:   %7 = trunc i8 %6 to i1, !dbg !48
// CHECK:STDOUT:   %8 = icmp eq i1 true, %7, !dbg !48
// CHECK:STDOUT:   br i1 %8, label %9, label %11, !dbg !48
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %5
// CHECK:STDOUT:   %payload2 = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !48
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw i8, ptr %payload2, i64 0, !dbg !48
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !48
// CHECK:STDOUT:   %10 = load i32, ptr %tuple.elem3, align 4, !dbg !48
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.e1061524bf6d3ff6(ptr %return, i32 %10), !dbg !51
// CHECK:STDOUT:   ret void, !dbg !52
// CHECK:STDOUT:
// CHECK:STDOUT: 11:                                               ; preds = %5
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.e1061524bf6d3ff6"(ptr %return, ptr %self), !dbg !54
// CHECK:STDOUT:   ret void, !dbg !55
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.e1061524bf6d3ff6"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %b) #0 !dbg !57 {
// CHECK:STDOUT:   call void @_CFailure.Result.Core.e1061524bf6d3ff6(ptr %return, i32 %b), !dbg !63
// CHECK:STDOUT:   ret void, !dbg !64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.Result.Core.e1061524bf6d3ff6(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return) #0 !dbg !66 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !67
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !67
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !67
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Result.val.3f0.anon, i64 8, i1 false), !dbg !67
// CHECK:STDOUT:   store { {} } poison, ptr %Success, align 1, !dbg !67
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Success, i64 0, !dbg !68
// CHECK:STDOUT:   ret void, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.e1061524bf6d3ff6(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return) #0 !dbg !70 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !71
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !71
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !71
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.544.anon, i64 8, i1 false), !dbg !71
// CHECK:STDOUT:   store { {} } poison, ptr %Continue, align 1, !dbg !71
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Continue, i64 0, !dbg !72
// CHECK:STDOUT:   ret void, !dbg !71
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.e1061524bf6d3ff6(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !73 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !75
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !75
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !75
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !75
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.ea2.anon, i64 8, i1 false), !dbg !75
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !75
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Break, i64 0, !dbg !75
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !75
// CHECK:STDOUT:   ret void, !dbg !75
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @write, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 0, 1, 3, 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "unit_success.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{!8, !6}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = !{!6}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = distinct !DISubprogram(name: "Fails", linkageName: "_CFails.Main", scope: null, file: !4, line: 3, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !21)
// CHECK:STDOUT: !14 = !DILocalVariable(arg: 1, scope: !13, type: !6)
// CHECK:STDOUT: !19 = !DILocation(line: 4, column: 10, scope: !13)
// CHECK:STDOUT: !20 = !DILocation(line: 4, column: 3, scope: !13)
// CHECK:STDOUT: !21 = !{!14}
// CHECK:STDOUT: !22 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !4, line: 7, type: !12, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !25 = !DILocation(line: 8, column: 3, scope: !22)
// CHECK:STDOUT: !26 = !{!8, !8}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = !DILocation(line: 9, column: 10, scope: !22)
// CHECK:STDOUT: !29 = !{!8}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !31 = !DILocation(line: 9, column: 3, scope: !22)
// CHECK:STDOUT: !32 = !DIFile(filename: "{{.*}}/prelude/types/result.carbon", directory: "")
// CHECK:STDOUT: !33 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.Result.Core.e1061524bf6d3ff6", scope: null, file: !32, line: 28, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !36)
// CHECK:STDOUT: !34 = !DILocalVariable(arg: 1, scope: !33, type: !6)
// CHECK:STDOUT: !35 = !DILocation(line: 28, column: 1, scope: !33)
// CHECK:STDOUT: !36 = !{!34}
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.e1061524bf6d3ff6", scope: null, file: !32, line: 42, type: !27, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !56)
// CHECK:STDOUT: !38 = !DILocalVariable(arg: 1, scope: !37, type: !8)
// CHECK:STDOUT: !43 = !DILocation(line: 44, column: 7, scope: !37)
// CHECK:STDOUT: !46 = !DILocation(line: 44, column: 39, scope: !37)
// CHECK:STDOUT: !47 = !DILocation(line: 44, column: 32, scope: !37)
// CHECK:STDOUT: !48 = !DILocation(line: 45, column: 7, scope: !37)
// CHECK:STDOUT: !51 = !DILocation(line: 45, column: 39, scope: !37)
// CHECK:STDOUT: !52 = !DILocation(line: 45, column: 32, scope: !37)
// CHECK:STDOUT: !54 = !DILocation(line: 49, column: 12, scope: !37)
// CHECK:STDOUT: !55 = !DILocation(line: 49, column: 5, scope: !37)
// CHECK:STDOUT: !56 = !{!38}
// CHECK:STDOUT: !57 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.e1061524bf6d3ff6", scope: null, file: !32, line: 51, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !65)
// CHECK:STDOUT: !58 = !DILocalVariable(arg: 1, scope: !57, type: !6)
// CHECK:STDOUT: !63 = !DILocation(line: 51, column: 39, scope: !57)
// CHECK:STDOUT: !64 = !DILocation(line: 51, column: 32, scope: !57)
// CHECK:STDOUT: !65 = !{!58}
// CHECK:STDOUT: !66 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.Result.Core.e1061524bf6d3ff6", scope: null, file: !32, line: 28, type: !30, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !67 = !DILocation(line: 28, column: 1, scope: !66)
// CHECK:STDOUT: !68 = !DILocation(line: 29, column: 20, scope: !66)
// CHECK:STDOUT: !69 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !70 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.e1061524bf6d3ff6", scope: null, file: !69, line: 19, type: !30, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !71 = !DILocation(line: 19, column: 1, scope: !70)
// CHECK:STDOUT: !72 = !DILocation(line: 20, column: 21, scope: !70)
// CHECK:STDOUT: !73 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.e1061524bf6d3ff6", scope: null, file: !69, line: 19, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !76)
// CHECK:STDOUT: !74 = !DILocalVariable(arg: 1, scope: !73, type: !6)
// CHECK:STDOUT: !75 = !DILocation(line: 19, column: 1, scope: !73)
// CHECK:STDOUT: !76 = !{!74}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'i32_success.carbon'
// CHECK:STDOUT: source_filename = "i32_success.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @main.result.failure.message = private unnamed_addr constant [75 x i8] c"carbon: `Main.Run` returned `.Failure` of type `i32`; exiting with code 1\0A\00", align 1
// CHECK:STDOUT: @Result.val.b01.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !79 {
// CHECK:STDOUT:   %return = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %return)
// CHECK:STDOUT:   br label %entry
// CHECK:STDOUT:
// CHECK:STDOUT: entry:                                            ; preds = %0
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.0f3e15a21cc8e963(ptr %return, i32 3), !dbg !82
// CHECK:STDOUT:   %run.result.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !83
// CHECK:STDOUT:   %run.result.disc = load i8, ptr %run.result.discriminant, align 1, !dbg !83
// CHECK:STDOUT:   %run.result.is_success = icmp eq i8 %run.result.disc, 0, !dbg !83
// CHECK:STDOUT:   br i1 %run.result.is_success, label %run.result.success, label %run.result.failure, !dbg !83
// CHECK:STDOUT:
// CHECK:STDOUT: run.result.success:                               ; preds = %entry
// CHECK:STDOUT:   %run.result.payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !83
// CHECK:STDOUT:   %run.result.code = load i32, ptr %run.result.payload, align 4, !dbg !83
// CHECK:STDOUT:   ret i32 %run.result.code, !dbg !83
// CHECK:STDOUT:
// CHECK:STDOUT: run.result.failure:                               ; preds = %entry
// CHECK:STDOUT:   %1 = call i64 @write(i32 2, ptr @main.result.failure.message, i64 74), !dbg !83
// CHECK:STDOUT:   ret i32 1, !dbg !83
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.Result.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !84 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !86
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !86
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !86
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !87
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Result.val.b01.anon, i64 8, i1 false), !dbg !86
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Success, align 4, !dbg !86
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Success, i64 0, !dbg !87
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !87
// CHECK:STDOUT:   ret void, !dbg !86
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!78}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{!8, !6}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = !{!6}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !32 = !DIFile(filename: "{{.*}}/prelude/types/result.carbon", directory: "")
// CHECK:STDOUT: !77 = !DIFile(filename: "i32_success.carbon", directory: "")
// CHECK:STDOUT: !78 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !77, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !79 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !77, line: 3, type: !12, spFlags: DISPFlagDefinition, unit: !78)
// CHECK:STDOUT: !82 = !DILocation(line: 4, column: 10, scope: !79)
// CHECK:STDOUT: !83 = !DILocation(line: 4, column: 3, scope: !79)
// CHECK:STDOUT: !84 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.Result.Core.0f3e15a21cc8e963", scope: null, file: !32, line: 28, type: !10, spFlags: DISPFlagDefinition, unit: !78, retainedNodes: !88)
// CHECK:STDOUT: !85 = !DILocalVariable(arg: 1, scope: !84, type: !6)
// CHECK:STDOUT: !86 = !DILocation(line: 28, column: 1, scope: !84)
// CHECK:STDOUT: !87 = !DILocation(line: 29, column: 20, scope: !84)
// CHECK:STDOUT: !88 = !{!85}
// CHECK:STDOUT:
