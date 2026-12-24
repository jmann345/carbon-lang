// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/question.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/question.carbon

// Postfix `?` on operands that depend on a template parameter: in each specific
// the test of the operand's branch, the early return and the value.

// --- question.carbon
library "[[@TEST_NAME]]";

fn F[template T: type](x: Core.Result(T, i32)) -> Core.Result(T, i32) {
  let y: T = x?;
  return Core.Result(T, i32).Success(y);
}

fn CallNarrow(x: Core.Result(i16, i32)) -> Core.Result(i16, i32) {
  return F(x);
}

fn CallWide(x: Core.Result(i64, i32)) -> Core.Result(i64, i32) {
  return F(x);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'question.carbon'
// CHECK:STDOUT: source_filename = "question.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Result.val.4f2.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @Result.val.a1f.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.3b2.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.4b6.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @Result.val.281.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @ControlFlow.val.41a.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.305.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [8 x i8] zeroinitializer }>
// CHECK:STDOUT: @Result.val.f8d.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [8 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallNarrow.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %x) #0 !dbg !13 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.Main.d70393661d37e6ab(ptr %return, ptr %x), !dbg !19
// CHECK:STDOUT:   ret void, !dbg !20
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallWide.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %x) #0 !dbg !22 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.Main.91c23f20d9f8e694(ptr %return, ptr %x), !dbg !28
// CHECK:STDOUT:   ret void, !dbg !29
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.d70393661d37e6ab(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %x) #0 !dbg !31 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.637.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !36
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.637.temp), !dbg !36
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.7a1bb1538d7ce503"(ptr %.637.temp, ptr %x), !dbg !36
// CHECK:STDOUT:   %.efa8.discriminant = getelementptr inbounds nuw i8, ptr %.637.temp, i64 0, !dbg !36
// CHECK:STDOUT:   %.ce5c = load i8, ptr %.efa8.discriminant, align 1, !dbg !36
// CHECK:STDOUT:   %.ce5c1 = trunc i8 %.ce5c to i1, !dbg !36
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.94e = icmp eq i1 true, %.ce5c1, !dbg !36
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.94e, label %.loc4_15.1, label %.loc4_15.2, !dbg !36
// CHECK:STDOUT:
// CHECK:STDOUT: .loc4_15.1:                                       ; preds = %entry
// CHECK:STDOUT:   %.d5e609.2.payload = getelementptr inbounds nuw i8, ptr %.637.temp, i64 4, !dbg !36
// CHECK:STDOUT:   %.5dc.Break = getelementptr inbounds nuw i8, ptr %.d5e609.2.payload, i64 0, !dbg !36
// CHECK:STDOUT:   %tuple.elem0.df2.tuple.elem = getelementptr inbounds nuw i8, ptr %.5dc.Break, i64 0, !dbg !36
// CHECK:STDOUT:   %.249 = load i32, ptr %tuple.elem0.df2.tuple.elem, align 4, !dbg !36
// CHECK:STDOUT:   call void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.7a1bb1538d7ce503"(ptr %return, i32 %.249), !dbg !36
// CHECK:STDOUT:   ret void, !dbg !36
// CHECK:STDOUT:
// CHECK:STDOUT: .loc4_15.2:                                       ; preds = %entry
// CHECK:STDOUT:   %.d5e609.1.payload = getelementptr inbounds nuw i8, ptr %.637.temp, i64 4, !dbg !36
// CHECK:STDOUT:   %.0cd.Continue = getelementptr inbounds nuw i8, ptr %.d5e609.1.payload, i64 0, !dbg !36
// CHECK:STDOUT:   %tuple.elem0.171.tuple.elem = getelementptr inbounds nuw i8, ptr %.0cd.Continue, i64 0, !dbg !36
// CHECK:STDOUT:   %.56a = load i16, ptr %tuple.elem0.171.tuple.elem, align 2, !dbg !36
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.7a1bb1538d7ce503(ptr %return, i16 %.56a), !dbg !42
// CHECK:STDOUT:   ret void, !dbg !45
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.91c23f20d9f8e694(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %x) #0 !dbg !47 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.683.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !52
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.683.temp), !dbg !52
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.a4a224ad0e73390f"(ptr %.683.temp, ptr %x), !dbg !52
// CHECK:STDOUT:   %.e5e.discriminant = getelementptr inbounds nuw i8, ptr %.683.temp, i64 0, !dbg !52
// CHECK:STDOUT:   %.e17 = load i8, ptr %.e5e.discriminant, align 1, !dbg !52
// CHECK:STDOUT:   %.e171 = trunc i8 %.e17 to i1, !dbg !52
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.953 = icmp eq i1 true, %.e171, !dbg !52
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.953, label %.loc4_15.1, label %.loc4_15.2, !dbg !52
// CHECK:STDOUT:
// CHECK:STDOUT: .loc4_15.1:                                       ; preds = %entry
// CHECK:STDOUT:   %.95d47a.2.payload = getelementptr inbounds nuw i8, ptr %.683.temp, i64 8, !dbg !52
// CHECK:STDOUT:   %.747.Break = getelementptr inbounds nuw i8, ptr %.95d47a.2.payload, i64 0, !dbg !52
// CHECK:STDOUT:   %tuple.elem0.f34.tuple.elem = getelementptr inbounds nuw i8, ptr %.747.Break, i64 0, !dbg !52
// CHECK:STDOUT:   %.0f4 = load i32, ptr %tuple.elem0.f34.tuple.elem, align 4, !dbg !52
// CHECK:STDOUT:   call void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.a4a224ad0e73390f"(ptr %return, i32 %.0f4), !dbg !52
// CHECK:STDOUT:   ret void, !dbg !52
// CHECK:STDOUT:
// CHECK:STDOUT: .loc4_15.2:                                       ; preds = %entry
// CHECK:STDOUT:   %.95d47a.1.payload = getelementptr inbounds nuw i8, ptr %.683.temp, i64 8, !dbg !52
// CHECK:STDOUT:   %.a2d.Continue = getelementptr inbounds nuw i8, ptr %.95d47a.1.payload, i64 0, !dbg !52
// CHECK:STDOUT:   %tuple.elem0.f96.tuple.elem = getelementptr inbounds nuw i8, ptr %.a2d.Continue, i64 0, !dbg !52
// CHECK:STDOUT:   %.7af = load i64, ptr %tuple.elem0.f96.tuple.elem, align 8, !dbg !52
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.a4a224ad0e73390f(ptr %return, i64 %.7af), !dbg !56
// CHECK:STDOUT:   ret void, !dbg !59
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.7a1bb1538d7ce503"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %self) #0 !dbg !62 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !68
// CHECK:STDOUT:   %1 = load i8, ptr %discriminant, align 1, !dbg !68
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !68
// CHECK:STDOUT:   %3 = icmp eq i1 false, %2, !dbg !68
// CHECK:STDOUT:   br i1 %3, label %4, label %6, !dbg !68
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !68
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !68
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Success, i64 0, !dbg !68
// CHECK:STDOUT:   %5 = load i16, ptr %tuple.elem, align 2, !dbg !68
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.7a1bb1538d7ce503(ptr %return, i16 %5), !dbg !71
// CHECK:STDOUT:   ret void, !dbg !72
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %0
// CHECK:STDOUT:   %discriminant1 = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !73
// CHECK:STDOUT:   %7 = load i8, ptr %discriminant1, align 1, !dbg !73
// CHECK:STDOUT:   %8 = trunc i8 %7 to i1, !dbg !73
// CHECK:STDOUT:   %9 = icmp eq i1 true, %8, !dbg !73
// CHECK:STDOUT:   br i1 %9, label %10, label %12, !dbg !73
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %6
// CHECK:STDOUT:   %payload2 = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !73
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw i8, ptr %payload2, i64 0, !dbg !73
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !73
// CHECK:STDOUT:   %11 = load i32, ptr %tuple.elem3, align 4, !dbg !73
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.7a1bb1538d7ce503(ptr %return, i32 %11), !dbg !76
// CHECK:STDOUT:   ret void, !dbg !77
// CHECK:STDOUT:
// CHECK:STDOUT: 12:                                               ; preds = %6
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.7a1bb1538d7ce503"(ptr %return, ptr %self), !dbg !79
// CHECK:STDOUT:   ret void, !dbg !80
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.7a1bb1538d7ce503"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %b) #0 !dbg !82 {
// CHECK:STDOUT:   call void @_CFailure.Result.Core.7a1bb1538d7ce503(ptr %return, i32 %b), !dbg !88
// CHECK:STDOUT:   ret void, !dbg !89
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.Result.Core.7a1bb1538d7ce503(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i16 %_) #0 !dbg !91 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !93
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !93
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !93
// CHECK:STDOUT:   %tuple.init = insertvalue { i16 } poison, i16 %_, 0, !dbg !94
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Result.val.4f2.anon, i64 8, i1 false), !dbg !93
// CHECK:STDOUT:   store { i16 } %tuple.init, ptr %Success, align 2, !dbg !93
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Success, i64 0, !dbg !94
// CHECK:STDOUT:   store i16 %_, ptr %tuple.elem, align 2, !dbg !94
// CHECK:STDOUT:   ret void, !dbg !93
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.a4a224ad0e73390f"(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %self) #0 !dbg !96 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !102
// CHECK:STDOUT:   %1 = load i8, ptr %discriminant, align 1, !dbg !102
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !102
// CHECK:STDOUT:   %3 = icmp eq i1 false, %2, !dbg !102
// CHECK:STDOUT:   br i1 %3, label %4, label %6, !dbg !102
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !102
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !102
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Success, i64 0, !dbg !102
// CHECK:STDOUT:   %5 = load i64, ptr %tuple.elem, align 8, !dbg !102
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.a4a224ad0e73390f(ptr %return, i64 %5), !dbg !105
// CHECK:STDOUT:   ret void, !dbg !106
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %0
// CHECK:STDOUT:   %discriminant1 = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !107
// CHECK:STDOUT:   %7 = load i8, ptr %discriminant1, align 1, !dbg !107
// CHECK:STDOUT:   %8 = trunc i8 %7 to i1, !dbg !107
// CHECK:STDOUT:   %9 = icmp eq i1 true, %8, !dbg !107
// CHECK:STDOUT:   br i1 %9, label %10, label %12, !dbg !107
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %6
// CHECK:STDOUT:   %payload2 = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !107
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw i8, ptr %payload2, i64 0, !dbg !107
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !107
// CHECK:STDOUT:   %11 = load i32, ptr %tuple.elem3, align 4, !dbg !107
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.a4a224ad0e73390f(ptr %return, i32 %11), !dbg !110
// CHECK:STDOUT:   ret void, !dbg !111
// CHECK:STDOUT:
// CHECK:STDOUT: 12:                                               ; preds = %6
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.a4a224ad0e73390f"(ptr %return, ptr %self), !dbg !113
// CHECK:STDOUT:   ret void, !dbg !114
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.a4a224ad0e73390f"(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %b) #0 !dbg !116 {
// CHECK:STDOUT:   call void @_CFailure.Result.Core.a4a224ad0e73390f(ptr %return, i32 %b), !dbg !122
// CHECK:STDOUT:   ret void, !dbg !123
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.Result.Core.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i64 %_) #0 !dbg !125 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !127
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !127
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !127
// CHECK:STDOUT:   %tuple.init = insertvalue { i64 } poison, i64 %_, 0, !dbg !128
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @Result.val.a1f.anon, i64 16, i1 false), !dbg !127
// CHECK:STDOUT:   store { i64 } %tuple.init, ptr %Success, align 8, !dbg !127
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Success, i64 0, !dbg !128
// CHECK:STDOUT:   store i64 %_, ptr %tuple.elem, align 8, !dbg !128
// CHECK:STDOUT:   ret void, !dbg !127
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.7a1bb1538d7ce503(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i16 %_) #0 !dbg !131 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !133
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !133
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !133
// CHECK:STDOUT:   %tuple.init = insertvalue { i16 } poison, i16 %_, 0, !dbg !134
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.3b2.anon, i64 8, i1 false), !dbg !133
// CHECK:STDOUT:   store { i16 } %tuple.init, ptr %Continue, align 2, !dbg !133
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Continue, i64 0, !dbg !134
// CHECK:STDOUT:   store i16 %_, ptr %tuple.elem, align 2, !dbg !134
// CHECK:STDOUT:   ret void, !dbg !133
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.7a1bb1538d7ce503(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !136 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !138
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !138
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !138
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !138
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.4b6.anon, i64 8, i1 false), !dbg !138
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !138
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Break, i64 0, !dbg !138
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !138
// CHECK:STDOUT:   ret void, !dbg !138
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.Result.Core.7a1bb1538d7ce503(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !140 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !142
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !142
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !142
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !142
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Result.val.281.anon, i64 8, i1 false), !dbg !142
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Failure, align 4, !dbg !142
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !142
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !142
// CHECK:STDOUT:   ret void, !dbg !142
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i64 %_) #0 !dbg !144 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !146
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !146
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !146
// CHECK:STDOUT:   %tuple.init = insertvalue { i64 } poison, i64 %_, 0, !dbg !147
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @ControlFlow.val.41a.anon, i64 16, i1 false), !dbg !146
// CHECK:STDOUT:   store { i64 } %tuple.init, ptr %Continue, align 8, !dbg !146
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Continue, i64 0, !dbg !147
// CHECK:STDOUT:   store i64 %_, ptr %tuple.elem, align 8, !dbg !147
// CHECK:STDOUT:   ret void, !dbg !146
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %_) #0 !dbg !149 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !151
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !151
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !151
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !151
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @ControlFlow.val.305.anon, i64 16, i1 false), !dbg !151
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !151
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Break, i64 0, !dbg !151
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !151
// CHECK:STDOUT:   ret void, !dbg !151
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.Result.Core.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %_) #0 !dbg !153 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !155
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !155
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !155
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !155
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @Result.val.f8d.anon, i64 16, i1 false), !dbg !155
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Failure, align 4, !dbg !155
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !155
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !155
// CHECK:STDOUT:   ret void, !dbg !155
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 0, 1, 2, 7, 6, 5, 4, 3 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "question.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 16, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !10 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !11 = !{!10, !10}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = distinct !DISubprogram(name: "CallNarrow", linkageName: "_CCallNarrow.Main", scope: null, file: !4, line: 8, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !21)
// CHECK:STDOUT: !14 = !DILocalVariable(arg: 1, scope: !13, type: !10)
// CHECK:STDOUT: !19 = !DILocation(line: 9, column: 10, scope: !13)
// CHECK:STDOUT: !20 = !DILocation(line: 9, column: 3, scope: !13)
// CHECK:STDOUT: !21 = !{!14}
// CHECK:STDOUT: !22 = distinct !DISubprogram(name: "CallWide", linkageName: "_CCallWide.Main", scope: null, file: !4, line: 12, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !30)
// CHECK:STDOUT: !23 = !DILocalVariable(arg: 1, scope: !22, type: !10)
// CHECK:STDOUT: !28 = !DILocation(line: 13, column: 10, scope: !22)
// CHECK:STDOUT: !29 = !DILocation(line: 13, column: 3, scope: !22)
// CHECK:STDOUT: !30 = !{!23}
// CHECK:STDOUT: !31 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.d70393661d37e6ab", scope: null, file: !4, line: 3, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !46)
// CHECK:STDOUT: !32 = !DILocalVariable(arg: 1, scope: !31, type: !10)
// CHECK:STDOUT: !36 = !DILocation(line: 4, column: 14, scope: !31)
// CHECK:STDOUT: !37 = !{!10, !7}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !42 = !DILocation(line: 5, column: 10, scope: !31)
// CHECK:STDOUT: !43 = !{!10, !6}
// CHECK:STDOUT: !44 = !DISubroutineType(types: !43)
// CHECK:STDOUT: !45 = !DILocation(line: 5, column: 3, scope: !31)
// CHECK:STDOUT: !46 = !{!32}
// CHECK:STDOUT: !47 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.91c23f20d9f8e694", scope: null, file: !4, line: 3, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !60)
// CHECK:STDOUT: !48 = !DILocalVariable(arg: 1, scope: !47, type: !10)
// CHECK:STDOUT: !52 = !DILocation(line: 4, column: 14, scope: !47)
// CHECK:STDOUT: !56 = !DILocation(line: 5, column: 10, scope: !47)
// CHECK:STDOUT: !57 = !{!10, !9}
// CHECK:STDOUT: !58 = !DISubroutineType(types: !57)
// CHECK:STDOUT: !59 = !DILocation(line: 5, column: 3, scope: !47)
// CHECK:STDOUT: !60 = !{!48}
// CHECK:STDOUT: !61 = !DIFile(filename: "{{.*}}/prelude/types/result.carbon", directory: "")
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.7a1bb1538d7ce503", scope: null, file: !61, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !81)
// CHECK:STDOUT: !63 = !DILocalVariable(arg: 1, scope: !62, type: !10)
// CHECK:STDOUT: !68 = !DILocation(line: 44, column: 7, scope: !62)
// CHECK:STDOUT: !71 = !DILocation(line: 44, column: 39, scope: !62)
// CHECK:STDOUT: !72 = !DILocation(line: 44, column: 32, scope: !62)
// CHECK:STDOUT: !73 = !DILocation(line: 45, column: 7, scope: !62)
// CHECK:STDOUT: !76 = !DILocation(line: 45, column: 39, scope: !62)
// CHECK:STDOUT: !77 = !DILocation(line: 45, column: 32, scope: !62)
// CHECK:STDOUT: !79 = !DILocation(line: 49, column: 12, scope: !62)
// CHECK:STDOUT: !80 = !DILocation(line: 49, column: 5, scope: !62)
// CHECK:STDOUT: !81 = !{!63}
// CHECK:STDOUT: !82 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.7a1bb1538d7ce503", scope: null, file: !61, line: 51, type: !38, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !90)
// CHECK:STDOUT: !83 = !DILocalVariable(arg: 1, scope: !82, type: !7)
// CHECK:STDOUT: !88 = !DILocation(line: 51, column: 39, scope: !82)
// CHECK:STDOUT: !89 = !DILocation(line: 51, column: 32, scope: !82)
// CHECK:STDOUT: !90 = !{!83}
// CHECK:STDOUT: !91 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.Result.Core.7a1bb1538d7ce503", scope: null, file: !61, line: 28, type: !44, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !95)
// CHECK:STDOUT: !92 = !DILocalVariable(arg: 1, scope: !91, type: !6)
// CHECK:STDOUT: !93 = !DILocation(line: 28, column: 1, scope: !91)
// CHECK:STDOUT: !94 = !DILocation(line: 29, column: 20, scope: !91)
// CHECK:STDOUT: !95 = !{!92}
// CHECK:STDOUT: !96 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.a4a224ad0e73390f", scope: null, file: !61, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !115)
// CHECK:STDOUT: !97 = !DILocalVariable(arg: 1, scope: !96, type: !10)
// CHECK:STDOUT: !102 = !DILocation(line: 44, column: 7, scope: !96)
// CHECK:STDOUT: !105 = !DILocation(line: 44, column: 39, scope: !96)
// CHECK:STDOUT: !106 = !DILocation(line: 44, column: 32, scope: !96)
// CHECK:STDOUT: !107 = !DILocation(line: 45, column: 7, scope: !96)
// CHECK:STDOUT: !110 = !DILocation(line: 45, column: 39, scope: !96)
// CHECK:STDOUT: !111 = !DILocation(line: 45, column: 32, scope: !96)
// CHECK:STDOUT: !113 = !DILocation(line: 49, column: 12, scope: !96)
// CHECK:STDOUT: !114 = !DILocation(line: 49, column: 5, scope: !96)
// CHECK:STDOUT: !115 = !{!97}
// CHECK:STDOUT: !116 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.a4a224ad0e73390f", scope: null, file: !61, line: 51, type: !38, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !124)
// CHECK:STDOUT: !117 = !DILocalVariable(arg: 1, scope: !116, type: !7)
// CHECK:STDOUT: !122 = !DILocation(line: 51, column: 39, scope: !116)
// CHECK:STDOUT: !123 = !DILocation(line: 51, column: 32, scope: !116)
// CHECK:STDOUT: !124 = !{!117}
// CHECK:STDOUT: !125 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.Result.Core.a4a224ad0e73390f", scope: null, file: !61, line: 28, type: !58, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !129)
// CHECK:STDOUT: !126 = !DILocalVariable(arg: 1, scope: !125, type: !9)
// CHECK:STDOUT: !127 = !DILocation(line: 28, column: 1, scope: !125)
// CHECK:STDOUT: !128 = !DILocation(line: 29, column: 20, scope: !125)
// CHECK:STDOUT: !129 = !{!126}
// CHECK:STDOUT: !130 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !131 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.7a1bb1538d7ce503", scope: null, file: !130, line: 19, type: !44, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !135)
// CHECK:STDOUT: !132 = !DILocalVariable(arg: 1, scope: !131, type: !6)
// CHECK:STDOUT: !133 = !DILocation(line: 19, column: 1, scope: !131)
// CHECK:STDOUT: !134 = !DILocation(line: 20, column: 21, scope: !131)
// CHECK:STDOUT: !135 = !{!132}
// CHECK:STDOUT: !136 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.7a1bb1538d7ce503", scope: null, file: !130, line: 19, type: !38, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !139)
// CHECK:STDOUT: !137 = !DILocalVariable(arg: 1, scope: !136, type: !7)
// CHECK:STDOUT: !138 = !DILocation(line: 19, column: 1, scope: !136)
// CHECK:STDOUT: !139 = !{!137}
// CHECK:STDOUT: !140 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.Result.Core.7a1bb1538d7ce503", scope: null, file: !61, line: 28, type: !38, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !143)
// CHECK:STDOUT: !141 = !DILocalVariable(arg: 1, scope: !140, type: !7)
// CHECK:STDOUT: !142 = !DILocation(line: 28, column: 1, scope: !140)
// CHECK:STDOUT: !143 = !{!141}
// CHECK:STDOUT: !144 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.a4a224ad0e73390f", scope: null, file: !130, line: 19, type: !58, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !148)
// CHECK:STDOUT: !145 = !DILocalVariable(arg: 1, scope: !144, type: !9)
// CHECK:STDOUT: !146 = !DILocation(line: 19, column: 1, scope: !144)
// CHECK:STDOUT: !147 = !DILocation(line: 20, column: 21, scope: !144)
// CHECK:STDOUT: !148 = !{!145}
// CHECK:STDOUT: !149 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.a4a224ad0e73390f", scope: null, file: !130, line: 19, type: !38, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !152)
// CHECK:STDOUT: !150 = !DILocalVariable(arg: 1, scope: !149, type: !7)
// CHECK:STDOUT: !151 = !DILocation(line: 19, column: 1, scope: !149)
// CHECK:STDOUT: !152 = !{!150}
// CHECK:STDOUT: !153 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.Result.Core.a4a224ad0e73390f", scope: null, file: !61, line: 28, type: !38, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !156)
// CHECK:STDOUT: !154 = !DILocalVariable(arg: 1, scope: !153, type: !7)
// CHECK:STDOUT: !155 = !DILocation(line: 28, column: 1, scope: !153)
// CHECK:STDOUT: !156 = !{!154}
// CHECK:STDOUT:
