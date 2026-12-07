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
// CHECK:STDOUT:
// CHECK:STDOUT: @main.result.failure.message = private unnamed_addr constant [75 x i8] c"carbon: `Main.Run` returned `.Failure` of type `i32`; exiting with code 1\0A\00", align 1
// CHECK:STDOUT: @Result.val.6b5.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @Result.val.3f0.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.544.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.ea2.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CFails.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %n) #0 !dbg !15 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CFailure.Result.Core.e1061524bf6d3ff6(ptr %return, i32 %n), !dbg !21
// CHECK:STDOUT:   ret void, !dbg !22
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !24 {
// CHECK:STDOUT:   %return = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4
// CHECK:STDOUT:   %.loc8_10.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !27
// CHECK:STDOUT:   %.loc8_11.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !27
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %return)
// CHECK:STDOUT:   br label %entry
// CHECK:STDOUT:
// CHECK:STDOUT: entry:                                            ; preds = %0
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc8_10.1.temp), !dbg !27
// CHECK:STDOUT:   call void @_CFails.Main(ptr %.loc8_10.1.temp, i32 7), !dbg !27
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc8_11.1.temp), !dbg !27
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.e1061524bf6d3ff6"(ptr %.loc8_11.1.temp, ptr %.loc8_10.1.temp), !dbg !27
// CHECK:STDOUT:   %.loc8_11.5.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc8_11.1.temp, i32 0, i32 0, !dbg !27
// CHECK:STDOUT:   %.loc8_11.6 = load i8, ptr %.loc8_11.5.discriminant, align 1, !dbg !27
// CHECK:STDOUT:   %.loc8_11.61 = trunc i8 %.loc8_11.6 to i1, !dbg !27
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc8_11.61, !dbg !27
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc8_11.1, label %.loc8_11.2, !dbg !27
// CHECK:STDOUT:
// CHECK:STDOUT: .loc8_11.1:                                       ; preds = %entry
// CHECK:STDOUT:   %.loc8_11.9.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc8_11.1.temp, i32 0, i32 1, !dbg !27
// CHECK:STDOUT:   %.loc8_11.10.Break = getelementptr inbounds nuw [4 x i8], ptr %.loc8_11.9.payload, i32 0, i32 0, !dbg !27
// CHECK:STDOUT:   %tuple.elem0.loc8_11.1.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc8_11.10.Break, i32 0, i32 0, !dbg !27
// CHECK:STDOUT:   %.loc8_11.11 = load i32, ptr %tuple.elem0.loc8_11.1.tuple.elem, align 4, !dbg !27
// CHECK:STDOUT:   call void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.e1061524bf6d3ff6"(ptr %return, i32 %.loc8_11.11), !dbg !27
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8ad33909635a521f(ptr %.loc8_11.1.temp), !dbg !27
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.44c951707f4314b3(ptr %.loc8_10.1.temp), !dbg !27
// CHECK:STDOUT:   %run.result.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !27
// CHECK:STDOUT:   %run.result.disc = load i8, ptr %run.result.discriminant, align 1, !dbg !27
// CHECK:STDOUT:   %run.result.is_success = icmp eq i8 %run.result.disc, 0, !dbg !27
// CHECK:STDOUT:   br i1 %run.result.is_success, label %run.result.success, label %run.result.failure, !dbg !27
// CHECK:STDOUT:
// CHECK:STDOUT: run.result.success:                               ; preds = %.loc8_11.1
// CHECK:STDOUT:   ret i32 0, !dbg !27
// CHECK:STDOUT:
// CHECK:STDOUT: run.result.failure:                               ; preds = %.loc8_11.1
// CHECK:STDOUT:   %1 = call i64 @write(i32 2, ptr @main.result.failure.message, i64 74), !dbg !27
// CHECK:STDOUT:   ret i32 1, !dbg !27
// CHECK:STDOUT:
// CHECK:STDOUT: .loc8_11.2:                                       ; preds = %entry
// CHECK:STDOUT:   %.loc8_11.15.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc8_11.1.temp, i32 0, i32 1, !dbg !27
// CHECK:STDOUT:   %.loc8_11.16.Continue = getelementptr inbounds nuw [4 x i8], ptr %.loc8_11.15.payload, i32 0, i32 0, !dbg !27
// CHECK:STDOUT:   %tuple.elem0.loc8_11.2.tuple.elem = getelementptr inbounds nuw { {} }, ptr %.loc8_11.16.Continue, i32 0, i32 0, !dbg !27
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8ad33909635a521f(ptr %.loc8_11.1.temp), !dbg !27
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.44c951707f4314b3(ptr %.loc8_10.1.temp), !dbg !27
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.e1061524bf6d3ff6(ptr %return), !dbg !30
// CHECK:STDOUT:   %run.result.discriminant2 = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !33
// CHECK:STDOUT:   %run.result.disc3 = load i8, ptr %run.result.discriminant2, align 1, !dbg !33
// CHECK:STDOUT:   %run.result.is_success4 = icmp eq i8 %run.result.disc3, 0, !dbg !33
// CHECK:STDOUT:   br i1 %run.result.is_success4, label %run.result.success5, label %run.result.failure6, !dbg !33
// CHECK:STDOUT:
// CHECK:STDOUT: run.result.success5:                              ; preds = %.loc8_11.2
// CHECK:STDOUT:   ret i32 0, !dbg !33
// CHECK:STDOUT:
// CHECK:STDOUT: run.result.failure6:                              ; preds = %.loc8_11.2
// CHECK:STDOUT:   %2 = call i64 @write(i32 2, ptr @main.result.failure.message, i64 74), !dbg !33
// CHECK:STDOUT:   ret i32 1, !dbg !33
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.9fb0584d149a4ffd:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !34 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { {} }, ptr %self, i32 0, i32 0, !dbg !36
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9045abb8230cbcdf(ptr %tuple.elem0.tuple.elem), !dbg !36
// CHECK:STDOUT:   ret void, !dbg !36
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.294984b7f996c3ff:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !38 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !40
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !40
// CHECK:STDOUT:   ret void, !dbg !40
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a9b66efa4cd82eee:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !44 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6e41e2f1b9d3e871:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_11.1.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !50
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e0e95c1814d76524(ptr %.loc8_11.1.payload), !dbg !50
// CHECK:STDOUT:   %.loc8_11.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !50
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc8_11.4.discriminant), !dbg !50
// CHECK:STDOUT:   ret void, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.794b50e3f3c1fd8d:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !54 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.9f5025466bc0f284:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !58 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.7a5000dea27e50ef:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !62 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_10.1.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !64
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.40b1a74dec175bed(ptr %.loc8_10.1.payload), !dbg !64
// CHECK:STDOUT:   %.loc8_10.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !64
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc8_10.4.discriminant), !dbg !64
// CHECK:STDOUT:   ret void, !dbg !64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.1fbfc262df7bd12c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !66 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !68
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.Result.Core.e1061524bf6d3ff6(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !71 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !73
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !73
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !73
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !73
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Result.val.6b5.anon, i64 8, i1 false), !dbg !73
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Failure, align 4, !dbg !73
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Failure, i32 0, i32 0, !dbg !73
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !73
// CHECK:STDOUT:   ret void, !dbg !73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.e1061524bf6d3ff6"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %self) #0 !dbg !75 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !81
// CHECK:STDOUT:   %1 = load i8, ptr %discriminant, align 1, !dbg !81
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !81
// CHECK:STDOUT:   %3 = icmp eq i1 false, %2, !dbg !81
// CHECK:STDOUT:   br i1 %3, label %4, label %5, !dbg !81
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !81
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !81
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { {} }, ptr %Success, i32 0, i32 0, !dbg !81
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.e1061524bf6d3ff6(ptr %return), !dbg !84
// CHECK:STDOUT:   ret void, !dbg !85
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %0
// CHECK:STDOUT:   %discriminant1 = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !86
// CHECK:STDOUT:   %6 = load i8, ptr %discriminant1, align 1, !dbg !86
// CHECK:STDOUT:   %7 = trunc i8 %6 to i1, !dbg !86
// CHECK:STDOUT:   %8 = icmp eq i1 true, %7, !dbg !86
// CHECK:STDOUT:   br i1 %8, label %9, label %11, !dbg !86
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %5
// CHECK:STDOUT:   %payload2 = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !86
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw [4 x i8], ptr %payload2, i32 0, i32 0, !dbg !86
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw { i32 }, ptr %Failure, i32 0, i32 0, !dbg !86
// CHECK:STDOUT:   %10 = load i32, ptr %tuple.elem3, align 4, !dbg !86
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.e1061524bf6d3ff6(ptr %return, i32 %10), !dbg !89
// CHECK:STDOUT:   ret void, !dbg !90
// CHECK:STDOUT:
// CHECK:STDOUT: 11:                                               ; preds = %5
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.e1061524bf6d3ff6"(ptr %return, ptr %self), !dbg !92
// CHECK:STDOUT:   ret void, !dbg !93
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.e1061524bf6d3ff6"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %b) #0 !dbg !95 {
// CHECK:STDOUT:   call void @_CFailure.Result.Core.e1061524bf6d3ff6(ptr %return, i32 %b), !dbg !101
// CHECK:STDOUT:   ret void, !dbg !102
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.8ad33909635a521f(ptr %t) #0 !dbg !105 {
// CHECK:STDOUT:   call void @"_COp.794b50e3f3c1fd8d:core.SubobjectDestroy.Core"(ptr %t), !dbg !109
// CHECK:STDOUT:   ret void, !dbg !110
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.44c951707f4314b3(ptr %t) #0 !dbg !112 {
// CHECK:STDOUT:   call void @"_COp.1fbfc262df7bd12c:core.SubobjectDestroy.Core"(ptr %t), !dbg !116
// CHECK:STDOUT:   ret void, !dbg !117
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.Result.Core.e1061524bf6d3ff6(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return) #0 !dbg !119 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !120
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !120
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !120
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Result.val.3f0.anon, i64 8, i1 false), !dbg !120
// CHECK:STDOUT:   store { {} } poison, ptr %Success, align 1, !dbg !120
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { {} }, ptr %Success, i32 0, i32 0, !dbg !121
// CHECK:STDOUT:   ret void, !dbg !120
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.9045abb8230cbcdf(ptr %t) #0 !dbg !122 {
// CHECK:STDOUT:   ret void, !dbg !127
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !129 {
// CHECK:STDOUT:   ret void, !dbg !134
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.e0e95c1814d76524(ptr %t) #0 !dbg !136 {
// CHECK:STDOUT:   call void @"_COp.a9b66efa4cd82eee:core.SubobjectDestroy.Core"(ptr %t), !dbg !140
// CHECK:STDOUT:   ret void, !dbg !141
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.32da17a238977846(ptr %t) #0 !dbg !143 {
// CHECK:STDOUT:   ret void, !dbg !148
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.40b1a74dec175bed(ptr %t) #0 !dbg !150 {
// CHECK:STDOUT:   call void @"_COp.9f5025466bc0f284:core.SubobjectDestroy.Core"(ptr %t), !dbg !154
// CHECK:STDOUT:   ret void, !dbg !155
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.e1061524bf6d3ff6(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return) #0 !dbg !158 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !159
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !159
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !159
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.544.anon, i64 8, i1 false), !dbg !159
// CHECK:STDOUT:   store { {} } poison, ptr %Continue, align 1, !dbg !159
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { {} }, ptr %Continue, i32 0, i32 0, !dbg !160
// CHECK:STDOUT:   ret void, !dbg !159
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.e1061524bf6d3ff6(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !161 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !163
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !163
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !163
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !163
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.ea2.anon, i64 8, i1 false), !dbg !163
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !163
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Break, i32 0, i32 0, !dbg !163
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !163
// CHECK:STDOUT:   ret void, !dbg !163
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.8ad33909635a521f, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.44c951707f4314b3, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @write, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.32da17a238977846, { 1, 0 }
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
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 1, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{!8, !6}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = !{!6}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = !{null, !8}
// CHECK:STDOUT: !14 = !DISubroutineType(types: !13)
// CHECK:STDOUT: !15 = distinct !DISubprogram(name: "Fails", linkageName: "_CFails.Main", scope: null, file: !4, line: 3, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !23)
// CHECK:STDOUT: !16 = !DILocalVariable(arg: 1, scope: !15, type: !6)
// CHECK:STDOUT: !21 = !DILocation(line: 4, column: 10, scope: !15)
// CHECK:STDOUT: !22 = !DILocation(line: 4, column: 3, scope: !15)
// CHECK:STDOUT: !23 = !{!16}
// CHECK:STDOUT: !24 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !4, line: 7, type: !12, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !27 = !DILocation(line: 8, column: 3, scope: !24)
// CHECK:STDOUT: !28 = !{!8, !8}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !30 = !DILocation(line: 9, column: 10, scope: !24)
// CHECK:STDOUT: !31 = !{!8}
// CHECK:STDOUT: !32 = !DISubroutineType(types: !31)
// CHECK:STDOUT: !33 = !DILocation(line: 9, column: 3, scope: !24)
// CHECK:STDOUT: !34 = distinct !DISubprogram(name: "Op", linkageName: "_COp.9fb0584d149a4ffd:core.SubobjectDestroy.Core", scope: null, file: !4, line: 8, type: !14, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !37)
// CHECK:STDOUT: !35 = !DILocalVariable(arg: 1, scope: !34, type: !8)
// CHECK:STDOUT: !36 = !DILocation(line: 8, column: 3, scope: !34)
// CHECK:STDOUT: !37 = !{!35}
// CHECK:STDOUT: !38 = distinct !DISubprogram(name: "Op", linkageName: "_COp.294984b7f996c3ff:core.SubobjectDestroy.Core", scope: null, file: !4, line: 8, type: !14, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !43)
// CHECK:STDOUT: !39 = !DILocalVariable(arg: 1, scope: !38, type: !8)
// CHECK:STDOUT: !40 = !DILocation(line: 8, column: 3, scope: !38)
// CHECK:STDOUT: !41 = !{null, !6}
// CHECK:STDOUT: !42 = !DISubroutineType(types: !41)
// CHECK:STDOUT: !43 = !{!39}
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a9b66efa4cd82eee:core.SubobjectDestroy.Core", scope: null, file: !4, line: 8, type: !14, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !47)
// CHECK:STDOUT: !45 = !DILocalVariable(arg: 1, scope: !44, type: !8)
// CHECK:STDOUT: !46 = !DILocation(line: 8, column: 3, scope: !44)
// CHECK:STDOUT: !47 = !{!45}
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6e41e2f1b9d3e871:core.SubobjectDestroy.Core", scope: null, file: !4, line: 8, type: !14, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !53)
// CHECK:STDOUT: !49 = !DILocalVariable(arg: 1, scope: !48, type: !8)
// CHECK:STDOUT: !50 = !DILocation(line: 8, column: 3, scope: !48)
// CHECK:STDOUT: !51 = !{null, !7}
// CHECK:STDOUT: !52 = !DISubroutineType(types: !51)
// CHECK:STDOUT: !53 = !{!49}
// CHECK:STDOUT: !54 = distinct !DISubprogram(name: "Op", linkageName: "_COp.794b50e3f3c1fd8d:core.SubobjectDestroy.Core", scope: null, file: !4, line: 8, type: !14, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !57)
// CHECK:STDOUT: !55 = !DILocalVariable(arg: 1, scope: !54, type: !8)
// CHECK:STDOUT: !56 = !DILocation(line: 8, column: 3, scope: !54)
// CHECK:STDOUT: !57 = !{!55}
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "Op", linkageName: "_COp.9f5025466bc0f284:core.SubobjectDestroy.Core", scope: null, file: !4, line: 8, type: !14, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !61)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 1, scope: !58, type: !8)
// CHECK:STDOUT: !60 = !DILocation(line: 8, column: 3, scope: !58)
// CHECK:STDOUT: !61 = !{!59}
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "Op", linkageName: "_COp.7a5000dea27e50ef:core.SubobjectDestroy.Core", scope: null, file: !4, line: 8, type: !14, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !65)
// CHECK:STDOUT: !63 = !DILocalVariable(arg: 1, scope: !62, type: !8)
// CHECK:STDOUT: !64 = !DILocation(line: 8, column: 3, scope: !62)
// CHECK:STDOUT: !65 = !{!63}
// CHECK:STDOUT: !66 = distinct !DISubprogram(name: "Op", linkageName: "_COp.1fbfc262df7bd12c:core.SubobjectDestroy.Core", scope: null, file: !4, line: 8, type: !14, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !69)
// CHECK:STDOUT: !67 = !DILocalVariable(arg: 1, scope: !66, type: !8)
// CHECK:STDOUT: !68 = !DILocation(line: 8, column: 3, scope: !66)
// CHECK:STDOUT: !69 = !{!67}
// CHECK:STDOUT: !70 = !DIFile(filename: "{{.*}}/prelude/types/result.carbon", directory: "")
// CHECK:STDOUT: !71 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.Result.Core.e1061524bf6d3ff6", scope: null, file: !70, line: 28, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !74)
// CHECK:STDOUT: !72 = !DILocalVariable(arg: 1, scope: !71, type: !6)
// CHECK:STDOUT: !73 = !DILocation(line: 28, column: 1, scope: !71)
// CHECK:STDOUT: !74 = !{!72}
// CHECK:STDOUT: !75 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.e1061524bf6d3ff6", scope: null, file: !70, line: 42, type: !29, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !94)
// CHECK:STDOUT: !76 = !DILocalVariable(arg: 1, scope: !75, type: !8)
// CHECK:STDOUT: !81 = !DILocation(line: 44, column: 7, scope: !75)
// CHECK:STDOUT: !84 = !DILocation(line: 44, column: 39, scope: !75)
// CHECK:STDOUT: !85 = !DILocation(line: 44, column: 32, scope: !75)
// CHECK:STDOUT: !86 = !DILocation(line: 45, column: 7, scope: !75)
// CHECK:STDOUT: !89 = !DILocation(line: 45, column: 39, scope: !75)
// CHECK:STDOUT: !90 = !DILocation(line: 45, column: 32, scope: !75)
// CHECK:STDOUT: !92 = !DILocation(line: 49, column: 12, scope: !75)
// CHECK:STDOUT: !93 = !DILocation(line: 49, column: 5, scope: !75)
// CHECK:STDOUT: !94 = !{!76}
// CHECK:STDOUT: !95 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.e1061524bf6d3ff6", scope: null, file: !70, line: 51, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !103)
// CHECK:STDOUT: !96 = !DILocalVariable(arg: 1, scope: !95, type: !6)
// CHECK:STDOUT: !101 = !DILocation(line: 51, column: 39, scope: !95)
// CHECK:STDOUT: !102 = !DILocation(line: 51, column: 32, scope: !95)
// CHECK:STDOUT: !103 = !{!96}
// CHECK:STDOUT: !104 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !105 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.8ad33909635a521f", scope: null, file: !104, line: 36, type: !14, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !111)
// CHECK:STDOUT: !106 = !DILocalVariable(arg: 1, scope: !105, type: !8)
// CHECK:STDOUT: !109 = !DILocation(line: 38, column: 5, scope: !105)
// CHECK:STDOUT: !110 = !DILocation(line: 36, column: 1, scope: !105)
// CHECK:STDOUT: !111 = !{!106}
// CHECK:STDOUT: !112 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.44c951707f4314b3", scope: null, file: !104, line: 36, type: !14, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !118)
// CHECK:STDOUT: !113 = !DILocalVariable(arg: 1, scope: !112, type: !8)
// CHECK:STDOUT: !116 = !DILocation(line: 38, column: 5, scope: !112)
// CHECK:STDOUT: !117 = !DILocation(line: 36, column: 1, scope: !112)
// CHECK:STDOUT: !118 = !{!113}
// CHECK:STDOUT: !119 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.Result.Core.e1061524bf6d3ff6", scope: null, file: !70, line: 28, type: !32, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !120 = !DILocation(line: 28, column: 1, scope: !119)
// CHECK:STDOUT: !121 = !DILocation(line: 29, column: 20, scope: !119)
// CHECK:STDOUT: !122 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.9045abb8230cbcdf", scope: null, file: !104, line: 36, type: !14, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !128)
// CHECK:STDOUT: !123 = !DILocalVariable(arg: 1, scope: !122, type: !8)
// CHECK:STDOUT: !127 = !DILocation(line: 36, column: 1, scope: !122)
// CHECK:STDOUT: !128 = !{!123}
// CHECK:STDOUT: !129 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !104, line: 36, type: !42, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !135)
// CHECK:STDOUT: !130 = !DILocalVariable(arg: 1, scope: !129, type: !6)
// CHECK:STDOUT: !134 = !DILocation(line: 36, column: 1, scope: !129)
// CHECK:STDOUT: !135 = !{!130}
// CHECK:STDOUT: !136 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.e0e95c1814d76524", scope: null, file: !104, line: 36, type: !14, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !142)
// CHECK:STDOUT: !137 = !DILocalVariable(arg: 1, scope: !136, type: !8)
// CHECK:STDOUT: !140 = !DILocation(line: 38, column: 5, scope: !136)
// CHECK:STDOUT: !141 = !DILocation(line: 36, column: 1, scope: !136)
// CHECK:STDOUT: !142 = !{!137}
// CHECK:STDOUT: !143 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.32da17a238977846", scope: null, file: !104, line: 36, type: !52, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !149)
// CHECK:STDOUT: !144 = !DILocalVariable(arg: 1, scope: !143, type: !7)
// CHECK:STDOUT: !148 = !DILocation(line: 36, column: 1, scope: !143)
// CHECK:STDOUT: !149 = !{!144}
// CHECK:STDOUT: !150 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.40b1a74dec175bed", scope: null, file: !104, line: 36, type: !14, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !156)
// CHECK:STDOUT: !151 = !DILocalVariable(arg: 1, scope: !150, type: !8)
// CHECK:STDOUT: !154 = !DILocation(line: 38, column: 5, scope: !150)
// CHECK:STDOUT: !155 = !DILocation(line: 36, column: 1, scope: !150)
// CHECK:STDOUT: !156 = !{!151}
// CHECK:STDOUT: !157 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !158 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.e1061524bf6d3ff6", scope: null, file: !157, line: 21, type: !32, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !159 = !DILocation(line: 21, column: 1, scope: !158)
// CHECK:STDOUT: !160 = !DILocation(line: 22, column: 21, scope: !158)
// CHECK:STDOUT: !161 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.e1061524bf6d3ff6", scope: null, file: !157, line: 21, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !164)
// CHECK:STDOUT: !162 = !DILocalVariable(arg: 1, scope: !161, type: !6)
// CHECK:STDOUT: !163 = !DILocation(line: 21, column: 1, scope: !161)
// CHECK:STDOUT: !164 = !{!162}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'i32_success.carbon'
// CHECK:STDOUT: source_filename = "i32_success.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @main.result.failure.message = private unnamed_addr constant [75 x i8] c"carbon: `Main.Run` returned `.Failure` of type `i32`; exiting with code 1\0A\00", align 1
// CHECK:STDOUT: @Result.val.b01.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !167 {
// CHECK:STDOUT:   %return = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %return)
// CHECK:STDOUT:   br label %entry
// CHECK:STDOUT:
// CHECK:STDOUT: entry:                                            ; preds = %0
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.0f3e15a21cc8e963(ptr %return, i32 3), !dbg !170
// CHECK:STDOUT:   %run.result.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !171
// CHECK:STDOUT:   %run.result.disc = load i8, ptr %run.result.discriminant, align 1, !dbg !171
// CHECK:STDOUT:   %run.result.is_success = icmp eq i8 %run.result.disc, 0, !dbg !171
// CHECK:STDOUT:   br i1 %run.result.is_success, label %run.result.success, label %run.result.failure, !dbg !171
// CHECK:STDOUT:
// CHECK:STDOUT: run.result.success:                               ; preds = %entry
// CHECK:STDOUT:   %run.result.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !171
// CHECK:STDOUT:   %run.result.code = load i32, ptr %run.result.payload, align 4, !dbg !171
// CHECK:STDOUT:   ret i32 %run.result.code, !dbg !171
// CHECK:STDOUT:
// CHECK:STDOUT: run.result.failure:                               ; preds = %entry
// CHECK:STDOUT:   %1 = call i64 @write(i32 2, ptr @main.result.failure.message, i64 74), !dbg !171
// CHECK:STDOUT:   ret i32 1, !dbg !171
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.Result.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !172 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !174
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !174
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !174
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !175
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Result.val.b01.anon, i64 8, i1 false), !dbg !174
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Success, align 4, !dbg !174
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Success, i32 0, i32 0, !dbg !175
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !175
// CHECK:STDOUT:   ret void, !dbg !174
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!166}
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
// CHECK:STDOUT: !70 = !DIFile(filename: "{{.*}}/prelude/types/result.carbon", directory: "")
// CHECK:STDOUT: !165 = !DIFile(filename: "i32_success.carbon", directory: "")
// CHECK:STDOUT: !166 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !165, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !167 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !165, line: 3, type: !12, spFlags: DISPFlagDefinition, unit: !166)
// CHECK:STDOUT: !170 = !DILocation(line: 4, column: 10, scope: !167)
// CHECK:STDOUT: !171 = !DILocation(line: 4, column: 3, scope: !167)
// CHECK:STDOUT: !172 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.Result.Core.0f3e15a21cc8e963", scope: null, file: !70, line: 28, type: !10, spFlags: DISPFlagDefinition, unit: !166, retainedNodes: !176)
// CHECK:STDOUT: !173 = !DILocalVariable(arg: 1, scope: !172, type: !6)
// CHECK:STDOUT: !174 = !DILocation(line: 28, column: 1, scope: !172)
// CHECK:STDOUT: !175 = !DILocation(line: 29, column: 20, scope: !172)
// CHECK:STDOUT: !176 = !{!173}
// CHECK:STDOUT:
