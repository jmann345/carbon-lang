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
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @MyResult.val.dec.loc3_35.7 = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @MyResult.val.8a4.loc3_35.7 = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @ControlFlow.val.43d.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.d96.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CLibCall32.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %x, i1 %failA, i1 %failB) #0 !dbg !11 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CChain.Main.55456748a8a2eb70(ptr %return, i32 %x, i1 %failA, i1 %failB), !dbg !23
// CHECK:STDOUT:   ret void, !dbg !24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CChain.Main.55456748a8a2eb70(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %x, i1 %failA, i1 %failB) #0 !dbg !26 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc42_29.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !37
// CHECK:STDOUT:   %.loc42_30.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !37
// CHECK:STDOUT:   %.loc43_29.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !51
// CHECK:STDOUT:   %.loc43_30.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !51
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc42_29.1.temp), !dbg !37
// CHECK:STDOUT:   call void @_CStep.Main.55456748a8a2eb70(ptr %.loc42_29.1.temp, i32 %x, i1 %failA, i32 101), !dbg !37
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc42_30.1.temp), !dbg !37
// CHECK:STDOUT:   call void @"_CBranch.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963"(ptr %.loc42_30.1.temp, ptr %.loc42_29.1.temp), !dbg !37
// CHECK:STDOUT:   %.loc42_30.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc42_30.1.temp, i64 0, !dbg !37
// CHECK:STDOUT:   %.loc42_30.6 = load i8, ptr %.loc42_30.5.discriminant, align 1, !dbg !37
// CHECK:STDOUT:   %.loc42_30.61 = trunc i8 %.loc42_30.6 to i1, !dbg !37
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc42 = icmp eq i1 true, %.loc42_30.61, !dbg !37
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc42, label %.loc42_30.1, label %.loc42_30.2, !dbg !37
// CHECK:STDOUT:
// CHECK:STDOUT: .loc42_30.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc42_30.9.payload = getelementptr inbounds nuw i8, ptr %.loc42_30.1.temp, i64 4, !dbg !37
// CHECK:STDOUT:   %.loc42_30.10.Break = getelementptr inbounds nuw i8, ptr %.loc42_30.9.payload, i64 0, !dbg !37
// CHECK:STDOUT:   %tuple.elem0.loc42_30.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc42_30.10.Break, i64 0, !dbg !37
// CHECK:STDOUT:   %.loc42_30.11 = load i32, ptr %tuple.elem0.loc42_30.1.tuple.elem, align 4, !dbg !37
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %.loc42_30.11), !dbg !37
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.1254a680b8a9ab43(ptr %.loc42_30.1.temp), !dbg !37
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c02596ab0a7a394d(ptr %.loc42_29.1.temp), !dbg !37
// CHECK:STDOUT:   ret void, !dbg !37
// CHECK:STDOUT:
// CHECK:STDOUT: .loc42_30.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc42_30.15.payload = getelementptr inbounds nuw i8, ptr %.loc42_30.1.temp, i64 4, !dbg !37
// CHECK:STDOUT:   %.loc42_30.16.Continue = getelementptr inbounds nuw i8, ptr %.loc42_30.15.payload, i64 0, !dbg !37
// CHECK:STDOUT:   %tuple.elem0.loc42_30.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc42_30.16.Continue, i64 0, !dbg !37
// CHECK:STDOUT:   %.loc42_30.17 = load i32, ptr %tuple.elem0.loc42_30.2.tuple.elem, align 4, !dbg !37
// CHECK:STDOUT:   call void @_CDiscard.Main.55456748a8a2eb70(i32 %.loc42_30.17), !dbg !46
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.1254a680b8a9ab43(ptr %.loc42_30.1.temp), !dbg !37
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c02596ab0a7a394d(ptr %.loc42_29.1.temp), !dbg !37
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc43_29.1.temp), !dbg !51
// CHECK:STDOUT:   call void @_CStep.Main.55456748a8a2eb70(ptr %.loc43_29.1.temp, i32 %x, i1 %failB, i32 202), !dbg !51
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc43_30.1.temp), !dbg !51
// CHECK:STDOUT:   call void @"_CBranch.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963"(ptr %.loc43_30.1.temp, ptr %.loc43_29.1.temp), !dbg !51
// CHECK:STDOUT:   %.loc43_30.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc43_30.1.temp, i64 0, !dbg !51
// CHECK:STDOUT:   %.loc43_30.6 = load i8, ptr %.loc43_30.5.discriminant, align 1, !dbg !51
// CHECK:STDOUT:   %.loc43_30.62 = trunc i8 %.loc43_30.6 to i1, !dbg !51
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc43 = icmp eq i1 true, %.loc43_30.62, !dbg !51
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc43, label %.loc43_30.1, label %.loc43_30.2, !dbg !51
// CHECK:STDOUT:
// CHECK:STDOUT: .loc43_30.1:                                      ; preds = %.loc42_30.2
// CHECK:STDOUT:   %.loc43_30.9.payload = getelementptr inbounds nuw i8, ptr %.loc43_30.1.temp, i64 4, !dbg !51
// CHECK:STDOUT:   %.loc43_30.10.Break = getelementptr inbounds nuw i8, ptr %.loc43_30.9.payload, i64 0, !dbg !51
// CHECK:STDOUT:   %tuple.elem0.loc43_30.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc43_30.10.Break, i64 0, !dbg !51
// CHECK:STDOUT:   %.loc43_30.11 = load i32, ptr %tuple.elem0.loc43_30.1.tuple.elem, align 4, !dbg !51
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %.loc43_30.11), !dbg !51
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.1254a680b8a9ab43(ptr %.loc43_30.1.temp), !dbg !51
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c02596ab0a7a394d(ptr %.loc43_29.1.temp), !dbg !51
// CHECK:STDOUT:   ret void, !dbg !51
// CHECK:STDOUT:
// CHECK:STDOUT: .loc43_30.2:                                      ; preds = %.loc42_30.2
// CHECK:STDOUT:   %.loc43_30.15.payload = getelementptr inbounds nuw i8, ptr %.loc43_30.1.temp, i64 4, !dbg !51
// CHECK:STDOUT:   %.loc43_30.16.Continue = getelementptr inbounds nuw i8, ptr %.loc43_30.15.payload, i64 0, !dbg !51
// CHECK:STDOUT:   %tuple.elem0.loc43_30.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc43_30.16.Continue, i64 0, !dbg !51
// CHECK:STDOUT:   %.loc43_30.17 = load i32, ptr %tuple.elem0.loc43_30.2.tuple.elem, align 4, !dbg !51
// CHECK:STDOUT:   call void @_CDiscard.Main.55456748a8a2eb70(i32 %.loc43_30.17), !dbg !52
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.1254a680b8a9ab43(ptr %.loc43_30.1.temp), !dbg !51
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c02596ab0a7a394d(ptr %.loc43_29.1.temp), !dbg !51
// CHECK:STDOUT:   call void @_CSuccess.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %x), !dbg !54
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
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %self) #0 !dbg !75 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_27.3.discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !81
// CHECK:STDOUT:   %.loc17_27.4 = load i8, ptr %.loc17_27.3.discriminant, align 1, !dbg !81
// CHECK:STDOUT:   %.loc17_27.41 = trunc i8 %.loc17_27.4 to i1, !dbg !81
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc17 = icmp eq i1 false, %.loc17_27.41, !dbg !81
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc17, label %match.case.then.loc17, label %match.case.else.loc17, !dbg !81
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc17:                            ; preds = %entry
// CHECK:STDOUT:   %.loc17_27.7.payload = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !81
// CHECK:STDOUT:   %.loc17_27.8.Success = getelementptr inbounds nuw i8, ptr %.loc17_27.7.payload, i64 0, !dbg !81
// CHECK:STDOUT:   %tuple.elem0.loc17.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc17_27.8.Success, i64 0, !dbg !81
// CHECK:STDOUT:   %.loc17_27.9 = load i32, ptr %tuple.elem0.loc17.tuple.elem, align 4, !dbg !81
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %.loc17_27.9), !dbg !84
// CHECK:STDOUT:   ret void, !dbg !85
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc17:                            ; preds = %entry
// CHECK:STDOUT:   %.loc18_27.3.discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !86
// CHECK:STDOUT:   %.loc18_27.4 = load i8, ptr %.loc18_27.3.discriminant, align 1, !dbg !86
// CHECK:STDOUT:   %.loc18_27.42 = trunc i8 %.loc18_27.4 to i1, !dbg !86
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc18 = icmp eq i1 true, %.loc18_27.42, !dbg !86
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc18, label %match.case.then.loc18, label %match.case.else.loc18, !dbg !86
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc18:                            ; preds = %match.case.else.loc18, %match.case.else.loc17
// CHECK:STDOUT:   %.loc18_27.7.payload = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !86
// CHECK:STDOUT:   %.loc18_27.8.Failure = getelementptr inbounds nuw i8, ptr %.loc18_27.7.payload, i64 0, !dbg !86
// CHECK:STDOUT:   %tuple.elem0.loc18.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc18_27.8.Failure, i64 0, !dbg !86
// CHECK:STDOUT:   %.loc18_27.9 = load i32, ptr %tuple.elem0.loc18.tuple.elem, align 4, !dbg !86
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %.loc18_27.9), !dbg !89
// CHECK:STDOUT:   ret void, !dbg !90
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc18:                            ; preds = %match.case.else.loc17
// CHECK:STDOUT:   br label %match.case.then.loc18, !dbg !91
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %e) #0 !dbg !93 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %e), !dbg !99
// CHECK:STDOUT:   ret void, !dbg !100
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.1254a680b8a9ab43(ptr %t) #0 !dbg !103 {
// CHECK:STDOUT:   ret void, !dbg !108
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.c02596ab0a7a394d(ptr %t) #0 !dbg !110 {
// CHECK:STDOUT:   ret void, !dbg !115
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDiscard.Main.55456748a8a2eb70(i32 %_) #0 !dbg !117 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !120
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.MyResult.Main.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !122 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_35.1.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !124
// CHECK:STDOUT:   %.loc3_35.4.payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !124
// CHECK:STDOUT:   %.loc3_35.5.Success = getelementptr inbounds nuw i8, ptr %.loc3_35.4.payload, i64 0, !dbg !124
// CHECK:STDOUT:   %.loc4_16.1.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !125
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 4 @MyResult.val.dec.loc3_35.7, i64 8, i1 false), !dbg !124
// CHECK:STDOUT:   store { i32 } %.loc4_16.1.tuple.init, ptr %.loc3_35.5.Success, align 4, !dbg !124
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc3_35.5.Success, i64 0, !dbg !125
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !125
// CHECK:STDOUT:   ret void, !dbg !124
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !127 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_35.1.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !129
// CHECK:STDOUT:   %.loc3_35.4.payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !129
// CHECK:STDOUT:   %.loc3_35.5.Failure = getelementptr inbounds nuw i8, ptr %.loc3_35.4.payload, i64 0, !dbg !129
// CHECK:STDOUT:   %.loc6_1.1.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !129
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 4 @MyResult.val.8a4.loc3_35.7, i64 8, i1 false), !dbg !129
// CHECK:STDOUT:   store { i32 } %.loc6_1.1.tuple.init, ptr %.loc3_35.5.Failure, align 4, !dbg !129
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc3_35.5.Failure, i64 0, !dbg !129
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !129
// CHECK:STDOUT:   ret void, !dbg !129
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !132 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !134
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !134
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !134
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !135
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 4 @ControlFlow.val.43d.anon, i64 8, i1 false), !dbg !134
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Continue, align 4, !dbg !134
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Continue, i64 0, !dbg !135
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !135
// CHECK:STDOUT:   ret void, !dbg !134
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !137 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !139
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !139
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !139
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !139
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 4 @ControlFlow.val.d96.anon, i64 8, i1 false), !dbg !139
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !139
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Break, i64 0, !dbg !139
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !139
// CHECK:STDOUT:   ret void, !dbg !139
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CStep.Main.55456748a8a2eb70, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CBranch.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.1254a680b8a9ab43, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.c02596ab0a7a394d, { 3, 2, 1, 0 }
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
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{!8, !7, !8, !8}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = distinct !DISubprogram(name: "LibCall32", linkageName: "_CLibCall32.Main", scope: null, file: !4, line: 51, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !25)
// CHECK:STDOUT: !12 = !DILocalVariable(arg: 1, scope: !11, type: !7)
// CHECK:STDOUT: !13 = !DILocalVariable(arg: 2, scope: !11, type: !8)
// CHECK:STDOUT: !14 = !DILocalVariable(arg: 3, scope: !11, type: !8)
// CHECK:STDOUT: !23 = !DILocation(line: 52, column: 10, scope: !11)
// CHECK:STDOUT: !24 = !DILocation(line: 52, column: 3, scope: !11)
// CHECK:STDOUT: !25 = !{!12, !13, !14}
// CHECK:STDOUT: !26 = distinct !DISubprogram(name: "Chain", linkageName: "_CChain.Main.55456748a8a2eb70", scope: null, file: !4, line: 41, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !56)
// CHECK:STDOUT: !27 = !DILocalVariable(arg: 1, scope: !26, type: !7)
// CHECK:STDOUT: !28 = !DILocalVariable(arg: 2, scope: !26, type: !8)
// CHECK:STDOUT: !29 = !DILocalVariable(arg: 3, scope: !26, type: !8)
// CHECK:STDOUT: !37 = !DILocation(line: 42, column: 11, scope: !26)
// CHECK:STDOUT: !38 = !{!8, !7, !8, !7}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !40 = !{!8, !8}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !42 = !{!8, !7}
// CHECK:STDOUT: !43 = !DISubroutineType(types: !42)
// CHECK:STDOUT: !44 = !{null, !8}
// CHECK:STDOUT: !45 = !DISubroutineType(types: !44)
// CHECK:STDOUT: !46 = !DILocation(line: 42, column: 3, scope: !26)
// CHECK:STDOUT: !47 = !{null, !7}
// CHECK:STDOUT: !48 = !DISubroutineType(types: !47)
// CHECK:STDOUT: !51 = !DILocation(line: 43, column: 11, scope: !26)
// CHECK:STDOUT: !52 = !DILocation(line: 43, column: 3, scope: !26)
// CHECK:STDOUT: !54 = !DILocation(line: 44, column: 10, scope: !26)
// CHECK:STDOUT: !55 = !DILocation(line: 44, column: 3, scope: !26)
// CHECK:STDOUT: !56 = !{!27, !28, !29}
// CHECK:STDOUT: !57 = distinct !DISubprogram(name: "Step", linkageName: "_CStep.Main.55456748a8a2eb70", scope: null, file: !4, line: 29, type: !39, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !74)
// CHECK:STDOUT: !58 = !DILocalVariable(arg: 1, scope: !57, type: !7)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 2, scope: !57, type: !8)
// CHECK:STDOUT: !60 = !DILocalVariable(arg: 3, scope: !57, type: !7)
// CHECK:STDOUT: !67 = !DILocation(line: 30, column: 6, scope: !57)
// CHECK:STDOUT: !69 = !DILocation(line: 30, column: 22, scope: !57)
// CHECK:STDOUT: !70 = !DILocation(line: 30, column: 15, scope: !57)
// CHECK:STDOUT: !72 = !DILocation(line: 31, column: 10, scope: !57)
// CHECK:STDOUT: !73 = !DILocation(line: 31, column: 3, scope: !57)
// CHECK:STDOUT: !74 = !{!58, !59, !60}
// CHECK:STDOUT: !75 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963", scope: null, file: !4, line: 15, type: !41, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !92)
// CHECK:STDOUT: !76 = !DILocalVariable(arg: 1, scope: !75, type: !8)
// CHECK:STDOUT: !81 = !DILocation(line: 17, column: 7, scope: !75)
// CHECK:STDOUT: !84 = !DILocation(line: 17, column: 39, scope: !75)
// CHECK:STDOUT: !85 = !DILocation(line: 17, column: 32, scope: !75)
// CHECK:STDOUT: !86 = !DILocation(line: 18, column: 7, scope: !75)
// CHECK:STDOUT: !89 = !DILocation(line: 18, column: 39, scope: !75)
// CHECK:STDOUT: !90 = !DILocation(line: 18, column: 32, scope: !75)
// CHECK:STDOUT: !91 = !DILocation(line: 16, column: 5, scope: !75)
// CHECK:STDOUT: !92 = !{!76}
// CHECK:STDOUT: !93 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963", scope: null, file: !4, line: 24, type: !43, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !101)
// CHECK:STDOUT: !94 = !DILocalVariable(arg: 1, scope: !93, type: !7)
// CHECK:STDOUT: !99 = !DILocation(line: 24, column: 39, scope: !93)
// CHECK:STDOUT: !100 = !DILocation(line: 24, column: 32, scope: !93)
// CHECK:STDOUT: !101 = !{!94}
// CHECK:STDOUT: !102 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !103 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.1254a680b8a9ab43", scope: null, file: !102, line: 32, type: !45, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !109)
// CHECK:STDOUT: !104 = !DILocalVariable(arg: 1, scope: !103, type: !8)
// CHECK:STDOUT: !108 = !DILocation(line: 32, column: 1, scope: !103)
// CHECK:STDOUT: !109 = !{!104}
// CHECK:STDOUT: !110 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.c02596ab0a7a394d", scope: null, file: !102, line: 32, type: !45, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !116)
// CHECK:STDOUT: !111 = !DILocalVariable(arg: 1, scope: !110, type: !8)
// CHECK:STDOUT: !115 = !DILocation(line: 32, column: 1, scope: !110)
// CHECK:STDOUT: !116 = !{!111}
// CHECK:STDOUT: !117 = distinct !DISubprogram(name: "Discard", linkageName: "_CDiscard.Main.55456748a8a2eb70", scope: null, file: !4, line: 36, type: !48, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !121)
// CHECK:STDOUT: !118 = !DILocalVariable(arg: 1, scope: !117, type: !7)
// CHECK:STDOUT: !120 = !DILocation(line: 36, column: 1, scope: !117)
// CHECK:STDOUT: !121 = !{!118}
// CHECK:STDOUT: !122 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.MyResult.Main.0f3e15a21cc8e963", scope: null, file: !4, line: 3, type: !43, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !126)
// CHECK:STDOUT: !123 = !DILocalVariable(arg: 1, scope: !122, type: !7)
// CHECK:STDOUT: !124 = !DILocation(line: 3, column: 1, scope: !122)
// CHECK:STDOUT: !125 = !DILocation(line: 4, column: 16, scope: !122)
// CHECK:STDOUT: !126 = !{!123}
// CHECK:STDOUT: !127 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.MyResult.Main.0f3e15a21cc8e963", scope: null, file: !4, line: 3, type: !43, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !130)
// CHECK:STDOUT: !128 = !DILocalVariable(arg: 1, scope: !127, type: !7)
// CHECK:STDOUT: !129 = !DILocation(line: 3, column: 1, scope: !127)
// CHECK:STDOUT: !130 = !{!128}
// CHECK:STDOUT: !131 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !132 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !131, line: 19, type: !43, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !136)
// CHECK:STDOUT: !133 = !DILocalVariable(arg: 1, scope: !132, type: !7)
// CHECK:STDOUT: !134 = !DILocation(line: 19, column: 1, scope: !132)
// CHECK:STDOUT: !135 = !DILocation(line: 20, column: 21, scope: !132)
// CHECK:STDOUT: !136 = !{!133}
// CHECK:STDOUT: !137 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !131, line: 19, type: !43, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !140)
// CHECK:STDOUT: !138 = !DILocalVariable(arg: 1, scope: !137, type: !7)
// CHECK:STDOUT: !139 = !DILocation(line: 19, column: 1, scope: !137)
// CHECK:STDOUT: !140 = !{!138}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use.carbon'
// CHECK:STDOUT: source_filename = "use.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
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
// CHECK:STDOUT: define void @_CCall32.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %x, i1 %failA, i1 %failB) #0 !dbg !148 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CChain.Main.55456748a8a2eb70(ptr %return, i32 %x, i1 %failA, i1 %failB), !dbg !160
// CHECK:STDOUT:   ret void, !dbg !161
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall64.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i64 %x, i1 %failA, i1 %failB) #0 !dbg !163 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CChain.Main.91c23f20d9f8e694(ptr %return, i64 %x, i1 %failA, i1 %failB), !dbg !175
// CHECK:STDOUT:   ret void, !dbg !176
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeErr64.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %tag) #0 !dbg !178 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.a4a224ad0e73390f(ptr %return, i32 %tag), !dbg !184
// CHECK:STDOUT:   ret void, !dbg !185
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadErr64.Main(ptr %r) #0 !dbg !187 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc31_27.3.discriminant = getelementptr inbounds nuw i8, ptr %r, i64 0, !dbg !193
// CHECK:STDOUT:   %.loc31_27.4 = load i8, ptr %.loc31_27.3.discriminant, align 1, !dbg !193
// CHECK:STDOUT:   %.loc31_27.41 = trunc i8 %.loc31_27.4 to i1, !dbg !193
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc31 = icmp eq i1 false, %.loc31_27.41, !dbg !193
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc31, label %match.case.then.loc31, label %match.case.else.loc31, !dbg !193
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc31:                            ; preds = %entry
// CHECK:STDOUT:   %.loc31_27.7.payload = getelementptr inbounds nuw i8, ptr %r, i64 8, !dbg !193
// CHECK:STDOUT:   %.loc31_27.8.Success = getelementptr inbounds nuw i8, ptr %.loc31_27.7.payload, i64 0, !dbg !193
// CHECK:STDOUT:   %tuple.elem0.loc31.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc31_27.8.Success, i64 0, !dbg !193
// CHECK:STDOUT:   %.loc31_27.9 = load i64, ptr %tuple.elem0.loc31.tuple.elem, align 8, !dbg !193
// CHECK:STDOUT:   ret i32 0, !dbg !195
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc31:                            ; preds = %entry
// CHECK:STDOUT:   %.loc32_27.3.discriminant = getelementptr inbounds nuw i8, ptr %r, i64 0, !dbg !196
// CHECK:STDOUT:   %.loc32_27.4 = load i8, ptr %.loc32_27.3.discriminant, align 1, !dbg !196
// CHECK:STDOUT:   %.loc32_27.42 = trunc i8 %.loc32_27.4 to i1, !dbg !196
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc32 = icmp eq i1 true, %.loc32_27.42, !dbg !196
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc32, label %match.case.then.loc32, label %match.case.else.loc32, !dbg !196
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc32:                            ; preds = %match.case.else.loc32, %match.case.else.loc31
// CHECK:STDOUT:   %.loc32_27.7.payload = getelementptr inbounds nuw i8, ptr %r, i64 8, !dbg !196
// CHECK:STDOUT:   %.loc32_27.8.Failure = getelementptr inbounds nuw i8, ptr %.loc32_27.7.payload, i64 0, !dbg !196
// CHECK:STDOUT:   %tuple.elem0.loc32.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc32_27.8.Failure, i64 0, !dbg !196
// CHECK:STDOUT:   %.loc32_27.9 = load i32, ptr %tuple.elem0.loc32.tuple.elem, align 4, !dbg !196
// CHECK:STDOUT:   ret i32 %.loc32_27.9, !dbg !199
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc32:                            ; preds = %match.case.else.loc31
// CHECK:STDOUT:   br label %match.case.then.loc32, !dbg !200
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CChain.Main.55456748a8a2eb70(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %x, i1 %failA, i1 %failB) #0 !dbg !202 {
// CHECK:STDOUT:   %temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !213
// CHECK:STDOUT:   %temp1 = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !213
// CHECK:STDOUT:   %temp4 = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !217
// CHECK:STDOUT:   %temp5 = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !217
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !213
// CHECK:STDOUT:   call void @_CStep.Main.55456748a8a2eb70(ptr %temp, i32 %x, i1 %failA, i32 101), !dbg !213
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp1), !dbg !213
// CHECK:STDOUT:   call void @"_CBranch.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963"(ptr %temp1, ptr %temp), !dbg !213
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %temp1, i64 0, !dbg !213
// CHECK:STDOUT:   %1 = load i8, ptr %discriminant, align 1, !dbg !213
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !213
// CHECK:STDOUT:   %3 = icmp eq i1 true, %2, !dbg !213
// CHECK:STDOUT:   br i1 %3, label %4, label %6, !dbg !213
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %temp1, i64 4, !dbg !213
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !213
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Break, i64 0, !dbg !213
// CHECK:STDOUT:   %5 = load i32, ptr %tuple.elem, align 4, !dbg !213
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %5), !dbg !213
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.920a711fdde144ff(ptr %temp1), !dbg !213
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.977c702133ebb5bc(ptr %temp), !dbg !213
// CHECK:STDOUT:   ret void, !dbg !213
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %0
// CHECK:STDOUT:   %payload2 = getelementptr inbounds nuw i8, ptr %temp1, i64 4, !dbg !213
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw i8, ptr %payload2, i64 0, !dbg !213
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw i8, ptr %Continue, i64 0, !dbg !213
// CHECK:STDOUT:   %7 = load i32, ptr %tuple.elem3, align 4, !dbg !213
// CHECK:STDOUT:   call void @_CDiscard.Main.55456748a8a2eb70(i32 %7), !dbg !214
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.920a711fdde144ff(ptr %temp1), !dbg !213
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.977c702133ebb5bc(ptr %temp), !dbg !213
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp4), !dbg !217
// CHECK:STDOUT:   call void @_CStep.Main.55456748a8a2eb70(ptr %temp4, i32 %x, i1 %failB, i32 202), !dbg !217
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp5), !dbg !217
// CHECK:STDOUT:   call void @"_CBranch.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963"(ptr %temp5, ptr %temp4), !dbg !217
// CHECK:STDOUT:   %discriminant6 = getelementptr inbounds nuw i8, ptr %temp5, i64 0, !dbg !217
// CHECK:STDOUT:   %8 = load i8, ptr %discriminant6, align 1, !dbg !217
// CHECK:STDOUT:   %9 = trunc i8 %8 to i1, !dbg !217
// CHECK:STDOUT:   %10 = icmp eq i1 true, %9, !dbg !217
// CHECK:STDOUT:   br i1 %10, label %11, label %13, !dbg !217
// CHECK:STDOUT:
// CHECK:STDOUT: 11:                                               ; preds = %6
// CHECK:STDOUT:   %payload7 = getelementptr inbounds nuw i8, ptr %temp5, i64 4, !dbg !217
// CHECK:STDOUT:   %Break8 = getelementptr inbounds nuw i8, ptr %payload7, i64 0, !dbg !217
// CHECK:STDOUT:   %tuple.elem9 = getelementptr inbounds nuw i8, ptr %Break8, i64 0, !dbg !217
// CHECK:STDOUT:   %12 = load i32, ptr %tuple.elem9, align 4, !dbg !217
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %12), !dbg !217
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.920a711fdde144ff(ptr %temp5), !dbg !217
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.977c702133ebb5bc(ptr %temp4), !dbg !217
// CHECK:STDOUT:   ret void, !dbg !217
// CHECK:STDOUT:
// CHECK:STDOUT: 13:                                               ; preds = %6
// CHECK:STDOUT:   %payload10 = getelementptr inbounds nuw i8, ptr %temp5, i64 4, !dbg !217
// CHECK:STDOUT:   %Continue11 = getelementptr inbounds nuw i8, ptr %payload10, i64 0, !dbg !217
// CHECK:STDOUT:   %tuple.elem12 = getelementptr inbounds nuw i8, ptr %Continue11, i64 0, !dbg !217
// CHECK:STDOUT:   %14 = load i32, ptr %tuple.elem12, align 4, !dbg !217
// CHECK:STDOUT:   call void @_CDiscard.Main.55456748a8a2eb70(i32 %14), !dbg !218
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.920a711fdde144ff(ptr %temp5), !dbg !217
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.977c702133ebb5bc(ptr %temp4), !dbg !217
// CHECK:STDOUT:   call void @_CSuccess.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %x), !dbg !220
// CHECK:STDOUT:   ret void, !dbg !221
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CChain.Main.91c23f20d9f8e694(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i64 %x, i1 %failA, i1 %failB) #0 !dbg !223 {
// CHECK:STDOUT:   %temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !234
// CHECK:STDOUT:   %temp1 = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !234
// CHECK:STDOUT:   %temp4 = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !242
// CHECK:STDOUT:   %temp5 = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !242
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !234
// CHECK:STDOUT:   call void @_CStep.Main.91c23f20d9f8e694(ptr %temp, i64 %x, i1 %failA, i32 101), !dbg !234
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp1), !dbg !234
// CHECK:STDOUT:   call void @"_CBranch.MyResult.4c1ee9441c3f523b.Main:Try.Core.a4a224ad0e73390f"(ptr %temp1, ptr %temp), !dbg !234
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %temp1, i64 0, !dbg !234
// CHECK:STDOUT:   %1 = load i8, ptr %discriminant, align 1, !dbg !234
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !234
// CHECK:STDOUT:   %3 = icmp eq i1 true, %2, !dbg !234
// CHECK:STDOUT:   br i1 %3, label %4, label %6, !dbg !234
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %temp1, i64 8, !dbg !234
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !234
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Break, i64 0, !dbg !234
// CHECK:STDOUT:   %5 = load i32, ptr %tuple.elem, align 4, !dbg !234
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.a4a224ad0e73390f"(ptr %return, i32 %5), !dbg !234
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.693673b3a337baf6(ptr %temp1), !dbg !234
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.16630271b06bc825(ptr %temp), !dbg !234
// CHECK:STDOUT:   ret void, !dbg !234
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %0
// CHECK:STDOUT:   %payload2 = getelementptr inbounds nuw i8, ptr %temp1, i64 8, !dbg !234
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw i8, ptr %payload2, i64 0, !dbg !234
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw i8, ptr %Continue, i64 0, !dbg !234
// CHECK:STDOUT:   %7 = load i64, ptr %tuple.elem3, align 8, !dbg !234
// CHECK:STDOUT:   call void @_CDiscard.Main.91c23f20d9f8e694(i64 %7), !dbg !237
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.693673b3a337baf6(ptr %temp1), !dbg !234
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.16630271b06bc825(ptr %temp), !dbg !234
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp4), !dbg !242
// CHECK:STDOUT:   call void @_CStep.Main.91c23f20d9f8e694(ptr %temp4, i64 %x, i1 %failB, i32 202), !dbg !242
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp5), !dbg !242
// CHECK:STDOUT:   call void @"_CBranch.MyResult.4c1ee9441c3f523b.Main:Try.Core.a4a224ad0e73390f"(ptr %temp5, ptr %temp4), !dbg !242
// CHECK:STDOUT:   %discriminant6 = getelementptr inbounds nuw i8, ptr %temp5, i64 0, !dbg !242
// CHECK:STDOUT:   %8 = load i8, ptr %discriminant6, align 1, !dbg !242
// CHECK:STDOUT:   %9 = trunc i8 %8 to i1, !dbg !242
// CHECK:STDOUT:   %10 = icmp eq i1 true, %9, !dbg !242
// CHECK:STDOUT:   br i1 %10, label %11, label %13, !dbg !242
// CHECK:STDOUT:
// CHECK:STDOUT: 11:                                               ; preds = %6
// CHECK:STDOUT:   %payload7 = getelementptr inbounds nuw i8, ptr %temp5, i64 8, !dbg !242
// CHECK:STDOUT:   %Break8 = getelementptr inbounds nuw i8, ptr %payload7, i64 0, !dbg !242
// CHECK:STDOUT:   %tuple.elem9 = getelementptr inbounds nuw i8, ptr %Break8, i64 0, !dbg !242
// CHECK:STDOUT:   %12 = load i32, ptr %tuple.elem9, align 4, !dbg !242
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.a4a224ad0e73390f"(ptr %return, i32 %12), !dbg !242
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.693673b3a337baf6(ptr %temp5), !dbg !242
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.16630271b06bc825(ptr %temp4), !dbg !242
// CHECK:STDOUT:   ret void, !dbg !242
// CHECK:STDOUT:
// CHECK:STDOUT: 13:                                               ; preds = %6
// CHECK:STDOUT:   %payload10 = getelementptr inbounds nuw i8, ptr %temp5, i64 8, !dbg !242
// CHECK:STDOUT:   %Continue11 = getelementptr inbounds nuw i8, ptr %payload10, i64 0, !dbg !242
// CHECK:STDOUT:   %tuple.elem12 = getelementptr inbounds nuw i8, ptr %Continue11, i64 0, !dbg !242
// CHECK:STDOUT:   %14 = load i64, ptr %tuple.elem12, align 8, !dbg !242
// CHECK:STDOUT:   call void @_CDiscard.Main.91c23f20d9f8e694(i64 %14), !dbg !243
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.693673b3a337baf6(ptr %temp5), !dbg !242
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.16630271b06bc825(ptr %temp4), !dbg !242
// CHECK:STDOUT:   call void @_CSuccess.MyResult.Main.a4a224ad0e73390f(ptr %return, i64 %x), !dbg !245
// CHECK:STDOUT:   ret void, !dbg !248
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.MyResult.Main.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %_) #0 !dbg !250 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !252
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !252
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !252
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !252
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 8 @MyResult.val.ef8.anon, i64 16, i1 false), !dbg !252
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Failure, align 4, !dbg !252
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !252
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !252
// CHECK:STDOUT:   ret void, !dbg !252
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CLibCall32.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>), i32, i1, i1)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CStep.Main.55456748a8a2eb70(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %x, i1 %fail, i32 %tag) #0 !dbg !254 {
// CHECK:STDOUT:   br i1 %fail, label %1, label %2, !dbg !264
// CHECK:STDOUT:
// CHECK:STDOUT: 1:                                                ; preds = %0
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %tag), !dbg !266
// CHECK:STDOUT:   ret void, !dbg !267
// CHECK:STDOUT:
// CHECK:STDOUT: 2:                                                ; preds = %0
// CHECK:STDOUT:   call void @_CSuccess.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %x), !dbg !269
// CHECK:STDOUT:   ret void, !dbg !270
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %self) #0 !dbg !272 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !278
// CHECK:STDOUT:   %1 = load i8, ptr %discriminant, align 1, !dbg !278
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !278
// CHECK:STDOUT:   %3 = icmp eq i1 false, %2, !dbg !278
// CHECK:STDOUT:   br i1 %3, label %4, label %6, !dbg !278
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !278
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !278
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Success, i64 0, !dbg !278
// CHECK:STDOUT:   %5 = load i32, ptr %tuple.elem, align 4, !dbg !278
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %5), !dbg !281
// CHECK:STDOUT:   ret void, !dbg !282
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %0
// CHECK:STDOUT:   %discriminant1 = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !283
// CHECK:STDOUT:   %7 = load i8, ptr %discriminant1, align 1, !dbg !283
// CHECK:STDOUT:   %8 = trunc i8 %7 to i1, !dbg !283
// CHECK:STDOUT:   %9 = icmp eq i1 true, %8, !dbg !283
// CHECK:STDOUT:   br i1 %9, label %10, label %12, !dbg !283
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %12, %6
// CHECK:STDOUT:   %payload2 = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !283
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw i8, ptr %payload2, i64 0, !dbg !283
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !283
// CHECK:STDOUT:   %11 = load i32, ptr %tuple.elem3, align 4, !dbg !283
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %11), !dbg !286
// CHECK:STDOUT:   ret void, !dbg !287
// CHECK:STDOUT:
// CHECK:STDOUT: 12:                                               ; preds = %6
// CHECK:STDOUT:   br label %10, !dbg !288
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %e) #0 !dbg !290 {
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %e), !dbg !296
// CHECK:STDOUT:   ret void, !dbg !297
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.920a711fdde144ff(ptr %t) #0 !dbg !299 {
// CHECK:STDOUT:   ret void, !dbg !304
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.977c702133ebb5bc(ptr %t) #0 !dbg !306 {
// CHECK:STDOUT:   ret void, !dbg !311
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDiscard.Main.55456748a8a2eb70(i32 %_) #0 !dbg !313 {
// CHECK:STDOUT:   ret void, !dbg !316
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.MyResult.Main.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !318 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !320
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !320
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !320
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !321
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 4 @MyResult.val.dec.anon, i64 8, i1 false), !dbg !320
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Success, align 4, !dbg !320
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Success, i64 0, !dbg !321
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !321
// CHECK:STDOUT:   ret void, !dbg !320
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CStep.Main.91c23f20d9f8e694(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i64 %x, i1 %fail, i32 %tag) #0 !dbg !323 {
// CHECK:STDOUT:   br i1 %fail, label %1, label %2, !dbg !333
// CHECK:STDOUT:
// CHECK:STDOUT: 1:                                                ; preds = %0
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.a4a224ad0e73390f(ptr %return, i32 %tag), !dbg !335
// CHECK:STDOUT:   ret void, !dbg !336
// CHECK:STDOUT:
// CHECK:STDOUT: 2:                                                ; preds = %0
// CHECK:STDOUT:   call void @_CSuccess.MyResult.Main.a4a224ad0e73390f(ptr %return, i64 %x), !dbg !338
// CHECK:STDOUT:   ret void, !dbg !339
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.MyResult.4c1ee9441c3f523b.Main:Try.Core.a4a224ad0e73390f"(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %self) #0 !dbg !341 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !347
// CHECK:STDOUT:   %1 = load i8, ptr %discriminant, align 1, !dbg !347
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !347
// CHECK:STDOUT:   %3 = icmp eq i1 false, %2, !dbg !347
// CHECK:STDOUT:   br i1 %3, label %4, label %6, !dbg !347
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !347
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !347
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Success, i64 0, !dbg !347
// CHECK:STDOUT:   %5 = load i64, ptr %tuple.elem, align 8, !dbg !347
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.a4a224ad0e73390f(ptr %return, i64 %5), !dbg !350
// CHECK:STDOUT:   ret void, !dbg !351
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %0
// CHECK:STDOUT:   %discriminant1 = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !352
// CHECK:STDOUT:   %7 = load i8, ptr %discriminant1, align 1, !dbg !352
// CHECK:STDOUT:   %8 = trunc i8 %7 to i1, !dbg !352
// CHECK:STDOUT:   %9 = icmp eq i1 true, %8, !dbg !352
// CHECK:STDOUT:   br i1 %9, label %10, label %12, !dbg !352
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %12, %6
// CHECK:STDOUT:   %payload2 = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !352
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw i8, ptr %payload2, i64 0, !dbg !352
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !352
// CHECK:STDOUT:   %11 = load i32, ptr %tuple.elem3, align 4, !dbg !352
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.a4a224ad0e73390f(ptr %return, i32 %11), !dbg !355
// CHECK:STDOUT:   ret void, !dbg !356
// CHECK:STDOUT:
// CHECK:STDOUT: 12:                                               ; preds = %6
// CHECK:STDOUT:   br label %10, !dbg !357
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.a4a224ad0e73390f"(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %e) #0 !dbg !359 {
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.a4a224ad0e73390f(ptr %return, i32 %e), !dbg !365
// CHECK:STDOUT:   ret void, !dbg !366
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.693673b3a337baf6(ptr %t) #0 !dbg !368 {
// CHECK:STDOUT:   ret void, !dbg !373
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.16630271b06bc825(ptr %t) #0 !dbg !375 {
// CHECK:STDOUT:   ret void, !dbg !380
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDiscard.Main.91c23f20d9f8e694(i64 %_) #0 !dbg !382 {
// CHECK:STDOUT:   ret void, !dbg !385
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.MyResult.Main.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i64 %_) #0 !dbg !387 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !389
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !389
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !389
// CHECK:STDOUT:   %tuple.init = insertvalue { i64 } poison, i64 %_, 0, !dbg !390
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 8 @MyResult.val.2c7.anon, i64 16, i1 false), !dbg !389
// CHECK:STDOUT:   store { i64 } %tuple.init, ptr %Success, align 8, !dbg !389
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Success, i64 0, !dbg !390
// CHECK:STDOUT:   store i64 %_, ptr %tuple.elem, align 8, !dbg !390
// CHECK:STDOUT:   ret void, !dbg !389
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !392 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !394
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !394
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !394
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !394
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 4 @MyResult.val.8a4.anon, i64 8, i1 false), !dbg !394
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Failure, align 4, !dbg !394
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !394
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !394
// CHECK:STDOUT:   ret void, !dbg !394
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !396 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !398
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !398
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !398
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !399
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 4 @ControlFlow.val.43d.anon, i64 8, i1 false), !dbg !398
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Continue, align 4, !dbg !398
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Continue, i64 0, !dbg !399
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !399
// CHECK:STDOUT:   ret void, !dbg !398
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !401 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !403
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !403
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !403
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !403
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 4 @ControlFlow.val.d96.anon, i64 8, i1 false), !dbg !403
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !403
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Break, i64 0, !dbg !403
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !403
// CHECK:STDOUT:   ret void, !dbg !403
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i64 %_) #0 !dbg !405 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !407
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !407
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !407
// CHECK:STDOUT:   %tuple.init = insertvalue { i64 } poison, i64 %_, 0, !dbg !408
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 8 @ControlFlow.val.41a.anon, i64 16, i1 false), !dbg !407
// CHECK:STDOUT:   store { i64 } %tuple.init, ptr %Continue, align 8, !dbg !407
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Continue, i64 0, !dbg !408
// CHECK:STDOUT:   store i64 %_, ptr %tuple.elem, align 8, !dbg !408
// CHECK:STDOUT:   ret void, !dbg !407
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %_) #0 !dbg !410 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !412
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !412
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !412
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !412
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 8 @ControlFlow.val.305.anon, i64 16, i1 false), !dbg !412
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !412
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Break, i64 0, !dbg !412
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !412
// CHECK:STDOUT:   ret void, !dbg !412
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 7, 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CStep.Main.55456748a8a2eb70, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CBranch.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.920a711fdde144ff, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.977c702133ebb5bc, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CDiscard.Main.55456748a8a2eb70, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSuccess.MyResult.Main.0f3e15a21cc8e963, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CStep.Main.91c23f20d9f8e694, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CBranch.MyResult.4c1ee9441c3f523b.Main:Try.Core.a4a224ad0e73390f", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.a4a224ad0e73390f", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.693673b3a337baf6, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.16630271b06bc825, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CDiscard.Main.91c23f20d9f8e694, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSuccess.MyResult.Main.a4a224ad0e73390f, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 0, 1, 2, 3, 4, 7, 6, 5 }
// CHECK:STDOUT: uselistorder ptr @_CFailure.MyResult.Main.0f3e15a21cc8e963, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!142}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "lib.carbon", directory: "")
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{!8, !7, !8, !8}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !38 = !{!8, !7, !8, !7}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !40 = !{!8, !8}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !42 = !{!8, !7}
// CHECK:STDOUT: !43 = !DISubroutineType(types: !42)
// CHECK:STDOUT: !44 = !{null, !8}
// CHECK:STDOUT: !45 = !DISubroutineType(types: !44)
// CHECK:STDOUT: !47 = !{null, !7}
// CHECK:STDOUT: !48 = !DISubroutineType(types: !47)
// CHECK:STDOUT: !102 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !131 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !141 = !DIFile(filename: "use.carbon", directory: "")
// CHECK:STDOUT: !142 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !141, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !143 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !144 = !{!8, !143, !8, !8}
// CHECK:STDOUT: !145 = !DISubroutineType(types: !144)
// CHECK:STDOUT: !146 = !{!7, !8}
// CHECK:STDOUT: !147 = !DISubroutineType(types: !146)
// CHECK:STDOUT: !148 = distinct !DISubprogram(name: "Call32", linkageName: "_CCall32.Main", scope: null, file: !141, line: 6, type: !10, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !162)
// CHECK:STDOUT: !149 = !DILocalVariable(arg: 1, scope: !148, type: !7)
// CHECK:STDOUT: !150 = !DILocalVariable(arg: 2, scope: !148, type: !8)
// CHECK:STDOUT: !151 = !DILocalVariable(arg: 3, scope: !148, type: !8)
// CHECK:STDOUT: !160 = !DILocation(line: 7, column: 10, scope: !148)
// CHECK:STDOUT: !161 = !DILocation(line: 7, column: 3, scope: !148)
// CHECK:STDOUT: !162 = !{!149, !150, !151}
// CHECK:STDOUT: !163 = distinct !DISubprogram(name: "Call64", linkageName: "_CCall64.Main", scope: null, file: !141, line: 10, type: !145, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !177)
// CHECK:STDOUT: !164 = !DILocalVariable(arg: 1, scope: !163, type: !143)
// CHECK:STDOUT: !165 = !DILocalVariable(arg: 2, scope: !163, type: !8)
// CHECK:STDOUT: !166 = !DILocalVariable(arg: 3, scope: !163, type: !8)
// CHECK:STDOUT: !175 = !DILocation(line: 11, column: 10, scope: !163)
// CHECK:STDOUT: !176 = !DILocation(line: 11, column: 3, scope: !163)
// CHECK:STDOUT: !177 = !{!164, !165, !166}
// CHECK:STDOUT: !178 = distinct !DISubprogram(name: "MakeErr64", linkageName: "_CMakeErr64.Main", scope: null, file: !141, line: 17, type: !43, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !186)
// CHECK:STDOUT: !179 = !DILocalVariable(arg: 1, scope: !178, type: !7)
// CHECK:STDOUT: !184 = !DILocation(line: 18, column: 10, scope: !178)
// CHECK:STDOUT: !185 = !DILocation(line: 18, column: 3, scope: !178)
// CHECK:STDOUT: !186 = !{!179}
// CHECK:STDOUT: !187 = distinct !DISubprogram(name: "ReadErr64", linkageName: "_CReadErr64.Main", scope: null, file: !141, line: 23, type: !147, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !201)
// CHECK:STDOUT: !188 = !DILocalVariable(arg: 1, scope: !187, type: !8)
// CHECK:STDOUT: !193 = !DILocation(line: 31, column: 5, scope: !187)
// CHECK:STDOUT: !195 = !DILocation(line: 31, column: 32, scope: !187)
// CHECK:STDOUT: !196 = !DILocation(line: 32, column: 5, scope: !187)
// CHECK:STDOUT: !199 = !DILocation(line: 32, column: 32, scope: !187)
// CHECK:STDOUT: !200 = !DILocation(line: 24, column: 3, scope: !187)
// CHECK:STDOUT: !201 = !{!188}
// CHECK:STDOUT: !202 = distinct !DISubprogram(name: "Chain", linkageName: "_CChain.Main.55456748a8a2eb70", scope: null, file: !4, line: 41, type: !10, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !222)
// CHECK:STDOUT: !203 = !DILocalVariable(arg: 1, scope: !202, type: !7)
// CHECK:STDOUT: !204 = !DILocalVariable(arg: 2, scope: !202, type: !8)
// CHECK:STDOUT: !205 = !DILocalVariable(arg: 3, scope: !202, type: !8)
// CHECK:STDOUT: !213 = !DILocation(line: 42, column: 11, scope: !202)
// CHECK:STDOUT: !214 = !DILocation(line: 42, column: 3, scope: !202)
// CHECK:STDOUT: !217 = !DILocation(line: 43, column: 11, scope: !202)
// CHECK:STDOUT: !218 = !DILocation(line: 43, column: 3, scope: !202)
// CHECK:STDOUT: !220 = !DILocation(line: 44, column: 10, scope: !202)
// CHECK:STDOUT: !221 = !DILocation(line: 44, column: 3, scope: !202)
// CHECK:STDOUT: !222 = !{!203, !204, !205}
// CHECK:STDOUT: !223 = distinct !DISubprogram(name: "Chain", linkageName: "_CChain.Main.91c23f20d9f8e694", scope: null, file: !4, line: 41, type: !145, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !249)
// CHECK:STDOUT: !224 = !DILocalVariable(arg: 1, scope: !223, type: !143)
// CHECK:STDOUT: !225 = !DILocalVariable(arg: 2, scope: !223, type: !8)
// CHECK:STDOUT: !226 = !DILocalVariable(arg: 3, scope: !223, type: !8)
// CHECK:STDOUT: !234 = !DILocation(line: 42, column: 11, scope: !223)
// CHECK:STDOUT: !235 = !{!8, !143, !8, !7}
// CHECK:STDOUT: !236 = !DISubroutineType(types: !235)
// CHECK:STDOUT: !237 = !DILocation(line: 42, column: 3, scope: !223)
// CHECK:STDOUT: !238 = !{null, !143}
// CHECK:STDOUT: !239 = !DISubroutineType(types: !238)
// CHECK:STDOUT: !242 = !DILocation(line: 43, column: 11, scope: !223)
// CHECK:STDOUT: !243 = !DILocation(line: 43, column: 3, scope: !223)
// CHECK:STDOUT: !245 = !DILocation(line: 44, column: 10, scope: !223)
// CHECK:STDOUT: !246 = !{!8, !143}
// CHECK:STDOUT: !247 = !DISubroutineType(types: !246)
// CHECK:STDOUT: !248 = !DILocation(line: 44, column: 3, scope: !223)
// CHECK:STDOUT: !249 = !{!224, !225, !226}
// CHECK:STDOUT: !250 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.MyResult.Main.a4a224ad0e73390f", scope: null, file: !4, line: 3, type: !43, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !253)
// CHECK:STDOUT: !251 = !DILocalVariable(arg: 1, scope: !250, type: !7)
// CHECK:STDOUT: !252 = !DILocation(line: 3, column: 1, scope: !250)
// CHECK:STDOUT: !253 = !{!251}
// CHECK:STDOUT: !254 = distinct !DISubprogram(name: "Step", linkageName: "_CStep.Main.55456748a8a2eb70", scope: null, file: !4, line: 29, type: !39, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !271)
// CHECK:STDOUT: !255 = !DILocalVariable(arg: 1, scope: !254, type: !7)
// CHECK:STDOUT: !256 = !DILocalVariable(arg: 2, scope: !254, type: !8)
// CHECK:STDOUT: !257 = !DILocalVariable(arg: 3, scope: !254, type: !7)
// CHECK:STDOUT: !264 = !DILocation(line: 30, column: 6, scope: !254)
// CHECK:STDOUT: !266 = !DILocation(line: 30, column: 22, scope: !254)
// CHECK:STDOUT: !267 = !DILocation(line: 30, column: 15, scope: !254)
// CHECK:STDOUT: !269 = !DILocation(line: 31, column: 10, scope: !254)
// CHECK:STDOUT: !270 = !DILocation(line: 31, column: 3, scope: !254)
// CHECK:STDOUT: !271 = !{!255, !256, !257}
// CHECK:STDOUT: !272 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963", scope: null, file: !4, line: 15, type: !41, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !289)
// CHECK:STDOUT: !273 = !DILocalVariable(arg: 1, scope: !272, type: !8)
// CHECK:STDOUT: !278 = !DILocation(line: 17, column: 7, scope: !272)
// CHECK:STDOUT: !281 = !DILocation(line: 17, column: 39, scope: !272)
// CHECK:STDOUT: !282 = !DILocation(line: 17, column: 32, scope: !272)
// CHECK:STDOUT: !283 = !DILocation(line: 18, column: 7, scope: !272)
// CHECK:STDOUT: !286 = !DILocation(line: 18, column: 39, scope: !272)
// CHECK:STDOUT: !287 = !DILocation(line: 18, column: 32, scope: !272)
// CHECK:STDOUT: !288 = !DILocation(line: 16, column: 5, scope: !272)
// CHECK:STDOUT: !289 = !{!273}
// CHECK:STDOUT: !290 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963", scope: null, file: !4, line: 24, type: !43, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !298)
// CHECK:STDOUT: !291 = !DILocalVariable(arg: 1, scope: !290, type: !7)
// CHECK:STDOUT: !296 = !DILocation(line: 24, column: 39, scope: !290)
// CHECK:STDOUT: !297 = !DILocation(line: 24, column: 32, scope: !290)
// CHECK:STDOUT: !298 = !{!291}
// CHECK:STDOUT: !299 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.920a711fdde144ff", scope: null, file: !102, line: 32, type: !45, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !305)
// CHECK:STDOUT: !300 = !DILocalVariable(arg: 1, scope: !299, type: !8)
// CHECK:STDOUT: !304 = !DILocation(line: 32, column: 1, scope: !299)
// CHECK:STDOUT: !305 = !{!300}
// CHECK:STDOUT: !306 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.977c702133ebb5bc", scope: null, file: !102, line: 32, type: !45, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !312)
// CHECK:STDOUT: !307 = !DILocalVariable(arg: 1, scope: !306, type: !8)
// CHECK:STDOUT: !311 = !DILocation(line: 32, column: 1, scope: !306)
// CHECK:STDOUT: !312 = !{!307}
// CHECK:STDOUT: !313 = distinct !DISubprogram(name: "Discard", linkageName: "_CDiscard.Main.55456748a8a2eb70", scope: null, file: !4, line: 36, type: !48, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !317)
// CHECK:STDOUT: !314 = !DILocalVariable(arg: 1, scope: !313, type: !7)
// CHECK:STDOUT: !316 = !DILocation(line: 36, column: 1, scope: !313)
// CHECK:STDOUT: !317 = !{!314}
// CHECK:STDOUT: !318 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.MyResult.Main.0f3e15a21cc8e963", scope: null, file: !4, line: 3, type: !43, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !322)
// CHECK:STDOUT: !319 = !DILocalVariable(arg: 1, scope: !318, type: !7)
// CHECK:STDOUT: !320 = !DILocation(line: 3, column: 1, scope: !318)
// CHECK:STDOUT: !321 = !DILocation(line: 4, column: 16, scope: !318)
// CHECK:STDOUT: !322 = !{!319}
// CHECK:STDOUT: !323 = distinct !DISubprogram(name: "Step", linkageName: "_CStep.Main.91c23f20d9f8e694", scope: null, file: !4, line: 29, type: !236, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !340)
// CHECK:STDOUT: !324 = !DILocalVariable(arg: 1, scope: !323, type: !143)
// CHECK:STDOUT: !325 = !DILocalVariable(arg: 2, scope: !323, type: !8)
// CHECK:STDOUT: !326 = !DILocalVariable(arg: 3, scope: !323, type: !7)
// CHECK:STDOUT: !333 = !DILocation(line: 30, column: 6, scope: !323)
// CHECK:STDOUT: !335 = !DILocation(line: 30, column: 22, scope: !323)
// CHECK:STDOUT: !336 = !DILocation(line: 30, column: 15, scope: !323)
// CHECK:STDOUT: !338 = !DILocation(line: 31, column: 10, scope: !323)
// CHECK:STDOUT: !339 = !DILocation(line: 31, column: 3, scope: !323)
// CHECK:STDOUT: !340 = !{!324, !325, !326}
// CHECK:STDOUT: !341 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.MyResult.4c1ee9441c3f523b.Main:Try.Core.a4a224ad0e73390f", scope: null, file: !4, line: 15, type: !41, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !358)
// CHECK:STDOUT: !342 = !DILocalVariable(arg: 1, scope: !341, type: !8)
// CHECK:STDOUT: !347 = !DILocation(line: 17, column: 7, scope: !341)
// CHECK:STDOUT: !350 = !DILocation(line: 17, column: 39, scope: !341)
// CHECK:STDOUT: !351 = !DILocation(line: 17, column: 32, scope: !341)
// CHECK:STDOUT: !352 = !DILocation(line: 18, column: 7, scope: !341)
// CHECK:STDOUT: !355 = !DILocation(line: 18, column: 39, scope: !341)
// CHECK:STDOUT: !356 = !DILocation(line: 18, column: 32, scope: !341)
// CHECK:STDOUT: !357 = !DILocation(line: 16, column: 5, scope: !341)
// CHECK:STDOUT: !358 = !{!342}
// CHECK:STDOUT: !359 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.a4a224ad0e73390f", scope: null, file: !4, line: 24, type: !43, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !367)
// CHECK:STDOUT: !360 = !DILocalVariable(arg: 1, scope: !359, type: !7)
// CHECK:STDOUT: !365 = !DILocation(line: 24, column: 39, scope: !359)
// CHECK:STDOUT: !366 = !DILocation(line: 24, column: 32, scope: !359)
// CHECK:STDOUT: !367 = !{!360}
// CHECK:STDOUT: !368 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.693673b3a337baf6", scope: null, file: !102, line: 32, type: !45, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !374)
// CHECK:STDOUT: !369 = !DILocalVariable(arg: 1, scope: !368, type: !8)
// CHECK:STDOUT: !373 = !DILocation(line: 32, column: 1, scope: !368)
// CHECK:STDOUT: !374 = !{!369}
// CHECK:STDOUT: !375 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.16630271b06bc825", scope: null, file: !102, line: 32, type: !45, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !381)
// CHECK:STDOUT: !376 = !DILocalVariable(arg: 1, scope: !375, type: !8)
// CHECK:STDOUT: !380 = !DILocation(line: 32, column: 1, scope: !375)
// CHECK:STDOUT: !381 = !{!376}
// CHECK:STDOUT: !382 = distinct !DISubprogram(name: "Discard", linkageName: "_CDiscard.Main.91c23f20d9f8e694", scope: null, file: !4, line: 36, type: !239, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !386)
// CHECK:STDOUT: !383 = !DILocalVariable(arg: 1, scope: !382, type: !143)
// CHECK:STDOUT: !385 = !DILocation(line: 36, column: 1, scope: !382)
// CHECK:STDOUT: !386 = !{!383}
// CHECK:STDOUT: !387 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.MyResult.Main.a4a224ad0e73390f", scope: null, file: !4, line: 3, type: !247, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !391)
// CHECK:STDOUT: !388 = !DILocalVariable(arg: 1, scope: !387, type: !143)
// CHECK:STDOUT: !389 = !DILocation(line: 3, column: 1, scope: !387)
// CHECK:STDOUT: !390 = !DILocation(line: 4, column: 16, scope: !387)
// CHECK:STDOUT: !391 = !{!388}
// CHECK:STDOUT: !392 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.MyResult.Main.0f3e15a21cc8e963", scope: null, file: !4, line: 3, type: !43, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !395)
// CHECK:STDOUT: !393 = !DILocalVariable(arg: 1, scope: !392, type: !7)
// CHECK:STDOUT: !394 = !DILocation(line: 3, column: 1, scope: !392)
// CHECK:STDOUT: !395 = !{!393}
// CHECK:STDOUT: !396 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !131, line: 19, type: !43, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !400)
// CHECK:STDOUT: !397 = !DILocalVariable(arg: 1, scope: !396, type: !7)
// CHECK:STDOUT: !398 = !DILocation(line: 19, column: 1, scope: !396)
// CHECK:STDOUT: !399 = !DILocation(line: 20, column: 21, scope: !396)
// CHECK:STDOUT: !400 = !{!397}
// CHECK:STDOUT: !401 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !131, line: 19, type: !43, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !404)
// CHECK:STDOUT: !402 = !DILocalVariable(arg: 1, scope: !401, type: !7)
// CHECK:STDOUT: !403 = !DILocation(line: 19, column: 1, scope: !401)
// CHECK:STDOUT: !404 = !{!402}
// CHECK:STDOUT: !405 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.a4a224ad0e73390f", scope: null, file: !131, line: 19, type: !247, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !409)
// CHECK:STDOUT: !406 = !DILocalVariable(arg: 1, scope: !405, type: !143)
// CHECK:STDOUT: !407 = !DILocation(line: 19, column: 1, scope: !405)
// CHECK:STDOUT: !408 = !DILocation(line: 20, column: 21, scope: !405)
// CHECK:STDOUT: !409 = !{!406}
// CHECK:STDOUT: !410 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.a4a224ad0e73390f", scope: null, file: !131, line: 19, type: !43, spFlags: DISPFlagDefinition, unit: !142, retainedNodes: !413)
// CHECK:STDOUT: !411 = !DILocalVariable(arg: 1, scope: !410, type: !7)
// CHECK:STDOUT: !412 = !DILocation(line: 19, column: 1, scope: !410)
// CHECK:STDOUT: !413 = !{!411}
// CHECK:STDOUT:
