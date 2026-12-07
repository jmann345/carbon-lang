// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/operators/question_generic_crossfile.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/operators/question_generic_crossfile.carbon

// The CROSS-FILE mixed-width instantiated-generic `?` golden: the generic
// chain lives in an imported library while BOTH width instantiations —
// narrow (i32) first, then wide (i64) — happen in the importing file, and
// every `?` operand is a CALL-RESULT temporary (`Step(x, ...)?` through
// the proven `Discard` sink), the two properties that separate the
// question_generic_diff conformance program from the single-file golden
// (question_generic_mixed.carbon). What this pins, in use.carbon's module:
// every function of the chain (Chain, Step, the Try impl's
// Branch/FromBreak, the Failure/Success constructors, the ControlFlow constructors)
// must have TWO distinct lowered defines with correct per-width shapes —
// the i64 leg's carrier and result objects 16 bytes
// (`<{ <{ i1, [7 x i8] }>, [8 x i8] }>`, payload at byte 8, covering
// copies of 16), the i32 leg's 8 bytes — and every wide call site
// (Call64's chain, MakeErr64, ReadErr64) must address only wide defines.
// History: authored as the round-2 H-ZERO probe (the hypothesis that the
// specific coalescer's per-file fingerprint stores read absent slots as
// the all-zero default, wrongly coalescing cross-width specifics). Its own
// regen showed per-width-CORRECT lowering — two defines per function,
// correct shapes — helping refute H-ZERO as the runtime cause. The actual
// root cause of the question_generic_diff divergence was the poison filler
// in covering-copied constant templates (fork/b2/mixed-width-diagnosis.md),
// fixed in lower/constant.cpp.

// --- lib.carbon
library "[[@TEST_NAME]]";

choice MyResult(T: type, E: type) {
  Success(v: T),
  Failure(e: E)
}

// Returns a value of any type by never returning — the unreachable
// trailing-return helper for generic match-reconstruct bodies
// (fork/b1/plan.md §2.6, dated correction).
fn Diverge(generic T2: type) -> T2 { return Diverge(T2); }

impl forall [T: type, E: type] MyResult(T, E) as Core.Try
    where .ContinueType = T and .BreakType = E {
  fn Branch(self) -> Core.ControlFlow(T, E) {
    match (self) {
      case .Success(v: T) => { return Core.ControlFlow(T, E).Continue(v); }
      case .Failure(e: E) => { return Core.ControlFlow(T, E).Break(e); }
    }
    // Unreachable-terminator idiom (fork/b1/plan.md §2.6, dated
    // correction).
    return Diverge(Core.ControlFlow(T, E));
  }
  fn FromBreak(e: E) -> Self { return MyResult(T, E).Failure(e); }
}

// A generic step: passes `x` through, or fails with the given tag — the
// maker whose call results are the `?` operand temporaries below.
fn Step[T: type](x: T, fail: bool, tag: i32) -> MyResult(T, i32) {
  if (fail) { return MyResult(T, i32).Failure(tag); }
  return MyResult(T, i32).Success(x);
}

// Payload sink — the check golden's proven deduced-sink shape
// (toolchain/check/testdata/operators/question.carbon `Discard`).
fn Discard[U: type](_: U) {}

// The generic `?` chain with CALL-RESULT-temporary operands (the failing
// conformance program's shape, fork/conformance/programs/error_handling/
// question_generic_diff.carbon `Chain`).
fn Chain[T: type](x: T, failA: bool, failB: bool) -> MyResult(T, i32) {
  Discard(Step(x, failA, 101)?);
  Discard(Step(x, failB, 202)?);
  return MyResult(T, i32).Success(x);
}

// The library's own narrow instantiation: the narrow specifics' LLVM
// functions exist in lib's module under their canonical mangled names, so
// the importing file's references to the SAME specifics take the
// already-created path.
fn LibCall32(x: i32, failA: bool, failB: bool) -> MyResult(i32, i32) {
  return Chain(x, failA, failB);
}

// --- use.carbon
library "[[@TEST_NAME]]";

import library "lib";

// Narrow first, wide second — the failing program's instantiation order.
fn Call32(x: i32, failA: bool, failB: bool) -> MyResult(i32, i32) {
  return Chain(x, failA, failB);
}

fn Call64(x: i64, failA: bool, failB: bool) -> MyResult(i64, i32) {
  return Chain(x, failA, failB);
}

// Concrete narrow-alternative writer for the wide specific: the `Failure`
// constructor call whose covering copy and element stores this golden
// pins.
fn MakeErr64(tag: i32) -> MyResult(i64, i32) {
  return MyResult(i64, i32).Failure(tag);
}

// Concrete reader: the payload load must address the same 16-byte object
// the writer initialized.
fn ReadErr64(r: MyResult(i64, i32)) -> i32 {
  match (r) {
    // CHECK:STDERR:        ╭─┤ use.carbon:[[@LINE+6]]:19
    // CHECK:STDERR: ->     │     case .Success(v: i64) => { return 0; }
    // CHECK:STDERR:        ·                   ━━━┳━━
    // CHECK:STDERR:        ·                      ┗━━┫ warning: binding `v` unused [UnusedBinding]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    case .Success(v: i64) => { return 0; }
    case .Failure(e: i32) => { return e; }
  }
  // Unreachable: every arm returns.
  return -1;
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'lib.carbon'
// CHECK:STDOUT: source_filename = "lib.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @MyResult.val.dec.loc3_35.7 = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @MyResult.val.8a4.loc3_35.7 = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @ControlFlow.val.43d.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.d96.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CLibCall32.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %x, i1 %failA, i1 %failB) #0 !dbg !13 {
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
// CHECK:STDOUT:   %.loc42_30.1.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !40
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.81569afdc15c6da4(ptr %.loc42_30.1.payload), !dbg !40
// CHECK:STDOUT:   %.loc42_30.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !40
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc42_30.4.discriminant), !dbg !40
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
// CHECK:STDOUT:   %.loc42_29.1.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !54
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c8da2a201dae71df(ptr %.loc42_29.1.payload), !dbg !54
// CHECK:STDOUT:   %.loc42_29.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !54
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc42_29.4.discriminant), !dbg !54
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
// CHECK:STDOUT:   %.loc42_29.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !71
// CHECK:STDOUT:   %.loc42_30.3.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !71
// CHECK:STDOUT:   %.loc43_29.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !81
// CHECK:STDOUT:   %.loc43_30.3.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !81
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc42_29.1.temp), !dbg !71
// CHECK:STDOUT:   call void @_CStep.Main.55456748a8a2eb70(ptr %.loc42_29.1.temp, i32 %x, i1 %failA, i32 101), !dbg !71
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc42_30.3.temp), !dbg !71
// CHECK:STDOUT:   call void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %.loc42_30.3.temp, ptr %.loc42_29.1.temp), !dbg !71
// CHECK:STDOUT:   %.loc42_30.7.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc42_30.3.temp, i32 0, i32 0, !dbg !71
// CHECK:STDOUT:   %.loc42_30.8 = load i8, ptr %.loc42_30.7.discriminant, align 1, !dbg !71
// CHECK:STDOUT:   %.loc42_30.81 = trunc i8 %.loc42_30.8 to i1, !dbg !71
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc42 = icmp eq i1 true, %.loc42_30.81, !dbg !71
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc42, label %.loc42_30.1, label %.loc42_30.2, !dbg !71
// CHECK:STDOUT:
// CHECK:STDOUT: .loc42_30.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc42_30.11.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc42_30.3.temp, i32 0, i32 1, !dbg !71
// CHECK:STDOUT:   %.loc42_30.12.Break = getelementptr inbounds nuw [4 x i8], ptr %.loc42_30.11.payload, i32 0, i32 0, !dbg !71
// CHECK:STDOUT:   %tuple.elem0.loc42_30.1.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc42_30.12.Break, i32 0, i32 0, !dbg !71
// CHECK:STDOUT:   %.loc42_30.13 = load i32, ptr %tuple.elem0.loc42_30.1.tuple.elem, align 4, !dbg !71
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %.loc42_30.13), !dbg !71
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %.loc42_30.3.temp), !dbg !71
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bd07fc1221d5d5aa(ptr %.loc42_29.1.temp), !dbg !71
// CHECK:STDOUT:   ret void, !dbg !71
// CHECK:STDOUT:
// CHECK:STDOUT: .loc42_30.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc42_30.17.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc42_30.3.temp, i32 0, i32 1, !dbg !71
// CHECK:STDOUT:   %.loc42_30.18.Continue = getelementptr inbounds nuw [4 x i8], ptr %.loc42_30.17.payload, i32 0, i32 0, !dbg !71
// CHECK:STDOUT:   %tuple.elem0.loc42_30.2.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc42_30.18.Continue, i32 0, i32 0, !dbg !71
// CHECK:STDOUT:   %.loc42_30.19 = load i32, ptr %tuple.elem0.loc42_30.2.tuple.elem, align 4, !dbg !71
// CHECK:STDOUT:   call void @_CDiscard.Main.55456748a8a2eb70(i32 %.loc42_30.19), !dbg !78
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %.loc42_30.3.temp), !dbg !71
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bd07fc1221d5d5aa(ptr %.loc42_29.1.temp), !dbg !71
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc43_29.1.temp), !dbg !81
// CHECK:STDOUT:   call void @_CStep.Main.55456748a8a2eb70(ptr %.loc43_29.1.temp, i32 %x, i1 %failB, i32 202), !dbg !81
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc43_30.3.temp), !dbg !81
// CHECK:STDOUT:   call void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %.loc43_30.3.temp, ptr %.loc43_29.1.temp), !dbg !81
// CHECK:STDOUT:   %.loc43_30.7.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc43_30.3.temp, i32 0, i32 0, !dbg !81
// CHECK:STDOUT:   %.loc43_30.8 = load i8, ptr %.loc43_30.7.discriminant, align 1, !dbg !81
// CHECK:STDOUT:   %.loc43_30.82 = trunc i8 %.loc43_30.8 to i1, !dbg !81
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc43 = icmp eq i1 true, %.loc43_30.82, !dbg !81
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc43, label %.loc43_30.1, label %.loc43_30.2, !dbg !81
// CHECK:STDOUT:
// CHECK:STDOUT: .loc43_30.1:                                      ; preds = %.loc42_30.2
// CHECK:STDOUT:   %.loc43_30.11.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc43_30.3.temp, i32 0, i32 1, !dbg !81
// CHECK:STDOUT:   %.loc43_30.12.Break = getelementptr inbounds nuw [4 x i8], ptr %.loc43_30.11.payload, i32 0, i32 0, !dbg !81
// CHECK:STDOUT:   %tuple.elem0.loc43_30.1.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc43_30.12.Break, i32 0, i32 0, !dbg !81
// CHECK:STDOUT:   %.loc43_30.13 = load i32, ptr %tuple.elem0.loc43_30.1.tuple.elem, align 4, !dbg !81
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %.loc43_30.13), !dbg !81
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %.loc43_30.3.temp), !dbg !81
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bd07fc1221d5d5aa(ptr %.loc43_29.1.temp), !dbg !81
// CHECK:STDOUT:   ret void, !dbg !81
// CHECK:STDOUT:
// CHECK:STDOUT: .loc43_30.2:                                      ; preds = %.loc42_30.2
// CHECK:STDOUT:   %.loc43_30.17.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc43_30.3.temp, i32 0, i32 1, !dbg !81
// CHECK:STDOUT:   %.loc43_30.18.Continue = getelementptr inbounds nuw [4 x i8], ptr %.loc43_30.17.payload, i32 0, i32 0, !dbg !81
// CHECK:STDOUT:   %tuple.elem0.loc43_30.2.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc43_30.18.Continue, i32 0, i32 0, !dbg !81
// CHECK:STDOUT:   %.loc43_30.19 = load i32, ptr %tuple.elem0.loc43_30.2.tuple.elem, align 4, !dbg !81
// CHECK:STDOUT:   call void @_CDiscard.Main.55456748a8a2eb70(i32 %.loc43_30.19), !dbg !82
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %.loc43_30.3.temp), !dbg !81
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bd07fc1221d5d5aa(ptr %.loc43_29.1.temp), !dbg !81
// CHECK:STDOUT:   call void @_CSuccess.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %x), !dbg !84
// CHECK:STDOUT:   ret void, !dbg !85
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !88 {
// CHECK:STDOUT:   ret void, !dbg !93
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.81569afdc15c6da4(ptr %t) #0 !dbg !95 {
// CHECK:STDOUT:   call void @"_COp.fbfec9237e340416:core.SubobjectDestroy.Core"(ptr %t), !dbg !99
// CHECK:STDOUT:   ret void, !dbg !100
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.32da17a238977846(ptr %t) #0 !dbg !102 {
// CHECK:STDOUT:   ret void, !dbg !107
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.c8da2a201dae71df(ptr %t) #0 !dbg !109 {
// CHECK:STDOUT:   call void @"_COp.145e0df2f214d23b:core.SubobjectDestroy.Core"(ptr %t), !dbg !113
// CHECK:STDOUT:   ret void, !dbg !114
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CStep.Main.55456748a8a2eb70(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %x, i1 %fail, i32 %tag) #0 !dbg !116 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   br i1 %fail, label %if.then, label %if.else, !dbg !126
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %tag), !dbg !128
// CHECK:STDOUT:   ret void, !dbg !129
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CSuccess.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %x), !dbg !131
// CHECK:STDOUT:   ret void, !dbg !132
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %self) #0 !dbg !134 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_27.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !140
// CHECK:STDOUT:   %.loc17_27.4 = load i8, ptr %.loc17_27.3.discriminant, align 1, !dbg !140
// CHECK:STDOUT:   %.loc17_27.41 = trunc i8 %.loc17_27.4 to i1, !dbg !140
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc17 = icmp eq i1 false, %.loc17_27.41, !dbg !140
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc17, label %match.case.then.loc17, label %match.case.else.loc17, !dbg !140
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc17:                            ; preds = %entry
// CHECK:STDOUT:   %.loc17_27.7.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !140
// CHECK:STDOUT:   %.loc17_27.8.Success = getelementptr inbounds nuw [4 x i8], ptr %.loc17_27.7.payload, i32 0, i32 0, !dbg !140
// CHECK:STDOUT:   %tuple.elem0.loc17.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc17_27.8.Success, i32 0, i32 0, !dbg !140
// CHECK:STDOUT:   %.loc17_27.9 = load i32, ptr %tuple.elem0.loc17.tuple.elem, align 4, !dbg !140
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %.loc17_27.9), !dbg !143
// CHECK:STDOUT:   ret void, !dbg !144
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc17:                            ; preds = %entry
// CHECK:STDOUT:   %.loc18_27.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !145
// CHECK:STDOUT:   %.loc18_27.4 = load i8, ptr %.loc18_27.3.discriminant, align 1, !dbg !145
// CHECK:STDOUT:   %.loc18_27.42 = trunc i8 %.loc18_27.4 to i1, !dbg !145
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc18 = icmp eq i1 true, %.loc18_27.42, !dbg !145
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc18, label %match.case.then.loc18, label %match.done, !dbg !145
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc18:                            ; preds = %match.case.else.loc17
// CHECK:STDOUT:   %.loc18_27.7.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !145
// CHECK:STDOUT:   %.loc18_27.8.Failure = getelementptr inbounds nuw [4 x i8], ptr %.loc18_27.7.payload, i32 0, i32 0, !dbg !145
// CHECK:STDOUT:   %tuple.elem0.loc18.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc18_27.8.Failure, i32 0, i32 0, !dbg !145
// CHECK:STDOUT:   %.loc18_27.9 = load i32, ptr %tuple.elem0.loc18.tuple.elem, align 4, !dbg !145
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %.loc18_27.9), !dbg !148
// CHECK:STDOUT:   ret void, !dbg !149
// CHECK:STDOUT:
// CHECK:STDOUT: match.done:                                       ; preds = %match.case.else.loc17
// CHECK:STDOUT:   call void @_CDiverge.Main.a9c369c80517c4e9(ptr %return), !dbg !151
// CHECK:STDOUT:   ret void, !dbg !154
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %e) #0 !dbg !156 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %e), !dbg !162
// CHECK:STDOUT:   ret void, !dbg !163
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %t) #0 !dbg !165 {
// CHECK:STDOUT:   call void @"_COp.dfcd38aebaea6da4:core.SubobjectDestroy.Core"(ptr %t), !dbg !169
// CHECK:STDOUT:   ret void, !dbg !170
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.bd07fc1221d5d5aa(ptr %t) #0 !dbg !172 {
// CHECK:STDOUT:   call void @"_COp.0b0ec726befdeb0c:core.SubobjectDestroy.Core"(ptr %t), !dbg !176
// CHECK:STDOUT:   ret void, !dbg !177
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDiscard.Main.55456748a8a2eb70(i32 %_) #0 !dbg !179 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !182
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.MyResult.Main.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !184 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_35.1.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !186
// CHECK:STDOUT:   %.loc3_35.4.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !186
// CHECK:STDOUT:   %.loc3_35.5.Success = getelementptr inbounds nuw [4 x i8], ptr %.loc3_35.4.payload, i32 0, i32 0, !dbg !186
// CHECK:STDOUT:   %.loc4_16.1.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !187
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @MyResult.val.dec.loc3_35.7, i64 8, i1 false), !dbg !186
// CHECK:STDOUT:   store { i32 } %.loc4_16.1.tuple.init, ptr %.loc3_35.5.Success, align 4, !dbg !186
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc3_35.5.Success, i32 0, i32 0, !dbg !187
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !187
// CHECK:STDOUT:   ret void, !dbg !186
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !189 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_35.1.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !191
// CHECK:STDOUT:   %.loc3_35.4.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !191
// CHECK:STDOUT:   %.loc3_35.5.Failure = getelementptr inbounds nuw [4 x i8], ptr %.loc3_35.4.payload, i32 0, i32 0, !dbg !191
// CHECK:STDOUT:   %.loc6_1.1.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !191
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @MyResult.val.8a4.loc3_35.7, i64 8, i1 false), !dbg !191
// CHECK:STDOUT:   store { i32 } %.loc6_1.1.tuple.init, ptr %.loc3_35.5.Failure, align 4, !dbg !191
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc3_35.5.Failure, i32 0, i32 0, !dbg !191
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !191
// CHECK:STDOUT:   ret void, !dbg !191
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !194 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !196
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !196
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !196
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !197
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.43d.anon, i64 8, i1 false), !dbg !196
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Continue, align 4, !dbg !196
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Continue, i32 0, i32 0, !dbg !197
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !197
// CHECK:STDOUT:   ret void, !dbg !196
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !199 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !201
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !201
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !201
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !201
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.d96.anon, i64 8, i1 false), !dbg !201
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !201
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Break, i32 0, i32 0, !dbg !201
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !201
// CHECK:STDOUT:   ret void, !dbg !201
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDiverge.Main.a9c369c80517c4e9(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return) #0 !dbg !203 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDiverge.Main.a9c369c80517c4e9(ptr %return), !dbg !206
// CHECK:STDOUT:   ret void, !dbg !207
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
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.6bbbd78cfb4d91d7, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.bd07fc1221d5d5aa, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CDiscard.Main.55456748a8a2eb70, { 1, 0 }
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
// CHECK:STDOUT: !4 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 1, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{!8, !7, !8, !8}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = !{null, !8}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = distinct !DISubprogram(name: "LibCall32", linkageName: "_CLibCall32.Main", scope: null, file: !4, line: 51, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !27)
// CHECK:STDOUT: !14 = !DILocalVariable(arg: 1, scope: !13, type: !7)
// CHECK:STDOUT: !15 = !DILocalVariable(arg: 2, scope: !13, type: !8)
// CHECK:STDOUT: !16 = !DILocalVariable(arg: 3, scope: !13, type: !8)
// CHECK:STDOUT: !25 = !DILocation(line: 52, column: 10, scope: !13)
// CHECK:STDOUT: !26 = !DILocation(line: 52, column: 3, scope: !13)
// CHECK:STDOUT: !27 = !{!14, !15, !16}
// CHECK:STDOUT: !28 = distinct !DISubprogram(name: "Op", linkageName: "_COp.294984b7f996c3ff:core.SubobjectDestroy.Core", scope: null, file: !4, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !33)
// CHECK:STDOUT: !29 = !DILocalVariable(arg: 1, scope: !28, type: !8)
// CHECK:STDOUT: !30 = !DILocation(line: 42, column: 11, scope: !28)
// CHECK:STDOUT: !31 = !{null, !7}
// CHECK:STDOUT: !32 = !DISubroutineType(types: !31)
// CHECK:STDOUT: !33 = !{!29}
// CHECK:STDOUT: !34 = distinct !DISubprogram(name: "Op", linkageName: "_COp.fbfec9237e340416:core.SubobjectDestroy.Core", scope: null, file: !4, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !37)
// CHECK:STDOUT: !35 = !DILocalVariable(arg: 1, scope: !34, type: !8)
// CHECK:STDOUT: !36 = !DILocation(line: 42, column: 11, scope: !34)
// CHECK:STDOUT: !37 = !{!35}
// CHECK:STDOUT: !38 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e33fb34f447ca54e:core.SubobjectDestroy.Core", scope: null, file: !4, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !43)
// CHECK:STDOUT: !39 = !DILocalVariable(arg: 1, scope: !38, type: !8)
// CHECK:STDOUT: !40 = !DILocation(line: 42, column: 11, scope: !38)
// CHECK:STDOUT: !41 = !{null, !6}
// CHECK:STDOUT: !42 = !DISubroutineType(types: !41)
// CHECK:STDOUT: !43 = !{!39}
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "Op", linkageName: "_COp.dfcd38aebaea6da4:core.SubobjectDestroy.Core", scope: null, file: !4, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !47)
// CHECK:STDOUT: !45 = !DILocalVariable(arg: 1, scope: !44, type: !8)
// CHECK:STDOUT: !46 = !DILocation(line: 42, column: 11, scope: !44)
// CHECK:STDOUT: !47 = !{!45}
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "Op", linkageName: "_COp.145e0df2f214d23b:core.SubobjectDestroy.Core", scope: null, file: !4, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !51)
// CHECK:STDOUT: !49 = !DILocalVariable(arg: 1, scope: !48, type: !8)
// CHECK:STDOUT: !50 = !DILocation(line: 42, column: 11, scope: !48)
// CHECK:STDOUT: !51 = !{!49}
// CHECK:STDOUT: !52 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6bcdea630c5254f8:core.SubobjectDestroy.Core", scope: null, file: !4, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !55)
// CHECK:STDOUT: !53 = !DILocalVariable(arg: 1, scope: !52, type: !8)
// CHECK:STDOUT: !54 = !DILocation(line: 42, column: 11, scope: !52)
// CHECK:STDOUT: !55 = !{!53}
// CHECK:STDOUT: !56 = distinct !DISubprogram(name: "Op", linkageName: "_COp.0b0ec726befdeb0c:core.SubobjectDestroy.Core", scope: null, file: !4, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !59)
// CHECK:STDOUT: !57 = !DILocalVariable(arg: 1, scope: !56, type: !8)
// CHECK:STDOUT: !58 = !DILocation(line: 42, column: 11, scope: !56)
// CHECK:STDOUT: !59 = !{!57}
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "Chain", linkageName: "_CChain.Main.55456748a8a2eb70", scope: null, file: !4, line: 41, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !86)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !7)
// CHECK:STDOUT: !62 = !DILocalVariable(arg: 2, scope: !60, type: !8)
// CHECK:STDOUT: !63 = !DILocalVariable(arg: 3, scope: !60, type: !8)
// CHECK:STDOUT: !71 = !DILocation(line: 42, column: 11, scope: !60)
// CHECK:STDOUT: !72 = !{!8, !7, !8, !7}
// CHECK:STDOUT: !73 = !DISubroutineType(types: !72)
// CHECK:STDOUT: !74 = !{!8, !8}
// CHECK:STDOUT: !75 = !DISubroutineType(types: !74)
// CHECK:STDOUT: !76 = !{!8, !7}
// CHECK:STDOUT: !77 = !DISubroutineType(types: !76)
// CHECK:STDOUT: !78 = !DILocation(line: 42, column: 3, scope: !60)
// CHECK:STDOUT: !81 = !DILocation(line: 43, column: 11, scope: !60)
// CHECK:STDOUT: !82 = !DILocation(line: 43, column: 3, scope: !60)
// CHECK:STDOUT: !84 = !DILocation(line: 44, column: 10, scope: !60)
// CHECK:STDOUT: !85 = !DILocation(line: 44, column: 3, scope: !60)
// CHECK:STDOUT: !86 = !{!61, !62, !63}
// CHECK:STDOUT: !87 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !88 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !87, line: 36, type: !32, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !94)
// CHECK:STDOUT: !89 = !DILocalVariable(arg: 1, scope: !88, type: !7)
// CHECK:STDOUT: !93 = !DILocation(line: 36, column: 1, scope: !88)
// CHECK:STDOUT: !94 = !{!89}
// CHECK:STDOUT: !95 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.81569afdc15c6da4", scope: null, file: !87, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !101)
// CHECK:STDOUT: !96 = !DILocalVariable(arg: 1, scope: !95, type: !8)
// CHECK:STDOUT: !99 = !DILocation(line: 38, column: 5, scope: !95)
// CHECK:STDOUT: !100 = !DILocation(line: 36, column: 1, scope: !95)
// CHECK:STDOUT: !101 = !{!96}
// CHECK:STDOUT: !102 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.32da17a238977846", scope: null, file: !87, line: 36, type: !42, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !108)
// CHECK:STDOUT: !103 = !DILocalVariable(arg: 1, scope: !102, type: !6)
// CHECK:STDOUT: !107 = !DILocation(line: 36, column: 1, scope: !102)
// CHECK:STDOUT: !108 = !{!103}
// CHECK:STDOUT: !109 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.c8da2a201dae71df", scope: null, file: !87, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !115)
// CHECK:STDOUT: !110 = !DILocalVariable(arg: 1, scope: !109, type: !8)
// CHECK:STDOUT: !113 = !DILocation(line: 38, column: 5, scope: !109)
// CHECK:STDOUT: !114 = !DILocation(line: 36, column: 1, scope: !109)
// CHECK:STDOUT: !115 = !{!110}
// CHECK:STDOUT: !116 = distinct !DISubprogram(name: "Step", linkageName: "_CStep.Main.55456748a8a2eb70", scope: null, file: !4, line: 29, type: !73, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !133)
// CHECK:STDOUT: !117 = !DILocalVariable(arg: 1, scope: !116, type: !7)
// CHECK:STDOUT: !118 = !DILocalVariable(arg: 2, scope: !116, type: !8)
// CHECK:STDOUT: !119 = !DILocalVariable(arg: 3, scope: !116, type: !7)
// CHECK:STDOUT: !126 = !DILocation(line: 30, column: 6, scope: !116)
// CHECK:STDOUT: !128 = !DILocation(line: 30, column: 22, scope: !116)
// CHECK:STDOUT: !129 = !DILocation(line: 30, column: 15, scope: !116)
// CHECK:STDOUT: !131 = !DILocation(line: 31, column: 10, scope: !116)
// CHECK:STDOUT: !132 = !DILocation(line: 31, column: 3, scope: !116)
// CHECK:STDOUT: !133 = !{!117, !118, !119}
// CHECK:STDOUT: !134 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", scope: null, file: !4, line: 15, type: !75, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !155)
// CHECK:STDOUT: !135 = !DILocalVariable(arg: 1, scope: !134, type: !8)
// CHECK:STDOUT: !140 = !DILocation(line: 17, column: 7, scope: !134)
// CHECK:STDOUT: !143 = !DILocation(line: 17, column: 39, scope: !134)
// CHECK:STDOUT: !144 = !DILocation(line: 17, column: 32, scope: !134)
// CHECK:STDOUT: !145 = !DILocation(line: 18, column: 7, scope: !134)
// CHECK:STDOUT: !148 = !DILocation(line: 18, column: 39, scope: !134)
// CHECK:STDOUT: !149 = !DILocation(line: 18, column: 32, scope: !134)
// CHECK:STDOUT: !151 = !DILocation(line: 22, column: 12, scope: !134)
// CHECK:STDOUT: !152 = !{!8}
// CHECK:STDOUT: !153 = !DISubroutineType(types: !152)
// CHECK:STDOUT: !154 = !DILocation(line: 22, column: 5, scope: !134)
// CHECK:STDOUT: !155 = !{!135}
// CHECK:STDOUT: !156 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", scope: null, file: !4, line: 24, type: !77, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !164)
// CHECK:STDOUT: !157 = !DILocalVariable(arg: 1, scope: !156, type: !7)
// CHECK:STDOUT: !162 = !DILocation(line: 24, column: 39, scope: !156)
// CHECK:STDOUT: !163 = !DILocation(line: 24, column: 32, scope: !156)
// CHECK:STDOUT: !164 = !{!157}
// CHECK:STDOUT: !165 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.6bbbd78cfb4d91d7", scope: null, file: !87, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !171)
// CHECK:STDOUT: !166 = !DILocalVariable(arg: 1, scope: !165, type: !8)
// CHECK:STDOUT: !169 = !DILocation(line: 38, column: 5, scope: !165)
// CHECK:STDOUT: !170 = !DILocation(line: 36, column: 1, scope: !165)
// CHECK:STDOUT: !171 = !{!166}
// CHECK:STDOUT: !172 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.bd07fc1221d5d5aa", scope: null, file: !87, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !178)
// CHECK:STDOUT: !173 = !DILocalVariable(arg: 1, scope: !172, type: !8)
// CHECK:STDOUT: !176 = !DILocation(line: 38, column: 5, scope: !172)
// CHECK:STDOUT: !177 = !DILocation(line: 36, column: 1, scope: !172)
// CHECK:STDOUT: !178 = !{!173}
// CHECK:STDOUT: !179 = distinct !DISubprogram(name: "Discard", linkageName: "_CDiscard.Main.55456748a8a2eb70", scope: null, file: !4, line: 36, type: !32, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !183)
// CHECK:STDOUT: !180 = !DILocalVariable(arg: 1, scope: !179, type: !7)
// CHECK:STDOUT: !182 = !DILocation(line: 36, column: 1, scope: !179)
// CHECK:STDOUT: !183 = !{!180}
// CHECK:STDOUT: !184 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.MyResult.Main.0f3e15a21cc8e963", scope: null, file: !4, line: 3, type: !77, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !188)
// CHECK:STDOUT: !185 = !DILocalVariable(arg: 1, scope: !184, type: !7)
// CHECK:STDOUT: !186 = !DILocation(line: 3, column: 1, scope: !184)
// CHECK:STDOUT: !187 = !DILocation(line: 4, column: 16, scope: !184)
// CHECK:STDOUT: !188 = !{!185}
// CHECK:STDOUT: !189 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.MyResult.Main.0f3e15a21cc8e963", scope: null, file: !4, line: 3, type: !77, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !192)
// CHECK:STDOUT: !190 = !DILocalVariable(arg: 1, scope: !189, type: !7)
// CHECK:STDOUT: !191 = !DILocation(line: 3, column: 1, scope: !189)
// CHECK:STDOUT: !192 = !{!190}
// CHECK:STDOUT: !193 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !194 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !193, line: 21, type: !77, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !198)
// CHECK:STDOUT: !195 = !DILocalVariable(arg: 1, scope: !194, type: !7)
// CHECK:STDOUT: !196 = !DILocation(line: 21, column: 1, scope: !194)
// CHECK:STDOUT: !197 = !DILocation(line: 22, column: 21, scope: !194)
// CHECK:STDOUT: !198 = !{!195}
// CHECK:STDOUT: !199 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !193, line: 21, type: !77, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !202)
// CHECK:STDOUT: !200 = !DILocalVariable(arg: 1, scope: !199, type: !7)
// CHECK:STDOUT: !201 = !DILocation(line: 21, column: 1, scope: !199)
// CHECK:STDOUT: !202 = !{!200}
// CHECK:STDOUT: !203 = distinct !DISubprogram(name: "Diverge", linkageName: "_CDiverge.Main.a9c369c80517c4e9", scope: null, file: !4, line: 11, type: !153, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !206 = !DILocation(line: 11, column: 45, scope: !203)
// CHECK:STDOUT: !207 = !DILocation(line: 11, column: 38, scope: !203)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use.carbon'
// CHECK:STDOUT: source_filename = "use.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @MyResult.val.ef8.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [8 x i8] zeroinitializer }>
// CHECK:STDOUT: @MyResult.val.dec.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @MyResult.val.2c7.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> zeroinitializer
// CHECK:STDOUT: @MyResult.val.8a4.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @ControlFlow.val.43d.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.d96.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @ControlFlow.val.41a.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.305.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [8 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall32.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %x, i1 %failA, i1 %failB) #0 !dbg !215 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CChain.Main.55456748a8a2eb70(ptr %return, i32 %x, i1 %failA, i1 %failB), !dbg !227
// CHECK:STDOUT:   ret void, !dbg !228
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall64.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i64 %x, i1 %failA, i1 %failB) #0 !dbg !230 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CChain.Main.91c23f20d9f8e694(ptr %return, i64 %x, i1 %failA, i1 %failB), !dbg !242
// CHECK:STDOUT:   ret void, !dbg !243
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeErr64.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %tag) #0 !dbg !245 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.a4a224ad0e73390f(ptr %return, i32 %tag), !dbg !251
// CHECK:STDOUT:   ret void, !dbg !252
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadErr64.Main(ptr %r) #0 !dbg !254 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc31_27.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %r, i32 0, i32 0, !dbg !260
// CHECK:STDOUT:   %.loc31_27.4 = load i8, ptr %.loc31_27.3.discriminant, align 1, !dbg !260
// CHECK:STDOUT:   %.loc31_27.41 = trunc i8 %.loc31_27.4 to i1, !dbg !260
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc31 = icmp eq i1 false, %.loc31_27.41, !dbg !260
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc31, label %match.case.then.loc31, label %match.case.else.loc31, !dbg !260
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc31:                            ; preds = %entry
// CHECK:STDOUT:   %.loc31_27.7.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %r, i32 0, i32 1, !dbg !260
// CHECK:STDOUT:   %.loc31_27.8.Success = getelementptr inbounds nuw [8 x i8], ptr %.loc31_27.7.payload, i32 0, i32 0, !dbg !260
// CHECK:STDOUT:   %tuple.elem0.loc31.tuple.elem = getelementptr inbounds nuw { i64 }, ptr %.loc31_27.8.Success, i32 0, i32 0, !dbg !260
// CHECK:STDOUT:   %.loc31_27.9 = load i64, ptr %tuple.elem0.loc31.tuple.elem, align 8, !dbg !260
// CHECK:STDOUT:   ret i32 0, !dbg !262
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc31:                            ; preds = %entry
// CHECK:STDOUT:   %.loc32_27.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %r, i32 0, i32 0, !dbg !263
// CHECK:STDOUT:   %.loc32_27.4 = load i8, ptr %.loc32_27.3.discriminant, align 1, !dbg !263
// CHECK:STDOUT:   %.loc32_27.42 = trunc i8 %.loc32_27.4 to i1, !dbg !263
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc32 = icmp eq i1 true, %.loc32_27.42, !dbg !263
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc32, label %match.case.then.loc32, label %match.done, !dbg !263
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc32:                            ; preds = %match.case.else.loc31
// CHECK:STDOUT:   %.loc32_27.7.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %r, i32 0, i32 1, !dbg !263
// CHECK:STDOUT:   %.loc32_27.8.Failure = getelementptr inbounds nuw [8 x i8], ptr %.loc32_27.7.payload, i32 0, i32 0, !dbg !263
// CHECK:STDOUT:   %tuple.elem0.loc32.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc32_27.8.Failure, i32 0, i32 0, !dbg !263
// CHECK:STDOUT:   %.loc32_27.9 = load i32, ptr %tuple.elem0.loc32.tuple.elem, align 4, !dbg !263
// CHECK:STDOUT:   ret i32 %.loc32_27.9, !dbg !266
// CHECK:STDOUT:
// CHECK:STDOUT: match.done:                                       ; preds = %match.case.else.loc31
// CHECK:STDOUT:   ret i32 -1, !dbg !268
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.294984b7f996c3ff:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !270 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !272
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9a03059f269926ed(ptr %tuple.elem0.tuple.elem), !dbg !272
// CHECK:STDOUT:   ret void, !dbg !272
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.fbfec9237e340416:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !274 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !276
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e33fb34f447ca54e:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !278 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !280
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.683e91aa5cb6291e(ptr %.1.payload), !dbg !280
// CHECK:STDOUT:   %.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !280
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.439a99e87770921f(ptr %.4.discriminant), !dbg !280
// CHECK:STDOUT:   ret void, !dbg !280
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.dfcd38aebaea6da4:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !282 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !284
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.145e0df2f214d23b:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !286 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !288
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6bcdea630c5254f8:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !290 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !292
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a7d5cdd6929654cf(ptr %.1.payload), !dbg !292
// CHECK:STDOUT:   %.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !292
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.439a99e87770921f(ptr %.4.discriminant), !dbg !292
// CHECK:STDOUT:   ret void, !dbg !292
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.0b0ec726befdeb0c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !294 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !296
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.27c414d4bd6d10a2:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !298 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i64 }, ptr %self, i32 0, i32 0, !dbg !300
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a666593c198d3006(ptr %tuple.elem0.tuple.elem), !dbg !300
// CHECK:STDOUT:   ret void, !dbg !300
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.54ea55a49cc0ed1d:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !304 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !306
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.1d85cbdc79ab1b14:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !308 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 1, !dbg !310
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac01ab23cf5721da(ptr %.1.payload), !dbg !310
// CHECK:STDOUT:   %.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 0, !dbg !310
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.439a99e87770921f(ptr %.4.discriminant), !dbg !310
// CHECK:STDOUT:   ret void, !dbg !310
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.4c2dcbdc8f40effe:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !312 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !314
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.5bfbc533f4e7314a:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !316 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !318
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.286631fc842f6a20:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !320 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 1, !dbg !322
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c622960fd198ffb6(ptr %.1.payload), !dbg !322
// CHECK:STDOUT:   %.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 0, !dbg !322
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.439a99e87770921f(ptr %.4.discriminant), !dbg !322
// CHECK:STDOUT:   ret void, !dbg !322
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.98d610eca92646de:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !324 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !326
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CChain.Main.55456748a8a2eb70(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %x, i1 %failA, i1 %failB) #0 !dbg !328 {
// CHECK:STDOUT:   %temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !339
// CHECK:STDOUT:   %temp1 = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !339
// CHECK:STDOUT:   %temp4 = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !343
// CHECK:STDOUT:   %temp5 = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !343
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !339
// CHECK:STDOUT:   call void @_CStep.Main.55456748a8a2eb70(ptr %temp, i32 %x, i1 %failA, i32 101), !dbg !339
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp1), !dbg !339
// CHECK:STDOUT:   call void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %temp1, ptr %temp), !dbg !339
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %temp1, i32 0, i32 0, !dbg !339
// CHECK:STDOUT:   %1 = load i8, ptr %discriminant, align 1, !dbg !339
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !339
// CHECK:STDOUT:   %3 = icmp eq i1 true, %2, !dbg !339
// CHECK:STDOUT:   br i1 %3, label %4, label %6, !dbg !339
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %temp1, i32 0, i32 1, !dbg !339
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !339
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Break, i32 0, i32 0, !dbg !339
// CHECK:STDOUT:   %5 = load i32, ptr %tuple.elem, align 4, !dbg !339
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %5), !dbg !339
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.24aacff74ab00e83(ptr %temp1), !dbg !339
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2f65f1999a41812c(ptr %temp), !dbg !339
// CHECK:STDOUT:   ret void, !dbg !339
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %0
// CHECK:STDOUT:   %payload2 = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %temp1, i32 0, i32 1, !dbg !339
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw [4 x i8], ptr %payload2, i32 0, i32 0, !dbg !339
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw { i32 }, ptr %Continue, i32 0, i32 0, !dbg !339
// CHECK:STDOUT:   %7 = load i32, ptr %tuple.elem3, align 4, !dbg !339
// CHECK:STDOUT:   call void @_CDiscard.Main.55456748a8a2eb70(i32 %7), !dbg !340
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.24aacff74ab00e83(ptr %temp1), !dbg !339
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2f65f1999a41812c(ptr %temp), !dbg !339
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp4), !dbg !343
// CHECK:STDOUT:   call void @_CStep.Main.55456748a8a2eb70(ptr %temp4, i32 %x, i1 %failB, i32 202), !dbg !343
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp5), !dbg !343
// CHECK:STDOUT:   call void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %temp5, ptr %temp4), !dbg !343
// CHECK:STDOUT:   %discriminant6 = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %temp5, i32 0, i32 0, !dbg !343
// CHECK:STDOUT:   %8 = load i8, ptr %discriminant6, align 1, !dbg !343
// CHECK:STDOUT:   %9 = trunc i8 %8 to i1, !dbg !343
// CHECK:STDOUT:   %10 = icmp eq i1 true, %9, !dbg !343
// CHECK:STDOUT:   br i1 %10, label %11, label %13, !dbg !343
// CHECK:STDOUT:
// CHECK:STDOUT: 11:                                               ; preds = %6
// CHECK:STDOUT:   %payload7 = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %temp5, i32 0, i32 1, !dbg !343
// CHECK:STDOUT:   %Break8 = getelementptr inbounds nuw [4 x i8], ptr %payload7, i32 0, i32 0, !dbg !343
// CHECK:STDOUT:   %tuple.elem9 = getelementptr inbounds nuw { i32 }, ptr %Break8, i32 0, i32 0, !dbg !343
// CHECK:STDOUT:   %12 = load i32, ptr %tuple.elem9, align 4, !dbg !343
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %12), !dbg !343
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.24aacff74ab00e83(ptr %temp5), !dbg !343
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2f65f1999a41812c(ptr %temp4), !dbg !343
// CHECK:STDOUT:   ret void, !dbg !343
// CHECK:STDOUT:
// CHECK:STDOUT: 13:                                               ; preds = %6
// CHECK:STDOUT:   %payload10 = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %temp5, i32 0, i32 1, !dbg !343
// CHECK:STDOUT:   %Continue11 = getelementptr inbounds nuw [4 x i8], ptr %payload10, i32 0, i32 0, !dbg !343
// CHECK:STDOUT:   %tuple.elem12 = getelementptr inbounds nuw { i32 }, ptr %Continue11, i32 0, i32 0, !dbg !343
// CHECK:STDOUT:   %14 = load i32, ptr %tuple.elem12, align 4, !dbg !343
// CHECK:STDOUT:   call void @_CDiscard.Main.55456748a8a2eb70(i32 %14), !dbg !344
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.24aacff74ab00e83(ptr %temp5), !dbg !343
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2f65f1999a41812c(ptr %temp4), !dbg !343
// CHECK:STDOUT:   call void @_CSuccess.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %x), !dbg !346
// CHECK:STDOUT:   ret void, !dbg !347
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CChain.Main.91c23f20d9f8e694(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i64 %x, i1 %failA, i1 %failB) #0 !dbg !349 {
// CHECK:STDOUT:   %temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !360
// CHECK:STDOUT:   %temp1 = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !360
// CHECK:STDOUT:   %temp4 = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !366
// CHECK:STDOUT:   %temp5 = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !366
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !360
// CHECK:STDOUT:   call void @_CStep.Main.91c23f20d9f8e694(ptr %temp, i64 %x, i1 %failA, i32 101), !dbg !360
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp1), !dbg !360
// CHECK:STDOUT:   call void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f"(ptr %temp1, ptr %temp), !dbg !360
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %temp1, i32 0, i32 0, !dbg !360
// CHECK:STDOUT:   %1 = load i8, ptr %discriminant, align 1, !dbg !360
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !360
// CHECK:STDOUT:   %3 = icmp eq i1 true, %2, !dbg !360
// CHECK:STDOUT:   br i1 %3, label %4, label %6, !dbg !360
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %temp1, i32 0, i32 1, !dbg !360
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw [8 x i8], ptr %payload, i32 0, i32 0, !dbg !360
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Break, i32 0, i32 0, !dbg !360
// CHECK:STDOUT:   %5 = load i32, ptr %tuple.elem, align 4, !dbg !360
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f"(ptr %return, i32 %5), !dbg !360
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5e2774ad1ab0827f(ptr %temp1), !dbg !360
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2de7419c861e534c(ptr %temp), !dbg !360
// CHECK:STDOUT:   ret void, !dbg !360
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %0
// CHECK:STDOUT:   %payload2 = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %temp1, i32 0, i32 1, !dbg !360
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw [8 x i8], ptr %payload2, i32 0, i32 0, !dbg !360
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw { i64 }, ptr %Continue, i32 0, i32 0, !dbg !360
// CHECK:STDOUT:   %7 = load i64, ptr %tuple.elem3, align 8, !dbg !360
// CHECK:STDOUT:   call void @_CDiscard.Main.91c23f20d9f8e694(i64 %7), !dbg !363
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5e2774ad1ab0827f(ptr %temp1), !dbg !360
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2de7419c861e534c(ptr %temp), !dbg !360
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp4), !dbg !366
// CHECK:STDOUT:   call void @_CStep.Main.91c23f20d9f8e694(ptr %temp4, i64 %x, i1 %failB, i32 202), !dbg !366
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp5), !dbg !366
// CHECK:STDOUT:   call void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f"(ptr %temp5, ptr %temp4), !dbg !366
// CHECK:STDOUT:   %discriminant6 = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %temp5, i32 0, i32 0, !dbg !366
// CHECK:STDOUT:   %8 = load i8, ptr %discriminant6, align 1, !dbg !366
// CHECK:STDOUT:   %9 = trunc i8 %8 to i1, !dbg !366
// CHECK:STDOUT:   %10 = icmp eq i1 true, %9, !dbg !366
// CHECK:STDOUT:   br i1 %10, label %11, label %13, !dbg !366
// CHECK:STDOUT:
// CHECK:STDOUT: 11:                                               ; preds = %6
// CHECK:STDOUT:   %payload7 = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %temp5, i32 0, i32 1, !dbg !366
// CHECK:STDOUT:   %Break8 = getelementptr inbounds nuw [8 x i8], ptr %payload7, i32 0, i32 0, !dbg !366
// CHECK:STDOUT:   %tuple.elem9 = getelementptr inbounds nuw { i32 }, ptr %Break8, i32 0, i32 0, !dbg !366
// CHECK:STDOUT:   %12 = load i32, ptr %tuple.elem9, align 4, !dbg !366
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f"(ptr %return, i32 %12), !dbg !366
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5e2774ad1ab0827f(ptr %temp5), !dbg !366
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2de7419c861e534c(ptr %temp4), !dbg !366
// CHECK:STDOUT:   ret void, !dbg !366
// CHECK:STDOUT:
// CHECK:STDOUT: 13:                                               ; preds = %6
// CHECK:STDOUT:   %payload10 = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %temp5, i32 0, i32 1, !dbg !366
// CHECK:STDOUT:   %Continue11 = getelementptr inbounds nuw [8 x i8], ptr %payload10, i32 0, i32 0, !dbg !366
// CHECK:STDOUT:   %tuple.elem12 = getelementptr inbounds nuw { i64 }, ptr %Continue11, i32 0, i32 0, !dbg !366
// CHECK:STDOUT:   %14 = load i64, ptr %tuple.elem12, align 8, !dbg !366
// CHECK:STDOUT:   call void @_CDiscard.Main.91c23f20d9f8e694(i64 %14), !dbg !367
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5e2774ad1ab0827f(ptr %temp5), !dbg !366
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2de7419c861e534c(ptr %temp4), !dbg !366
// CHECK:STDOUT:   call void @_CSuccess.MyResult.Main.a4a224ad0e73390f(ptr %return, i64 %x), !dbg !369
// CHECK:STDOUT:   ret void, !dbg !372
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.MyResult.Main.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %_) #0 !dbg !374 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 0, !dbg !376
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 1, !dbg !376
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw [8 x i8], ptr %payload, i32 0, i32 0, !dbg !376
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !376
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @MyResult.val.ef8.anon, i64 16, i1 false), !dbg !376
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Failure, align 4, !dbg !376
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Failure, i32 0, i32 0, !dbg !376
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !376
// CHECK:STDOUT:   ret void, !dbg !376
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.9a03059f269926ed(ptr %t) #0 !dbg !378 {
// CHECK:STDOUT:   ret void, !dbg !383
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.683e91aa5cb6291e(ptr %t) #0 !dbg !385 {
// CHECK:STDOUT:   call void @"_COp.fbfec9237e340416:core.SubobjectDestroy.Core"(ptr %t), !dbg !389
// CHECK:STDOUT:   ret void, !dbg !390
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.439a99e87770921f(ptr %t) #0 !dbg !392 {
// CHECK:STDOUT:   ret void, !dbg !397
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.a7d5cdd6929654cf(ptr %t) #0 !dbg !399 {
// CHECK:STDOUT:   call void @"_COp.145e0df2f214d23b:core.SubobjectDestroy.Core"(ptr %t), !dbg !403
// CHECK:STDOUT:   ret void, !dbg !404
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.a666593c198d3006(ptr %t) #0 !dbg !406 {
// CHECK:STDOUT:   ret void, !dbg !411
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ac01ab23cf5721da(ptr %t) #0 !dbg !413 {
// CHECK:STDOUT:   call void @"_COp.54ea55a49cc0ed1d:core.SubobjectDestroy.Core"(ptr %t), !dbg !417
// CHECK:STDOUT:   ret void, !dbg !418
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.c622960fd198ffb6(ptr %t) #0 !dbg !420 {
// CHECK:STDOUT:   call void @"_COp.5bfbc533f4e7314a:core.SubobjectDestroy.Core"(ptr %t), !dbg !424
// CHECK:STDOUT:   ret void, !dbg !425
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CLibCall32.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>), i32, i1, i1)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CStep.Main.55456748a8a2eb70(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %x, i1 %fail, i32 %tag) #0 !dbg !427 {
// CHECK:STDOUT:   br i1 %fail, label %1, label %2, !dbg !437
// CHECK:STDOUT:
// CHECK:STDOUT: 1:                                                ; preds = %0
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %tag), !dbg !439
// CHECK:STDOUT:   ret void, !dbg !440
// CHECK:STDOUT:
// CHECK:STDOUT: 2:                                                ; preds = %0
// CHECK:STDOUT:   call void @_CSuccess.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %x), !dbg !442
// CHECK:STDOUT:   ret void, !dbg !443
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %self) #0 !dbg !445 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !451
// CHECK:STDOUT:   %1 = load i8, ptr %discriminant, align 1, !dbg !451
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !451
// CHECK:STDOUT:   %3 = icmp eq i1 false, %2, !dbg !451
// CHECK:STDOUT:   br i1 %3, label %4, label %6, !dbg !451
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !451
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !451
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Success, i32 0, i32 0, !dbg !451
// CHECK:STDOUT:   %5 = load i32, ptr %tuple.elem, align 4, !dbg !451
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %5), !dbg !454
// CHECK:STDOUT:   ret void, !dbg !455
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %0
// CHECK:STDOUT:   %discriminant1 = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !456
// CHECK:STDOUT:   %7 = load i8, ptr %discriminant1, align 1, !dbg !456
// CHECK:STDOUT:   %8 = trunc i8 %7 to i1, !dbg !456
// CHECK:STDOUT:   %9 = icmp eq i1 true, %8, !dbg !456
// CHECK:STDOUT:   br i1 %9, label %10, label %12, !dbg !456
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %6
// CHECK:STDOUT:   %payload2 = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !456
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw [4 x i8], ptr %payload2, i32 0, i32 0, !dbg !456
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw { i32 }, ptr %Failure, i32 0, i32 0, !dbg !456
// CHECK:STDOUT:   %11 = load i32, ptr %tuple.elem3, align 4, !dbg !456
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %11), !dbg !459
// CHECK:STDOUT:   ret void, !dbg !460
// CHECK:STDOUT:
// CHECK:STDOUT: 12:                                               ; preds = %6
// CHECK:STDOUT:   call void @_CDiverge.Main.a9c369c80517c4e9(ptr %return), !dbg !462
// CHECK:STDOUT:   ret void, !dbg !463
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %e) #0 !dbg !465 {
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %e), !dbg !471
// CHECK:STDOUT:   ret void, !dbg !472
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.24aacff74ab00e83(ptr %t) #0 !dbg !474 {
// CHECK:STDOUT:   call void @"_COp.dfcd38aebaea6da4:core.SubobjectDestroy.Core"(ptr %t), !dbg !478
// CHECK:STDOUT:   ret void, !dbg !479
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.2f65f1999a41812c(ptr %t) #0 !dbg !481 {
// CHECK:STDOUT:   call void @"_COp.0b0ec726befdeb0c:core.SubobjectDestroy.Core"(ptr %t), !dbg !485
// CHECK:STDOUT:   ret void, !dbg !486
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDiscard.Main.55456748a8a2eb70(i32 %_) #0 !dbg !488 {
// CHECK:STDOUT:   ret void, !dbg !491
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.MyResult.Main.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !493 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !495
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !495
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !495
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !496
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @MyResult.val.dec.anon, i64 8, i1 false), !dbg !495
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Success, align 4, !dbg !495
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Success, i32 0, i32 0, !dbg !496
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !496
// CHECK:STDOUT:   ret void, !dbg !495
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CStep.Main.91c23f20d9f8e694(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i64 %x, i1 %fail, i32 %tag) #0 !dbg !498 {
// CHECK:STDOUT:   br i1 %fail, label %1, label %2, !dbg !508
// CHECK:STDOUT:
// CHECK:STDOUT: 1:                                                ; preds = %0
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.a4a224ad0e73390f(ptr %return, i32 %tag), !dbg !510
// CHECK:STDOUT:   ret void, !dbg !511
// CHECK:STDOUT:
// CHECK:STDOUT: 2:                                                ; preds = %0
// CHECK:STDOUT:   call void @_CSuccess.MyResult.Main.a4a224ad0e73390f(ptr %return, i64 %x), !dbg !513
// CHECK:STDOUT:   ret void, !dbg !514
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f"(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %self) #0 !dbg !516 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 0, !dbg !522
// CHECK:STDOUT:   %1 = load i8, ptr %discriminant, align 1, !dbg !522
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !522
// CHECK:STDOUT:   %3 = icmp eq i1 false, %2, !dbg !522
// CHECK:STDOUT:   br i1 %3, label %4, label %6, !dbg !522
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 1, !dbg !522
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw [8 x i8], ptr %payload, i32 0, i32 0, !dbg !522
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i64 }, ptr %Success, i32 0, i32 0, !dbg !522
// CHECK:STDOUT:   %5 = load i64, ptr %tuple.elem, align 8, !dbg !522
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.a4a224ad0e73390f(ptr %return, i64 %5), !dbg !525
// CHECK:STDOUT:   ret void, !dbg !526
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %0
// CHECK:STDOUT:   %discriminant1 = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 0, !dbg !527
// CHECK:STDOUT:   %7 = load i8, ptr %discriminant1, align 1, !dbg !527
// CHECK:STDOUT:   %8 = trunc i8 %7 to i1, !dbg !527
// CHECK:STDOUT:   %9 = icmp eq i1 true, %8, !dbg !527
// CHECK:STDOUT:   br i1 %9, label %10, label %12, !dbg !527
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %6
// CHECK:STDOUT:   %payload2 = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 1, !dbg !527
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw [8 x i8], ptr %payload2, i32 0, i32 0, !dbg !527
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw { i32 }, ptr %Failure, i32 0, i32 0, !dbg !527
// CHECK:STDOUT:   %11 = load i32, ptr %tuple.elem3, align 4, !dbg !527
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.a4a224ad0e73390f(ptr %return, i32 %11), !dbg !530
// CHECK:STDOUT:   ret void, !dbg !531
// CHECK:STDOUT:
// CHECK:STDOUT: 12:                                               ; preds = %6
// CHECK:STDOUT:   call void @_CDiverge.Main.c67e0cf85097b68f(ptr %return), !dbg !533
// CHECK:STDOUT:   ret void, !dbg !534
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f"(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %e) #0 !dbg !536 {
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.a4a224ad0e73390f(ptr %return, i32 %e), !dbg !542
// CHECK:STDOUT:   ret void, !dbg !543
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.5e2774ad1ab0827f(ptr %t) #0 !dbg !545 {
// CHECK:STDOUT:   call void @"_COp.4c2dcbdc8f40effe:core.SubobjectDestroy.Core"(ptr %t), !dbg !549
// CHECK:STDOUT:   ret void, !dbg !550
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.2de7419c861e534c(ptr %t) #0 !dbg !552 {
// CHECK:STDOUT:   call void @"_COp.98d610eca92646de:core.SubobjectDestroy.Core"(ptr %t), !dbg !556
// CHECK:STDOUT:   ret void, !dbg !557
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDiscard.Main.91c23f20d9f8e694(i64 %_) #0 !dbg !559 {
// CHECK:STDOUT:   ret void, !dbg !562
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.MyResult.Main.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i64 %_) #0 !dbg !564 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 0, !dbg !566
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 1, !dbg !566
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw [8 x i8], ptr %payload, i32 0, i32 0, !dbg !566
// CHECK:STDOUT:   %tuple.init = insertvalue { i64 } poison, i64 %_, 0, !dbg !567
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @MyResult.val.2c7.anon, i64 16, i1 false), !dbg !566
// CHECK:STDOUT:   store { i64 } %tuple.init, ptr %Success, align 8, !dbg !566
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i64 }, ptr %Success, i32 0, i32 0, !dbg !567
// CHECK:STDOUT:   store i64 %_, ptr %tuple.elem, align 8, !dbg !567
// CHECK:STDOUT:   ret void, !dbg !566
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !569 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !571
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !571
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !571
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !571
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @MyResult.val.8a4.anon, i64 8, i1 false), !dbg !571
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Failure, align 4, !dbg !571
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Failure, i32 0, i32 0, !dbg !571
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !571
// CHECK:STDOUT:   ret void, !dbg !571
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !573 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !575
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !575
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !575
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !576
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.43d.anon, i64 8, i1 false), !dbg !575
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Continue, align 4, !dbg !575
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Continue, i32 0, i32 0, !dbg !576
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !576
// CHECK:STDOUT:   ret void, !dbg !575
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !578 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !580
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !580
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !580
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !580
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.d96.anon, i64 8, i1 false), !dbg !580
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !580
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Break, i32 0, i32 0, !dbg !580
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !580
// CHECK:STDOUT:   ret void, !dbg !580
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDiverge.Main.a9c369c80517c4e9(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return) #0 !dbg !582 {
// CHECK:STDOUT:   call void @_CDiverge.Main.a9c369c80517c4e9(ptr %return), !dbg !585
// CHECK:STDOUT:   ret void, !dbg !586
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i64 %_) #0 !dbg !587 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 0, !dbg !589
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 1, !dbg !589
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw [8 x i8], ptr %payload, i32 0, i32 0, !dbg !589
// CHECK:STDOUT:   %tuple.init = insertvalue { i64 } poison, i64 %_, 0, !dbg !590
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @ControlFlow.val.41a.anon, i64 16, i1 false), !dbg !589
// CHECK:STDOUT:   store { i64 } %tuple.init, ptr %Continue, align 8, !dbg !589
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i64 }, ptr %Continue, i32 0, i32 0, !dbg !590
// CHECK:STDOUT:   store i64 %_, ptr %tuple.elem, align 8, !dbg !590
// CHECK:STDOUT:   ret void, !dbg !589
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %_) #0 !dbg !592 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 0, !dbg !594
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 1, !dbg !594
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw [8 x i8], ptr %payload, i32 0, i32 0, !dbg !594
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !594
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @ControlFlow.val.305.anon, i64 16, i1 false), !dbg !594
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !594
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Break, i32 0, i32 0, !dbg !594
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !594
// CHECK:STDOUT:   ret void, !dbg !594
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDiverge.Main.c67e0cf85097b68f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return) #0 !dbg !596 {
// CHECK:STDOUT:   call void @_CDiverge.Main.c67e0cf85097b68f(ptr %return), !dbg !599
// CHECK:STDOUT:   ret void, !dbg !600
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.439a99e87770921f, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 7, 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CStep.Main.55456748a8a2eb70, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.24aacff74ab00e83, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.2f65f1999a41812c, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CDiscard.Main.55456748a8a2eb70, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSuccess.MyResult.Main.0f3e15a21cc8e963, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CStep.Main.91c23f20d9f8e694, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.5e2774ad1ab0827f, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.2de7419c861e534c, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CDiscard.Main.91c23f20d9f8e694, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSuccess.MyResult.Main.a4a224ad0e73390f, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 0, 1, 2, 3, 4, 7, 6, 5 }
// CHECK:STDOUT: uselistorder ptr @_CFailure.MyResult.Main.0f3e15a21cc8e963, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!209}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 1, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{!8, !7, !8, !8}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = !{null, !8}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !31 = !{null, !7}
// CHECK:STDOUT: !32 = !DISubroutineType(types: !31)
// CHECK:STDOUT: !41 = !{null, !6}
// CHECK:STDOUT: !42 = !DISubroutineType(types: !41)
// CHECK:STDOUT: !72 = !{!8, !7, !8, !7}
// CHECK:STDOUT: !73 = !DISubroutineType(types: !72)
// CHECK:STDOUT: !74 = !{!8, !8}
// CHECK:STDOUT: !75 = !DISubroutineType(types: !74)
// CHECK:STDOUT: !76 = !{!8, !7}
// CHECK:STDOUT: !77 = !DISubroutineType(types: !76)
// CHECK:STDOUT: !87 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !152 = !{!8}
// CHECK:STDOUT: !153 = !DISubroutineType(types: !152)
// CHECK:STDOUT: !193 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !208 = !DIFile(filename: "use.carbon", directory: "")
// CHECK:STDOUT: !209 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !208, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !210 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !211 = !{!8, !210, !8, !8}
// CHECK:STDOUT: !212 = !DISubroutineType(types: !211)
// CHECK:STDOUT: !213 = !{!7, !8}
// CHECK:STDOUT: !214 = !DISubroutineType(types: !213)
// CHECK:STDOUT: !215 = distinct !DISubprogram(name: "Call32", linkageName: "_CCall32.Main", scope: null, file: !208, line: 6, type: !10, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !229)
// CHECK:STDOUT: !216 = !DILocalVariable(arg: 1, scope: !215, type: !7)
// CHECK:STDOUT: !217 = !DILocalVariable(arg: 2, scope: !215, type: !8)
// CHECK:STDOUT: !218 = !DILocalVariable(arg: 3, scope: !215, type: !8)
// CHECK:STDOUT: !227 = !DILocation(line: 7, column: 10, scope: !215)
// CHECK:STDOUT: !228 = !DILocation(line: 7, column: 3, scope: !215)
// CHECK:STDOUT: !229 = !{!216, !217, !218}
// CHECK:STDOUT: !230 = distinct !DISubprogram(name: "Call64", linkageName: "_CCall64.Main", scope: null, file: !208, line: 10, type: !212, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !244)
// CHECK:STDOUT: !231 = !DILocalVariable(arg: 1, scope: !230, type: !210)
// CHECK:STDOUT: !232 = !DILocalVariable(arg: 2, scope: !230, type: !8)
// CHECK:STDOUT: !233 = !DILocalVariable(arg: 3, scope: !230, type: !8)
// CHECK:STDOUT: !242 = !DILocation(line: 11, column: 10, scope: !230)
// CHECK:STDOUT: !243 = !DILocation(line: 11, column: 3, scope: !230)
// CHECK:STDOUT: !244 = !{!231, !232, !233}
// CHECK:STDOUT: !245 = distinct !DISubprogram(name: "MakeErr64", linkageName: "_CMakeErr64.Main", scope: null, file: !208, line: 17, type: !77, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !253)
// CHECK:STDOUT: !246 = !DILocalVariable(arg: 1, scope: !245, type: !7)
// CHECK:STDOUT: !251 = !DILocation(line: 18, column: 10, scope: !245)
// CHECK:STDOUT: !252 = !DILocation(line: 18, column: 3, scope: !245)
// CHECK:STDOUT: !253 = !{!246}
// CHECK:STDOUT: !254 = distinct !DISubprogram(name: "ReadErr64", linkageName: "_CReadErr64.Main", scope: null, file: !208, line: 23, type: !214, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !269)
// CHECK:STDOUT: !255 = !DILocalVariable(arg: 1, scope: !254, type: !8)
// CHECK:STDOUT: !260 = !DILocation(line: 31, column: 5, scope: !254)
// CHECK:STDOUT: !262 = !DILocation(line: 31, column: 32, scope: !254)
// CHECK:STDOUT: !263 = !DILocation(line: 32, column: 5, scope: !254)
// CHECK:STDOUT: !266 = !DILocation(line: 32, column: 32, scope: !254)
// CHECK:STDOUT: !268 = !DILocation(line: 35, column: 3, scope: !254)
// CHECK:STDOUT: !269 = !{!255}
// CHECK:STDOUT: !270 = distinct !DISubprogram(name: "Op", linkageName: "_COp.294984b7f996c3ff:core.SubobjectDestroy.Core", scope: null, file: !4, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !273)
// CHECK:STDOUT: !271 = !DILocalVariable(arg: 1, scope: !270, type: !8)
// CHECK:STDOUT: !272 = !DILocation(line: 42, column: 11, scope: !270)
// CHECK:STDOUT: !273 = !{!271}
// CHECK:STDOUT: !274 = distinct !DISubprogram(name: "Op", linkageName: "_COp.fbfec9237e340416:core.SubobjectDestroy.Core", scope: null, file: !4, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !277)
// CHECK:STDOUT: !275 = !DILocalVariable(arg: 1, scope: !274, type: !8)
// CHECK:STDOUT: !276 = !DILocation(line: 42, column: 11, scope: !274)
// CHECK:STDOUT: !277 = !{!275}
// CHECK:STDOUT: !278 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e33fb34f447ca54e:core.SubobjectDestroy.Core", scope: null, file: !4, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !281)
// CHECK:STDOUT: !279 = !DILocalVariable(arg: 1, scope: !278, type: !8)
// CHECK:STDOUT: !280 = !DILocation(line: 42, column: 11, scope: !278)
// CHECK:STDOUT: !281 = !{!279}
// CHECK:STDOUT: !282 = distinct !DISubprogram(name: "Op", linkageName: "_COp.dfcd38aebaea6da4:core.SubobjectDestroy.Core", scope: null, file: !4, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !285)
// CHECK:STDOUT: !283 = !DILocalVariable(arg: 1, scope: !282, type: !8)
// CHECK:STDOUT: !284 = !DILocation(line: 42, column: 11, scope: !282)
// CHECK:STDOUT: !285 = !{!283}
// CHECK:STDOUT: !286 = distinct !DISubprogram(name: "Op", linkageName: "_COp.145e0df2f214d23b:core.SubobjectDestroy.Core", scope: null, file: !4, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !289)
// CHECK:STDOUT: !287 = !DILocalVariable(arg: 1, scope: !286, type: !8)
// CHECK:STDOUT: !288 = !DILocation(line: 42, column: 11, scope: !286)
// CHECK:STDOUT: !289 = !{!287}
// CHECK:STDOUT: !290 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6bcdea630c5254f8:core.SubobjectDestroy.Core", scope: null, file: !4, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !293)
// CHECK:STDOUT: !291 = !DILocalVariable(arg: 1, scope: !290, type: !8)
// CHECK:STDOUT: !292 = !DILocation(line: 42, column: 11, scope: !290)
// CHECK:STDOUT: !293 = !{!291}
// CHECK:STDOUT: !294 = distinct !DISubprogram(name: "Op", linkageName: "_COp.0b0ec726befdeb0c:core.SubobjectDestroy.Core", scope: null, file: !4, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !297)
// CHECK:STDOUT: !295 = !DILocalVariable(arg: 1, scope: !294, type: !8)
// CHECK:STDOUT: !296 = !DILocation(line: 42, column: 11, scope: !294)
// CHECK:STDOUT: !297 = !{!295}
// CHECK:STDOUT: !298 = distinct !DISubprogram(name: "Op", linkageName: "_COp.27c414d4bd6d10a2:core.SubobjectDestroy.Core", scope: null, file: !4, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !303)
// CHECK:STDOUT: !299 = !DILocalVariable(arg: 1, scope: !298, type: !8)
// CHECK:STDOUT: !300 = !DILocation(line: 42, column: 11, scope: !298)
// CHECK:STDOUT: !301 = !{null, !210}
// CHECK:STDOUT: !302 = !DISubroutineType(types: !301)
// CHECK:STDOUT: !303 = !{!299}
// CHECK:STDOUT: !304 = distinct !DISubprogram(name: "Op", linkageName: "_COp.54ea55a49cc0ed1d:core.SubobjectDestroy.Core", scope: null, file: !4, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !307)
// CHECK:STDOUT: !305 = !DILocalVariable(arg: 1, scope: !304, type: !8)
// CHECK:STDOUT: !306 = !DILocation(line: 42, column: 11, scope: !304)
// CHECK:STDOUT: !307 = !{!305}
// CHECK:STDOUT: !308 = distinct !DISubprogram(name: "Op", linkageName: "_COp.1d85cbdc79ab1b14:core.SubobjectDestroy.Core", scope: null, file: !4, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !311)
// CHECK:STDOUT: !309 = !DILocalVariable(arg: 1, scope: !308, type: !8)
// CHECK:STDOUT: !310 = !DILocation(line: 42, column: 11, scope: !308)
// CHECK:STDOUT: !311 = !{!309}
// CHECK:STDOUT: !312 = distinct !DISubprogram(name: "Op", linkageName: "_COp.4c2dcbdc8f40effe:core.SubobjectDestroy.Core", scope: null, file: !4, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !315)
// CHECK:STDOUT: !313 = !DILocalVariable(arg: 1, scope: !312, type: !8)
// CHECK:STDOUT: !314 = !DILocation(line: 42, column: 11, scope: !312)
// CHECK:STDOUT: !315 = !{!313}
// CHECK:STDOUT: !316 = distinct !DISubprogram(name: "Op", linkageName: "_COp.5bfbc533f4e7314a:core.SubobjectDestroy.Core", scope: null, file: !4, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !319)
// CHECK:STDOUT: !317 = !DILocalVariable(arg: 1, scope: !316, type: !8)
// CHECK:STDOUT: !318 = !DILocation(line: 42, column: 11, scope: !316)
// CHECK:STDOUT: !319 = !{!317}
// CHECK:STDOUT: !320 = distinct !DISubprogram(name: "Op", linkageName: "_COp.286631fc842f6a20:core.SubobjectDestroy.Core", scope: null, file: !4, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !323)
// CHECK:STDOUT: !321 = !DILocalVariable(arg: 1, scope: !320, type: !8)
// CHECK:STDOUT: !322 = !DILocation(line: 42, column: 11, scope: !320)
// CHECK:STDOUT: !323 = !{!321}
// CHECK:STDOUT: !324 = distinct !DISubprogram(name: "Op", linkageName: "_COp.98d610eca92646de:core.SubobjectDestroy.Core", scope: null, file: !4, line: 42, type: !12, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !327)
// CHECK:STDOUT: !325 = !DILocalVariable(arg: 1, scope: !324, type: !8)
// CHECK:STDOUT: !326 = !DILocation(line: 42, column: 11, scope: !324)
// CHECK:STDOUT: !327 = !{!325}
// CHECK:STDOUT: !328 = distinct !DISubprogram(name: "Chain", linkageName: "_CChain.Main.55456748a8a2eb70", scope: null, file: !4, line: 41, type: !10, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !348)
// CHECK:STDOUT: !329 = !DILocalVariable(arg: 1, scope: !328, type: !7)
// CHECK:STDOUT: !330 = !DILocalVariable(arg: 2, scope: !328, type: !8)
// CHECK:STDOUT: !331 = !DILocalVariable(arg: 3, scope: !328, type: !8)
// CHECK:STDOUT: !339 = !DILocation(line: 42, column: 11, scope: !328)
// CHECK:STDOUT: !340 = !DILocation(line: 42, column: 3, scope: !328)
// CHECK:STDOUT: !343 = !DILocation(line: 43, column: 11, scope: !328)
// CHECK:STDOUT: !344 = !DILocation(line: 43, column: 3, scope: !328)
// CHECK:STDOUT: !346 = !DILocation(line: 44, column: 10, scope: !328)
// CHECK:STDOUT: !347 = !DILocation(line: 44, column: 3, scope: !328)
// CHECK:STDOUT: !348 = !{!329, !330, !331}
// CHECK:STDOUT: !349 = distinct !DISubprogram(name: "Chain", linkageName: "_CChain.Main.91c23f20d9f8e694", scope: null, file: !4, line: 41, type: !212, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !373)
// CHECK:STDOUT: !350 = !DILocalVariable(arg: 1, scope: !349, type: !210)
// CHECK:STDOUT: !351 = !DILocalVariable(arg: 2, scope: !349, type: !8)
// CHECK:STDOUT: !352 = !DILocalVariable(arg: 3, scope: !349, type: !8)
// CHECK:STDOUT: !360 = !DILocation(line: 42, column: 11, scope: !349)
// CHECK:STDOUT: !361 = !{!8, !210, !8, !7}
// CHECK:STDOUT: !362 = !DISubroutineType(types: !361)
// CHECK:STDOUT: !363 = !DILocation(line: 42, column: 3, scope: !349)
// CHECK:STDOUT: !366 = !DILocation(line: 43, column: 11, scope: !349)
// CHECK:STDOUT: !367 = !DILocation(line: 43, column: 3, scope: !349)
// CHECK:STDOUT: !369 = !DILocation(line: 44, column: 10, scope: !349)
// CHECK:STDOUT: !370 = !{!8, !210}
// CHECK:STDOUT: !371 = !DISubroutineType(types: !370)
// CHECK:STDOUT: !372 = !DILocation(line: 44, column: 3, scope: !349)
// CHECK:STDOUT: !373 = !{!350, !351, !352}
// CHECK:STDOUT: !374 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.MyResult.Main.a4a224ad0e73390f", scope: null, file: !4, line: 3, type: !77, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !377)
// CHECK:STDOUT: !375 = !DILocalVariable(arg: 1, scope: !374, type: !7)
// CHECK:STDOUT: !376 = !DILocation(line: 3, column: 1, scope: !374)
// CHECK:STDOUT: !377 = !{!375}
// CHECK:STDOUT: !378 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.9a03059f269926ed", scope: null, file: !87, line: 36, type: !32, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !384)
// CHECK:STDOUT: !379 = !DILocalVariable(arg: 1, scope: !378, type: !7)
// CHECK:STDOUT: !383 = !DILocation(line: 36, column: 1, scope: !378)
// CHECK:STDOUT: !384 = !{!379}
// CHECK:STDOUT: !385 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.683e91aa5cb6291e", scope: null, file: !87, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !391)
// CHECK:STDOUT: !386 = !DILocalVariable(arg: 1, scope: !385, type: !8)
// CHECK:STDOUT: !389 = !DILocation(line: 38, column: 5, scope: !385)
// CHECK:STDOUT: !390 = !DILocation(line: 36, column: 1, scope: !385)
// CHECK:STDOUT: !391 = !{!386}
// CHECK:STDOUT: !392 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.439a99e87770921f", scope: null, file: !87, line: 36, type: !42, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !398)
// CHECK:STDOUT: !393 = !DILocalVariable(arg: 1, scope: !392, type: !6)
// CHECK:STDOUT: !397 = !DILocation(line: 36, column: 1, scope: !392)
// CHECK:STDOUT: !398 = !{!393}
// CHECK:STDOUT: !399 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.a7d5cdd6929654cf", scope: null, file: !87, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !405)
// CHECK:STDOUT: !400 = !DILocalVariable(arg: 1, scope: !399, type: !8)
// CHECK:STDOUT: !403 = !DILocation(line: 38, column: 5, scope: !399)
// CHECK:STDOUT: !404 = !DILocation(line: 36, column: 1, scope: !399)
// CHECK:STDOUT: !405 = !{!400}
// CHECK:STDOUT: !406 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.a666593c198d3006", scope: null, file: !87, line: 36, type: !302, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !412)
// CHECK:STDOUT: !407 = !DILocalVariable(arg: 1, scope: !406, type: !210)
// CHECK:STDOUT: !411 = !DILocation(line: 36, column: 1, scope: !406)
// CHECK:STDOUT: !412 = !{!407}
// CHECK:STDOUT: !413 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ac01ab23cf5721da", scope: null, file: !87, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !419)
// CHECK:STDOUT: !414 = !DILocalVariable(arg: 1, scope: !413, type: !8)
// CHECK:STDOUT: !417 = !DILocation(line: 38, column: 5, scope: !413)
// CHECK:STDOUT: !418 = !DILocation(line: 36, column: 1, scope: !413)
// CHECK:STDOUT: !419 = !{!414}
// CHECK:STDOUT: !420 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.c622960fd198ffb6", scope: null, file: !87, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !426)
// CHECK:STDOUT: !421 = !DILocalVariable(arg: 1, scope: !420, type: !8)
// CHECK:STDOUT: !424 = !DILocation(line: 38, column: 5, scope: !420)
// CHECK:STDOUT: !425 = !DILocation(line: 36, column: 1, scope: !420)
// CHECK:STDOUT: !426 = !{!421}
// CHECK:STDOUT: !427 = distinct !DISubprogram(name: "Step", linkageName: "_CStep.Main.55456748a8a2eb70", scope: null, file: !4, line: 29, type: !73, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !444)
// CHECK:STDOUT: !428 = !DILocalVariable(arg: 1, scope: !427, type: !7)
// CHECK:STDOUT: !429 = !DILocalVariable(arg: 2, scope: !427, type: !8)
// CHECK:STDOUT: !430 = !DILocalVariable(arg: 3, scope: !427, type: !7)
// CHECK:STDOUT: !437 = !DILocation(line: 30, column: 6, scope: !427)
// CHECK:STDOUT: !439 = !DILocation(line: 30, column: 22, scope: !427)
// CHECK:STDOUT: !440 = !DILocation(line: 30, column: 15, scope: !427)
// CHECK:STDOUT: !442 = !DILocation(line: 31, column: 10, scope: !427)
// CHECK:STDOUT: !443 = !DILocation(line: 31, column: 3, scope: !427)
// CHECK:STDOUT: !444 = !{!428, !429, !430}
// CHECK:STDOUT: !445 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", scope: null, file: !4, line: 15, type: !75, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !464)
// CHECK:STDOUT: !446 = !DILocalVariable(arg: 1, scope: !445, type: !8)
// CHECK:STDOUT: !451 = !DILocation(line: 17, column: 7, scope: !445)
// CHECK:STDOUT: !454 = !DILocation(line: 17, column: 39, scope: !445)
// CHECK:STDOUT: !455 = !DILocation(line: 17, column: 32, scope: !445)
// CHECK:STDOUT: !456 = !DILocation(line: 18, column: 7, scope: !445)
// CHECK:STDOUT: !459 = !DILocation(line: 18, column: 39, scope: !445)
// CHECK:STDOUT: !460 = !DILocation(line: 18, column: 32, scope: !445)
// CHECK:STDOUT: !462 = !DILocation(line: 22, column: 12, scope: !445)
// CHECK:STDOUT: !463 = !DILocation(line: 22, column: 5, scope: !445)
// CHECK:STDOUT: !464 = !{!446}
// CHECK:STDOUT: !465 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", scope: null, file: !4, line: 24, type: !77, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !473)
// CHECK:STDOUT: !466 = !DILocalVariable(arg: 1, scope: !465, type: !7)
// CHECK:STDOUT: !471 = !DILocation(line: 24, column: 39, scope: !465)
// CHECK:STDOUT: !472 = !DILocation(line: 24, column: 32, scope: !465)
// CHECK:STDOUT: !473 = !{!466}
// CHECK:STDOUT: !474 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.24aacff74ab00e83", scope: null, file: !87, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !480)
// CHECK:STDOUT: !475 = !DILocalVariable(arg: 1, scope: !474, type: !8)
// CHECK:STDOUT: !478 = !DILocation(line: 38, column: 5, scope: !474)
// CHECK:STDOUT: !479 = !DILocation(line: 36, column: 1, scope: !474)
// CHECK:STDOUT: !480 = !{!475}
// CHECK:STDOUT: !481 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.2f65f1999a41812c", scope: null, file: !87, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !487)
// CHECK:STDOUT: !482 = !DILocalVariable(arg: 1, scope: !481, type: !8)
// CHECK:STDOUT: !485 = !DILocation(line: 38, column: 5, scope: !481)
// CHECK:STDOUT: !486 = !DILocation(line: 36, column: 1, scope: !481)
// CHECK:STDOUT: !487 = !{!482}
// CHECK:STDOUT: !488 = distinct !DISubprogram(name: "Discard", linkageName: "_CDiscard.Main.55456748a8a2eb70", scope: null, file: !4, line: 36, type: !32, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !492)
// CHECK:STDOUT: !489 = !DILocalVariable(arg: 1, scope: !488, type: !7)
// CHECK:STDOUT: !491 = !DILocation(line: 36, column: 1, scope: !488)
// CHECK:STDOUT: !492 = !{!489}
// CHECK:STDOUT: !493 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.MyResult.Main.0f3e15a21cc8e963", scope: null, file: !4, line: 3, type: !77, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !497)
// CHECK:STDOUT: !494 = !DILocalVariable(arg: 1, scope: !493, type: !7)
// CHECK:STDOUT: !495 = !DILocation(line: 3, column: 1, scope: !493)
// CHECK:STDOUT: !496 = !DILocation(line: 4, column: 16, scope: !493)
// CHECK:STDOUT: !497 = !{!494}
// CHECK:STDOUT: !498 = distinct !DISubprogram(name: "Step", linkageName: "_CStep.Main.91c23f20d9f8e694", scope: null, file: !4, line: 29, type: !362, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !515)
// CHECK:STDOUT: !499 = !DILocalVariable(arg: 1, scope: !498, type: !210)
// CHECK:STDOUT: !500 = !DILocalVariable(arg: 2, scope: !498, type: !8)
// CHECK:STDOUT: !501 = !DILocalVariable(arg: 3, scope: !498, type: !7)
// CHECK:STDOUT: !508 = !DILocation(line: 30, column: 6, scope: !498)
// CHECK:STDOUT: !510 = !DILocation(line: 30, column: 22, scope: !498)
// CHECK:STDOUT: !511 = !DILocation(line: 30, column: 15, scope: !498)
// CHECK:STDOUT: !513 = !DILocation(line: 31, column: 10, scope: !498)
// CHECK:STDOUT: !514 = !DILocation(line: 31, column: 3, scope: !498)
// CHECK:STDOUT: !515 = !{!499, !500, !501}
// CHECK:STDOUT: !516 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f", scope: null, file: !4, line: 15, type: !75, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !535)
// CHECK:STDOUT: !517 = !DILocalVariable(arg: 1, scope: !516, type: !8)
// CHECK:STDOUT: !522 = !DILocation(line: 17, column: 7, scope: !516)
// CHECK:STDOUT: !525 = !DILocation(line: 17, column: 39, scope: !516)
// CHECK:STDOUT: !526 = !DILocation(line: 17, column: 32, scope: !516)
// CHECK:STDOUT: !527 = !DILocation(line: 18, column: 7, scope: !516)
// CHECK:STDOUT: !530 = !DILocation(line: 18, column: 39, scope: !516)
// CHECK:STDOUT: !531 = !DILocation(line: 18, column: 32, scope: !516)
// CHECK:STDOUT: !533 = !DILocation(line: 22, column: 12, scope: !516)
// CHECK:STDOUT: !534 = !DILocation(line: 22, column: 5, scope: !516)
// CHECK:STDOUT: !535 = !{!517}
// CHECK:STDOUT: !536 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f", scope: null, file: !4, line: 24, type: !77, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !544)
// CHECK:STDOUT: !537 = !DILocalVariable(arg: 1, scope: !536, type: !7)
// CHECK:STDOUT: !542 = !DILocation(line: 24, column: 39, scope: !536)
// CHECK:STDOUT: !543 = !DILocation(line: 24, column: 32, scope: !536)
// CHECK:STDOUT: !544 = !{!537}
// CHECK:STDOUT: !545 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.5e2774ad1ab0827f", scope: null, file: !87, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !551)
// CHECK:STDOUT: !546 = !DILocalVariable(arg: 1, scope: !545, type: !8)
// CHECK:STDOUT: !549 = !DILocation(line: 38, column: 5, scope: !545)
// CHECK:STDOUT: !550 = !DILocation(line: 36, column: 1, scope: !545)
// CHECK:STDOUT: !551 = !{!546}
// CHECK:STDOUT: !552 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.2de7419c861e534c", scope: null, file: !87, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !558)
// CHECK:STDOUT: !553 = !DILocalVariable(arg: 1, scope: !552, type: !8)
// CHECK:STDOUT: !556 = !DILocation(line: 38, column: 5, scope: !552)
// CHECK:STDOUT: !557 = !DILocation(line: 36, column: 1, scope: !552)
// CHECK:STDOUT: !558 = !{!553}
// CHECK:STDOUT: !559 = distinct !DISubprogram(name: "Discard", linkageName: "_CDiscard.Main.91c23f20d9f8e694", scope: null, file: !4, line: 36, type: !302, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !563)
// CHECK:STDOUT: !560 = !DILocalVariable(arg: 1, scope: !559, type: !210)
// CHECK:STDOUT: !562 = !DILocation(line: 36, column: 1, scope: !559)
// CHECK:STDOUT: !563 = !{!560}
// CHECK:STDOUT: !564 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.MyResult.Main.a4a224ad0e73390f", scope: null, file: !4, line: 3, type: !371, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !568)
// CHECK:STDOUT: !565 = !DILocalVariable(arg: 1, scope: !564, type: !210)
// CHECK:STDOUT: !566 = !DILocation(line: 3, column: 1, scope: !564)
// CHECK:STDOUT: !567 = !DILocation(line: 4, column: 16, scope: !564)
// CHECK:STDOUT: !568 = !{!565}
// CHECK:STDOUT: !569 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.MyResult.Main.0f3e15a21cc8e963", scope: null, file: !4, line: 3, type: !77, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !572)
// CHECK:STDOUT: !570 = !DILocalVariable(arg: 1, scope: !569, type: !7)
// CHECK:STDOUT: !571 = !DILocation(line: 3, column: 1, scope: !569)
// CHECK:STDOUT: !572 = !{!570}
// CHECK:STDOUT: !573 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !193, line: 21, type: !77, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !577)
// CHECK:STDOUT: !574 = !DILocalVariable(arg: 1, scope: !573, type: !7)
// CHECK:STDOUT: !575 = !DILocation(line: 21, column: 1, scope: !573)
// CHECK:STDOUT: !576 = !DILocation(line: 22, column: 21, scope: !573)
// CHECK:STDOUT: !577 = !{!574}
// CHECK:STDOUT: !578 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !193, line: 21, type: !77, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !581)
// CHECK:STDOUT: !579 = !DILocalVariable(arg: 1, scope: !578, type: !7)
// CHECK:STDOUT: !580 = !DILocation(line: 21, column: 1, scope: !578)
// CHECK:STDOUT: !581 = !{!579}
// CHECK:STDOUT: !582 = distinct !DISubprogram(name: "Diverge", linkageName: "_CDiverge.Main.a9c369c80517c4e9", scope: null, file: !4, line: 11, type: !153, spFlags: DISPFlagDefinition, unit: !209)
// CHECK:STDOUT: !585 = !DILocation(line: 11, column: 45, scope: !582)
// CHECK:STDOUT: !586 = !DILocation(line: 11, column: 38, scope: !582)
// CHECK:STDOUT: !587 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.a4a224ad0e73390f", scope: null, file: !193, line: 21, type: !371, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !591)
// CHECK:STDOUT: !588 = !DILocalVariable(arg: 1, scope: !587, type: !210)
// CHECK:STDOUT: !589 = !DILocation(line: 21, column: 1, scope: !587)
// CHECK:STDOUT: !590 = !DILocation(line: 22, column: 21, scope: !587)
// CHECK:STDOUT: !591 = !{!588}
// CHECK:STDOUT: !592 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.a4a224ad0e73390f", scope: null, file: !193, line: 21, type: !77, spFlags: DISPFlagDefinition, unit: !209, retainedNodes: !595)
// CHECK:STDOUT: !593 = !DILocalVariable(arg: 1, scope: !592, type: !7)
// CHECK:STDOUT: !594 = !DILocation(line: 21, column: 1, scope: !592)
// CHECK:STDOUT: !595 = !{!593}
// CHECK:STDOUT: !596 = distinct !DISubprogram(name: "Diverge", linkageName: "_CDiverge.Main.c67e0cf85097b68f", scope: null, file: !4, line: 11, type: !153, spFlags: DISPFlagDefinition, unit: !209)
// CHECK:STDOUT: !599 = !DILocation(line: 11, column: 45, scope: !596)
// CHECK:STDOUT: !600 = !DILocation(line: 11, column: 38, scope: !596)
// CHECK:STDOUT:
