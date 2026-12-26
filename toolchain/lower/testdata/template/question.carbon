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

// --- dependent_callee.carbon
library "[[@TEST_NAME]]";

// When the callee of a call depends on a template parameter, an early return
// from a `?` in the arguments destroys the object that the callee is bound to.
class C {
  var id: i32;
  fn Get(unused self, k: i32) -> i32 { return k; }
  impl as Core.DestroyImpl { fn Op(ref self); }
}

interface Get { fn Get(self, k: i32) -> i32; }
impl forall [T: type] (T, T) as Get {
  fn Get(unused self, k: i32) -> i32 { return k; }
}

fn Make() -> C;
fn MakeT(template T: type) -> T { return {.id = 1}; }

fn Member(template T: type, x: Core.Result(i32, i32))
    -> Core.Result(i32, i32) {
  return Core.Result(i32, i32).Success(Make().(T.Get)(x?));
}

fn Literal(template T: type, x: Core.Result(i32, i32))
    -> Core.Result(i32, i32) {
  return Core.Result(i32, i32).Success((MakeT(T), MakeT(T)).(Get.Get)(x?));
}

fn CallMember(x: Core.Result(i32, i32)) -> Core.Result(i32, i32) {
  return Member(C, x);
}

fn CallLiteral(x: Core.Result(i32, i32)) -> Core.Result(i32, i32) {
  return Literal(C, x);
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
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'dependent_callee.carbon'
// CHECK:STDOUT: source_filename = "dependent_callee.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Result.val.b01.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @C.val.loc17_51.1 = internal constant { i32 } { i32 1 }
// CHECK:STDOUT: @ControlFlow.val.43d.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.d96.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @Result.val.aae.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGet.C.Main(ptr %self, i32 %k) #0 !dbg !165 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 %k, !dbg !173
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.C.Main:DestroyImpl.Core"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMake.Main(ptr sret({ i32 }))
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallMember.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %x) #0 !dbg !175 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMember.Main.9522ff908e97e267(ptr %return, ptr %x), !dbg !181
// CHECK:STDOUT:   ret void, !dbg !182
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallLiteral.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %x) #0 !dbg !184 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CLiteral.Main.9522ff908e97e267(ptr %return, ptr %x), !dbg !190
// CHECK:STDOUT:   ret void, !dbg !191
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMember.Main.9522ff908e97e267(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %x) #0 !dbg !193 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.29d69a.1.temp = alloca { i32 }, align 4, !dbg !198
// CHECK:STDOUT:   %.loc21_56.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !199
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.29d69a.1.temp), !dbg !198
// CHECK:STDOUT:   call void @_CMake.Main(ptr %.29d69a.1.temp), !dbg !198
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc21_56.1.temp), !dbg !199
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963"(ptr %.loc21_56.1.temp, ptr %x), !dbg !199
// CHECK:STDOUT:   %.loc21_56.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc21_56.1.temp, i64 0, !dbg !199
// CHECK:STDOUT:   %.loc21_56.6 = load i8, ptr %.loc21_56.5.discriminant, align 1, !dbg !199
// CHECK:STDOUT:   %.loc21_56.61 = trunc i8 %.loc21_56.6 to i1, !dbg !199
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc21_56.61, !dbg !199
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc21_56.1, label %.loc21_56.2, !dbg !199
// CHECK:STDOUT:
// CHECK:STDOUT: .loc21_56.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc21_56.9.payload = getelementptr inbounds nuw i8, ptr %.loc21_56.1.temp, i64 4, !dbg !199
// CHECK:STDOUT:   %.loc21_56.10.Break = getelementptr inbounds nuw i8, ptr %.loc21_56.9.payload, i64 0, !dbg !199
// CHECK:STDOUT:   %tuple.elem0.loc21_56.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc21_56.10.Break, i64 0, !dbg !199
// CHECK:STDOUT:   %.loc21_56.11 = load i32, ptr %tuple.elem0.loc21_56.1.tuple.elem, align 4, !dbg !199
// CHECK:STDOUT:   call void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %.loc21_56.11), !dbg !199
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %.29d69a.1.temp), !dbg !198
// CHECK:STDOUT:   ret void, !dbg !199
// CHECK:STDOUT:
// CHECK:STDOUT: .loc21_56.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc21_56.13.payload = getelementptr inbounds nuw i8, ptr %.loc21_56.1.temp, i64 4, !dbg !199
// CHECK:STDOUT:   %.loc21_56.14.Continue = getelementptr inbounds nuw i8, ptr %.loc21_56.13.payload, i64 0, !dbg !199
// CHECK:STDOUT:   %tuple.elem0.loc21_56.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc21_56.14.Continue, i64 0, !dbg !199
// CHECK:STDOUT:   %.loc21_56.15 = load i32, ptr %tuple.elem0.loc21_56.2.tuple.elem, align 4, !dbg !199
// CHECK:STDOUT:   %C.Get.call = call i32 @_CGet.C.Main(ptr %.29d69a.1.temp, i32 %.loc21_56.15), !dbg !198
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.0f3e15a21cc8e963(ptr %return, i32 %C.Get.call), !dbg !200
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %.29d69a.1.temp), !dbg !198
// CHECK:STDOUT:   ret void, !dbg !201
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CLiteral.Main.9522ff908e97e267(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %x) #0 !dbg !203 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.29d69a.3.temp = alloca { i32 }, align 4, !dbg !208
// CHECK:STDOUT:   %.29d69a.2.temp = alloca { i32 }, align 4, !dbg !209
// CHECK:STDOUT:   %.loc26_72.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !211
// CHECK:STDOUT:   %tuple.9fa254.2 = alloca { ptr, ptr }, align 8, !dbg !210
// CHECK:STDOUT:   %tuple.9fa254.1 = alloca { ptr, ptr }, align 8, !dbg !210
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.29d69a.3.temp), !dbg !208
// CHECK:STDOUT:   call void @_CMakeT.Main.9522ff908e97e267(ptr %.29d69a.3.temp), !dbg !208
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.29d69a.2.temp), !dbg !209
// CHECK:STDOUT:   call void @_CMakeT.Main.9522ff908e97e267(ptr %.29d69a.2.temp), !dbg !209
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc26_72.1.temp), !dbg !211
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963"(ptr %.loc26_72.1.temp, ptr %x), !dbg !211
// CHECK:STDOUT:   %.loc26_72.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc26_72.1.temp, i64 0, !dbg !211
// CHECK:STDOUT:   %.loc26_72.6 = load i8, ptr %.loc26_72.5.discriminant, align 1, !dbg !211
// CHECK:STDOUT:   %.loc26_72.61 = trunc i8 %.loc26_72.6 to i1, !dbg !211
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc26_72.61, !dbg !211
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc26_72.1, label %.loc26_72.2, !dbg !211
// CHECK:STDOUT:
// CHECK:STDOUT: .loc26_72.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc26_72.9.payload = getelementptr inbounds nuw i8, ptr %.loc26_72.1.temp, i64 4, !dbg !211
// CHECK:STDOUT:   %.loc26_72.10.Break = getelementptr inbounds nuw i8, ptr %.loc26_72.9.payload, i64 0, !dbg !211
// CHECK:STDOUT:   %tuple.elem0.loc26_72.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc26_72.10.Break, i64 0, !dbg !211
// CHECK:STDOUT:   %.loc26_72.11 = load i32, ptr %tuple.elem0.loc26_72.1.tuple.elem, align 4, !dbg !211
// CHECK:STDOUT:   call void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %.loc26_72.11), !dbg !211
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple.9fa254.2), !dbg !210
// CHECK:STDOUT:   %tuple.9fa254.22 = getelementptr inbounds nuw i8, ptr %tuple.9fa254.2, i64 0, !dbg !210
// CHECK:STDOUT:   store ptr %.29d69a.3.temp, ptr %tuple.9fa254.22, align 8, !dbg !210
// CHECK:STDOUT:   %tuple.9fa254.23 = getelementptr inbounds nuw i8, ptr %tuple.9fa254.2, i64 8, !dbg !210
// CHECK:STDOUT:   store ptr %.29d69a.2.temp, ptr %tuple.9fa254.23, align 8, !dbg !210
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %.29d69a.2.temp), !dbg !209
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %.29d69a.3.temp), !dbg !208
// CHECK:STDOUT:   ret void, !dbg !211
// CHECK:STDOUT:
// CHECK:STDOUT: .loc26_72.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc26_72.13.payload = getelementptr inbounds nuw i8, ptr %.loc26_72.1.temp, i64 4, !dbg !211
// CHECK:STDOUT:   %.loc26_72.14.Continue = getelementptr inbounds nuw i8, ptr %.loc26_72.13.payload, i64 0, !dbg !211
// CHECK:STDOUT:   %tuple.elem0.loc26_72.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc26_72.14.Continue, i64 0, !dbg !211
// CHECK:STDOUT:   %.loc26_72.15 = load i32, ptr %tuple.elem0.loc26_72.2.tuple.elem, align 4, !dbg !211
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple.9fa254.1), !dbg !210
// CHECK:STDOUT:   %tuple.9fa254.14 = getelementptr inbounds nuw i8, ptr %tuple.9fa254.1, i64 0, !dbg !210
// CHECK:STDOUT:   store ptr %.29d69a.3.temp, ptr %tuple.9fa254.14, align 8, !dbg !210
// CHECK:STDOUT:   %tuple.9fa254.15 = getelementptr inbounds nuw i8, ptr %tuple.9fa254.1, i64 8, !dbg !210
// CHECK:STDOUT:   store ptr %.29d69a.2.temp, ptr %tuple.9fa254.15, align 8, !dbg !210
// CHECK:STDOUT:   %tuple.type.as.Get.impl.Get.call = call i32 @"_CGet.07a4384baa4acfe2:Get.Main.9522ff908e97e267"(ptr %tuple.9fa254.1, i32 %.loc26_72.15), !dbg !210
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.0f3e15a21cc8e963(ptr %return, i32 %tuple.type.as.Get.impl.Get.call), !dbg !212
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %.29d69a.2.temp), !dbg !209
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %.29d69a.3.temp), !dbg !208
// CHECK:STDOUT:   ret void, !dbg !213
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %self) #0 !dbg !215 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !221
// CHECK:STDOUT:   %1 = load i8, ptr %discriminant, align 1, !dbg !221
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !221
// CHECK:STDOUT:   %3 = icmp eq i1 false, %2, !dbg !221
// CHECK:STDOUT:   br i1 %3, label %4, label %6, !dbg !221
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !221
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !221
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Success, i64 0, !dbg !221
// CHECK:STDOUT:   %5 = load i32, ptr %tuple.elem, align 4, !dbg !221
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %5), !dbg !224
// CHECK:STDOUT:   ret void, !dbg !225
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %0
// CHECK:STDOUT:   %discriminant1 = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !226
// CHECK:STDOUT:   %7 = load i8, ptr %discriminant1, align 1, !dbg !226
// CHECK:STDOUT:   %8 = trunc i8 %7 to i1, !dbg !226
// CHECK:STDOUT:   %9 = icmp eq i1 true, %8, !dbg !226
// CHECK:STDOUT:   br i1 %9, label %10, label %12, !dbg !226
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %6
// CHECK:STDOUT:   %payload2 = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !226
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw i8, ptr %payload2, i64 0, !dbg !226
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !226
// CHECK:STDOUT:   %11 = load i32, ptr %tuple.elem3, align 4, !dbg !226
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %11), !dbg !229
// CHECK:STDOUT:   ret void, !dbg !230
// CHECK:STDOUT:
// CHECK:STDOUT: 12:                                               ; preds = %6
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963"(ptr %return, ptr %self), !dbg !232
// CHECK:STDOUT:   ret void, !dbg !233
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %b) #0 !dbg !235 {
// CHECK:STDOUT:   call void @_CFailure.Result.Core.0f3e15a21cc8e963(ptr %return, i32 %b), !dbg !241
// CHECK:STDOUT:   ret void, !dbg !242
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %t) #0 !dbg !245 {
// CHECK:STDOUT:   call void @"_COp.C.Main:DestroyImpl.Core"(ptr %t), !dbg !248
// CHECK:STDOUT:   ret void, !dbg !250
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.Result.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !252 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !254
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !254
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !254
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !255
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Result.val.b01.anon, i64 8, i1 false), !dbg !254
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Success, align 4, !dbg !254
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Success, i64 0, !dbg !255
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !255
// CHECK:STDOUT:   ret void, !dbg !254
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMakeT.Main.9522ff908e97e267(ptr sret({ i32 }) %return) #0 !dbg !257 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.e07.id = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !260
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @C.val.loc17_51.1, i64 4, i1 false), !dbg !261
// CHECK:STDOUT:   ret void, !dbg !261
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CGet.07a4384baa4acfe2:Get.Main.9522ff908e97e267"(ptr %self, i32 %k) #0 !dbg !262 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 %k, !dbg !270
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !272 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !274
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !274
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !274
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !275
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.43d.anon, i64 8, i1 false), !dbg !274
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Continue, align 4, !dbg !274
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Continue, i64 0, !dbg !275
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !275
// CHECK:STDOUT:   ret void, !dbg !274
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !277 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !279
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !279
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !279
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !279
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.d96.anon, i64 8, i1 false), !dbg !279
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !279
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Break, i64 0, !dbg !279
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !279
// CHECK:STDOUT:   ret void, !dbg !279
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.Result.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !281 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !283
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !283
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !283
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !283
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Result.val.aae.anon, i64 8, i1 false), !dbg !283
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Failure, align 4, !dbg !283
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !283
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !283
// CHECK:STDOUT:   ret void, !dbg !283
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963", { 0, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.ac643b3a15d2eb86, { 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSuccess.Result.Core.0f3e15a21cc8e963, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CMakeT.Main.9522ff908e97e267, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 4, 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!158}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !10 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !11 = !{!10, !10}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !37 = !{!10, !7}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !61 = !DIFile(filename: "{{.*}}/prelude/types/result.carbon", directory: "")
// CHECK:STDOUT: !130 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !157 = !DIFile(filename: "dependent_callee.carbon", directory: "")
// CHECK:STDOUT: !158 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !157, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !159 = !{!7, !10, !7}
// CHECK:STDOUT: !160 = !DISubroutineType(types: !159)
// CHECK:STDOUT: !161 = !{null, !10}
// CHECK:STDOUT: !162 = !DISubroutineType(types: !161)
// CHECK:STDOUT: !163 = !{!10}
// CHECK:STDOUT: !164 = !DISubroutineType(types: !163)
// CHECK:STDOUT: !165 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.C.Main", scope: null, file: !157, line: 7, type: !160, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !174)
// CHECK:STDOUT: !166 = !DILocalVariable(arg: 1, scope: !165, type: !10)
// CHECK:STDOUT: !167 = !DILocalVariable(arg: 2, scope: !165, type: !7)
// CHECK:STDOUT: !173 = !DILocation(line: 7, column: 40, scope: !165)
// CHECK:STDOUT: !174 = !{!166, !167}
// CHECK:STDOUT: !175 = distinct !DISubprogram(name: "CallMember", linkageName: "_CCallMember.Main", scope: null, file: !157, line: 29, type: !12, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !183)
// CHECK:STDOUT: !176 = !DILocalVariable(arg: 1, scope: !175, type: !10)
// CHECK:STDOUT: !181 = !DILocation(line: 30, column: 10, scope: !175)
// CHECK:STDOUT: !182 = !DILocation(line: 30, column: 3, scope: !175)
// CHECK:STDOUT: !183 = !{!176}
// CHECK:STDOUT: !184 = distinct !DISubprogram(name: "CallLiteral", linkageName: "_CCallLiteral.Main", scope: null, file: !157, line: 33, type: !12, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !192)
// CHECK:STDOUT: !185 = !DILocalVariable(arg: 1, scope: !184, type: !10)
// CHECK:STDOUT: !190 = !DILocation(line: 34, column: 10, scope: !184)
// CHECK:STDOUT: !191 = !DILocation(line: 34, column: 3, scope: !184)
// CHECK:STDOUT: !192 = !{!185}
// CHECK:STDOUT: !193 = distinct !DISubprogram(name: "Member", linkageName: "_CMember.Main.9522ff908e97e267", scope: null, file: !157, line: 19, type: !12, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !202)
// CHECK:STDOUT: !194 = !DILocalVariable(arg: 1, scope: !193, type: !10)
// CHECK:STDOUT: !198 = !DILocation(line: 21, column: 40, scope: !193)
// CHECK:STDOUT: !199 = !DILocation(line: 21, column: 55, scope: !193)
// CHECK:STDOUT: !200 = !DILocation(line: 21, column: 10, scope: !193)
// CHECK:STDOUT: !201 = !DILocation(line: 21, column: 3, scope: !193)
// CHECK:STDOUT: !202 = !{!194}
// CHECK:STDOUT: !203 = distinct !DISubprogram(name: "Literal", linkageName: "_CLiteral.Main.9522ff908e97e267", scope: null, file: !157, line: 24, type: !12, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !214)
// CHECK:STDOUT: !204 = !DILocalVariable(arg: 1, scope: !203, type: !10)
// CHECK:STDOUT: !208 = !DILocation(line: 26, column: 41, scope: !203)
// CHECK:STDOUT: !209 = !DILocation(line: 26, column: 51, scope: !203)
// CHECK:STDOUT: !210 = !DILocation(line: 26, column: 40, scope: !203)
// CHECK:STDOUT: !211 = !DILocation(line: 26, column: 71, scope: !203)
// CHECK:STDOUT: !212 = !DILocation(line: 26, column: 10, scope: !203)
// CHECK:STDOUT: !213 = !DILocation(line: 26, column: 3, scope: !203)
// CHECK:STDOUT: !214 = !{!204}
// CHECK:STDOUT: !215 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963", scope: null, file: !61, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !234)
// CHECK:STDOUT: !216 = !DILocalVariable(arg: 1, scope: !215, type: !10)
// CHECK:STDOUT: !221 = !DILocation(line: 44, column: 7, scope: !215)
// CHECK:STDOUT: !224 = !DILocation(line: 44, column: 39, scope: !215)
// CHECK:STDOUT: !225 = !DILocation(line: 44, column: 32, scope: !215)
// CHECK:STDOUT: !226 = !DILocation(line: 45, column: 7, scope: !215)
// CHECK:STDOUT: !229 = !DILocation(line: 45, column: 39, scope: !215)
// CHECK:STDOUT: !230 = !DILocation(line: 45, column: 32, scope: !215)
// CHECK:STDOUT: !232 = !DILocation(line: 49, column: 12, scope: !215)
// CHECK:STDOUT: !233 = !DILocation(line: 49, column: 5, scope: !215)
// CHECK:STDOUT: !234 = !{!216}
// CHECK:STDOUT: !235 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963", scope: null, file: !61, line: 51, type: !38, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !243)
// CHECK:STDOUT: !236 = !DILocalVariable(arg: 1, scope: !235, type: !7)
// CHECK:STDOUT: !241 = !DILocation(line: 51, column: 39, scope: !235)
// CHECK:STDOUT: !242 = !DILocation(line: 51, column: 32, scope: !235)
// CHECK:STDOUT: !243 = !{!236}
// CHECK:STDOUT: !244 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !245 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ac643b3a15d2eb86", scope: null, file: !244, line: 32, type: !162, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !251)
// CHECK:STDOUT: !246 = !DILocalVariable(arg: 1, scope: !245, type: !10)
// CHECK:STDOUT: !248 = !DILocation(line: 33, column: 5, scope: !245)
// CHECK:STDOUT: !250 = !DILocation(line: 32, column: 1, scope: !245)
// CHECK:STDOUT: !251 = !{!246}
// CHECK:STDOUT: !252 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.Result.Core.0f3e15a21cc8e963", scope: null, file: !61, line: 28, type: !38, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !256)
// CHECK:STDOUT: !253 = !DILocalVariable(arg: 1, scope: !252, type: !7)
// CHECK:STDOUT: !254 = !DILocation(line: 28, column: 1, scope: !252)
// CHECK:STDOUT: !255 = !DILocation(line: 29, column: 20, scope: !252)
// CHECK:STDOUT: !256 = !{!253}
// CHECK:STDOUT: !257 = distinct !DISubprogram(name: "MakeT", linkageName: "_CMakeT.Main.9522ff908e97e267", scope: null, file: !157, line: 17, type: !164, spFlags: DISPFlagDefinition, unit: !158)
// CHECK:STDOUT: !260 = !DILocation(line: 17, column: 42, scope: !257)
// CHECK:STDOUT: !261 = !DILocation(line: 17, column: 35, scope: !257)
// CHECK:STDOUT: !262 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.07a4384baa4acfe2:Get.Main.9522ff908e97e267", scope: null, file: !157, line: 13, type: !160, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !271)
// CHECK:STDOUT: !263 = !DILocalVariable(arg: 1, scope: !262, type: !10)
// CHECK:STDOUT: !264 = !DILocalVariable(arg: 2, scope: !262, type: !7)
// CHECK:STDOUT: !270 = !DILocation(line: 13, column: 40, scope: !262)
// CHECK:STDOUT: !271 = !{!263, !264}
// CHECK:STDOUT: !272 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !130, line: 19, type: !38, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !276)
// CHECK:STDOUT: !273 = !DILocalVariable(arg: 1, scope: !272, type: !7)
// CHECK:STDOUT: !274 = !DILocation(line: 19, column: 1, scope: !272)
// CHECK:STDOUT: !275 = !DILocation(line: 20, column: 21, scope: !272)
// CHECK:STDOUT: !276 = !{!273}
// CHECK:STDOUT: !277 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !130, line: 19, type: !38, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !280)
// CHECK:STDOUT: !278 = !DILocalVariable(arg: 1, scope: !277, type: !7)
// CHECK:STDOUT: !279 = !DILocation(line: 19, column: 1, scope: !277)
// CHECK:STDOUT: !280 = !{!278}
// CHECK:STDOUT: !281 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.Result.Core.0f3e15a21cc8e963", scope: null, file: !61, line: 28, type: !38, spFlags: DISPFlagDefinition, unit: !158, retainedNodes: !284)
// CHECK:STDOUT: !282 = !DILocalVariable(arg: 1, scope: !281, type: !7)
// CHECK:STDOUT: !283 = !DILocation(line: 28, column: 1, scope: !281)
// CHECK:STDOUT: !284 = !{!282}
// CHECK:STDOUT:
