// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/operators/question_generic_final.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/operators/question_generic_final.carbon

// The W72a instantiated-THREADING lower golden (fork/w072/plan.md §3, W72a
// exit criteria): the generic `?` chain under the `final impl` spelling,
// monomorphized at a concrete argument. What this pins: the monomorphized
// continue value FLOWS — the first `?`'s continue value is the second
// `Step` call's argument, and the second's is the final `Success`
// construction's payload — falsified by a `Discard`-shaped dead value or
// absent flow. Contrast question_generic.carbon and
// question_generic_crossfile.carbon, whose continue values go through the
// deduced `Discard` sink (the non-final idiom's only spelling — the
// permanent negative pins). The destroy calls must stay the SAME as in the
// B2a golden (question_generic.carbon: on every path one of each temporary
// made so far, none that does work, no user `Destroy` impl on the propagation
// path) — nothing in the destroy path keys on finality.

// --- thread.carbon
library "[[@TEST_NAME]]";

choice MyResult(T: type, E: type) {
  Success(v: T),
  Failure(e: E)
}

// Returns a value of any type by never returning — the unreachable
// trailing-return helper for generic match-reconstruct bodies
// (fork/b1/plan.md §2.6, dated correction).
fn Diverge(generic T2: type) -> T2 { return Diverge(T2); }

// The doc's own `final` spelling (docs/design/error_handling.md sketches;
// fork/w072/plan.md §0.1 candidate (d)) — what licenses the `: T`
// bindings in `Chain` below.
final impl forall [T: type, E: type] MyResult(T, E) as Core.Try
    where .ContinueType = T and .BreakType = E {
  fn Branch(self) -> Core.ControlFlow(T, E) {
    match (self) {
      case .Success(v: T) => { return Core.ControlFlow(T, E).Continue(v); }
      case .Failure(e: E) => { return Core.ControlFlow(T, E).Break(e); }
    }
    // Unreachable-terminator idiom (fork/b1/plan.md §2.6).
    return Diverge(Core.ControlFlow(T, E));
  }
  fn FromBreak(e: E) -> Self { return MyResult(T, E).Failure(e); }
}

// A generic step: passes `x` through, or fails with the given tag.
fn Step[T: type](x: T, fail: bool, tag: i32) -> MyResult(T, i32) {
  if (fail) { return MyResult(T, i32).Failure(tag); }
  return MyResult(T, i32).Success(x);
}

// The threading chain: each step's input is the PREVIOUS step's threaded
// continue value bound `: T` — the shape the non-final idiom could not
// spell (W-072; the W72b runtime pair arbitrates the same shape with
// payload arithmetic).
fn Chain[T: type](x: T, failA: bool, failB: bool) -> MyResult(T, i32) {
  let a: T = Step(x, failA, 101)?;
  let b: T = Step(a, failB, 202)?;
  return MyResult(T, i32).Success(b);
}

// The concrete instantiation that lowers the specific's CFG: discriminant
// tests, payload accesses, the threaded value's flow into the second call
// and the `Success` construction, `FromBreak` calls and early `ret`s on the
// break edges.
fn Call(x: i32, failA: bool, failB: bool) -> MyResult(i32, i32) {
  return Chain(x, failA, failB);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'thread.carbon'
// CHECK:STDOUT: source_filename = "thread.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @MyResult.val.dec.loc3_35.7 = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @MyResult.val.8a4.loc3_35.7 = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @ControlFlow.val.43d.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.d96.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %x, i1 %failA, i1 %failB) #0 !dbg !11 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CChain.Main.55456748a8a2eb70(ptr %return, i32 %x, i1 %failA, i1 %failB), !dbg !23
// CHECK:STDOUT:   ret void, !dbg !24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CChain.Main.55456748a8a2eb70(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %x, i1 %failA, i1 %failB) #0 !dbg !26 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc40_32.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !37
// CHECK:STDOUT:   %.loc40_33.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !37
// CHECK:STDOUT:   %.loc41_32.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !50
// CHECK:STDOUT:   %.loc41_33.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !50
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc40_32.1.temp), !dbg !37
// CHECK:STDOUT:   call void @_CStep.Main.55456748a8a2eb70(ptr %.loc40_32.1.temp, i32 %x, i1 %failA, i32 101), !dbg !37
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc40_33.1.temp), !dbg !37
// CHECK:STDOUT:   call void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %.loc40_33.1.temp, ptr %.loc40_32.1.temp), !dbg !37
// CHECK:STDOUT:   %.loc40_33.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc40_33.1.temp, i64 0, !dbg !37
// CHECK:STDOUT:   %.loc40_33.6 = load i8, ptr %.loc40_33.5.discriminant, align 1, !dbg !37
// CHECK:STDOUT:   %.loc40_33.61 = trunc i8 %.loc40_33.6 to i1, !dbg !37
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc40 = icmp eq i1 true, %.loc40_33.61, !dbg !37
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc40, label %.loc40_33.1, label %.loc40_33.2, !dbg !37
// CHECK:STDOUT:
// CHECK:STDOUT: .loc40_33.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc40_33.9.payload = getelementptr inbounds nuw i8, ptr %.loc40_33.1.temp, i64 4, !dbg !37
// CHECK:STDOUT:   %.loc40_33.10.Break = getelementptr inbounds nuw i8, ptr %.loc40_33.9.payload, i64 0, !dbg !37
// CHECK:STDOUT:   %tuple.elem0.loc40_33.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc40_33.10.Break, i64 0, !dbg !37
// CHECK:STDOUT:   %.loc40_33.11 = load i32, ptr %tuple.elem0.loc40_33.1.tuple.elem, align 4, !dbg !37
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %.loc40_33.11), !dbg !37
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a5322383fe32c376(ptr %.loc40_33.1.temp), !dbg !37
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a1725781d7cd67be(ptr %.loc40_32.1.temp), !dbg !37
// CHECK:STDOUT:   ret void, !dbg !37
// CHECK:STDOUT:
// CHECK:STDOUT: .loc40_33.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc40_33.15.payload = getelementptr inbounds nuw i8, ptr %.loc40_33.1.temp, i64 4, !dbg !37
// CHECK:STDOUT:   %.loc40_33.16.Continue = getelementptr inbounds nuw i8, ptr %.loc40_33.15.payload, i64 0, !dbg !37
// CHECK:STDOUT:   %tuple.elem0.loc40_33.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc40_33.16.Continue, i64 0, !dbg !37
// CHECK:STDOUT:   %.loc40_33.17 = load i32, ptr %tuple.elem0.loc40_33.2.tuple.elem, align 4, !dbg !37
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc41_32.1.temp), !dbg !50
// CHECK:STDOUT:   call void @_CStep.Main.55456748a8a2eb70(ptr %.loc41_32.1.temp, i32 %.loc40_33.17, i1 %failB, i32 202), !dbg !50
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc41_33.1.temp), !dbg !50
// CHECK:STDOUT:   call void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %.loc41_33.1.temp, ptr %.loc41_32.1.temp), !dbg !50
// CHECK:STDOUT:   %.loc41_33.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc41_33.1.temp, i64 0, !dbg !50
// CHECK:STDOUT:   %.loc41_33.6 = load i8, ptr %.loc41_33.5.discriminant, align 1, !dbg !50
// CHECK:STDOUT:   %.loc41_33.62 = trunc i8 %.loc41_33.6 to i1, !dbg !50
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc41 = icmp eq i1 true, %.loc41_33.62, !dbg !50
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc41, label %.loc41_33.1, label %.loc41_33.2, !dbg !50
// CHECK:STDOUT:
// CHECK:STDOUT: .loc41_33.1:                                      ; preds = %.loc40_33.2
// CHECK:STDOUT:   %.loc41_33.9.payload = getelementptr inbounds nuw i8, ptr %.loc41_33.1.temp, i64 4, !dbg !50
// CHECK:STDOUT:   %.loc41_33.10.Break = getelementptr inbounds nuw i8, ptr %.loc41_33.9.payload, i64 0, !dbg !50
// CHECK:STDOUT:   %tuple.elem0.loc41_33.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc41_33.10.Break, i64 0, !dbg !50
// CHECK:STDOUT:   %.loc41_33.11 = load i32, ptr %tuple.elem0.loc41_33.1.tuple.elem, align 4, !dbg !50
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %.loc41_33.11), !dbg !50
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a5322383fe32c376(ptr %.loc41_33.1.temp), !dbg !50
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a1725781d7cd67be(ptr %.loc41_32.1.temp), !dbg !50
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a5322383fe32c376(ptr %.loc40_33.1.temp), !dbg !37
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a1725781d7cd67be(ptr %.loc40_32.1.temp), !dbg !37
// CHECK:STDOUT:   ret void, !dbg !50
// CHECK:STDOUT:
// CHECK:STDOUT: .loc41_33.2:                                      ; preds = %.loc40_33.2
// CHECK:STDOUT:   %.loc41_33.15.payload = getelementptr inbounds nuw i8, ptr %.loc41_33.1.temp, i64 4, !dbg !50
// CHECK:STDOUT:   %.loc41_33.16.Continue = getelementptr inbounds nuw i8, ptr %.loc41_33.15.payload, i64 0, !dbg !50
// CHECK:STDOUT:   %tuple.elem0.loc41_33.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc41_33.16.Continue, i64 0, !dbg !50
// CHECK:STDOUT:   %.loc41_33.17 = load i32, ptr %tuple.elem0.loc41_33.2.tuple.elem, align 4, !dbg !50
// CHECK:STDOUT:   call void @_CSuccess.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %.loc41_33.17), !dbg !54
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a5322383fe32c376(ptr %.loc41_33.1.temp), !dbg !50
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a1725781d7cd67be(ptr %.loc41_32.1.temp), !dbg !50
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a5322383fe32c376(ptr %.loc40_33.1.temp), !dbg !37
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a1725781d7cd67be(ptr %.loc40_32.1.temp), !dbg !37
// CHECK:STDOUT:   ret void, !dbg !55
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CStep.Main.55456748a8a2eb70(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %x, i1 %fail, i32 %tag) #0 !dbg !57 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   br i1 %fail, label %if.then, label %if.else, !dbg !67
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %tag), !dbg !69
// CHECK:STDOUT:   ret void, !dbg !70
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CSuccess.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %x), !dbg !72
// CHECK:STDOUT:   ret void, !dbg !73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %self) #0 !dbg !75 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_27.3.discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !81
// CHECK:STDOUT:   %.loc20_27.4 = load i8, ptr %.loc20_27.3.discriminant, align 1, !dbg !81
// CHECK:STDOUT:   %.loc20_27.41 = trunc i8 %.loc20_27.4 to i1, !dbg !81
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc20 = icmp eq i1 false, %.loc20_27.41, !dbg !81
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc20, label %match.case.then.loc20, label %match.case.else.loc20, !dbg !81
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc20:                            ; preds = %entry
// CHECK:STDOUT:   %.loc20_27.7.payload = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !81
// CHECK:STDOUT:   %.loc20_27.8.Success = getelementptr inbounds nuw i8, ptr %.loc20_27.7.payload, i64 0, !dbg !81
// CHECK:STDOUT:   %tuple.elem0.loc20.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc20_27.8.Success, i64 0, !dbg !81
// CHECK:STDOUT:   %.loc20_27.9 = load i32, ptr %tuple.elem0.loc20.tuple.elem, align 4, !dbg !81
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %.loc20_27.9), !dbg !84
// CHECK:STDOUT:   ret void, !dbg !85
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc20:                            ; preds = %entry
// CHECK:STDOUT:   %.loc21_27.3.discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !86
// CHECK:STDOUT:   %.loc21_27.4 = load i8, ptr %.loc21_27.3.discriminant, align 1, !dbg !86
// CHECK:STDOUT:   %.loc21_27.42 = trunc i8 %.loc21_27.4 to i1, !dbg !86
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc21 = icmp eq i1 true, %.loc21_27.42, !dbg !86
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc21, label %match.case.then.loc21, label %match.done, !dbg !86
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc21:                            ; preds = %match.case.else.loc20
// CHECK:STDOUT:   %.loc21_27.7.payload = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !86
// CHECK:STDOUT:   %.loc21_27.8.Failure = getelementptr inbounds nuw i8, ptr %.loc21_27.7.payload, i64 0, !dbg !86
// CHECK:STDOUT:   %tuple.elem0.loc21.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc21_27.8.Failure, i64 0, !dbg !86
// CHECK:STDOUT:   %.loc21_27.9 = load i32, ptr %tuple.elem0.loc21.tuple.elem, align 4, !dbg !86
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %.loc21_27.9), !dbg !89
// CHECK:STDOUT:   ret void, !dbg !90
// CHECK:STDOUT:
// CHECK:STDOUT: match.done:                                       ; preds = %match.case.else.loc20
// CHECK:STDOUT:   call void @_CDiverge.Main.a9c369c80517c4e9(ptr %return), !dbg !92
// CHECK:STDOUT:   ret void, !dbg !95
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %e) #0 !dbg !97 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %e), !dbg !103
// CHECK:STDOUT:   ret void, !dbg !104
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.a5322383fe32c376(ptr %t) #0 !dbg !107 {
// CHECK:STDOUT:   ret void, !dbg !112
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.a1725781d7cd67be(ptr %t) #0 !dbg !114 {
// CHECK:STDOUT:   ret void, !dbg !119
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.MyResult.Main.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !121 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_35.1.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !123
// CHECK:STDOUT:   %.loc3_35.4.payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !123
// CHECK:STDOUT:   %.loc3_35.5.Success = getelementptr inbounds nuw i8, ptr %.loc3_35.4.payload, i64 0, !dbg !123
// CHECK:STDOUT:   %.loc4_16.1.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !124
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @MyResult.val.dec.loc3_35.7, i64 8, i1 false), !dbg !123
// CHECK:STDOUT:   store { i32 } %.loc4_16.1.tuple.init, ptr %.loc3_35.5.Success, align 4, !dbg !123
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc3_35.5.Success, i64 0, !dbg !124
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !124
// CHECK:STDOUT:   ret void, !dbg !123
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !126 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_35.1.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !128
// CHECK:STDOUT:   %.loc3_35.4.payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !128
// CHECK:STDOUT:   %.loc3_35.5.Failure = getelementptr inbounds nuw i8, ptr %.loc3_35.4.payload, i64 0, !dbg !128
// CHECK:STDOUT:   %.loc6_1.1.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !128
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @MyResult.val.8a4.loc3_35.7, i64 8, i1 false), !dbg !128
// CHECK:STDOUT:   store { i32 } %.loc6_1.1.tuple.init, ptr %.loc3_35.5.Failure, align 4, !dbg !128
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc3_35.5.Failure, i64 0, !dbg !128
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !128
// CHECK:STDOUT:   ret void, !dbg !128
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !131 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !133
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !133
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !133
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !134
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.43d.anon, i64 8, i1 false), !dbg !133
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Continue, align 4, !dbg !133
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Continue, i64 0, !dbg !134
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !134
// CHECK:STDOUT:   ret void, !dbg !133
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !136 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !138
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !138
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !138
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !138
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.d96.anon, i64 8, i1 false), !dbg !138
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !138
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Break, i64 0, !dbg !138
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !138
// CHECK:STDOUT:   ret void, !dbg !138
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDiverge.Main.a9c369c80517c4e9(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return) #0 !dbg !140 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDiverge.Main.a9c369c80517c4e9(ptr %return), !dbg !143
// CHECK:STDOUT:   ret void, !dbg !144
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CStep.Main.55456748a8a2eb70, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.a5322383fe32c376, { 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.a1725781d7cd67be, { 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSuccess.MyResult.Main.0f3e15a21cc8e963, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CFailure.MyResult.Main.0f3e15a21cc8e963, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "thread.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{!8, !7, !8, !8}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !4, line: 49, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !25)
// CHECK:STDOUT: !12 = !DILocalVariable(arg: 1, scope: !11, type: !7)
// CHECK:STDOUT: !13 = !DILocalVariable(arg: 2, scope: !11, type: !8)
// CHECK:STDOUT: !14 = !DILocalVariable(arg: 3, scope: !11, type: !8)
// CHECK:STDOUT: !23 = !DILocation(line: 50, column: 10, scope: !11)
// CHECK:STDOUT: !24 = !DILocation(line: 50, column: 3, scope: !11)
// CHECK:STDOUT: !25 = !{!12, !13, !14}
// CHECK:STDOUT: !26 = distinct !DISubprogram(name: "Chain", linkageName: "_CChain.Main.55456748a8a2eb70", scope: null, file: !4, line: 39, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !56)
// CHECK:STDOUT: !27 = !DILocalVariable(arg: 1, scope: !26, type: !7)
// CHECK:STDOUT: !28 = !DILocalVariable(arg: 2, scope: !26, type: !8)
// CHECK:STDOUT: !29 = !DILocalVariable(arg: 3, scope: !26, type: !8)
// CHECK:STDOUT: !37 = !DILocation(line: 40, column: 14, scope: !26)
// CHECK:STDOUT: !38 = !{!8, !7, !8, !7}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !40 = !{!8, !8}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !42 = !{!8, !7}
// CHECK:STDOUT: !43 = !DISubroutineType(types: !42)
// CHECK:STDOUT: !44 = !{null, !8}
// CHECK:STDOUT: !45 = !DISubroutineType(types: !44)
// CHECK:STDOUT: !50 = !DILocation(line: 41, column: 14, scope: !26)
// CHECK:STDOUT: !54 = !DILocation(line: 42, column: 10, scope: !26)
// CHECK:STDOUT: !55 = !DILocation(line: 42, column: 3, scope: !26)
// CHECK:STDOUT: !56 = !{!27, !28, !29}
// CHECK:STDOUT: !57 = distinct !DISubprogram(name: "Step", linkageName: "_CStep.Main.55456748a8a2eb70", scope: null, file: !4, line: 30, type: !39, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !74)
// CHECK:STDOUT: !58 = !DILocalVariable(arg: 1, scope: !57, type: !7)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 2, scope: !57, type: !8)
// CHECK:STDOUT: !60 = !DILocalVariable(arg: 3, scope: !57, type: !7)
// CHECK:STDOUT: !67 = !DILocation(line: 31, column: 6, scope: !57)
// CHECK:STDOUT: !69 = !DILocation(line: 31, column: 22, scope: !57)
// CHECK:STDOUT: !70 = !DILocation(line: 31, column: 15, scope: !57)
// CHECK:STDOUT: !72 = !DILocation(line: 32, column: 10, scope: !57)
// CHECK:STDOUT: !73 = !DILocation(line: 32, column: 3, scope: !57)
// CHECK:STDOUT: !74 = !{!58, !59, !60}
// CHECK:STDOUT: !75 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", scope: null, file: !4, line: 18, type: !41, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !96)
// CHECK:STDOUT: !76 = !DILocalVariable(arg: 1, scope: !75, type: !8)
// CHECK:STDOUT: !81 = !DILocation(line: 20, column: 7, scope: !75)
// CHECK:STDOUT: !84 = !DILocation(line: 20, column: 39, scope: !75)
// CHECK:STDOUT: !85 = !DILocation(line: 20, column: 32, scope: !75)
// CHECK:STDOUT: !86 = !DILocation(line: 21, column: 7, scope: !75)
// CHECK:STDOUT: !89 = !DILocation(line: 21, column: 39, scope: !75)
// CHECK:STDOUT: !90 = !DILocation(line: 21, column: 32, scope: !75)
// CHECK:STDOUT: !92 = !DILocation(line: 24, column: 12, scope: !75)
// CHECK:STDOUT: !93 = !{!8}
// CHECK:STDOUT: !94 = !DISubroutineType(types: !93)
// CHECK:STDOUT: !95 = !DILocation(line: 24, column: 5, scope: !75)
// CHECK:STDOUT: !96 = !{!76}
// CHECK:STDOUT: !97 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", scope: null, file: !4, line: 26, type: !43, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !105)
// CHECK:STDOUT: !98 = !DILocalVariable(arg: 1, scope: !97, type: !7)
// CHECK:STDOUT: !103 = !DILocation(line: 26, column: 39, scope: !97)
// CHECK:STDOUT: !104 = !DILocation(line: 26, column: 32, scope: !97)
// CHECK:STDOUT: !105 = !{!98}
// CHECK:STDOUT: !106 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !107 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.a5322383fe32c376", scope: null, file: !106, line: 32, type: !45, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !113)
// CHECK:STDOUT: !108 = !DILocalVariable(arg: 1, scope: !107, type: !8)
// CHECK:STDOUT: !112 = !DILocation(line: 32, column: 1, scope: !107)
// CHECK:STDOUT: !113 = !{!108}
// CHECK:STDOUT: !114 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.a1725781d7cd67be", scope: null, file: !106, line: 32, type: !45, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !120)
// CHECK:STDOUT: !115 = !DILocalVariable(arg: 1, scope: !114, type: !8)
// CHECK:STDOUT: !119 = !DILocation(line: 32, column: 1, scope: !114)
// CHECK:STDOUT: !120 = !{!115}
// CHECK:STDOUT: !121 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.MyResult.Main.0f3e15a21cc8e963", scope: null, file: !4, line: 3, type: !43, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !125)
// CHECK:STDOUT: !122 = !DILocalVariable(arg: 1, scope: !121, type: !7)
// CHECK:STDOUT: !123 = !DILocation(line: 3, column: 1, scope: !121)
// CHECK:STDOUT: !124 = !DILocation(line: 4, column: 16, scope: !121)
// CHECK:STDOUT: !125 = !{!122}
// CHECK:STDOUT: !126 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.MyResult.Main.0f3e15a21cc8e963", scope: null, file: !4, line: 3, type: !43, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !129)
// CHECK:STDOUT: !127 = !DILocalVariable(arg: 1, scope: !126, type: !7)
// CHECK:STDOUT: !128 = !DILocation(line: 3, column: 1, scope: !126)
// CHECK:STDOUT: !129 = !{!127}
// CHECK:STDOUT: !130 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !131 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !130, line: 19, type: !43, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !135)
// CHECK:STDOUT: !132 = !DILocalVariable(arg: 1, scope: !131, type: !7)
// CHECK:STDOUT: !133 = !DILocation(line: 19, column: 1, scope: !131)
// CHECK:STDOUT: !134 = !DILocation(line: 20, column: 21, scope: !131)
// CHECK:STDOUT: !135 = !{!132}
// CHECK:STDOUT: !136 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !130, line: 19, type: !43, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !139)
// CHECK:STDOUT: !137 = !DILocalVariable(arg: 1, scope: !136, type: !7)
// CHECK:STDOUT: !138 = !DILocation(line: 19, column: 1, scope: !136)
// CHECK:STDOUT: !139 = !{!137}
// CHECK:STDOUT: !140 = distinct !DISubprogram(name: "Diverge", linkageName: "_CDiverge.Main.a9c369c80517c4e9", scope: null, file: !4, line: 11, type: !94, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !143 = !DILocation(line: 11, column: 45, scope: !140)
// CHECK:STDOUT: !144 = !DILocation(line: 11, column: 38, scope: !140)
// CHECK:STDOUT:
