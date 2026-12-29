// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/operators/question_result.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/operators/question_result.carbon

// The postfix `?` desugar over the prelude `Core.Result(T, E)`, lowered (the
// operators/question.carbon shape with the user `MyResult` replaced by the
// prelude choice and its `final impl ... as Try`): the prelude `Branch`
// call materializing the `Core.ControlFlow(i32, i32)` carrier, the `i8`
// discriminant load compared against `Break`'s discriminant (1), the
// conditional branch, the break path's payload load + prelude `FromBreak`
// call + early `ret` through the return slot, and the continue path's
// payload load as the expression's value. `Unit` additionally lowers a
// `Core.Result((), i32)` — the zero-sized `Success(())` payload (D-EH-2).

// --- propagate.carbon
library "[[@TEST_NAME]]";

fn Open(n: i32) -> Core.Result(i32, i32) {
  if (n > 0) { return Core.Result(i32, i32).Success(n); }
  return Core.Result(i32, i32).Failure(n);
}

fn Basic(n: i32) -> Core.Result(i32, i32) {
  var f: i32 = Open(n)?;
  return Core.Result(i32, i32).Success(f + 1);
}

fn Chain(n: i32) -> Core.Result(i32, i32) {
  var t: i32 = Open(Open(n)?)?;
  return Core.Result(i32, i32).Success(t);
}

// --- unit.carbon
library "[[@TEST_NAME]]";

fn Check(n: i32) -> Core.Result((), i32) {
  if (n > 0) { return Core.Result((), i32).Success(()); }
  return Core.Result((), i32).Failure(n);
}

fn Unit(n: i32) -> Core.Result((), i32) {
  Check(n)?;
  return Core.Result((), i32).Success(());
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'propagate.carbon'
// CHECK:STDOUT: source_filename = "propagate.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Result.val.b01.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @Result.val.aae.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @ControlFlow.val.43d.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.d96.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_COpen.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %n) #0 !dbg !11 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.call = icmp sgt i32 %n, 0, !dbg !16
// CHECK:STDOUT:   br i1 %Int.as.OrderedWith.impl.Greater.call, label %if.then, label %if.else, !dbg !17
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.0f3e15a21cc8e963(ptr %return, i32 %n), !dbg !19
// CHECK:STDOUT:   ret void, !dbg !20
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CFailure.Result.Core.0f3e15a21cc8e963(ptr %return, i32 %n), !dbg !22
// CHECK:STDOUT:   ret void, !dbg !23
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CBasic.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %n) #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %f.var = alloca i32, align 4, !dbg !30
// CHECK:STDOUT:   %.loc9_22.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !32
// CHECK:STDOUT:   %.loc9_23.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !32
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %f.var), !dbg !30
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc9_22.1.temp), !dbg !32
// CHECK:STDOUT:   call void @_COpen.Main(ptr %.loc9_22.1.temp, i32 %n), !dbg !32
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc9_23.1.temp), !dbg !32
// CHECK:STDOUT:   call void @"_CBranch.Result.4c1ee9441c3f523b.Core:Try.Core.0f3e15a21cc8e963"(ptr %.loc9_23.1.temp, ptr %.loc9_22.1.temp), !dbg !32
// CHECK:STDOUT:   %.loc9_23.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc9_23.1.temp, i64 0, !dbg !32
// CHECK:STDOUT:   %.loc9_23.6 = load i8, ptr %.loc9_23.5.discriminant, align 1, !dbg !32
// CHECK:STDOUT:   %.loc9_23.61 = trunc i8 %.loc9_23.6 to i1, !dbg !32
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc9_23.61, !dbg !32
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc9_23.1, label %.loc9_23.2, !dbg !32
// CHECK:STDOUT:
// CHECK:STDOUT: .loc9_23.1:                                       ; preds = %entry
// CHECK:STDOUT:   %.loc9_23.9.payload = getelementptr inbounds nuw i8, ptr %.loc9_23.1.temp, i64 4, !dbg !32
// CHECK:STDOUT:   %.loc9_23.10.Break = getelementptr inbounds nuw i8, ptr %.loc9_23.9.payload, i64 0, !dbg !32
// CHECK:STDOUT:   %tuple.elem0.loc9_23.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc9_23.10.Break, i64 0, !dbg !32
// CHECK:STDOUT:   %.loc9_23.11 = load i32, ptr %tuple.elem0.loc9_23.1.tuple.elem, align 4, !dbg !32
// CHECK:STDOUT:   call void @"_CFromBreak.Result.4c1ee9441c3f523b.Core:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %.loc9_23.11), !dbg !32
// CHECK:STDOUT:   ret void, !dbg !32
// CHECK:STDOUT:
// CHECK:STDOUT: .loc9_23.2:                                       ; preds = %entry
// CHECK:STDOUT:   %.loc9_23.13.payload = getelementptr inbounds nuw i8, ptr %.loc9_23.1.temp, i64 4, !dbg !32
// CHECK:STDOUT:   %.loc9_23.14.Continue = getelementptr inbounds nuw i8, ptr %.loc9_23.13.payload, i64 0, !dbg !32
// CHECK:STDOUT:   %tuple.elem0.loc9_23.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc9_23.14.Continue, i64 0, !dbg !32
// CHECK:STDOUT:   %.loc9_23.15 = load i32, ptr %tuple.elem0.loc9_23.2.tuple.elem, align 4, !dbg !32
// CHECK:STDOUT:   store i32 %.loc9_23.15, ptr %f.var, align 4, !dbg !30
// CHECK:STDOUT:   %.loc10_40 = load i32, ptr %f.var, align 4, !dbg !36
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc10_40, 1, !dbg !36
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.0f3e15a21cc8e963(ptr %return, i32 %Int.as.AddWith.impl.Op.call), !dbg !37
// CHECK:STDOUT:   ret void, !dbg !38
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CChain.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %n) #0 !dbg !40 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %t.var = alloca i32, align 4, !dbg !45
// CHECK:STDOUT:   %.loc14_27.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !47
// CHECK:STDOUT:   %.loc14_28.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !47
// CHECK:STDOUT:   %.loc14_29.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !48
// CHECK:STDOUT:   %.loc14_30.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !48
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %t.var), !dbg !45
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc14_27.1.temp), !dbg !47
// CHECK:STDOUT:   call void @_COpen.Main(ptr %.loc14_27.1.temp, i32 %n), !dbg !47
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc14_28.1.temp), !dbg !47
// CHECK:STDOUT:   call void @"_CBranch.Result.4c1ee9441c3f523b.Core:Try.Core.0f3e15a21cc8e963"(ptr %.loc14_28.1.temp, ptr %.loc14_27.1.temp), !dbg !47
// CHECK:STDOUT:   %.loc14_28.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc14_28.1.temp, i64 0, !dbg !47
// CHECK:STDOUT:   %.loc14_28.6 = load i8, ptr %.loc14_28.5.discriminant, align 1, !dbg !47
// CHECK:STDOUT:   %.loc14_28.61 = trunc i8 %.loc14_28.6 to i1, !dbg !47
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc14_28 = icmp eq i1 true, %.loc14_28.61, !dbg !47
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc14_28, label %.loc14_28.1, label %.loc14_28.2, !dbg !47
// CHECK:STDOUT:
// CHECK:STDOUT: .loc14_28.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc14_28.9.payload = getelementptr inbounds nuw i8, ptr %.loc14_28.1.temp, i64 4, !dbg !47
// CHECK:STDOUT:   %.loc14_28.10.Break = getelementptr inbounds nuw i8, ptr %.loc14_28.9.payload, i64 0, !dbg !47
// CHECK:STDOUT:   %tuple.elem0.loc14_28.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc14_28.10.Break, i64 0, !dbg !47
// CHECK:STDOUT:   %.loc14_28.11 = load i32, ptr %tuple.elem0.loc14_28.1.tuple.elem, align 4, !dbg !47
// CHECK:STDOUT:   call void @"_CFromBreak.Result.4c1ee9441c3f523b.Core:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %.loc14_28.11), !dbg !47
// CHECK:STDOUT:   ret void, !dbg !47
// CHECK:STDOUT:
// CHECK:STDOUT: .loc14_28.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc14_28.13.payload = getelementptr inbounds nuw i8, ptr %.loc14_28.1.temp, i64 4, !dbg !47
// CHECK:STDOUT:   %.loc14_28.14.Continue = getelementptr inbounds nuw i8, ptr %.loc14_28.13.payload, i64 0, !dbg !47
// CHECK:STDOUT:   %tuple.elem0.loc14_28.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc14_28.14.Continue, i64 0, !dbg !47
// CHECK:STDOUT:   %.loc14_28.15 = load i32, ptr %tuple.elem0.loc14_28.2.tuple.elem, align 4, !dbg !47
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc14_29.1.temp), !dbg !48
// CHECK:STDOUT:   call void @_COpen.Main(ptr %.loc14_29.1.temp, i32 %.loc14_28.15), !dbg !48
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc14_30.1.temp), !dbg !48
// CHECK:STDOUT:   call void @"_CBranch.Result.4c1ee9441c3f523b.Core:Try.Core.0f3e15a21cc8e963"(ptr %.loc14_30.1.temp, ptr %.loc14_29.1.temp), !dbg !48
// CHECK:STDOUT:   %.loc14_30.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc14_30.1.temp, i64 0, !dbg !48
// CHECK:STDOUT:   %.loc14_30.6 = load i8, ptr %.loc14_30.5.discriminant, align 1, !dbg !48
// CHECK:STDOUT:   %.loc14_30.62 = trunc i8 %.loc14_30.6 to i1, !dbg !48
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc14_30 = icmp eq i1 true, %.loc14_30.62, !dbg !48
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc14_30, label %.loc14_30.1, label %.loc14_30.2, !dbg !48
// CHECK:STDOUT:
// CHECK:STDOUT: .loc14_30.1:                                      ; preds = %.loc14_28.2
// CHECK:STDOUT:   %.loc14_30.9.payload = getelementptr inbounds nuw i8, ptr %.loc14_30.1.temp, i64 4, !dbg !48
// CHECK:STDOUT:   %.loc14_30.10.Break = getelementptr inbounds nuw i8, ptr %.loc14_30.9.payload, i64 0, !dbg !48
// CHECK:STDOUT:   %tuple.elem0.loc14_30.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc14_30.10.Break, i64 0, !dbg !48
// CHECK:STDOUT:   %.loc14_30.11 = load i32, ptr %tuple.elem0.loc14_30.1.tuple.elem, align 4, !dbg !48
// CHECK:STDOUT:   call void @"_CFromBreak.Result.4c1ee9441c3f523b.Core:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %.loc14_30.11), !dbg !48
// CHECK:STDOUT:   ret void, !dbg !48
// CHECK:STDOUT:
// CHECK:STDOUT: .loc14_30.2:                                      ; preds = %.loc14_28.2
// CHECK:STDOUT:   %.loc14_30.13.payload = getelementptr inbounds nuw i8, ptr %.loc14_30.1.temp, i64 4, !dbg !48
// CHECK:STDOUT:   %.loc14_30.14.Continue = getelementptr inbounds nuw i8, ptr %.loc14_30.13.payload, i64 0, !dbg !48
// CHECK:STDOUT:   %tuple.elem0.loc14_30.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc14_30.14.Continue, i64 0, !dbg !48
// CHECK:STDOUT:   %.loc14_30.15 = load i32, ptr %tuple.elem0.loc14_30.2.tuple.elem, align 4, !dbg !48
// CHECK:STDOUT:   store i32 %.loc14_30.15, ptr %t.var, align 4, !dbg !45
// CHECK:STDOUT:   %.loc15_40 = load i32, ptr %t.var, align 4, !dbg !50
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.0f3e15a21cc8e963(ptr %return, i32 %.loc15_40), !dbg !51
// CHECK:STDOUT:   ret void, !dbg !52
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.Result.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !55 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !57
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !57
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !57
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !58
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 4 @Result.val.b01.anon, i64 8, i1 false), !dbg !57
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Success, align 4, !dbg !57
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Success, i64 0, !dbg !58
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !58
// CHECK:STDOUT:   ret void, !dbg !57
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.Result.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !60 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !62
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !62
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !62
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !62
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 4 @Result.val.aae.anon, i64 8, i1 false), !dbg !62
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Failure, align 4, !dbg !62
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !62
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !62
// CHECK:STDOUT:   ret void, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.Result.4c1ee9441c3f523b.Core:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %self) #0 !dbg !64 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !70
// CHECK:STDOUT:   %1 = load i8, ptr %discriminant, align 1, !dbg !70
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !70
// CHECK:STDOUT:   %3 = icmp eq i1 false, %2, !dbg !70
// CHECK:STDOUT:   br i1 %3, label %4, label %6, !dbg !70
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !70
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !70
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Success, i64 0, !dbg !70
// CHECK:STDOUT:   %5 = load i32, ptr %tuple.elem, align 4, !dbg !70
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %5), !dbg !73
// CHECK:STDOUT:   ret void, !dbg !74
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %0
// CHECK:STDOUT:   %discriminant1 = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !75
// CHECK:STDOUT:   %7 = load i8, ptr %discriminant1, align 1, !dbg !75
// CHECK:STDOUT:   %8 = trunc i8 %7 to i1, !dbg !75
// CHECK:STDOUT:   %9 = icmp eq i1 true, %8, !dbg !75
// CHECK:STDOUT:   br i1 %9, label %10, label %12, !dbg !75
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %12, %6
// CHECK:STDOUT:   %payload2 = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !75
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw i8, ptr %payload2, i64 0, !dbg !75
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !75
// CHECK:STDOUT:   %11 = load i32, ptr %tuple.elem3, align 4, !dbg !75
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %11), !dbg !78
// CHECK:STDOUT:   ret void, !dbg !79
// CHECK:STDOUT:
// CHECK:STDOUT: 12:                                               ; preds = %6
// CHECK:STDOUT:   br label %10, !dbg !80
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.Result.4c1ee9441c3f523b.Core:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %b) #0 !dbg !82 {
// CHECK:STDOUT:   call void @_CFailure.Result.Core.0f3e15a21cc8e963(ptr %return, i32 %b), !dbg !88
// CHECK:STDOUT:   ret void, !dbg !89
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !92 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !94
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !94
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !94
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !95
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 4 @ControlFlow.val.43d.anon, i64 8, i1 false), !dbg !94
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Continue, align 4, !dbg !94
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Continue, i64 0, !dbg !95
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !95
// CHECK:STDOUT:   ret void, !dbg !94
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !97 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !99
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !99
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !99
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !99
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 4 @ControlFlow.val.d96.anon, i64 8, i1 false), !dbg !99
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !99
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Break, i64 0, !dbg !99
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !99
// CHECK:STDOUT:   ret void, !dbg !99
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSuccess.Result.Core.0f3e15a21cc8e963, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 7, 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CBranch.Result.4c1ee9441c3f523b.Core:Try.Core.0f3e15a21cc8e963", { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CFromBreak.Result.4c1ee9441c3f523b.Core:Try.Core.0f3e15a21cc8e963", { 2, 1, 0 }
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
// CHECK:STDOUT: !4 = !DIFile(filename: "propagate.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{!8, !6}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = distinct !DISubprogram(name: "Open", linkageName: "_COpen.Main", scope: null, file: !4, line: 3, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !24)
// CHECK:STDOUT: !12 = !DILocalVariable(arg: 1, scope: !11, type: !6)
// CHECK:STDOUT: !16 = !DILocation(line: 4, column: 7, scope: !11)
// CHECK:STDOUT: !17 = !DILocation(line: 4, column: 6, scope: !11)
// CHECK:STDOUT: !19 = !DILocation(line: 4, column: 23, scope: !11)
// CHECK:STDOUT: !20 = !DILocation(line: 4, column: 16, scope: !11)
// CHECK:STDOUT: !22 = !DILocation(line: 5, column: 10, scope: !11)
// CHECK:STDOUT: !23 = !DILocation(line: 5, column: 3, scope: !11)
// CHECK:STDOUT: !24 = !{!12}
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "Basic", linkageName: "_CBasic.Main", scope: null, file: !4, line: 8, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !39)
// CHECK:STDOUT: !26 = !DILocalVariable(arg: 1, scope: !25, type: !6)
// CHECK:STDOUT: !30 = !DILocation(line: 9, column: 3, scope: !25)
// CHECK:STDOUT: !32 = !DILocation(line: 9, column: 16, scope: !25)
// CHECK:STDOUT: !33 = !{!8, !8}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !36 = !DILocation(line: 10, column: 40, scope: !25)
// CHECK:STDOUT: !37 = !DILocation(line: 10, column: 10, scope: !25)
// CHECK:STDOUT: !38 = !DILocation(line: 10, column: 3, scope: !25)
// CHECK:STDOUT: !39 = !{!26}
// CHECK:STDOUT: !40 = distinct !DISubprogram(name: "Chain", linkageName: "_CChain.Main", scope: null, file: !4, line: 13, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !53)
// CHECK:STDOUT: !41 = !DILocalVariable(arg: 1, scope: !40, type: !6)
// CHECK:STDOUT: !45 = !DILocation(line: 14, column: 3, scope: !40)
// CHECK:STDOUT: !47 = !DILocation(line: 14, column: 21, scope: !40)
// CHECK:STDOUT: !48 = !DILocation(line: 14, column: 16, scope: !40)
// CHECK:STDOUT: !50 = !DILocation(line: 15, column: 40, scope: !40)
// CHECK:STDOUT: !51 = !DILocation(line: 15, column: 10, scope: !40)
// CHECK:STDOUT: !52 = !DILocation(line: 15, column: 3, scope: !40)
// CHECK:STDOUT: !53 = !{!41}
// CHECK:STDOUT: !54 = !DIFile(filename: "{{.*}}/prelude/types/result.carbon", directory: "")
// CHECK:STDOUT: !55 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.Result.Core.0f3e15a21cc8e963", scope: null, file: !54, line: 28, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !59)
// CHECK:STDOUT: !56 = !DILocalVariable(arg: 1, scope: !55, type: !6)
// CHECK:STDOUT: !57 = !DILocation(line: 28, column: 1, scope: !55)
// CHECK:STDOUT: !58 = !DILocation(line: 29, column: 20, scope: !55)
// CHECK:STDOUT: !59 = !{!56}
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.Result.Core.0f3e15a21cc8e963", scope: null, file: !54, line: 28, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !63)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !6)
// CHECK:STDOUT: !62 = !DILocation(line: 28, column: 1, scope: !60)
// CHECK:STDOUT: !63 = !{!61}
// CHECK:STDOUT: !64 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.Result.4c1ee9441c3f523b.Core:Try.Core.0f3e15a21cc8e963", scope: null, file: !54, line: 42, type: !34, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !81)
// CHECK:STDOUT: !65 = !DILocalVariable(arg: 1, scope: !64, type: !8)
// CHECK:STDOUT: !70 = !DILocation(line: 44, column: 7, scope: !64)
// CHECK:STDOUT: !73 = !DILocation(line: 44, column: 39, scope: !64)
// CHECK:STDOUT: !74 = !DILocation(line: 44, column: 32, scope: !64)
// CHECK:STDOUT: !75 = !DILocation(line: 45, column: 7, scope: !64)
// CHECK:STDOUT: !78 = !DILocation(line: 45, column: 39, scope: !64)
// CHECK:STDOUT: !79 = !DILocation(line: 45, column: 32, scope: !64)
// CHECK:STDOUT: !80 = !DILocation(line: 43, column: 5, scope: !64)
// CHECK:STDOUT: !81 = !{!65}
// CHECK:STDOUT: !82 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.Result.4c1ee9441c3f523b.Core:Try.Core.0f3e15a21cc8e963", scope: null, file: !54, line: 51, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !90)
// CHECK:STDOUT: !83 = !DILocalVariable(arg: 1, scope: !82, type: !6)
// CHECK:STDOUT: !88 = !DILocation(line: 51, column: 39, scope: !82)
// CHECK:STDOUT: !89 = !DILocation(line: 51, column: 32, scope: !82)
// CHECK:STDOUT: !90 = !{!83}
// CHECK:STDOUT: !91 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !92 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !91, line: 19, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !96)
// CHECK:STDOUT: !93 = !DILocalVariable(arg: 1, scope: !92, type: !6)
// CHECK:STDOUT: !94 = !DILocation(line: 19, column: 1, scope: !92)
// CHECK:STDOUT: !95 = !DILocation(line: 20, column: 21, scope: !92)
// CHECK:STDOUT: !96 = !{!93}
// CHECK:STDOUT: !97 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !91, line: 19, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !100)
// CHECK:STDOUT: !98 = !DILocalVariable(arg: 1, scope: !97, type: !6)
// CHECK:STDOUT: !99 = !DILocation(line: 19, column: 1, scope: !97)
// CHECK:STDOUT: !100 = !{!98}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'unit.carbon'
// CHECK:STDOUT: source_filename = "unit.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Result.val.3f0.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @Result.val.6b5.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @ControlFlow.val.544.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.ea2.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCheck.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %n) #0 !dbg !103 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.call = icmp sgt i32 %n, 0, !dbg !108
// CHECK:STDOUT:   br i1 %Int.as.OrderedWith.impl.Greater.call, label %if.then, label %if.else, !dbg !109
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.e1061524bf6d3ff6(ptr %return), !dbg !110
// CHECK:STDOUT:   ret void, !dbg !113
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CFailure.Result.Core.e1061524bf6d3ff6(ptr %return, i32 %n), !dbg !115
// CHECK:STDOUT:   ret void, !dbg !116
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUnit.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %n) #0 !dbg !118 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_10.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !124
// CHECK:STDOUT:   %.loc9_11.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !124
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc9_10.1.temp), !dbg !124
// CHECK:STDOUT:   call void @_CCheck.Main(ptr %.loc9_10.1.temp, i32 %n), !dbg !124
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc9_11.1.temp), !dbg !124
// CHECK:STDOUT:   call void @"_CBranch.Result.4c1ee9441c3f523b.Core:Try.Core.e1061524bf6d3ff6"(ptr %.loc9_11.1.temp, ptr %.loc9_10.1.temp), !dbg !124
// CHECK:STDOUT:   %.loc9_11.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc9_11.1.temp, i64 0, !dbg !124
// CHECK:STDOUT:   %.loc9_11.6 = load i8, ptr %.loc9_11.5.discriminant, align 1, !dbg !124
// CHECK:STDOUT:   %.loc9_11.61 = trunc i8 %.loc9_11.6 to i1, !dbg !124
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc9_11.61, !dbg !124
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc9_11.1, label %.loc9_11.2, !dbg !124
// CHECK:STDOUT:
// CHECK:STDOUT: .loc9_11.1:                                       ; preds = %entry
// CHECK:STDOUT:   %.loc9_11.9.payload = getelementptr inbounds nuw i8, ptr %.loc9_11.1.temp, i64 4, !dbg !124
// CHECK:STDOUT:   %.loc9_11.10.Break = getelementptr inbounds nuw i8, ptr %.loc9_11.9.payload, i64 0, !dbg !124
// CHECK:STDOUT:   %tuple.elem0.loc9_11.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc9_11.10.Break, i64 0, !dbg !124
// CHECK:STDOUT:   %.loc9_11.11 = load i32, ptr %tuple.elem0.loc9_11.1.tuple.elem, align 4, !dbg !124
// CHECK:STDOUT:   call void @"_CFromBreak.Result.4c1ee9441c3f523b.Core:Try.Core.e1061524bf6d3ff6"(ptr %return, i32 %.loc9_11.11), !dbg !124
// CHECK:STDOUT:   ret void, !dbg !124
// CHECK:STDOUT:
// CHECK:STDOUT: .loc9_11.2:                                       ; preds = %entry
// CHECK:STDOUT:   %.loc9_11.13.payload = getelementptr inbounds nuw i8, ptr %.loc9_11.1.temp, i64 4, !dbg !124
// CHECK:STDOUT:   %.loc9_11.14.Continue = getelementptr inbounds nuw i8, ptr %.loc9_11.13.payload, i64 0, !dbg !124
// CHECK:STDOUT:   %tuple.elem0.loc9_11.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc9_11.14.Continue, i64 0, !dbg !124
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.e1061524bf6d3ff6(ptr %return), !dbg !125
// CHECK:STDOUT:   ret void, !dbg !126
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.Result.Core.e1061524bf6d3ff6(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return) #0 !dbg !128 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !129
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !129
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !129
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 4 @Result.val.3f0.anon, i64 8, i1 false), !dbg !129
// CHECK:STDOUT:   store { {} } poison, ptr %Success, align 1, !dbg !129
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Success, i64 0, !dbg !130
// CHECK:STDOUT:   ret void, !dbg !129
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.Result.Core.e1061524bf6d3ff6(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !131 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !133
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !133
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !133
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !133
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 4 @Result.val.6b5.anon, i64 8, i1 false), !dbg !133
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Failure, align 4, !dbg !133
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !133
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !133
// CHECK:STDOUT:   ret void, !dbg !133
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.Result.4c1ee9441c3f523b.Core:Try.Core.e1061524bf6d3ff6"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %self) #0 !dbg !135 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !141
// CHECK:STDOUT:   %1 = load i8, ptr %discriminant, align 1, !dbg !141
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !141
// CHECK:STDOUT:   %3 = icmp eq i1 false, %2, !dbg !141
// CHECK:STDOUT:   br i1 %3, label %4, label %5, !dbg !141
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !141
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !141
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Success, i64 0, !dbg !141
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.e1061524bf6d3ff6(ptr %return), !dbg !144
// CHECK:STDOUT:   ret void, !dbg !145
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %0
// CHECK:STDOUT:   %discriminant1 = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !146
// CHECK:STDOUT:   %6 = load i8, ptr %discriminant1, align 1, !dbg !146
// CHECK:STDOUT:   %7 = trunc i8 %6 to i1, !dbg !146
// CHECK:STDOUT:   %8 = icmp eq i1 true, %7, !dbg !146
// CHECK:STDOUT:   br i1 %8, label %9, label %11, !dbg !146
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %11, %5
// CHECK:STDOUT:   %payload2 = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !146
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw i8, ptr %payload2, i64 0, !dbg !146
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !146
// CHECK:STDOUT:   %10 = load i32, ptr %tuple.elem3, align 4, !dbg !146
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.e1061524bf6d3ff6(ptr %return, i32 %10), !dbg !149
// CHECK:STDOUT:   ret void, !dbg !150
// CHECK:STDOUT:
// CHECK:STDOUT: 11:                                               ; preds = %5
// CHECK:STDOUT:   br label %9, !dbg !151
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.Result.4c1ee9441c3f523b.Core:Try.Core.e1061524bf6d3ff6"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %b) #0 !dbg !153 {
// CHECK:STDOUT:   call void @_CFailure.Result.Core.e1061524bf6d3ff6(ptr %return, i32 %b), !dbg !159
// CHECK:STDOUT:   ret void, !dbg !160
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.e1061524bf6d3ff6(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return) #0 !dbg !162 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !163
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !163
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !163
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 4 @ControlFlow.val.544.anon, i64 8, i1 false), !dbg !163
// CHECK:STDOUT:   store { {} } poison, ptr %Continue, align 1, !dbg !163
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Continue, i64 0, !dbg !164
// CHECK:STDOUT:   ret void, !dbg !163
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.e1061524bf6d3ff6(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !165 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !167
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !167
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !167
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !167
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 4 @ControlFlow.val.ea2.anon, i64 8, i1 false), !dbg !167
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !167
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Break, i64 0, !dbg !167
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !167
// CHECK:STDOUT:   ret void, !dbg !167
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSuccess.Result.Core.e1061524bf6d3ff6, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 0, 1, 3, 2 }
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
// CHECK:STDOUT: !33 = !{!8, !8}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !54 = !DIFile(filename: "{{.*}}/prelude/types/result.carbon", directory: "")
// CHECK:STDOUT: !91 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !101 = !DIFile(filename: "unit.carbon", directory: "")
// CHECK:STDOUT: !102 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !101, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !103 = distinct !DISubprogram(name: "Check", linkageName: "_CCheck.Main", scope: null, file: !101, line: 3, type: !10, spFlags: DISPFlagDefinition, unit: !102, retainedNodes: !117)
// CHECK:STDOUT: !104 = !DILocalVariable(arg: 1, scope: !103, type: !6)
// CHECK:STDOUT: !108 = !DILocation(line: 4, column: 7, scope: !103)
// CHECK:STDOUT: !109 = !DILocation(line: 4, column: 6, scope: !103)
// CHECK:STDOUT: !110 = !DILocation(line: 4, column: 23, scope: !103)
// CHECK:STDOUT: !111 = !{!8}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !113 = !DILocation(line: 4, column: 16, scope: !103)
// CHECK:STDOUT: !115 = !DILocation(line: 5, column: 10, scope: !103)
// CHECK:STDOUT: !116 = !DILocation(line: 5, column: 3, scope: !103)
// CHECK:STDOUT: !117 = !{!104}
// CHECK:STDOUT: !118 = distinct !DISubprogram(name: "Unit", linkageName: "_CUnit.Main", scope: null, file: !101, line: 8, type: !10, spFlags: DISPFlagDefinition, unit: !102, retainedNodes: !127)
// CHECK:STDOUT: !119 = !DILocalVariable(arg: 1, scope: !118, type: !6)
// CHECK:STDOUT: !124 = !DILocation(line: 9, column: 3, scope: !118)
// CHECK:STDOUT: !125 = !DILocation(line: 10, column: 10, scope: !118)
// CHECK:STDOUT: !126 = !DILocation(line: 10, column: 3, scope: !118)
// CHECK:STDOUT: !127 = !{!119}
// CHECK:STDOUT: !128 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.Result.Core.e1061524bf6d3ff6", scope: null, file: !54, line: 28, type: !112, spFlags: DISPFlagDefinition, unit: !102)
// CHECK:STDOUT: !129 = !DILocation(line: 28, column: 1, scope: !128)
// CHECK:STDOUT: !130 = !DILocation(line: 29, column: 20, scope: !128)
// CHECK:STDOUT: !131 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.Result.Core.e1061524bf6d3ff6", scope: null, file: !54, line: 28, type: !10, spFlags: DISPFlagDefinition, unit: !102, retainedNodes: !134)
// CHECK:STDOUT: !132 = !DILocalVariable(arg: 1, scope: !131, type: !6)
// CHECK:STDOUT: !133 = !DILocation(line: 28, column: 1, scope: !131)
// CHECK:STDOUT: !134 = !{!132}
// CHECK:STDOUT: !135 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.Result.4c1ee9441c3f523b.Core:Try.Core.e1061524bf6d3ff6", scope: null, file: !54, line: 42, type: !34, spFlags: DISPFlagDefinition, unit: !102, retainedNodes: !152)
// CHECK:STDOUT: !136 = !DILocalVariable(arg: 1, scope: !135, type: !8)
// CHECK:STDOUT: !141 = !DILocation(line: 44, column: 7, scope: !135)
// CHECK:STDOUT: !144 = !DILocation(line: 44, column: 39, scope: !135)
// CHECK:STDOUT: !145 = !DILocation(line: 44, column: 32, scope: !135)
// CHECK:STDOUT: !146 = !DILocation(line: 45, column: 7, scope: !135)
// CHECK:STDOUT: !149 = !DILocation(line: 45, column: 39, scope: !135)
// CHECK:STDOUT: !150 = !DILocation(line: 45, column: 32, scope: !135)
// CHECK:STDOUT: !151 = !DILocation(line: 43, column: 5, scope: !135)
// CHECK:STDOUT: !152 = !{!136}
// CHECK:STDOUT: !153 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.Result.4c1ee9441c3f523b.Core:Try.Core.e1061524bf6d3ff6", scope: null, file: !54, line: 51, type: !10, spFlags: DISPFlagDefinition, unit: !102, retainedNodes: !161)
// CHECK:STDOUT: !154 = !DILocalVariable(arg: 1, scope: !153, type: !6)
// CHECK:STDOUT: !159 = !DILocation(line: 51, column: 39, scope: !153)
// CHECK:STDOUT: !160 = !DILocation(line: 51, column: 32, scope: !153)
// CHECK:STDOUT: !161 = !{!154}
// CHECK:STDOUT: !162 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.e1061524bf6d3ff6", scope: null, file: !91, line: 19, type: !112, spFlags: DISPFlagDefinition, unit: !102)
// CHECK:STDOUT: !163 = !DILocation(line: 19, column: 1, scope: !162)
// CHECK:STDOUT: !164 = !DILocation(line: 20, column: 21, scope: !162)
// CHECK:STDOUT: !165 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.e1061524bf6d3ff6", scope: null, file: !91, line: 19, type: !10, spFlags: DISPFlagDefinition, unit: !102, retainedNodes: !168)
// CHECK:STDOUT: !166 = !DILocalVariable(arg: 1, scope: !165, type: !6)
// CHECK:STDOUT: !167 = !DILocation(line: 19, column: 1, scope: !165)
// CHECK:STDOUT: !168 = !{!166}
// CHECK:STDOUT:
