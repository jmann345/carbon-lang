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
// When destroying the result does something, as in `destroyed_result`, both
// branches call `__destroy_result` on the slot after reading the exit code.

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

// --- destroyed_result.carbon
library "[[@TEST_NAME]]";

class E {
  adapt i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return self; }
  }
  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

fn Run() -> Core.Result(i32, E) {
  return Core.Result(i32, E).Failure((1 as i32) as E);
}

// --- user_named_destroy_result.carbon
library "[[@TEST_NAME]]";

// A function the program names `__destroy_result` is not the generated one.
class E {
  adapt i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return self; }
  }
  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

fn __destroy_result(unused ref r: Core.Result(i32, E)) {}

fn Run() -> Core.Result(i32, E) {
  return Core.Result(i32, E).Failure((1 as i32) as E);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'unit_success.carbon'
// CHECK:STDOUT: source_filename = "unit_success.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @main.result.failure.message = private unnamed_addr constant [75 x i8] c"carbon: `Main.Run` returned `.Failure` of type `i32`; exiting with code 1\0A\00", align 1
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
// CHECK:STDOUT:   call void @"_CBranch.Result.4c1ee9441c3f523b.Core:Try.Core.e1061524bf6d3ff6"(ptr %.loc8_11.1.temp, ptr %.loc8_10.1.temp), !dbg !25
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
// CHECK:STDOUT:   call void @"_CFromBreak.Result.4c1ee9441c3f523b.Core:Try.Core.e1061524bf6d3ff6"(ptr %return, i32 %.loc8_11.11), !dbg !25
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
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !35
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !35
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Failure, align 4, !dbg !35
// CHECK:STDOUT:   store i8 1, ptr %discriminant, align 1, !dbg !35
// CHECK:STDOUT:   ret void, !dbg !35
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.Result.4c1ee9441c3f523b.Core:Try.Core.e1061524bf6d3ff6"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %self) #0 !dbg !37 {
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
// CHECK:STDOUT: 9:                                                ; preds = %11, %5
// CHECK:STDOUT:   %payload2 = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !48
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw i8, ptr %payload2, i64 0, !dbg !48
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !48
// CHECK:STDOUT:   %10 = load i32, ptr %tuple.elem3, align 4, !dbg !48
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.e1061524bf6d3ff6(ptr %return, i32 %10), !dbg !51
// CHECK:STDOUT:   ret void, !dbg !52
// CHECK:STDOUT:
// CHECK:STDOUT: 11:                                               ; preds = %5
// CHECK:STDOUT:   br label %9, !dbg !53
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.Result.4c1ee9441c3f523b.Core:Try.Core.e1061524bf6d3ff6"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %b) #0 !dbg !55 {
// CHECK:STDOUT:   call void @_CFailure.Result.Core.e1061524bf6d3ff6(ptr %return, i32 %b), !dbg !61
// CHECK:STDOUT:   ret void, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.Result.Core.e1061524bf6d3ff6(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return) #0 !dbg !64 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !65
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !65
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !65
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Success, i64 0, !dbg !66
// CHECK:STDOUT:   call void @"_COp.89fe4563a782929c:Copy.Core.152f873c2db0eb08"(), !dbg !65
// CHECK:STDOUT:   store { {} } poison, ptr %Success, align 1, !dbg !65
// CHECK:STDOUT:   store i8 0, ptr %discriminant, align 1, !dbg !65
// CHECK:STDOUT:   ret void, !dbg !65
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.e1061524bf6d3ff6(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return) #0 !dbg !70 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !71
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !71
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !71
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Continue, i64 0, !dbg !72
// CHECK:STDOUT:   call void @"_COp.89fe4563a782929c:Copy.Core.152f873c2db0eb08"(), !dbg !71
// CHECK:STDOUT:   store { {} } poison, ptr %Continue, align 1, !dbg !71
// CHECK:STDOUT:   store i8 0, ptr %discriminant, align 1, !dbg !71
// CHECK:STDOUT:   ret void, !dbg !71
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.e1061524bf6d3ff6(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !73 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !75
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !75
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !75
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Break, i64 0, !dbg !75
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !75
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !75
// CHECK:STDOUT:   store i8 1, ptr %discriminant, align 1, !dbg !75
// CHECK:STDOUT:   ret void, !dbg !75
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.89fe4563a782929c:Copy.Core.152f873c2db0eb08"() #0 !dbg !78 {
// CHECK:STDOUT:   %pack = alloca {}, align 1, !dbg !83
// CHECK:STDOUT:   %tuple.init = alloca {}, align 1, !dbg !87
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %pack), !dbg !83
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple.init), !dbg !87
// CHECK:STDOUT:   ret void, !dbg !88
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 4, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @write, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_COp.89fe4563a782929c:Copy.Core.152f873c2db0eb08", { 1, 0 }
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
// CHECK:STDOUT: !33 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.Result.Core.e1061524bf6d3ff6", scope: null, file: !32, line: 29, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !36)
// CHECK:STDOUT: !34 = !DILocalVariable(arg: 1, scope: !33, type: !6)
// CHECK:STDOUT: !35 = !DILocation(line: 29, column: 1, scope: !33)
// CHECK:STDOUT: !36 = !{!34}
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.Result.4c1ee9441c3f523b.Core:Try.Core.e1061524bf6d3ff6", scope: null, file: !32, line: 43, type: !27, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !54)
// CHECK:STDOUT: !38 = !DILocalVariable(arg: 1, scope: !37, type: !8)
// CHECK:STDOUT: !43 = !DILocation(line: 45, column: 7, scope: !37)
// CHECK:STDOUT: !46 = !DILocation(line: 45, column: 39, scope: !37)
// CHECK:STDOUT: !47 = !DILocation(line: 45, column: 32, scope: !37)
// CHECK:STDOUT: !48 = !DILocation(line: 46, column: 7, scope: !37)
// CHECK:STDOUT: !51 = !DILocation(line: 46, column: 39, scope: !37)
// CHECK:STDOUT: !52 = !DILocation(line: 46, column: 32, scope: !37)
// CHECK:STDOUT: !53 = !DILocation(line: 44, column: 5, scope: !37)
// CHECK:STDOUT: !54 = !{!38}
// CHECK:STDOUT: !55 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.Result.4c1ee9441c3f523b.Core:Try.Core.e1061524bf6d3ff6", scope: null, file: !32, line: 52, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !63)
// CHECK:STDOUT: !56 = !DILocalVariable(arg: 1, scope: !55, type: !6)
// CHECK:STDOUT: !61 = !DILocation(line: 52, column: 39, scope: !55)
// CHECK:STDOUT: !62 = !DILocation(line: 52, column: 32, scope: !55)
// CHECK:STDOUT: !63 = !{!56}
// CHECK:STDOUT: !64 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.Result.Core.e1061524bf6d3ff6", scope: null, file: !32, line: 29, type: !30, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !65 = !DILocation(line: 29, column: 1, scope: !64)
// CHECK:STDOUT: !66 = !DILocation(line: 30, column: 20, scope: !64)
// CHECK:STDOUT: !67 = !{null}
// CHECK:STDOUT: !68 = !DISubroutineType(types: !67)
// CHECK:STDOUT: !69 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !70 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.e1061524bf6d3ff6", scope: null, file: !69, line: 20, type: !30, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !71 = !DILocation(line: 20, column: 1, scope: !70)
// CHECK:STDOUT: !72 = !DILocation(line: 21, column: 21, scope: !70)
// CHECK:STDOUT: !73 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.e1061524bf6d3ff6", scope: null, file: !69, line: 20, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !76)
// CHECK:STDOUT: !74 = !DILocalVariable(arg: 1, scope: !73, type: !6)
// CHECK:STDOUT: !75 = !DILocation(line: 20, column: 1, scope: !73)
// CHECK:STDOUT: !76 = !{!74}
// CHECK:STDOUT: !77 = !DIFile(filename: "{{.*}}/prelude/copy.carbon", directory: "")
// CHECK:STDOUT: !78 = distinct !DISubprogram(name: "Op", linkageName: "_COp.89fe4563a782929c:Copy.Core.152f873c2db0eb08", scope: null, file: !77, line: 51, type: !68, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !83 = !DILocation(line: 52, column: 10, scope: !78)
// CHECK:STDOUT: !87 = !DILocation(line: 53, column: 12, scope: !78)
// CHECK:STDOUT: !88 = !DILocation(line: 53, column: 5, scope: !78)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'i32_success.carbon'
// CHECK:STDOUT: source_filename = "i32_success.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @main.result.failure.message = private unnamed_addr constant [75 x i8] c"carbon: `Main.Run` returned `.Failure` of type `i32`; exiting with code 1\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !91 {
// CHECK:STDOUT:   %return = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %return)
// CHECK:STDOUT:   br label %entry
// CHECK:STDOUT:
// CHECK:STDOUT: entry:                                            ; preds = %0
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.0f3e15a21cc8e963(ptr %return, i32 3), !dbg !94
// CHECK:STDOUT:   %run.result.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !95
// CHECK:STDOUT:   %run.result.disc = load i8, ptr %run.result.discriminant, align 1, !dbg !95
// CHECK:STDOUT:   %run.result.is_success = icmp eq i8 %run.result.disc, 0, !dbg !95
// CHECK:STDOUT:   br i1 %run.result.is_success, label %run.result.success, label %run.result.failure, !dbg !95
// CHECK:STDOUT:
// CHECK:STDOUT: run.result.success:                               ; preds = %entry
// CHECK:STDOUT:   %run.result.payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !95
// CHECK:STDOUT:   %run.result.code = load i32, ptr %run.result.payload, align 4, !dbg !95
// CHECK:STDOUT:   ret i32 %run.result.code, !dbg !95
// CHECK:STDOUT:
// CHECK:STDOUT: run.result.failure:                               ; preds = %entry
// CHECK:STDOUT:   %1 = call i64 @write(i32 2, ptr @main.result.failure.message, i64 74), !dbg !95
// CHECK:STDOUT:   ret i32 1, !dbg !95
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.Result.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !96 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !98
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !98
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !98
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Success, i64 0, !dbg !99
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !99
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Success, align 4, !dbg !98
// CHECK:STDOUT:   store i8 0, ptr %discriminant, align 1, !dbg !98
// CHECK:STDOUT:   ret void, !dbg !98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!90}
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
// CHECK:STDOUT: !89 = !DIFile(filename: "i32_success.carbon", directory: "")
// CHECK:STDOUT: !90 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !89, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !91 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !89, line: 3, type: !12, spFlags: DISPFlagDefinition, unit: !90)
// CHECK:STDOUT: !94 = !DILocation(line: 4, column: 10, scope: !91)
// CHECK:STDOUT: !95 = !DILocation(line: 4, column: 3, scope: !91)
// CHECK:STDOUT: !96 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.Result.Core.0f3e15a21cc8e963", scope: null, file: !32, line: 29, type: !10, spFlags: DISPFlagDefinition, unit: !90, retainedNodes: !100)
// CHECK:STDOUT: !97 = !DILocalVariable(arg: 1, scope: !96, type: !6)
// CHECK:STDOUT: !98 = !DILocation(line: 29, column: 1, scope: !96)
// CHECK:STDOUT: !99 = !DILocation(line: 30, column: 20, scope: !96)
// CHECK:STDOUT: !100 = !{!97}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'destroyed_result.carbon'
// CHECK:STDOUT: source_filename = "destroyed_result.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @main.result.failure.message = private unnamed_addr constant [73 x i8] c"carbon: `Main.Run` returned `.Failure` of type `E`; exiting with code 1\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_COp.E.Main:Copy.Core"(i32 %self) #0 !dbg !109 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %E.as.Copy.impl.Op.call = call i32 @"_COp.E.Main:Copy.Core"(i32 %self), !dbg !114
// CHECK:STDOUT:   ret i32 %E.as.Copy.impl.Op.call, !dbg !115
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.E.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !117 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !120
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !122 {
// CHECK:STDOUT:   %return = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %return)
// CHECK:STDOUT:   br label %entry
// CHECK:STDOUT:
// CHECK:STDOUT: entry:                                            ; preds = %0
// CHECK:STDOUT:   call void @_CFailure.Result.Core.edfc1f87f9cebcd1(ptr %return, i32 1), !dbg !125
// CHECK:STDOUT:   %run.result.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !126
// CHECK:STDOUT:   %run.result.disc = load i8, ptr %run.result.discriminant, align 1, !dbg !126
// CHECK:STDOUT:   %run.result.is_success = icmp eq i8 %run.result.disc, 0, !dbg !126
// CHECK:STDOUT:   br i1 %run.result.is_success, label %run.result.success, label %run.result.failure, !dbg !126
// CHECK:STDOUT:
// CHECK:STDOUT: run.result.success:                               ; preds = %entry
// CHECK:STDOUT:   %run.result.payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !126
// CHECK:STDOUT:   %run.result.code = load i32, ptr %run.result.payload, align 4, !dbg !126
// CHECK:STDOUT:   call void @"_C:destroy_result.main"(ptr %return), !dbg !126
// CHECK:STDOUT:   ret i32 %run.result.code, !dbg !126
// CHECK:STDOUT:
// CHECK:STDOUT: run.result.failure:                               ; preds = %entry
// CHECK:STDOUT:   %1 = call i64 @write(i32 2, ptr @main.result.failure.message, i64 72), !dbg !126
// CHECK:STDOUT:   call void @"_C:destroy_result.main"(ptr %return), !dbg !126
// CHECK:STDOUT:   ret i32 1, !dbg !126
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.48860a5535dbf146:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !127 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_33.3.discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !129
// CHECK:STDOUT:   %.loc13_33.4 = load i8, ptr %.loc13_33.3.discriminant, align 1, !dbg !129
// CHECK:STDOUT:   %.loc13_33.41 = trunc i8 %.loc13_33.4 to i1, !dbg !129
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 false, %.loc13_33.41, !dbg !129
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc13_33.1, label %.loc13_33.2, !dbg !129
// CHECK:STDOUT:
// CHECK:STDOUT: .loc13_33.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc13_33.7.payload = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !129
// CHECK:STDOUT:   %.loc13_33.8.Success = getelementptr inbounds nuw i8, ptr %.loc13_33.7.payload, i64 0, !dbg !129
// CHECK:STDOUT:   %tuple.elem0.loc13_33.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc13_33.8.Success, i64 0, !dbg !129
// CHECK:STDOUT:   ret void, !dbg !129
// CHECK:STDOUT:
// CHECK:STDOUT: .loc13_33.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc13_33.9.payload = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !129
// CHECK:STDOUT:   %.loc13_33.10.Failure = getelementptr inbounds nuw i8, ptr %.loc13_33.9.payload, i64 0, !dbg !129
// CHECK:STDOUT:   %tuple.elem0.loc13_33.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc13_33.10.Failure, i64 0, !dbg !129
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6a26b119f0250c35(ptr %tuple.elem0.loc13_33.2.tuple.elem), !dbg !129
// CHECK:STDOUT:   ret void, !dbg !129
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_C:destroy_result.main"(ptr %self) #0 !dbg !131 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f9b2be5ba097d2d1(ptr %self), !dbg !133
// CHECK:STDOUT:   ret void, !dbg !133
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.Result.Core.edfc1f87f9cebcd1(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !135 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !137
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !137
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !137
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !137
// CHECK:STDOUT:   %1 = call i32 @"_COp.E.Main:Copy.Core"(i32 %_), !dbg !137
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %1, 0, !dbg !137
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Failure, align 4, !dbg !137
// CHECK:STDOUT:   store i8 1, ptr %discriminant, align 1, !dbg !137
// CHECK:STDOUT:   ret void, !dbg !137
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.6a26b119f0250c35(ptr %t) #0 !dbg !140 {
// CHECK:STDOUT:   call void @"_COp.E.Main:DestroyImpl.Core"(ptr %t), !dbg !143
// CHECK:STDOUT:   ret void, !dbg !145
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f9b2be5ba097d2d1(ptr %t) #0 !dbg !147 {
// CHECK:STDOUT:   call void @"_COp.48860a5535dbf146:core.SubobjectDestroy.Core"(ptr %t), !dbg !151
// CHECK:STDOUT:   ret void, !dbg !152
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @"_C:destroy_result.main", { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!102}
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
// CHECK:STDOUT: !101 = !DIFile(filename: "destroyed_result.carbon", directory: "")
// CHECK:STDOUT: !102 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !101, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !103 = !{!6, !6}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !105 = !{null, !6}
// CHECK:STDOUT: !106 = !DISubroutineType(types: !105)
// CHECK:STDOUT: !107 = !{null, !8}
// CHECK:STDOUT: !108 = !DISubroutineType(types: !107)
// CHECK:STDOUT: !109 = distinct !DISubprogram(name: "Op", linkageName: "_COp.E.Main:Copy.Core", scope: null, file: !101, line: 6, type: !104, spFlags: DISPFlagDefinition, unit: !102, retainedNodes: !116)
// CHECK:STDOUT: !110 = !DILocalVariable(arg: 1, scope: !109, type: !6)
// CHECK:STDOUT: !114 = !DILocation(line: 6, column: 34, scope: !109)
// CHECK:STDOUT: !115 = !DILocation(line: 6, column: 27, scope: !109)
// CHECK:STDOUT: !116 = !{!110}
// CHECK:STDOUT: !117 = distinct !DISubprogram(name: "Op", linkageName: "_COp.E.Main:DestroyImpl.Core", scope: null, file: !101, line: 9, type: !106, spFlags: DISPFlagDefinition, unit: !102, retainedNodes: !121)
// CHECK:STDOUT: !118 = !DILocalVariable(arg: 1, scope: !117, type: !6)
// CHECK:STDOUT: !120 = !DILocation(line: 9, column: 5, scope: !117)
// CHECK:STDOUT: !121 = !{!118}
// CHECK:STDOUT: !122 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !101, line: 13, type: !12, spFlags: DISPFlagDefinition, unit: !102)
// CHECK:STDOUT: !125 = !DILocation(line: 14, column: 10, scope: !122)
// CHECK:STDOUT: !126 = !DILocation(line: 14, column: 3, scope: !122)
// CHECK:STDOUT: !127 = distinct !DISubprogram(name: "Op", linkageName: "_COp.48860a5535dbf146:core.SubobjectDestroy.Core", scope: null, file: !101, line: 13, type: !108, spFlags: DISPFlagDefinition, unit: !102, retainedNodes: !130)
// CHECK:STDOUT: !128 = !DILocalVariable(arg: 1, scope: !127, type: !8)
// CHECK:STDOUT: !129 = !DILocation(line: 13, column: 1, scope: !127)
// CHECK:STDOUT: !130 = !{!128}
// CHECK:STDOUT: !131 = distinct !DISubprogram(name: "__destroy_result", linkageName: "_C:destroy_result.main", scope: null, file: !101, line: 13, type: !108, spFlags: DISPFlagDefinition, unit: !102, retainedNodes: !134)
// CHECK:STDOUT: !132 = !DILocalVariable(arg: 1, scope: !131, type: !8)
// CHECK:STDOUT: !133 = !DILocation(line: 13, column: 1, scope: !131)
// CHECK:STDOUT: !134 = !{!132}
// CHECK:STDOUT: !135 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.Result.Core.edfc1f87f9cebcd1", scope: null, file: !32, line: 29, type: !10, spFlags: DISPFlagDefinition, unit: !102, retainedNodes: !138)
// CHECK:STDOUT: !136 = !DILocalVariable(arg: 1, scope: !135, type: !6)
// CHECK:STDOUT: !137 = !DILocation(line: 29, column: 1, scope: !135)
// CHECK:STDOUT: !138 = !{!136}
// CHECK:STDOUT: !139 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !140 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.6a26b119f0250c35", scope: null, file: !139, line: 29, type: !106, spFlags: DISPFlagDefinition, unit: !102, retainedNodes: !146)
// CHECK:STDOUT: !141 = !DILocalVariable(arg: 1, scope: !140, type: !6)
// CHECK:STDOUT: !143 = !DILocation(line: 30, column: 5, scope: !140)
// CHECK:STDOUT: !145 = !DILocation(line: 29, column: 1, scope: !140)
// CHECK:STDOUT: !146 = !{!141}
// CHECK:STDOUT: !147 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f9b2be5ba097d2d1", scope: null, file: !139, line: 29, type: !108, spFlags: DISPFlagDefinition, unit: !102, retainedNodes: !153)
// CHECK:STDOUT: !148 = !DILocalVariable(arg: 1, scope: !147, type: !8)
// CHECK:STDOUT: !151 = !DILocation(line: 31, column: 5, scope: !147)
// CHECK:STDOUT: !152 = !DILocation(line: 29, column: 1, scope: !147)
// CHECK:STDOUT: !153 = !{!148}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'user_named_destroy_result.carbon'
// CHECK:STDOUT: source_filename = "user_named_destroy_result.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @main.result.failure.message = private unnamed_addr constant [73 x i8] c"carbon: `Main.Run` returned `.Failure` of type `E`; exiting with code 1\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_COp.E.Main:Copy.Core"(i32 %self) #0 !dbg !156 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %E.as.Copy.impl.Op.call = call i32 @"_COp.E.Main:Copy.Core"(i32 %self), !dbg !161
// CHECK:STDOUT:   ret i32 %E.as.Copy.impl.Op.call, !dbg !162
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.E.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !164 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !167
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_C__destroy_result.Main(ptr %r) #0 !dbg !169 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !172
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !174 {
// CHECK:STDOUT:   %return = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %return)
// CHECK:STDOUT:   br label %entry
// CHECK:STDOUT:
// CHECK:STDOUT: entry:                                            ; preds = %0
// CHECK:STDOUT:   call void @_CFailure.Result.Core.edfc1f87f9cebcd1(ptr %return, i32 1), !dbg !177
// CHECK:STDOUT:   %run.result.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !178
// CHECK:STDOUT:   %run.result.disc = load i8, ptr %run.result.discriminant, align 1, !dbg !178
// CHECK:STDOUT:   %run.result.is_success = icmp eq i8 %run.result.disc, 0, !dbg !178
// CHECK:STDOUT:   br i1 %run.result.is_success, label %run.result.success, label %run.result.failure, !dbg !178
// CHECK:STDOUT:
// CHECK:STDOUT: run.result.success:                               ; preds = %entry
// CHECK:STDOUT:   %run.result.payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !178
// CHECK:STDOUT:   %run.result.code = load i32, ptr %run.result.payload, align 4, !dbg !178
// CHECK:STDOUT:   call void @"_C:destroy_result.main"(ptr %return), !dbg !178
// CHECK:STDOUT:   ret i32 %run.result.code, !dbg !178
// CHECK:STDOUT:
// CHECK:STDOUT: run.result.failure:                               ; preds = %entry
// CHECK:STDOUT:   %1 = call i64 @write(i32 2, ptr @main.result.failure.message, i64 72), !dbg !178
// CHECK:STDOUT:   call void @"_C:destroy_result.main"(ptr %return), !dbg !178
// CHECK:STDOUT:   ret i32 1, !dbg !178
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.48860a5535dbf146:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !179 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_33.3.discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !181
// CHECK:STDOUT:   %.loc16_33.4 = load i8, ptr %.loc16_33.3.discriminant, align 1, !dbg !181
// CHECK:STDOUT:   %.loc16_33.41 = trunc i8 %.loc16_33.4 to i1, !dbg !181
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 false, %.loc16_33.41, !dbg !181
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc16_33.1, label %.loc16_33.2, !dbg !181
// CHECK:STDOUT:
// CHECK:STDOUT: .loc16_33.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc16_33.7.payload = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !181
// CHECK:STDOUT:   %.loc16_33.8.Success = getelementptr inbounds nuw i8, ptr %.loc16_33.7.payload, i64 0, !dbg !181
// CHECK:STDOUT:   %tuple.elem0.loc16_33.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc16_33.8.Success, i64 0, !dbg !181
// CHECK:STDOUT:   ret void, !dbg !181
// CHECK:STDOUT:
// CHECK:STDOUT: .loc16_33.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc16_33.9.payload = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !181
// CHECK:STDOUT:   %.loc16_33.10.Failure = getelementptr inbounds nuw i8, ptr %.loc16_33.9.payload, i64 0, !dbg !181
// CHECK:STDOUT:   %tuple.elem0.loc16_33.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc16_33.10.Failure, i64 0, !dbg !181
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6a26b119f0250c35(ptr %tuple.elem0.loc16_33.2.tuple.elem), !dbg !181
// CHECK:STDOUT:   ret void, !dbg !181
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_C:destroy_result.main"(ptr %self) #0 !dbg !183 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f9b2be5ba097d2d1(ptr %self), !dbg !185
// CHECK:STDOUT:   ret void, !dbg !185
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.Result.Core.edfc1f87f9cebcd1(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !187 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !189
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !189
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !189
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !189
// CHECK:STDOUT:   %1 = call i32 @"_COp.E.Main:Copy.Core"(i32 %_), !dbg !189
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %1, 0, !dbg !189
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Failure, align 4, !dbg !189
// CHECK:STDOUT:   store i8 1, ptr %discriminant, align 1, !dbg !189
// CHECK:STDOUT:   ret void, !dbg !189
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.6a26b119f0250c35(ptr %t) #0 !dbg !191 {
// CHECK:STDOUT:   call void @"_COp.E.Main:DestroyImpl.Core"(ptr %t), !dbg !194
// CHECK:STDOUT:   ret void, !dbg !196
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f9b2be5ba097d2d1(ptr %t) #0 !dbg !198 {
// CHECK:STDOUT:   call void @"_COp.48860a5535dbf146:core.SubobjectDestroy.Core"(ptr %t), !dbg !202
// CHECK:STDOUT:   ret void, !dbg !203
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @"_C:destroy_result.main", { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!155}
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
// CHECK:STDOUT: !103 = !{!6, !6}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !105 = !{null, !6}
// CHECK:STDOUT: !106 = !DISubroutineType(types: !105)
// CHECK:STDOUT: !107 = !{null, !8}
// CHECK:STDOUT: !108 = !DISubroutineType(types: !107)
// CHECK:STDOUT: !139 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !154 = !DIFile(filename: "user_named_destroy_result.carbon", directory: "")
// CHECK:STDOUT: !155 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !154, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !156 = distinct !DISubprogram(name: "Op", linkageName: "_COp.E.Main:Copy.Core", scope: null, file: !154, line: 7, type: !104, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !163)
// CHECK:STDOUT: !157 = !DILocalVariable(arg: 1, scope: !156, type: !6)
// CHECK:STDOUT: !161 = !DILocation(line: 7, column: 34, scope: !156)
// CHECK:STDOUT: !162 = !DILocation(line: 7, column: 27, scope: !156)
// CHECK:STDOUT: !163 = !{!157}
// CHECK:STDOUT: !164 = distinct !DISubprogram(name: "Op", linkageName: "_COp.E.Main:DestroyImpl.Core", scope: null, file: !154, line: 10, type: !106, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !168)
// CHECK:STDOUT: !165 = !DILocalVariable(arg: 1, scope: !164, type: !6)
// CHECK:STDOUT: !167 = !DILocation(line: 10, column: 5, scope: !164)
// CHECK:STDOUT: !168 = !{!165}
// CHECK:STDOUT: !169 = distinct !DISubprogram(name: "__destroy_result", linkageName: "_C__destroy_result.Main", scope: null, file: !154, line: 14, type: !108, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !173)
// CHECK:STDOUT: !170 = !DILocalVariable(arg: 1, scope: !169, type: !8)
// CHECK:STDOUT: !172 = !DILocation(line: 14, column: 1, scope: !169)
// CHECK:STDOUT: !173 = !{!170}
// CHECK:STDOUT: !174 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !154, line: 16, type: !12, spFlags: DISPFlagDefinition, unit: !155)
// CHECK:STDOUT: !177 = !DILocation(line: 17, column: 10, scope: !174)
// CHECK:STDOUT: !178 = !DILocation(line: 17, column: 3, scope: !174)
// CHECK:STDOUT: !179 = distinct !DISubprogram(name: "Op", linkageName: "_COp.48860a5535dbf146:core.SubobjectDestroy.Core", scope: null, file: !154, line: 16, type: !108, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !182)
// CHECK:STDOUT: !180 = !DILocalVariable(arg: 1, scope: !179, type: !8)
// CHECK:STDOUT: !181 = !DILocation(line: 16, column: 1, scope: !179)
// CHECK:STDOUT: !182 = !{!180}
// CHECK:STDOUT: !183 = distinct !DISubprogram(name: "__destroy_result", linkageName: "_C:destroy_result.main", scope: null, file: !154, line: 16, type: !108, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !186)
// CHECK:STDOUT: !184 = !DILocalVariable(arg: 1, scope: !183, type: !8)
// CHECK:STDOUT: !185 = !DILocation(line: 16, column: 1, scope: !183)
// CHECK:STDOUT: !186 = !{!184}
// CHECK:STDOUT: !187 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.Result.Core.edfc1f87f9cebcd1", scope: null, file: !32, line: 29, type: !10, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !190)
// CHECK:STDOUT: !188 = !DILocalVariable(arg: 1, scope: !187, type: !6)
// CHECK:STDOUT: !189 = !DILocation(line: 29, column: 1, scope: !187)
// CHECK:STDOUT: !190 = !{!188}
// CHECK:STDOUT: !191 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.6a26b119f0250c35", scope: null, file: !139, line: 29, type: !106, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !197)
// CHECK:STDOUT: !192 = !DILocalVariable(arg: 1, scope: !191, type: !6)
// CHECK:STDOUT: !194 = !DILocation(line: 30, column: 5, scope: !191)
// CHECK:STDOUT: !196 = !DILocation(line: 29, column: 1, scope: !191)
// CHECK:STDOUT: !197 = !{!192}
// CHECK:STDOUT: !198 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f9b2be5ba097d2d1", scope: null, file: !139, line: 29, type: !108, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !204)
// CHECK:STDOUT: !199 = !DILocalVariable(arg: 1, scope: !198, type: !8)
// CHECK:STDOUT: !202 = !DILocation(line: 31, column: 5, scope: !198)
// CHECK:STDOUT: !203 = !DILocation(line: 29, column: 1, scope: !198)
// CHECK:STDOUT: !204 = !{!199}
// CHECK:STDOUT:
