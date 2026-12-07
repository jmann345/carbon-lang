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
// permanent negative pins). The destroy-call shape must stay the SAME
// no-op shape as the B2a baseline (question_generic.carbon's falsification
// triad: no non-empty destroy body, no user `Destroy` impl on the
// propagation path, no absent destroy call where the baseline has one) —
// nothing in the destroy path keys on finality (plan §2.2, risk R-4).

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
// CHECK:STDOUT:
// CHECK:STDOUT: @MyResult.val.dec.loc3_35.7 = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @MyResult.val.8a4.loc3_35.7 = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @ControlFlow.val.43d.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.d96.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %x, i1 %failA, i1 %failB) #0 !dbg !13 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CChain.Main.55456748a8a2eb70(ptr %return, i32 %x, i1 %failA, i1 %failB), !dbg !25
// CHECK:STDOUT:   ret void, !dbg !26
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.294984b7f996c3ff:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !28 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !30
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !30
// CHECK:STDOUT:   ret void, !dbg !30
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.fbfec9237e340416:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !34 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !36
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e33fb34f447ca54e:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !38 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc40_33.1.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !40
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.81569afdc15c6da4(ptr %.loc40_33.1.payload), !dbg !40
// CHECK:STDOUT:   %.loc40_33.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !40
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc40_33.4.discriminant), !dbg !40
// CHECK:STDOUT:   ret void, !dbg !40
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.dfcd38aebaea6da4:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !44 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.145e0df2f214d23b:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6bcdea630c5254f8:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !52 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc40_32.1.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !54
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c8da2a201dae71df(ptr %.loc40_32.1.payload), !dbg !54
// CHECK:STDOUT:   %.loc40_32.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !54
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc40_32.4.discriminant), !dbg !54
// CHECK:STDOUT:   ret void, !dbg !54
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.0b0ec726befdeb0c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !56 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !58
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CChain.Main.55456748a8a2eb70(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %x, i1 %failA, i1 %failB) #0 !dbg !60 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc40_32.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !71
// CHECK:STDOUT:   %.loc40_33.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !71
// CHECK:STDOUT:   %.loc41_32.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !82
// CHECK:STDOUT:   %.loc41_33.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !82
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc40_32.1.temp), !dbg !71
// CHECK:STDOUT:   call void @_CStep.Main.55456748a8a2eb70(ptr %.loc40_32.1.temp, i32 %x, i1 %failA, i32 101), !dbg !71
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc40_33.1.temp), !dbg !71
// CHECK:STDOUT:   call void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %.loc40_33.1.temp, ptr %.loc40_32.1.temp), !dbg !71
// CHECK:STDOUT:   %.loc40_33.5.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc40_33.1.temp, i32 0, i32 0, !dbg !71
// CHECK:STDOUT:   %.loc40_33.6 = load i8, ptr %.loc40_33.5.discriminant, align 1, !dbg !71
// CHECK:STDOUT:   %.loc40_33.61 = trunc i8 %.loc40_33.6 to i1, !dbg !71
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc40 = icmp eq i1 true, %.loc40_33.61, !dbg !71
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc40, label %.loc40_33.1, label %.loc40_33.2, !dbg !71
// CHECK:STDOUT:
// CHECK:STDOUT: .loc40_33.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc40_33.9.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc40_33.1.temp, i32 0, i32 1, !dbg !71
// CHECK:STDOUT:   %.loc40_33.10.Break = getelementptr inbounds nuw [4 x i8], ptr %.loc40_33.9.payload, i32 0, i32 0, !dbg !71
// CHECK:STDOUT:   %tuple.elem0.loc40_33.1.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc40_33.10.Break, i32 0, i32 0, !dbg !71
// CHECK:STDOUT:   %.loc40_33.11 = load i32, ptr %tuple.elem0.loc40_33.1.tuple.elem, align 4, !dbg !71
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %.loc40_33.11), !dbg !71
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %.loc40_33.1.temp), !dbg !71
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bd07fc1221d5d5aa(ptr %.loc40_32.1.temp), !dbg !71
// CHECK:STDOUT:   ret void, !dbg !71
// CHECK:STDOUT:
// CHECK:STDOUT: .loc40_33.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc40_33.15.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc40_33.1.temp, i32 0, i32 1, !dbg !71
// CHECK:STDOUT:   %.loc40_33.16.Continue = getelementptr inbounds nuw [4 x i8], ptr %.loc40_33.15.payload, i32 0, i32 0, !dbg !71
// CHECK:STDOUT:   %tuple.elem0.loc40_33.2.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc40_33.16.Continue, i32 0, i32 0, !dbg !71
// CHECK:STDOUT:   %.loc40_33.17 = load i32, ptr %tuple.elem0.loc40_33.2.tuple.elem, align 4, !dbg !71
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc41_32.1.temp), !dbg !82
// CHECK:STDOUT:   call void @_CStep.Main.55456748a8a2eb70(ptr %.loc41_32.1.temp, i32 %.loc40_33.17, i1 %failB, i32 202), !dbg !82
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc41_33.1.temp), !dbg !82
// CHECK:STDOUT:   call void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %.loc41_33.1.temp, ptr %.loc41_32.1.temp), !dbg !82
// CHECK:STDOUT:   %.loc41_33.5.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc41_33.1.temp, i32 0, i32 0, !dbg !82
// CHECK:STDOUT:   %.loc41_33.6 = load i8, ptr %.loc41_33.5.discriminant, align 1, !dbg !82
// CHECK:STDOUT:   %.loc41_33.62 = trunc i8 %.loc41_33.6 to i1, !dbg !82
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc41 = icmp eq i1 true, %.loc41_33.62, !dbg !82
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc41, label %.loc41_33.1, label %.loc41_33.2, !dbg !82
// CHECK:STDOUT:
// CHECK:STDOUT: .loc41_33.1:                                      ; preds = %.loc40_33.2
// CHECK:STDOUT:   %.loc41_33.9.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc41_33.1.temp, i32 0, i32 1, !dbg !82
// CHECK:STDOUT:   %.loc41_33.10.Break = getelementptr inbounds nuw [4 x i8], ptr %.loc41_33.9.payload, i32 0, i32 0, !dbg !82
// CHECK:STDOUT:   %tuple.elem0.loc41_33.1.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc41_33.10.Break, i32 0, i32 0, !dbg !82
// CHECK:STDOUT:   %.loc41_33.11 = load i32, ptr %tuple.elem0.loc41_33.1.tuple.elem, align 4, !dbg !82
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %.loc41_33.11), !dbg !82
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %.loc41_33.1.temp), !dbg !82
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bd07fc1221d5d5aa(ptr %.loc41_32.1.temp), !dbg !82
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %.loc40_33.1.temp), !dbg !71
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bd07fc1221d5d5aa(ptr %.loc40_32.1.temp), !dbg !71
// CHECK:STDOUT:   ret void, !dbg !82
// CHECK:STDOUT:
// CHECK:STDOUT: .loc41_33.2:                                      ; preds = %.loc40_33.2
// CHECK:STDOUT:   %.loc41_33.15.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc41_33.1.temp, i32 0, i32 1, !dbg !82
// CHECK:STDOUT:   %.loc41_33.16.Continue = getelementptr inbounds nuw [4 x i8], ptr %.loc41_33.15.payload, i32 0, i32 0, !dbg !82
// CHECK:STDOUT:   %tuple.elem0.loc41_33.2.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc41_33.16.Continue, i32 0, i32 0, !dbg !82
// CHECK:STDOUT:   %.loc41_33.17 = load i32, ptr %tuple.elem0.loc41_33.2.tuple.elem, align 4, !dbg !82
// CHECK:STDOUT:   call void @_CSuccess.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %.loc41_33.17), !dbg !86
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %.loc41_33.1.temp), !dbg !82
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bd07fc1221d5d5aa(ptr %.loc41_32.1.temp), !dbg !82
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %.loc40_33.1.temp), !dbg !71
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bd07fc1221d5d5aa(ptr %.loc40_32.1.temp), !dbg !71
// CHECK:STDOUT:   ret void, !dbg !87
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !90 {
// CHECK:STDOUT:   ret void, !dbg !95
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.81569afdc15c6da4(ptr %t) #0 !dbg !97 {
// CHECK:STDOUT:   call void @"_COp.fbfec9237e340416:core.SubobjectDestroy.Core"(ptr %t), !dbg !101
// CHECK:STDOUT:   ret void, !dbg !102
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.32da17a238977846(ptr %t) #0 !dbg !104 {
// CHECK:STDOUT:   ret void, !dbg !109
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.c8da2a201dae71df(ptr %t) #0 !dbg !111 {
// CHECK:STDOUT:   call void @"_COp.145e0df2f214d23b:core.SubobjectDestroy.Core"(ptr %t), !dbg !115
// CHECK:STDOUT:   ret void, !dbg !116
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CStep.Main.55456748a8a2eb70(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %x, i1 %fail, i32 %tag) #0 !dbg !118 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   br i1 %fail, label %if.then, label %if.else, !dbg !128
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %tag), !dbg !130
// CHECK:STDOUT:   ret void, !dbg !131
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CSuccess.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %x), !dbg !133
// CHECK:STDOUT:   ret void, !dbg !134
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %self) #0 !dbg !136 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_27.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !142
// CHECK:STDOUT:   %.loc20_27.4 = load i8, ptr %.loc20_27.3.discriminant, align 1, !dbg !142
// CHECK:STDOUT:   %.loc20_27.41 = trunc i8 %.loc20_27.4 to i1, !dbg !142
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc20 = icmp eq i1 false, %.loc20_27.41, !dbg !142
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc20, label %match.case.then.loc20, label %match.case.else.loc20, !dbg !142
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc20:                            ; preds = %entry
// CHECK:STDOUT:   %.loc20_27.7.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !142
// CHECK:STDOUT:   %.loc20_27.8.Success = getelementptr inbounds nuw [4 x i8], ptr %.loc20_27.7.payload, i32 0, i32 0, !dbg !142
// CHECK:STDOUT:   %tuple.elem0.loc20.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc20_27.8.Success, i32 0, i32 0, !dbg !142
// CHECK:STDOUT:   %.loc20_27.9 = load i32, ptr %tuple.elem0.loc20.tuple.elem, align 4, !dbg !142
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %.loc20_27.9), !dbg !145
// CHECK:STDOUT:   ret void, !dbg !146
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc20:                            ; preds = %entry
// CHECK:STDOUT:   %.loc21_27.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !147
// CHECK:STDOUT:   %.loc21_27.4 = load i8, ptr %.loc21_27.3.discriminant, align 1, !dbg !147
// CHECK:STDOUT:   %.loc21_27.42 = trunc i8 %.loc21_27.4 to i1, !dbg !147
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc21 = icmp eq i1 true, %.loc21_27.42, !dbg !147
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc21, label %match.case.then.loc21, label %match.done, !dbg !147
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc21:                            ; preds = %match.case.else.loc20
// CHECK:STDOUT:   %.loc21_27.7.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !147
// CHECK:STDOUT:   %.loc21_27.8.Failure = getelementptr inbounds nuw [4 x i8], ptr %.loc21_27.7.payload, i32 0, i32 0, !dbg !147
// CHECK:STDOUT:   %tuple.elem0.loc21.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc21_27.8.Failure, i32 0, i32 0, !dbg !147
// CHECK:STDOUT:   %.loc21_27.9 = load i32, ptr %tuple.elem0.loc21.tuple.elem, align 4, !dbg !147
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %.loc21_27.9), !dbg !150
// CHECK:STDOUT:   ret void, !dbg !151
// CHECK:STDOUT:
// CHECK:STDOUT: match.done:                                       ; preds = %match.case.else.loc20
// CHECK:STDOUT:   call void @_CDiverge.Main.a9c369c80517c4e9(ptr %return), !dbg !153
// CHECK:STDOUT:   ret void, !dbg !156
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %e) #0 !dbg !158 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %e), !dbg !164
// CHECK:STDOUT:   ret void, !dbg !165
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %t) #0 !dbg !167 {
// CHECK:STDOUT:   call void @"_COp.dfcd38aebaea6da4:core.SubobjectDestroy.Core"(ptr %t), !dbg !171
// CHECK:STDOUT:   ret void, !dbg !172
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.bd07fc1221d5d5aa(ptr %t) #0 !dbg !174 {
// CHECK:STDOUT:   call void @"_COp.0b0ec726befdeb0c:core.SubobjectDestroy.Core"(ptr %t), !dbg !178
// CHECK:STDOUT:   ret void, !dbg !179
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.MyResult.Main.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !181 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_35.1.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !183
// CHECK:STDOUT:   %.loc3_35.4.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !183
// CHECK:STDOUT:   %.loc3_35.5.Success = getelementptr inbounds nuw [4 x i8], ptr %.loc3_35.4.payload, i32 0, i32 0, !dbg !183
// CHECK:STDOUT:   %.loc4_16.1.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !184
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @MyResult.val.dec.loc3_35.7, i64 8, i1 false), !dbg !183
// CHECK:STDOUT:   store { i32 } %.loc4_16.1.tuple.init, ptr %.loc3_35.5.Success, align 4, !dbg !183
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc3_35.5.Success, i32 0, i32 0, !dbg !184
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !184
// CHECK:STDOUT:   ret void, !dbg !183
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !186 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_35.1.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !188
// CHECK:STDOUT:   %.loc3_35.4.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !188
// CHECK:STDOUT:   %.loc3_35.5.Failure = getelementptr inbounds nuw [4 x i8], ptr %.loc3_35.4.payload, i32 0, i32 0, !dbg !188
// CHECK:STDOUT:   %.loc6_1.1.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !188
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @MyResult.val.8a4.loc3_35.7, i64 8, i1 false), !dbg !188
// CHECK:STDOUT:   store { i32 } %.loc6_1.1.tuple.init, ptr %.loc3_35.5.Failure, align 4, !dbg !188
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc3_35.5.Failure, i32 0, i32 0, !dbg !188
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !188
// CHECK:STDOUT:   ret void, !dbg !188
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !191 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !193
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !193
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !193
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !194
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.43d.anon, i64 8, i1 false), !dbg !193
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Continue, align 4, !dbg !193
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Continue, i32 0, i32 0, !dbg !194
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !194
// CHECK:STDOUT:   ret void, !dbg !193
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !196 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !198
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !198
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !198
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !198
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.d96.anon, i64 8, i1 false), !dbg !198
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !198
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Break, i32 0, i32 0, !dbg !198
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !198
// CHECK:STDOUT:   ret void, !dbg !198
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDiverge.Main.a9c369c80517c4e9(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return) #0 !dbg !200 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDiverge.Main.a9c369c80517c4e9(ptr %return), !dbg !203
// CHECK:STDOUT:   ret void, !dbg !204
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.32da17a238977846, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CStep.Main.55456748a8a2eb70, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.6bbbd78cfb4d91d7, { 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.bd07fc1221d5d5aa, { 4, 3, 2, 1, 0 }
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
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 1, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{!8, !7, !8, !8}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = !{null, !8}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !4, line: 49, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !27)
// CHECK:STDOUT: !14 = !DILocalVariable(arg: 1, scope: !13, type: !7)
// CHECK:STDOUT: !15 = !DILocalVariable(arg: 2, scope: !13, type: !8)
// CHECK:STDOUT: !16 = !DILocalVariable(arg: 3, scope: !13, type: !8)
// CHECK:STDOUT: !25 = !DILocation(line: 50, column: 10, scope: !13)
// CHECK:STDOUT: !26 = !DILocation(line: 50, column: 3, scope: !13)
// CHECK:STDOUT: !27 = !{!14, !15, !16}
// CHECK:STDOUT: !28 = distinct !DISubprogram(name: "Op", linkageName: "_COp.294984b7f996c3ff:core.SubobjectDestroy.Core", scope: null, file: !4, line: 40, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !33)
// CHECK:STDOUT: !29 = !DILocalVariable(arg: 1, scope: !28, type: !8)
// CHECK:STDOUT: !30 = !DILocation(line: 40, column: 14, scope: !28)
// CHECK:STDOUT: !31 = !{null, !7}
// CHECK:STDOUT: !32 = !DISubroutineType(types: !31)
// CHECK:STDOUT: !33 = !{!29}
// CHECK:STDOUT: !34 = distinct !DISubprogram(name: "Op", linkageName: "_COp.fbfec9237e340416:core.SubobjectDestroy.Core", scope: null, file: !4, line: 40, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !37)
// CHECK:STDOUT: !35 = !DILocalVariable(arg: 1, scope: !34, type: !8)
// CHECK:STDOUT: !36 = !DILocation(line: 40, column: 14, scope: !34)
// CHECK:STDOUT: !37 = !{!35}
// CHECK:STDOUT: !38 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e33fb34f447ca54e:core.SubobjectDestroy.Core", scope: null, file: !4, line: 40, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !43)
// CHECK:STDOUT: !39 = !DILocalVariable(arg: 1, scope: !38, type: !8)
// CHECK:STDOUT: !40 = !DILocation(line: 40, column: 14, scope: !38)
// CHECK:STDOUT: !41 = !{null, !6}
// CHECK:STDOUT: !42 = !DISubroutineType(types: !41)
// CHECK:STDOUT: !43 = !{!39}
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "Op", linkageName: "_COp.dfcd38aebaea6da4:core.SubobjectDestroy.Core", scope: null, file: !4, line: 40, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !47)
// CHECK:STDOUT: !45 = !DILocalVariable(arg: 1, scope: !44, type: !8)
// CHECK:STDOUT: !46 = !DILocation(line: 40, column: 14, scope: !44)
// CHECK:STDOUT: !47 = !{!45}
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "Op", linkageName: "_COp.145e0df2f214d23b:core.SubobjectDestroy.Core", scope: null, file: !4, line: 40, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !51)
// CHECK:STDOUT: !49 = !DILocalVariable(arg: 1, scope: !48, type: !8)
// CHECK:STDOUT: !50 = !DILocation(line: 40, column: 14, scope: !48)
// CHECK:STDOUT: !51 = !{!49}
// CHECK:STDOUT: !52 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6bcdea630c5254f8:core.SubobjectDestroy.Core", scope: null, file: !4, line: 40, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !55)
// CHECK:STDOUT: !53 = !DILocalVariable(arg: 1, scope: !52, type: !8)
// CHECK:STDOUT: !54 = !DILocation(line: 40, column: 14, scope: !52)
// CHECK:STDOUT: !55 = !{!53}
// CHECK:STDOUT: !56 = distinct !DISubprogram(name: "Op", linkageName: "_COp.0b0ec726befdeb0c:core.SubobjectDestroy.Core", scope: null, file: !4, line: 40, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !59)
// CHECK:STDOUT: !57 = !DILocalVariable(arg: 1, scope: !56, type: !8)
// CHECK:STDOUT: !58 = !DILocation(line: 40, column: 14, scope: !56)
// CHECK:STDOUT: !59 = !{!57}
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "Chain", linkageName: "_CChain.Main.55456748a8a2eb70", scope: null, file: !4, line: 39, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !88)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !7)
// CHECK:STDOUT: !62 = !DILocalVariable(arg: 2, scope: !60, type: !8)
// CHECK:STDOUT: !63 = !DILocalVariable(arg: 3, scope: !60, type: !8)
// CHECK:STDOUT: !71 = !DILocation(line: 40, column: 14, scope: !60)
// CHECK:STDOUT: !72 = !{!8, !7, !8, !7}
// CHECK:STDOUT: !73 = !DISubroutineType(types: !72)
// CHECK:STDOUT: !74 = !{!8, !8}
// CHECK:STDOUT: !75 = !DISubroutineType(types: !74)
// CHECK:STDOUT: !76 = !{!8, !7}
// CHECK:STDOUT: !77 = !DISubroutineType(types: !76)
// CHECK:STDOUT: !82 = !DILocation(line: 41, column: 14, scope: !60)
// CHECK:STDOUT: !86 = !DILocation(line: 42, column: 10, scope: !60)
// CHECK:STDOUT: !87 = !DILocation(line: 42, column: 3, scope: !60)
// CHECK:STDOUT: !88 = !{!61, !62, !63}
// CHECK:STDOUT: !89 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !90 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !89, line: 36, type: !32, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !96)
// CHECK:STDOUT: !91 = !DILocalVariable(arg: 1, scope: !90, type: !7)
// CHECK:STDOUT: !95 = !DILocation(line: 36, column: 1, scope: !90)
// CHECK:STDOUT: !96 = !{!91}
// CHECK:STDOUT: !97 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.81569afdc15c6da4", scope: null, file: !89, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !103)
// CHECK:STDOUT: !98 = !DILocalVariable(arg: 1, scope: !97, type: !8)
// CHECK:STDOUT: !101 = !DILocation(line: 38, column: 5, scope: !97)
// CHECK:STDOUT: !102 = !DILocation(line: 36, column: 1, scope: !97)
// CHECK:STDOUT: !103 = !{!98}
// CHECK:STDOUT: !104 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.32da17a238977846", scope: null, file: !89, line: 36, type: !42, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !110)
// CHECK:STDOUT: !105 = !DILocalVariable(arg: 1, scope: !104, type: !6)
// CHECK:STDOUT: !109 = !DILocation(line: 36, column: 1, scope: !104)
// CHECK:STDOUT: !110 = !{!105}
// CHECK:STDOUT: !111 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.c8da2a201dae71df", scope: null, file: !89, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !117)
// CHECK:STDOUT: !112 = !DILocalVariable(arg: 1, scope: !111, type: !8)
// CHECK:STDOUT: !115 = !DILocation(line: 38, column: 5, scope: !111)
// CHECK:STDOUT: !116 = !DILocation(line: 36, column: 1, scope: !111)
// CHECK:STDOUT: !117 = !{!112}
// CHECK:STDOUT: !118 = distinct !DISubprogram(name: "Step", linkageName: "_CStep.Main.55456748a8a2eb70", scope: null, file: !4, line: 30, type: !73, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !135)
// CHECK:STDOUT: !119 = !DILocalVariable(arg: 1, scope: !118, type: !7)
// CHECK:STDOUT: !120 = !DILocalVariable(arg: 2, scope: !118, type: !8)
// CHECK:STDOUT: !121 = !DILocalVariable(arg: 3, scope: !118, type: !7)
// CHECK:STDOUT: !128 = !DILocation(line: 31, column: 6, scope: !118)
// CHECK:STDOUT: !130 = !DILocation(line: 31, column: 22, scope: !118)
// CHECK:STDOUT: !131 = !DILocation(line: 31, column: 15, scope: !118)
// CHECK:STDOUT: !133 = !DILocation(line: 32, column: 10, scope: !118)
// CHECK:STDOUT: !134 = !DILocation(line: 32, column: 3, scope: !118)
// CHECK:STDOUT: !135 = !{!119, !120, !121}
// CHECK:STDOUT: !136 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", scope: null, file: !4, line: 18, type: !75, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !157)
// CHECK:STDOUT: !137 = !DILocalVariable(arg: 1, scope: !136, type: !8)
// CHECK:STDOUT: !142 = !DILocation(line: 20, column: 7, scope: !136)
// CHECK:STDOUT: !145 = !DILocation(line: 20, column: 39, scope: !136)
// CHECK:STDOUT: !146 = !DILocation(line: 20, column: 32, scope: !136)
// CHECK:STDOUT: !147 = !DILocation(line: 21, column: 7, scope: !136)
// CHECK:STDOUT: !150 = !DILocation(line: 21, column: 39, scope: !136)
// CHECK:STDOUT: !151 = !DILocation(line: 21, column: 32, scope: !136)
// CHECK:STDOUT: !153 = !DILocation(line: 24, column: 12, scope: !136)
// CHECK:STDOUT: !154 = !{!8}
// CHECK:STDOUT: !155 = !DISubroutineType(types: !154)
// CHECK:STDOUT: !156 = !DILocation(line: 24, column: 5, scope: !136)
// CHECK:STDOUT: !157 = !{!137}
// CHECK:STDOUT: !158 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", scope: null, file: !4, line: 26, type: !77, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !166)
// CHECK:STDOUT: !159 = !DILocalVariable(arg: 1, scope: !158, type: !7)
// CHECK:STDOUT: !164 = !DILocation(line: 26, column: 39, scope: !158)
// CHECK:STDOUT: !165 = !DILocation(line: 26, column: 32, scope: !158)
// CHECK:STDOUT: !166 = !{!159}
// CHECK:STDOUT: !167 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.6bbbd78cfb4d91d7", scope: null, file: !89, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !173)
// CHECK:STDOUT: !168 = !DILocalVariable(arg: 1, scope: !167, type: !8)
// CHECK:STDOUT: !171 = !DILocation(line: 38, column: 5, scope: !167)
// CHECK:STDOUT: !172 = !DILocation(line: 36, column: 1, scope: !167)
// CHECK:STDOUT: !173 = !{!168}
// CHECK:STDOUT: !174 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.bd07fc1221d5d5aa", scope: null, file: !89, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !180)
// CHECK:STDOUT: !175 = !DILocalVariable(arg: 1, scope: !174, type: !8)
// CHECK:STDOUT: !178 = !DILocation(line: 38, column: 5, scope: !174)
// CHECK:STDOUT: !179 = !DILocation(line: 36, column: 1, scope: !174)
// CHECK:STDOUT: !180 = !{!175}
// CHECK:STDOUT: !181 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.MyResult.Main.0f3e15a21cc8e963", scope: null, file: !4, line: 3, type: !77, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !185)
// CHECK:STDOUT: !182 = !DILocalVariable(arg: 1, scope: !181, type: !7)
// CHECK:STDOUT: !183 = !DILocation(line: 3, column: 1, scope: !181)
// CHECK:STDOUT: !184 = !DILocation(line: 4, column: 16, scope: !181)
// CHECK:STDOUT: !185 = !{!182}
// CHECK:STDOUT: !186 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.MyResult.Main.0f3e15a21cc8e963", scope: null, file: !4, line: 3, type: !77, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !189)
// CHECK:STDOUT: !187 = !DILocalVariable(arg: 1, scope: !186, type: !7)
// CHECK:STDOUT: !188 = !DILocation(line: 3, column: 1, scope: !186)
// CHECK:STDOUT: !189 = !{!187}
// CHECK:STDOUT: !190 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !191 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !190, line: 21, type: !77, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !195)
// CHECK:STDOUT: !192 = !DILocalVariable(arg: 1, scope: !191, type: !7)
// CHECK:STDOUT: !193 = !DILocation(line: 21, column: 1, scope: !191)
// CHECK:STDOUT: !194 = !DILocation(line: 22, column: 21, scope: !191)
// CHECK:STDOUT: !195 = !{!192}
// CHECK:STDOUT: !196 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !190, line: 21, type: !77, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !199)
// CHECK:STDOUT: !197 = !DILocalVariable(arg: 1, scope: !196, type: !7)
// CHECK:STDOUT: !198 = !DILocation(line: 21, column: 1, scope: !196)
// CHECK:STDOUT: !199 = !{!197}
// CHECK:STDOUT: !200 = distinct !DISubprogram(name: "Diverge", linkageName: "_CDiverge.Main.a9c369c80517c4e9", scope: null, file: !4, line: 11, type: !155, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !203 = !DILocation(line: 11, column: 45, scope: !200)
// CHECK:STDOUT: !204 = !DILocation(line: 11, column: 38, scope: !200)
// CHECK:STDOUT:
