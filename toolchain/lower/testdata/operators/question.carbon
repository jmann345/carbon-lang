// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/operators/question.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/operators/question.carbon

// The postfix `?` desugar's CFG, lowered (fork/b1/plan.md §3 B1b): a Branch
// call materializing the `Core.ControlFlow` carrier, the discriminant load
// and compare against `Break`'s discriminant (1, fixed by the prelude's
// alternative order), a conditional branch, the break path's payload load +
// `FromBreak` call + early `ret` through the return slot, and the continue
// path's payload load as the expression's value. No new inst kinds lower
// here — branch/return/call/element-access only — and NO copy or memcpy
// exists on the propagation path beyond the in-place return-slot init (the
// §2.6 no-copy trace, risk R-5's falsifier). `Basic` and `Wide` must
// resolve DISTINCT `ControlFlow` specifics — `ControlFlow(i32, i32)` and
// `ControlFlow(i64, i32)` — with their own payload region layouts (risk
// R-3).

// --- propagate.carbon
library "[[@TEST_NAME]]";

choice MyResult(T: type, E: type) {
  Success(v: T),
  Failure(e: E)
}

// Returns a value of any type by never returning — the unreachable
// trailing-return helper for generic match-reconstruct bodies
// (fork/b1/plan.md §2.6, dated correction). The explicit generic type
// param + self-recursion is the arbiter-verified
// function/generic/deduce.carbon `ExplicitGenericParam` shape.
fn Diverge(generic T2: type) -> T2 { return Diverge(T2); }

impl forall [T: type, E: type] MyResult(T, E) as Core.Try
    where .ContinueType = T and .BreakType = E {
  fn Branch(self) -> Core.ControlFlow(T, E) {
    match (self) {
      case .Success(v: T) => { return Core.ControlFlow(T, E).Continue(v); }
      case .Failure(e: E) => { return Core.ControlFlow(T, E).Break(e); }
    }
    // Unreachable-terminator idiom (fork/b1/plan.md §2.6, W-073 dated
    // amendment): reachability doesn't consult match exhaustiveness; no
    // generic `ControlFlow(T, E)` value is conjurable, and through this
    // NON-final impl the interface-recursive call does not type-collapse
    // (upstream specialization soundness keeps its projections unreduced;
    // under `final` it does — question_final.carbon), so use the helper.
    return Diverge(Core.ControlFlow(T, E));
  }
  fn FromBreak(e: E) -> Self { return MyResult(T, E).Failure(e); }
}

fn Open(n: i32) -> MyResult(i32, i32) {
  if (n > 0) { return MyResult(i32, i32).Success(n); }
  return MyResult(i32, i32).Failure(n);
}

fn Wide(n: i64) -> MyResult(i64, i32) {
  if (n > 0) { return MyResult(i64, i32).Success(n); }
  return MyResult(i64, i32).Failure(0);
}

fn Basic(n: i32) -> MyResult(i32, i32) {
  var f: i32 = Open(n)?;
  return MyResult(i32, i32).Success(f + 1);
}

fn Both(n: i32, m: i64) -> MyResult(i64, i32) {
  var x: i32 = Open(n)?;
  var y: i64 = Wide(m)?;
  return MyResult(i64, i32).Success(y + (x as i64));
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'propagate.carbon'
// CHECK:STDOUT: source_filename = "propagate.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @MyResult.val.dec.loc3_35.7 = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @MyResult.val.8a4.loc3_35.7 = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @MyResult.val.2c7.loc3_35.7 = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> zeroinitializer
// CHECK:STDOUT: @MyResult.val.ef8.loc3_35.7 = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [8 x i8] zeroinitializer }>
// CHECK:STDOUT: @ControlFlow.val.43d.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.d96.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @ControlFlow.val.41a.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.305.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [8 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_COpen.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %n) #0 !dbg !16 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.call = icmp sgt i32 %n, 0, !dbg !21
// CHECK:STDOUT:   br i1 %Int.as.OrderedWith.impl.Greater.call, label %if.then, label %if.else, !dbg !22
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CSuccess.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %n), !dbg !24
// CHECK:STDOUT:   ret void, !dbg !25
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %n), !dbg !27
// CHECK:STDOUT:   ret void, !dbg !28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CWide.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i64 %n) #0 !dbg !30 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.call = icmp sgt i64 %n, 0, !dbg !35
// CHECK:STDOUT:   br i1 %Int.as.OrderedWith.impl.Greater.call, label %if.then, label %if.else, !dbg !36
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CSuccess.MyResult.Main.a4a224ad0e73390f(ptr %return, i64 %n), !dbg !38
// CHECK:STDOUT:   ret void, !dbg !39
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.a4a224ad0e73390f(ptr %return, i32 0), !dbg !40
// CHECK:STDOUT:   ret void, !dbg !41
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CBasic.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %n) #0 !dbg !43 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %f.var = alloca i32, align 4, !dbg !48
// CHECK:STDOUT:   %.loc44_22.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !50
// CHECK:STDOUT:   %.loc44_23.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !50
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %f.var), !dbg !48
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc44_22.1.temp), !dbg !50
// CHECK:STDOUT:   call void @_COpen.Main(ptr %.loc44_22.1.temp, i32 %n), !dbg !50
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc44_23.1.temp), !dbg !50
// CHECK:STDOUT:   call void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %.loc44_23.1.temp, ptr %.loc44_22.1.temp), !dbg !50
// CHECK:STDOUT:   %.loc44_23.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc44_23.1.temp, i64 0, !dbg !50
// CHECK:STDOUT:   %.loc44_23.6 = load i8, ptr %.loc44_23.5.discriminant, align 1, !dbg !50
// CHECK:STDOUT:   %.loc44_23.61 = trunc i8 %.loc44_23.6 to i1, !dbg !50
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc44_23.61, !dbg !50
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc44_23.1, label %.loc44_23.2, !dbg !50
// CHECK:STDOUT:
// CHECK:STDOUT: .loc44_23.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc44_23.9.payload = getelementptr inbounds nuw i8, ptr %.loc44_23.1.temp, i64 4, !dbg !50
// CHECK:STDOUT:   %.loc44_23.10.Break = getelementptr inbounds nuw i8, ptr %.loc44_23.9.payload, i64 0, !dbg !50
// CHECK:STDOUT:   %tuple.elem0.loc44_23.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc44_23.10.Break, i64 0, !dbg !50
// CHECK:STDOUT:   %.loc44_23.11 = load i32, ptr %tuple.elem0.loc44_23.1.tuple.elem, align 4, !dbg !50
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %.loc44_23.11), !dbg !50
// CHECK:STDOUT:   ret void, !dbg !50
// CHECK:STDOUT:
// CHECK:STDOUT: .loc44_23.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc44_23.13.payload = getelementptr inbounds nuw i8, ptr %.loc44_23.1.temp, i64 4, !dbg !50
// CHECK:STDOUT:   %.loc44_23.14.Continue = getelementptr inbounds nuw i8, ptr %.loc44_23.13.payload, i64 0, !dbg !50
// CHECK:STDOUT:   %tuple.elem0.loc44_23.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc44_23.14.Continue, i64 0, !dbg !50
// CHECK:STDOUT:   %.loc44_23.15 = load i32, ptr %tuple.elem0.loc44_23.2.tuple.elem, align 4, !dbg !50
// CHECK:STDOUT:   store i32 %.loc44_23.15, ptr %f.var, align 4, !dbg !48
// CHECK:STDOUT:   %.loc45_37 = load i32, ptr %f.var, align 4, !dbg !54
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc45_37, 1, !dbg !54
// CHECK:STDOUT:   call void @_CSuccess.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %Int.as.AddWith.impl.Op.call), !dbg !55
// CHECK:STDOUT:   ret void, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CBoth.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %n, i64 %m) #0 !dbg !58 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %x.var = alloca i32, align 4, !dbg !65
// CHECK:STDOUT:   %.loc49_22.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !67
// CHECK:STDOUT:   %.loc49_23.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !67
// CHECK:STDOUT:   %y.var = alloca i64, align 8, !dbg !69
// CHECK:STDOUT:   %.loc50_22.1.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !71
// CHECK:STDOUT:   %.loc50_23.1.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !71
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %x.var), !dbg !65
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc49_22.1.temp), !dbg !67
// CHECK:STDOUT:   call void @_COpen.Main(ptr %.loc49_22.1.temp, i32 %n), !dbg !67
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc49_23.1.temp), !dbg !67
// CHECK:STDOUT:   call void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %.loc49_23.1.temp, ptr %.loc49_22.1.temp), !dbg !67
// CHECK:STDOUT:   %.loc49_23.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc49_23.1.temp, i64 0, !dbg !67
// CHECK:STDOUT:   %.loc49_23.6 = load i8, ptr %.loc49_23.5.discriminant, align 1, !dbg !67
// CHECK:STDOUT:   %.loc49_23.61 = trunc i8 %.loc49_23.6 to i1, !dbg !67
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc49 = icmp eq i1 true, %.loc49_23.61, !dbg !67
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc49, label %.loc49_23.1, label %.loc49_23.2, !dbg !67
// CHECK:STDOUT:
// CHECK:STDOUT: .loc49_23.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc49_23.9.payload = getelementptr inbounds nuw i8, ptr %.loc49_23.1.temp, i64 4, !dbg !67
// CHECK:STDOUT:   %.loc49_23.10.Break = getelementptr inbounds nuw i8, ptr %.loc49_23.9.payload, i64 0, !dbg !67
// CHECK:STDOUT:   %tuple.elem0.loc49_23.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc49_23.10.Break, i64 0, !dbg !67
// CHECK:STDOUT:   %.loc49_23.11 = load i32, ptr %tuple.elem0.loc49_23.1.tuple.elem, align 4, !dbg !67
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f"(ptr %return, i32 %.loc49_23.11), !dbg !67
// CHECK:STDOUT:   ret void, !dbg !67
// CHECK:STDOUT:
// CHECK:STDOUT: .loc49_23.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc49_23.13.payload = getelementptr inbounds nuw i8, ptr %.loc49_23.1.temp, i64 4, !dbg !67
// CHECK:STDOUT:   %.loc49_23.14.Continue = getelementptr inbounds nuw i8, ptr %.loc49_23.13.payload, i64 0, !dbg !67
// CHECK:STDOUT:   %tuple.elem0.loc49_23.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc49_23.14.Continue, i64 0, !dbg !67
// CHECK:STDOUT:   %.loc49_23.15 = load i32, ptr %tuple.elem0.loc49_23.2.tuple.elem, align 4, !dbg !67
// CHECK:STDOUT:   store i32 %.loc49_23.15, ptr %x.var, align 4, !dbg !65
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %y.var), !dbg !69
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc50_22.1.temp), !dbg !71
// CHECK:STDOUT:   call void @_CWide.Main(ptr %.loc50_22.1.temp, i64 %m), !dbg !71
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc50_23.1.temp), !dbg !71
// CHECK:STDOUT:   call void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f"(ptr %.loc50_23.1.temp, ptr %.loc50_22.1.temp), !dbg !71
// CHECK:STDOUT:   %.loc50_23.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc50_23.1.temp, i64 0, !dbg !71
// CHECK:STDOUT:   %.loc50_23.6 = load i8, ptr %.loc50_23.5.discriminant, align 1, !dbg !71
// CHECK:STDOUT:   %.loc50_23.62 = trunc i8 %.loc50_23.6 to i1, !dbg !71
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc50 = icmp eq i1 true, %.loc50_23.62, !dbg !71
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc50, label %.loc50_23.1, label %.loc50_23.2, !dbg !71
// CHECK:STDOUT:
// CHECK:STDOUT: .loc50_23.1:                                      ; preds = %.loc49_23.2
// CHECK:STDOUT:   %.loc50_23.9.payload = getelementptr inbounds nuw i8, ptr %.loc50_23.1.temp, i64 8, !dbg !71
// CHECK:STDOUT:   %.loc50_23.10.Break = getelementptr inbounds nuw i8, ptr %.loc50_23.9.payload, i64 0, !dbg !71
// CHECK:STDOUT:   %tuple.elem0.loc50_23.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc50_23.10.Break, i64 0, !dbg !71
// CHECK:STDOUT:   %.loc50_23.11 = load i32, ptr %tuple.elem0.loc50_23.1.tuple.elem, align 4, !dbg !71
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f"(ptr %return, i32 %.loc50_23.11), !dbg !71
// CHECK:STDOUT:   ret void, !dbg !71
// CHECK:STDOUT:
// CHECK:STDOUT: .loc50_23.2:                                      ; preds = %.loc49_23.2
// CHECK:STDOUT:   %.loc50_23.13.payload = getelementptr inbounds nuw i8, ptr %.loc50_23.1.temp, i64 8, !dbg !71
// CHECK:STDOUT:   %.loc50_23.14.Continue = getelementptr inbounds nuw i8, ptr %.loc50_23.13.payload, i64 0, !dbg !71
// CHECK:STDOUT:   %tuple.elem0.loc50_23.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc50_23.14.Continue, i64 0, !dbg !71
// CHECK:STDOUT:   %.loc50_23.15 = load i64, ptr %tuple.elem0.loc50_23.2.tuple.elem, align 8, !dbg !71
// CHECK:STDOUT:   store i64 %.loc50_23.15, ptr %y.var, align 8, !dbg !69
// CHECK:STDOUT:   %.loc51_42 = load i32, ptr %x.var, align 4, !dbg !74
// CHECK:STDOUT:   %Int.as.As.impl.Convert.call = sext i32 %.loc51_42 to i64, !dbg !74
// CHECK:STDOUT:   %.loc51_37 = load i64, ptr %y.var, align 8, !dbg !73
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i64 %.loc51_37, %Int.as.As.impl.Convert.call, !dbg !73
// CHECK:STDOUT:   call void @_CSuccess.MyResult.Main.a4a224ad0e73390f(ptr %return, i64 %Int.as.AddWith.impl.Op.call), !dbg !75
// CHECK:STDOUT:   ret void, !dbg !76
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.MyResult.Main.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !78 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_35.1.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !80
// CHECK:STDOUT:   %.loc3_35.4.payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !80
// CHECK:STDOUT:   %.loc3_35.5.Success = getelementptr inbounds nuw i8, ptr %.loc3_35.4.payload, i64 0, !dbg !80
// CHECK:STDOUT:   %.loc4_16.1.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !81
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @MyResult.val.dec.loc3_35.7, i64 8, i1 false), !dbg !80
// CHECK:STDOUT:   store { i32 } %.loc4_16.1.tuple.init, ptr %.loc3_35.5.Success, align 4, !dbg !80
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc3_35.5.Success, i64 0, !dbg !81
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !81
// CHECK:STDOUT:   ret void, !dbg !80
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !83 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_35.1.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !85
// CHECK:STDOUT:   %.loc3_35.4.payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !85
// CHECK:STDOUT:   %.loc3_35.5.Failure = getelementptr inbounds nuw i8, ptr %.loc3_35.4.payload, i64 0, !dbg !85
// CHECK:STDOUT:   %.loc6_1.1.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !85
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @MyResult.val.8a4.loc3_35.7, i64 8, i1 false), !dbg !85
// CHECK:STDOUT:   store { i32 } %.loc6_1.1.tuple.init, ptr %.loc3_35.5.Failure, align 4, !dbg !85
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc3_35.5.Failure, i64 0, !dbg !85
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !85
// CHECK:STDOUT:   ret void, !dbg !85
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.MyResult.Main.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i64 %_) #0 !dbg !87 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_35.1.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !89
// CHECK:STDOUT:   %.loc3_35.4.payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !89
// CHECK:STDOUT:   %.loc3_35.5.Success = getelementptr inbounds nuw i8, ptr %.loc3_35.4.payload, i64 0, !dbg !89
// CHECK:STDOUT:   %.loc4_16.1.tuple.init = insertvalue { i64 } poison, i64 %_, 0, !dbg !90
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @MyResult.val.2c7.loc3_35.7, i64 16, i1 false), !dbg !89
// CHECK:STDOUT:   store { i64 } %.loc4_16.1.tuple.init, ptr %.loc3_35.5.Success, align 8, !dbg !89
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc3_35.5.Success, i64 0, !dbg !90
// CHECK:STDOUT:   store i64 %_, ptr %tuple.elem0.tuple.elem, align 8, !dbg !90
// CHECK:STDOUT:   ret void, !dbg !89
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.MyResult.Main.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %_) #0 !dbg !92 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_35.1.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !94
// CHECK:STDOUT:   %.loc3_35.4.payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !94
// CHECK:STDOUT:   %.loc3_35.5.Failure = getelementptr inbounds nuw i8, ptr %.loc3_35.4.payload, i64 0, !dbg !94
// CHECK:STDOUT:   %.loc6_1.1.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !94
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @MyResult.val.ef8.loc3_35.7, i64 16, i1 false), !dbg !94
// CHECK:STDOUT:   store { i32 } %.loc6_1.1.tuple.init, ptr %.loc3_35.5.Failure, align 4, !dbg !94
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc3_35.5.Failure, i64 0, !dbg !94
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !94
// CHECK:STDOUT:   ret void, !dbg !94
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %self) #0 !dbg !96 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_27.3.discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !102
// CHECK:STDOUT:   %.loc19_27.4 = load i8, ptr %.loc19_27.3.discriminant, align 1, !dbg !102
// CHECK:STDOUT:   %.loc19_27.41 = trunc i8 %.loc19_27.4 to i1, !dbg !102
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc19 = icmp eq i1 false, %.loc19_27.41, !dbg !102
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc19, label %match.case.then.loc19, label %match.case.else.loc19, !dbg !102
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc19:                            ; preds = %entry
// CHECK:STDOUT:   %.loc19_27.7.payload = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !102
// CHECK:STDOUT:   %.loc19_27.8.Success = getelementptr inbounds nuw i8, ptr %.loc19_27.7.payload, i64 0, !dbg !102
// CHECK:STDOUT:   %tuple.elem0.loc19.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc19_27.8.Success, i64 0, !dbg !102
// CHECK:STDOUT:   %.loc19_27.9 = load i32, ptr %tuple.elem0.loc19.tuple.elem, align 4, !dbg !102
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %.loc19_27.9), !dbg !105
// CHECK:STDOUT:   ret void, !dbg !106
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc19:                            ; preds = %entry
// CHECK:STDOUT:   %.loc20_27.3.discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !107
// CHECK:STDOUT:   %.loc20_27.4 = load i8, ptr %.loc20_27.3.discriminant, align 1, !dbg !107
// CHECK:STDOUT:   %.loc20_27.42 = trunc i8 %.loc20_27.4 to i1, !dbg !107
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc20 = icmp eq i1 true, %.loc20_27.42, !dbg !107
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc20, label %match.case.then.loc20, label %match.done, !dbg !107
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc20:                            ; preds = %match.case.else.loc19
// CHECK:STDOUT:   %.loc20_27.7.payload = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !107
// CHECK:STDOUT:   %.loc20_27.8.Failure = getelementptr inbounds nuw i8, ptr %.loc20_27.7.payload, i64 0, !dbg !107
// CHECK:STDOUT:   %tuple.elem0.loc20.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc20_27.8.Failure, i64 0, !dbg !107
// CHECK:STDOUT:   %.loc20_27.9 = load i32, ptr %tuple.elem0.loc20.tuple.elem, align 4, !dbg !107
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %.loc20_27.9), !dbg !110
// CHECK:STDOUT:   ret void, !dbg !111
// CHECK:STDOUT:
// CHECK:STDOUT: match.done:                                       ; preds = %match.case.else.loc19
// CHECK:STDOUT:   call void @_CDiverge.Main.a9c369c80517c4e9(ptr %return), !dbg !113
// CHECK:STDOUT:   ret void, !dbg !116
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %e) #0 !dbg !118 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %e), !dbg !124
// CHECK:STDOUT:   ret void, !dbg !125
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f"(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %e) #0 !dbg !127 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.a4a224ad0e73390f(ptr %return, i32 %e), !dbg !133
// CHECK:STDOUT:   ret void, !dbg !134
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f"(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %self) #0 !dbg !136 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_27.3.discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !142
// CHECK:STDOUT:   %.loc19_27.4 = load i8, ptr %.loc19_27.3.discriminant, align 1, !dbg !142
// CHECK:STDOUT:   %.loc19_27.41 = trunc i8 %.loc19_27.4 to i1, !dbg !142
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc19 = icmp eq i1 false, %.loc19_27.41, !dbg !142
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc19, label %match.case.then.loc19, label %match.case.else.loc19, !dbg !142
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc19:                            ; preds = %entry
// CHECK:STDOUT:   %.loc19_27.7.payload = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !142
// CHECK:STDOUT:   %.loc19_27.8.Success = getelementptr inbounds nuw i8, ptr %.loc19_27.7.payload, i64 0, !dbg !142
// CHECK:STDOUT:   %tuple.elem0.loc19.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc19_27.8.Success, i64 0, !dbg !142
// CHECK:STDOUT:   %.loc19_27.9 = load i64, ptr %tuple.elem0.loc19.tuple.elem, align 8, !dbg !142
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.a4a224ad0e73390f(ptr %return, i64 %.loc19_27.9), !dbg !145
// CHECK:STDOUT:   ret void, !dbg !146
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc19:                            ; preds = %entry
// CHECK:STDOUT:   %.loc20_27.3.discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !147
// CHECK:STDOUT:   %.loc20_27.4 = load i8, ptr %.loc20_27.3.discriminant, align 1, !dbg !147
// CHECK:STDOUT:   %.loc20_27.42 = trunc i8 %.loc20_27.4 to i1, !dbg !147
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc20 = icmp eq i1 true, %.loc20_27.42, !dbg !147
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc20, label %match.case.then.loc20, label %match.done, !dbg !147
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc20:                            ; preds = %match.case.else.loc19
// CHECK:STDOUT:   %.loc20_27.7.payload = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !147
// CHECK:STDOUT:   %.loc20_27.8.Failure = getelementptr inbounds nuw i8, ptr %.loc20_27.7.payload, i64 0, !dbg !147
// CHECK:STDOUT:   %tuple.elem0.loc20.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc20_27.8.Failure, i64 0, !dbg !147
// CHECK:STDOUT:   %.loc20_27.9 = load i32, ptr %tuple.elem0.loc20.tuple.elem, align 4, !dbg !147
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.a4a224ad0e73390f(ptr %return, i32 %.loc20_27.9), !dbg !150
// CHECK:STDOUT:   ret void, !dbg !151
// CHECK:STDOUT:
// CHECK:STDOUT: match.done:                                       ; preds = %match.case.else.loc19
// CHECK:STDOUT:   call void @_CDiverge.Main.c67e0cf85097b68f(ptr %return), !dbg !153
// CHECK:STDOUT:   ret void, !dbg !154
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !157 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !159
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !159
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !159
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !160
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.43d.anon, i64 8, i1 false), !dbg !159
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Continue, align 4, !dbg !159
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Continue, i64 0, !dbg !160
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !160
// CHECK:STDOUT:   ret void, !dbg !159
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !162 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !164
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !164
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !164
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !164
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.d96.anon, i64 8, i1 false), !dbg !164
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !164
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Break, i64 0, !dbg !164
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !164
// CHECK:STDOUT:   ret void, !dbg !164
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDiverge.Main.a9c369c80517c4e9(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return) #0 !dbg !166 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDiverge.Main.a9c369c80517c4e9(ptr %return), !dbg !169
// CHECK:STDOUT:   ret void, !dbg !170
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i64 %_) #0 !dbg !171 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !173
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !173
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !173
// CHECK:STDOUT:   %tuple.init = insertvalue { i64 } poison, i64 %_, 0, !dbg !174
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @ControlFlow.val.41a.anon, i64 16, i1 false), !dbg !173
// CHECK:STDOUT:   store { i64 } %tuple.init, ptr %Continue, align 8, !dbg !173
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Continue, i64 0, !dbg !174
// CHECK:STDOUT:   store i64 %_, ptr %tuple.elem, align 8, !dbg !174
// CHECK:STDOUT:   ret void, !dbg !173
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %_) #0 !dbg !176 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !178
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !178
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !178
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !178
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @ControlFlow.val.305.anon, i64 16, i1 false), !dbg !178
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !178
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Break, i64 0, !dbg !178
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !178
// CHECK:STDOUT:   ret void, !dbg !178
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDiverge.Main.c67e0cf85097b68f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return) #0 !dbg !180 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDiverge.Main.c67e0cf85097b68f(ptr %return), !dbg !183
// CHECK:STDOUT:   ret void, !dbg !184
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSuccess.MyResult.Main.0f3e15a21cc8e963, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSuccess.MyResult.Main.a4a224ad0e73390f, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 8, 7, 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 0, 1, 2, 3, 7, 6, 5, 4 }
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
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!9, !7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!9, !8}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !{!9, !7, !8}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !16 = distinct !DISubprogram(name: "Open", linkageName: "_COpen.Main", scope: null, file: !4, line: 33, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !29)
// CHECK:STDOUT: !17 = !DILocalVariable(arg: 1, scope: !16, type: !7)
// CHECK:STDOUT: !21 = !DILocation(line: 34, column: 7, scope: !16)
// CHECK:STDOUT: !22 = !DILocation(line: 34, column: 6, scope: !16)
// CHECK:STDOUT: !24 = !DILocation(line: 34, column: 23, scope: !16)
// CHECK:STDOUT: !25 = !DILocation(line: 34, column: 16, scope: !16)
// CHECK:STDOUT: !27 = !DILocation(line: 35, column: 10, scope: !16)
// CHECK:STDOUT: !28 = !DILocation(line: 35, column: 3, scope: !16)
// CHECK:STDOUT: !29 = !{!17}
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "Wide", linkageName: "_CWide.Main", scope: null, file: !4, line: 38, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !42)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 1, scope: !30, type: !8)
// CHECK:STDOUT: !35 = !DILocation(line: 39, column: 7, scope: !30)
// CHECK:STDOUT: !36 = !DILocation(line: 39, column: 6, scope: !30)
// CHECK:STDOUT: !38 = !DILocation(line: 39, column: 23, scope: !30)
// CHECK:STDOUT: !39 = !DILocation(line: 39, column: 16, scope: !30)
// CHECK:STDOUT: !40 = !DILocation(line: 40, column: 10, scope: !30)
// CHECK:STDOUT: !41 = !DILocation(line: 40, column: 3, scope: !30)
// CHECK:STDOUT: !42 = !{!31}
// CHECK:STDOUT: !43 = distinct !DISubprogram(name: "Basic", linkageName: "_CBasic.Main", scope: null, file: !4, line: 43, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !57)
// CHECK:STDOUT: !44 = !DILocalVariable(arg: 1, scope: !43, type: !7)
// CHECK:STDOUT: !48 = !DILocation(line: 44, column: 3, scope: !43)
// CHECK:STDOUT: !50 = !DILocation(line: 44, column: 16, scope: !43)
// CHECK:STDOUT: !51 = !{!9, !9}
// CHECK:STDOUT: !52 = !DISubroutineType(types: !51)
// CHECK:STDOUT: !54 = !DILocation(line: 45, column: 37, scope: !43)
// CHECK:STDOUT: !55 = !DILocation(line: 45, column: 10, scope: !43)
// CHECK:STDOUT: !56 = !DILocation(line: 45, column: 3, scope: !43)
// CHECK:STDOUT: !57 = !{!44}
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "Both", linkageName: "_CBoth.Main", scope: null, file: !4, line: 48, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !77)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 1, scope: !58, type: !7)
// CHECK:STDOUT: !60 = !DILocalVariable(arg: 2, scope: !58, type: !8)
// CHECK:STDOUT: !65 = !DILocation(line: 49, column: 3, scope: !58)
// CHECK:STDOUT: !67 = !DILocation(line: 49, column: 16, scope: !58)
// CHECK:STDOUT: !69 = !DILocation(line: 50, column: 3, scope: !58)
// CHECK:STDOUT: !71 = !DILocation(line: 50, column: 16, scope: !58)
// CHECK:STDOUT: !73 = !DILocation(line: 51, column: 37, scope: !58)
// CHECK:STDOUT: !74 = !DILocation(line: 51, column: 42, scope: !58)
// CHECK:STDOUT: !75 = !DILocation(line: 51, column: 10, scope: !58)
// CHECK:STDOUT: !76 = !DILocation(line: 51, column: 3, scope: !58)
// CHECK:STDOUT: !77 = !{!59, !60}
// CHECK:STDOUT: !78 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.MyResult.Main.0f3e15a21cc8e963", scope: null, file: !4, line: 3, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !82)
// CHECK:STDOUT: !79 = !DILocalVariable(arg: 1, scope: !78, type: !7)
// CHECK:STDOUT: !80 = !DILocation(line: 3, column: 1, scope: !78)
// CHECK:STDOUT: !81 = !DILocation(line: 4, column: 16, scope: !78)
// CHECK:STDOUT: !82 = !{!79}
// CHECK:STDOUT: !83 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.MyResult.Main.0f3e15a21cc8e963", scope: null, file: !4, line: 3, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !86)
// CHECK:STDOUT: !84 = !DILocalVariable(arg: 1, scope: !83, type: !7)
// CHECK:STDOUT: !85 = !DILocation(line: 3, column: 1, scope: !83)
// CHECK:STDOUT: !86 = !{!84}
// CHECK:STDOUT: !87 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.MyResult.Main.a4a224ad0e73390f", scope: null, file: !4, line: 3, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !91)
// CHECK:STDOUT: !88 = !DILocalVariable(arg: 1, scope: !87, type: !8)
// CHECK:STDOUT: !89 = !DILocation(line: 3, column: 1, scope: !87)
// CHECK:STDOUT: !90 = !DILocation(line: 4, column: 16, scope: !87)
// CHECK:STDOUT: !91 = !{!88}
// CHECK:STDOUT: !92 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.MyResult.Main.a4a224ad0e73390f", scope: null, file: !4, line: 3, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !95)
// CHECK:STDOUT: !93 = !DILocalVariable(arg: 1, scope: !92, type: !7)
// CHECK:STDOUT: !94 = !DILocation(line: 3, column: 1, scope: !92)
// CHECK:STDOUT: !95 = !{!93}
// CHECK:STDOUT: !96 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", scope: null, file: !4, line: 17, type: !52, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !117)
// CHECK:STDOUT: !97 = !DILocalVariable(arg: 1, scope: !96, type: !9)
// CHECK:STDOUT: !102 = !DILocation(line: 19, column: 7, scope: !96)
// CHECK:STDOUT: !105 = !DILocation(line: 19, column: 39, scope: !96)
// CHECK:STDOUT: !106 = !DILocation(line: 19, column: 32, scope: !96)
// CHECK:STDOUT: !107 = !DILocation(line: 20, column: 7, scope: !96)
// CHECK:STDOUT: !110 = !DILocation(line: 20, column: 39, scope: !96)
// CHECK:STDOUT: !111 = !DILocation(line: 20, column: 32, scope: !96)
// CHECK:STDOUT: !113 = !DILocation(line: 28, column: 12, scope: !96)
// CHECK:STDOUT: !114 = !{!9}
// CHECK:STDOUT: !115 = !DISubroutineType(types: !114)
// CHECK:STDOUT: !116 = !DILocation(line: 28, column: 5, scope: !96)
// CHECK:STDOUT: !117 = !{!97}
// CHECK:STDOUT: !118 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", scope: null, file: !4, line: 30, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !126)
// CHECK:STDOUT: !119 = !DILocalVariable(arg: 1, scope: !118, type: !7)
// CHECK:STDOUT: !124 = !DILocation(line: 30, column: 39, scope: !118)
// CHECK:STDOUT: !125 = !DILocation(line: 30, column: 32, scope: !118)
// CHECK:STDOUT: !126 = !{!119}
// CHECK:STDOUT: !127 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f", scope: null, file: !4, line: 30, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !135)
// CHECK:STDOUT: !128 = !DILocalVariable(arg: 1, scope: !127, type: !7)
// CHECK:STDOUT: !133 = !DILocation(line: 30, column: 39, scope: !127)
// CHECK:STDOUT: !134 = !DILocation(line: 30, column: 32, scope: !127)
// CHECK:STDOUT: !135 = !{!128}
// CHECK:STDOUT: !136 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f", scope: null, file: !4, line: 17, type: !52, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !155)
// CHECK:STDOUT: !137 = !DILocalVariable(arg: 1, scope: !136, type: !9)
// CHECK:STDOUT: !142 = !DILocation(line: 19, column: 7, scope: !136)
// CHECK:STDOUT: !145 = !DILocation(line: 19, column: 39, scope: !136)
// CHECK:STDOUT: !146 = !DILocation(line: 19, column: 32, scope: !136)
// CHECK:STDOUT: !147 = !DILocation(line: 20, column: 7, scope: !136)
// CHECK:STDOUT: !150 = !DILocation(line: 20, column: 39, scope: !136)
// CHECK:STDOUT: !151 = !DILocation(line: 20, column: 32, scope: !136)
// CHECK:STDOUT: !153 = !DILocation(line: 28, column: 12, scope: !136)
// CHECK:STDOUT: !154 = !DILocation(line: 28, column: 5, scope: !136)
// CHECK:STDOUT: !155 = !{!137}
// CHECK:STDOUT: !156 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !157 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !156, line: 19, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !161)
// CHECK:STDOUT: !158 = !DILocalVariable(arg: 1, scope: !157, type: !7)
// CHECK:STDOUT: !159 = !DILocation(line: 19, column: 1, scope: !157)
// CHECK:STDOUT: !160 = !DILocation(line: 20, column: 21, scope: !157)
// CHECK:STDOUT: !161 = !{!158}
// CHECK:STDOUT: !162 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !156, line: 19, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !165)
// CHECK:STDOUT: !163 = !DILocalVariable(arg: 1, scope: !162, type: !7)
// CHECK:STDOUT: !164 = !DILocation(line: 19, column: 1, scope: !162)
// CHECK:STDOUT: !165 = !{!163}
// CHECK:STDOUT: !166 = distinct !DISubprogram(name: "Diverge", linkageName: "_CDiverge.Main.a9c369c80517c4e9", scope: null, file: !4, line: 13, type: !115, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !169 = !DILocation(line: 13, column: 45, scope: !166)
// CHECK:STDOUT: !170 = !DILocation(line: 13, column: 38, scope: !166)
// CHECK:STDOUT: !171 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.a4a224ad0e73390f", scope: null, file: !156, line: 19, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !175)
// CHECK:STDOUT: !172 = !DILocalVariable(arg: 1, scope: !171, type: !8)
// CHECK:STDOUT: !173 = !DILocation(line: 19, column: 1, scope: !171)
// CHECK:STDOUT: !174 = !DILocation(line: 20, column: 21, scope: !171)
// CHECK:STDOUT: !175 = !{!172}
// CHECK:STDOUT: !176 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.a4a224ad0e73390f", scope: null, file: !156, line: 19, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !179)
// CHECK:STDOUT: !177 = !DILocalVariable(arg: 1, scope: !176, type: !7)
// CHECK:STDOUT: !178 = !DILocation(line: 19, column: 1, scope: !176)
// CHECK:STDOUT: !179 = !{!177}
// CHECK:STDOUT: !180 = distinct !DISubprogram(name: "Diverge", linkageName: "_CDiverge.Main.c67e0cf85097b68f", scope: null, file: !4, line: 13, type: !115, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !183 = !DILocation(line: 13, column: 45, scope: !180)
// CHECK:STDOUT: !184 = !DILocation(line: 13, column: 38, scope: !180)
// CHECK:STDOUT:
