// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/operators/question_generic_mixed.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/operators/question_generic_mixed.carbon

// The mixed-width instantiated-generic `?` golden (the
// question_generic_diff runtime divergence, 2026-08-09): one generic `?`
// body monomorphized at BOTH `MyResult(i32, i32)` and `MyResult(i64, i32)`
// in one module, so the narrow (i32) `Failure` payload lowers inside the WIDE
// max-of-fields region of the i64 specific (F-007k). What this pins:
// every writer and reader of `MyResult(i64, i32)`'s `Failure` payload — the
// `Failure` constructor's whole-object covering copy plus element stores, the
// desugar's Break-arm extraction, and the concrete `match` read — must
// address the SAME 16-byte object (`[8 x i8]` payload region at byte
// offset 8, covering copy of 16). Falsification: any i64-specific
// Failure-path store or load through a NARROW object shape (the round-1 W2
// hypothesis — per-specific layout reuse in instantiated bodies, which
// is ORDER-dependent: Call32 below deliberately precedes Call64), a
// covering memcpy shorter than the specific's object size, or a
// cross-width pair resolving to ONE lowered body. Payload-touching
// bodies fingerprint width-distinct types, so only forwarder-shaped
// pairs (`Diverge`) could coalesce cross-width pre-gate; the sret type
// gate pins that split. History: this golden's own regen showed
// per-width-correct lowering, helping refute the W1/W2 layout-reuse
// hypotheses as the runtime cause; the divergence's actual root cause
// was the poison filler in covering-copied constant templates
// (fork/b2/mixed-width-diagnosis.md), fixed in lower/constant.cpp and
// confirmed by the conformance arbiter.

// --- mixed.carbon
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

// The proven generic `?` body shape (lower/testdata/operators/
// question_generic.carbon): carrier `Core.ControlFlow(R.ContinueType, i32)`,
// symbolic at check time, concrete per instantiation below.
fn PropagateOnly[R: Core.Try where .BreakType = i32](r: R) -> R {
  let unused c: R.ContinueType = r?;
  return R.FromBreak(0);
}

// Both widths instantiated side by side: distinct specifics, distinct
// layouts, one module.
fn Call32(r: MyResult(i32, i32)) -> MyResult(i32, i32) {
  return PropagateOnly(r);
}

fn Call64(r: MyResult(i64, i32)) -> MyResult(i64, i32) {
  return PropagateOnly(r);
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
    // CHECK:STDERR:        ╭─┤ mixed.carbon:[[@LINE+6]]:19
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
// CHECK:STDOUT: ; ModuleID = 'mixed.carbon'
// CHECK:STDOUT: source_filename = "mixed.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @MyResult.val.ef8.loc3_35.7 = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [8 x i8] zeroinitializer }>
// CHECK:STDOUT: @ControlFlow.val.43d.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.d96.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @MyResult.val.8a4.loc3_35.7 = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @ControlFlow.val.41a.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.305.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [8 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall32.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %r) #0 !dbg !16 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CPropagateOnly.Main.e609fd4634e164b9(ptr %return, ptr %r), !dbg !22
// CHECK:STDOUT:   ret void, !dbg !23
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall64.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %r) #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CPropagateOnly.Main.cdbc33d6fa8f9b0e(ptr %return, ptr %r), !dbg !31
// CHECK:STDOUT:   ret void, !dbg !32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeErr64.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %tag) #0 !dbg !34 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.a4a224ad0e73390f(ptr %return, i32 %tag), !dbg !40
// CHECK:STDOUT:   ret void, !dbg !41
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadErr64.Main(ptr %r) #0 !dbg !43 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc62_27.3.discriminant = getelementptr inbounds nuw i8, ptr %r, i64 0, !dbg !49
// CHECK:STDOUT:   %.loc62_27.4 = load i8, ptr %.loc62_27.3.discriminant, align 1, !dbg !49
// CHECK:STDOUT:   %.loc62_27.41 = trunc i8 %.loc62_27.4 to i1, !dbg !49
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc62 = icmp eq i1 false, %.loc62_27.41, !dbg !49
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc62, label %match.case.then.loc62, label %match.case.else.loc62, !dbg !49
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc62:                            ; preds = %entry
// CHECK:STDOUT:   %.loc62_27.7.payload = getelementptr inbounds nuw i8, ptr %r, i64 8, !dbg !49
// CHECK:STDOUT:   %.loc62_27.8.Success = getelementptr inbounds nuw i8, ptr %.loc62_27.7.payload, i64 0, !dbg !49
// CHECK:STDOUT:   %tuple.elem0.loc62.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc62_27.8.Success, i64 0, !dbg !49
// CHECK:STDOUT:   %.loc62_27.9 = load i64, ptr %tuple.elem0.loc62.tuple.elem, align 8, !dbg !49
// CHECK:STDOUT:   ret i32 0, !dbg !51
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc62:                            ; preds = %entry
// CHECK:STDOUT:   %.loc63_27.3.discriminant = getelementptr inbounds nuw i8, ptr %r, i64 0, !dbg !52
// CHECK:STDOUT:   %.loc63_27.4 = load i8, ptr %.loc63_27.3.discriminant, align 1, !dbg !52
// CHECK:STDOUT:   %.loc63_27.42 = trunc i8 %.loc63_27.4 to i1, !dbg !52
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc63 = icmp eq i1 true, %.loc63_27.42, !dbg !52
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc63, label %match.case.then.loc63, label %match.case.else.loc63, !dbg !52
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc63:                            ; preds = %match.case.else.loc63, %match.case.else.loc62
// CHECK:STDOUT:   %.loc63_27.7.payload = getelementptr inbounds nuw i8, ptr %r, i64 8, !dbg !52
// CHECK:STDOUT:   %.loc63_27.8.Failure = getelementptr inbounds nuw i8, ptr %.loc63_27.7.payload, i64 0, !dbg !52
// CHECK:STDOUT:   %tuple.elem0.loc63.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc63_27.8.Failure, i64 0, !dbg !52
// CHECK:STDOUT:   %.loc63_27.9 = load i32, ptr %tuple.elem0.loc63.tuple.elem, align 4, !dbg !52
// CHECK:STDOUT:   ret i32 %.loc63_27.9, !dbg !55
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc63:                            ; preds = %match.case.else.loc62
// CHECK:STDOUT:   br label %match.case.then.loc63, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CPropagateOnly.Main.e609fd4634e164b9(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %r) #0 !dbg !58 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc31_35.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !63
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc31_35.1.temp), !dbg !63
// CHECK:STDOUT:   call void @"_CBranch.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963"(ptr %.loc31_35.1.temp, ptr %r), !dbg !63
// CHECK:STDOUT:   %.loc31_35.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc31_35.1.temp, i64 0, !dbg !63
// CHECK:STDOUT:   %.loc31_35.6 = load i8, ptr %.loc31_35.5.discriminant, align 1, !dbg !63
// CHECK:STDOUT:   %.loc31_35.61 = trunc i8 %.loc31_35.6 to i1, !dbg !63
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc31_35.61, !dbg !63
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc31_35.1, label %.loc31_35.2, !dbg !63
// CHECK:STDOUT:
// CHECK:STDOUT: .loc31_35.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc31_35.9.payload = getelementptr inbounds nuw i8, ptr %.loc31_35.1.temp, i64 4, !dbg !63
// CHECK:STDOUT:   %.loc31_35.10.Break = getelementptr inbounds nuw i8, ptr %.loc31_35.9.payload, i64 0, !dbg !63
// CHECK:STDOUT:   %tuple.elem0.loc31_35.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc31_35.10.Break, i64 0, !dbg !63
// CHECK:STDOUT:   %.loc31_35.11 = load i32, ptr %tuple.elem0.loc31_35.1.tuple.elem, align 4, !dbg !63
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %.loc31_35.11), !dbg !63
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.1254a680b8a9ab43(ptr %.loc31_35.1.temp), !dbg !63
// CHECK:STDOUT:   ret void, !dbg !63
// CHECK:STDOUT:
// CHECK:STDOUT: .loc31_35.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc31_35.15.payload = getelementptr inbounds nuw i8, ptr %.loc31_35.1.temp, i64 4, !dbg !63
// CHECK:STDOUT:   %.loc31_35.16.Continue = getelementptr inbounds nuw i8, ptr %.loc31_35.15.payload, i64 0, !dbg !63
// CHECK:STDOUT:   %tuple.elem0.loc31_35.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc31_35.16.Continue, i64 0, !dbg !63
// CHECK:STDOUT:   %.loc31_35.17 = load i32, ptr %tuple.elem0.loc31_35.2.tuple.elem, align 4, !dbg !63
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 0), !dbg !68
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.1254a680b8a9ab43(ptr %.loc31_35.1.temp), !dbg !63
// CHECK:STDOUT:   ret void, !dbg !69
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CPropagateOnly.Main.cdbc33d6fa8f9b0e(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %r) #0 !dbg !71 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc31_35.1.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !76
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc31_35.1.temp), !dbg !76
// CHECK:STDOUT:   call void @"_CBranch.MyResult.4c1ee9441c3f523b.Main:Try.Core.a4a224ad0e73390f"(ptr %.loc31_35.1.temp, ptr %r), !dbg !76
// CHECK:STDOUT:   %.loc31_35.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc31_35.1.temp, i64 0, !dbg !76
// CHECK:STDOUT:   %.loc31_35.6 = load i8, ptr %.loc31_35.5.discriminant, align 1, !dbg !76
// CHECK:STDOUT:   %.loc31_35.61 = trunc i8 %.loc31_35.6 to i1, !dbg !76
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc31_35.61, !dbg !76
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc31_35.1, label %.loc31_35.2, !dbg !76
// CHECK:STDOUT:
// CHECK:STDOUT: .loc31_35.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc31_35.9.payload = getelementptr inbounds nuw i8, ptr %.loc31_35.1.temp, i64 8, !dbg !76
// CHECK:STDOUT:   %.loc31_35.10.Break = getelementptr inbounds nuw i8, ptr %.loc31_35.9.payload, i64 0, !dbg !76
// CHECK:STDOUT:   %tuple.elem0.loc31_35.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc31_35.10.Break, i64 0, !dbg !76
// CHECK:STDOUT:   %.loc31_35.11 = load i32, ptr %tuple.elem0.loc31_35.1.tuple.elem, align 4, !dbg !76
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.a4a224ad0e73390f"(ptr %return, i32 %.loc31_35.11), !dbg !76
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ea2d16b10e4f16f2(ptr %.loc31_35.1.temp), !dbg !76
// CHECK:STDOUT:   ret void, !dbg !76
// CHECK:STDOUT:
// CHECK:STDOUT: .loc31_35.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc31_35.15.payload = getelementptr inbounds nuw i8, ptr %.loc31_35.1.temp, i64 8, !dbg !76
// CHECK:STDOUT:   %.loc31_35.16.Continue = getelementptr inbounds nuw i8, ptr %.loc31_35.15.payload, i64 0, !dbg !76
// CHECK:STDOUT:   %tuple.elem0.loc31_35.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc31_35.16.Continue, i64 0, !dbg !76
// CHECK:STDOUT:   %.loc31_35.17 = load i64, ptr %tuple.elem0.loc31_35.2.tuple.elem, align 8, !dbg !76
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.a4a224ad0e73390f"(ptr %return, i32 0), !dbg !79
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ea2d16b10e4f16f2(ptr %.loc31_35.1.temp), !dbg !76
// CHECK:STDOUT:   ret void, !dbg !80
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.MyResult.Main.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %_) #0 !dbg !82 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_35.1.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !84
// CHECK:STDOUT:   %.loc3_35.4.payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !84
// CHECK:STDOUT:   %.loc3_35.5.Failure = getelementptr inbounds nuw i8, ptr %.loc3_35.4.payload, i64 0, !dbg !84
// CHECK:STDOUT:   %.loc6_1.1.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !84
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @MyResult.val.ef8.loc3_35.7, i64 16, i1 false), !dbg !84
// CHECK:STDOUT:   store { i32 } %.loc6_1.1.tuple.init, ptr %.loc3_35.5.Failure, align 4, !dbg !84
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc3_35.5.Failure, i64 0, !dbg !84
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !84
// CHECK:STDOUT:   ret void, !dbg !84
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %self) #0 !dbg !86 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_27.3.discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !92
// CHECK:STDOUT:   %.loc17_27.4 = load i8, ptr %.loc17_27.3.discriminant, align 1, !dbg !92
// CHECK:STDOUT:   %.loc17_27.41 = trunc i8 %.loc17_27.4 to i1, !dbg !92
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc17 = icmp eq i1 false, %.loc17_27.41, !dbg !92
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc17, label %match.case.then.loc17, label %match.case.else.loc17, !dbg !92
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc17:                            ; preds = %entry
// CHECK:STDOUT:   %.loc17_27.7.payload = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !92
// CHECK:STDOUT:   %.loc17_27.8.Success = getelementptr inbounds nuw i8, ptr %.loc17_27.7.payload, i64 0, !dbg !92
// CHECK:STDOUT:   %tuple.elem0.loc17.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc17_27.8.Success, i64 0, !dbg !92
// CHECK:STDOUT:   %.loc17_27.9 = load i32, ptr %tuple.elem0.loc17.tuple.elem, align 4, !dbg !92
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %.loc17_27.9), !dbg !95
// CHECK:STDOUT:   ret void, !dbg !96
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc17:                            ; preds = %entry
// CHECK:STDOUT:   %.loc18_27.3.discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !97
// CHECK:STDOUT:   %.loc18_27.4 = load i8, ptr %.loc18_27.3.discriminant, align 1, !dbg !97
// CHECK:STDOUT:   %.loc18_27.42 = trunc i8 %.loc18_27.4 to i1, !dbg !97
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc18 = icmp eq i1 true, %.loc18_27.42, !dbg !97
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc18, label %match.case.then.loc18, label %match.case.else.loc18, !dbg !97
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc18:                            ; preds = %match.case.else.loc18, %match.case.else.loc17
// CHECK:STDOUT:   %.loc18_27.7.payload = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !97
// CHECK:STDOUT:   %.loc18_27.8.Failure = getelementptr inbounds nuw i8, ptr %.loc18_27.7.payload, i64 0, !dbg !97
// CHECK:STDOUT:   %tuple.elem0.loc18.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc18_27.8.Failure, i64 0, !dbg !97
// CHECK:STDOUT:   %.loc18_27.9 = load i32, ptr %tuple.elem0.loc18.tuple.elem, align 4, !dbg !97
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %.loc18_27.9), !dbg !100
// CHECK:STDOUT:   ret void, !dbg !101
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc18:                            ; preds = %match.case.else.loc17
// CHECK:STDOUT:   br label %match.case.then.loc18, !dbg !102
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %e) #0 !dbg !104 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %e), !dbg !110
// CHECK:STDOUT:   ret void, !dbg !111
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.1254a680b8a9ab43(ptr %t) #0 !dbg !114 {
// CHECK:STDOUT:   ret void, !dbg !119
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.MyResult.4c1ee9441c3f523b.Main:Try.Core.a4a224ad0e73390f"(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %self) #0 !dbg !121 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_27.3.discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !127
// CHECK:STDOUT:   %.loc17_27.4 = load i8, ptr %.loc17_27.3.discriminant, align 1, !dbg !127
// CHECK:STDOUT:   %.loc17_27.41 = trunc i8 %.loc17_27.4 to i1, !dbg !127
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc17 = icmp eq i1 false, %.loc17_27.41, !dbg !127
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc17, label %match.case.then.loc17, label %match.case.else.loc17, !dbg !127
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc17:                            ; preds = %entry
// CHECK:STDOUT:   %.loc17_27.7.payload = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !127
// CHECK:STDOUT:   %.loc17_27.8.Success = getelementptr inbounds nuw i8, ptr %.loc17_27.7.payload, i64 0, !dbg !127
// CHECK:STDOUT:   %tuple.elem0.loc17.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc17_27.8.Success, i64 0, !dbg !127
// CHECK:STDOUT:   %.loc17_27.9 = load i64, ptr %tuple.elem0.loc17.tuple.elem, align 8, !dbg !127
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.a4a224ad0e73390f(ptr %return, i64 %.loc17_27.9), !dbg !130
// CHECK:STDOUT:   ret void, !dbg !133
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc17:                            ; preds = %entry
// CHECK:STDOUT:   %.loc18_27.3.discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !134
// CHECK:STDOUT:   %.loc18_27.4 = load i8, ptr %.loc18_27.3.discriminant, align 1, !dbg !134
// CHECK:STDOUT:   %.loc18_27.42 = trunc i8 %.loc18_27.4 to i1, !dbg !134
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc18 = icmp eq i1 true, %.loc18_27.42, !dbg !134
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc18, label %match.case.then.loc18, label %match.case.else.loc18, !dbg !134
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc18:                            ; preds = %match.case.else.loc18, %match.case.else.loc17
// CHECK:STDOUT:   %.loc18_27.7.payload = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !134
// CHECK:STDOUT:   %.loc18_27.8.Failure = getelementptr inbounds nuw i8, ptr %.loc18_27.7.payload, i64 0, !dbg !134
// CHECK:STDOUT:   %tuple.elem0.loc18.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc18_27.8.Failure, i64 0, !dbg !134
// CHECK:STDOUT:   %.loc18_27.9 = load i32, ptr %tuple.elem0.loc18.tuple.elem, align 4, !dbg !134
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.a4a224ad0e73390f(ptr %return, i32 %.loc18_27.9), !dbg !137
// CHECK:STDOUT:   ret void, !dbg !138
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc18:                            ; preds = %match.case.else.loc17
// CHECK:STDOUT:   br label %match.case.then.loc18, !dbg !139
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.a4a224ad0e73390f"(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %e) #0 !dbg !141 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.a4a224ad0e73390f(ptr %return, i32 %e), !dbg !147
// CHECK:STDOUT:   ret void, !dbg !148
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ea2d16b10e4f16f2(ptr %t) #0 !dbg !150 {
// CHECK:STDOUT:   ret void, !dbg !155
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !158 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !160
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !160
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !160
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !161
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.43d.anon, i64 8, i1 false), !dbg !160
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Continue, align 4, !dbg !160
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Continue, i64 0, !dbg !161
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !161
// CHECK:STDOUT:   ret void, !dbg !160
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !163 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !165
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !165
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !165
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !165
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.d96.anon, i64 8, i1 false), !dbg !165
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !165
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Break, i64 0, !dbg !165
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !165
// CHECK:STDOUT:   ret void, !dbg !165
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !167 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_35.1.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !169
// CHECK:STDOUT:   %.loc3_35.4.payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !169
// CHECK:STDOUT:   %.loc3_35.5.Failure = getelementptr inbounds nuw i8, ptr %.loc3_35.4.payload, i64 0, !dbg !169
// CHECK:STDOUT:   %.loc6_1.1.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !169
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @MyResult.val.8a4.loc3_35.7, i64 8, i1 false), !dbg !169
// CHECK:STDOUT:   store { i32 } %.loc6_1.1.tuple.init, ptr %.loc3_35.5.Failure, align 4, !dbg !169
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc3_35.5.Failure, i64 0, !dbg !169
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !169
// CHECK:STDOUT:   ret void, !dbg !169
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
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.1254a680b8a9ab43, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.a4a224ad0e73390f", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.ea2d16b10e4f16f2, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "mixed.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!9, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!9, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !{!7, !9}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !16 = distinct !DISubprogram(name: "Call32", linkageName: "_CCall32.Main", scope: null, file: !4, line: 37, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !24)
// CHECK:STDOUT: !17 = !DILocalVariable(arg: 1, scope: !16, type: !9)
// CHECK:STDOUT: !22 = !DILocation(line: 38, column: 10, scope: !16)
// CHECK:STDOUT: !23 = !DILocation(line: 38, column: 3, scope: !16)
// CHECK:STDOUT: !24 = !{!17}
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "Call64", linkageName: "_CCall64.Main", scope: null, file: !4, line: 41, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !33)
// CHECK:STDOUT: !26 = !DILocalVariable(arg: 1, scope: !25, type: !9)
// CHECK:STDOUT: !31 = !DILocation(line: 42, column: 10, scope: !25)
// CHECK:STDOUT: !32 = !DILocation(line: 42, column: 3, scope: !25)
// CHECK:STDOUT: !33 = !{!26}
// CHECK:STDOUT: !34 = distinct !DISubprogram(name: "MakeErr64", linkageName: "_CMakeErr64.Main", scope: null, file: !4, line: 48, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !42)
// CHECK:STDOUT: !35 = !DILocalVariable(arg: 1, scope: !34, type: !7)
// CHECK:STDOUT: !40 = !DILocation(line: 49, column: 10, scope: !34)
// CHECK:STDOUT: !41 = !DILocation(line: 49, column: 3, scope: !34)
// CHECK:STDOUT: !42 = !{!35}
// CHECK:STDOUT: !43 = distinct !DISubprogram(name: "ReadErr64", linkageName: "_CReadErr64.Main", scope: null, file: !4, line: 54, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !57)
// CHECK:STDOUT: !44 = !DILocalVariable(arg: 1, scope: !43, type: !9)
// CHECK:STDOUT: !49 = !DILocation(line: 62, column: 5, scope: !43)
// CHECK:STDOUT: !51 = !DILocation(line: 62, column: 32, scope: !43)
// CHECK:STDOUT: !52 = !DILocation(line: 63, column: 5, scope: !43)
// CHECK:STDOUT: !55 = !DILocation(line: 63, column: 32, scope: !43)
// CHECK:STDOUT: !56 = !DILocation(line: 55, column: 3, scope: !43)
// CHECK:STDOUT: !57 = !{!44}
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "PropagateOnly", linkageName: "_CPropagateOnly.Main.e609fd4634e164b9", scope: null, file: !4, line: 30, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !70)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 1, scope: !58, type: !9)
// CHECK:STDOUT: !63 = !DILocation(line: 31, column: 34, scope: !58)
// CHECK:STDOUT: !64 = !{null, !9}
// CHECK:STDOUT: !65 = !DISubroutineType(types: !64)
// CHECK:STDOUT: !68 = !DILocation(line: 32, column: 10, scope: !58)
// CHECK:STDOUT: !69 = !DILocation(line: 32, column: 3, scope: !58)
// CHECK:STDOUT: !70 = !{!59}
// CHECK:STDOUT: !71 = distinct !DISubprogram(name: "PropagateOnly", linkageName: "_CPropagateOnly.Main.cdbc33d6fa8f9b0e", scope: null, file: !4, line: 30, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !81)
// CHECK:STDOUT: !72 = !DILocalVariable(arg: 1, scope: !71, type: !9)
// CHECK:STDOUT: !76 = !DILocation(line: 31, column: 34, scope: !71)
// CHECK:STDOUT: !79 = !DILocation(line: 32, column: 10, scope: !71)
// CHECK:STDOUT: !80 = !DILocation(line: 32, column: 3, scope: !71)
// CHECK:STDOUT: !81 = !{!72}
// CHECK:STDOUT: !82 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.MyResult.Main.a4a224ad0e73390f", scope: null, file: !4, line: 3, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !85)
// CHECK:STDOUT: !83 = !DILocalVariable(arg: 1, scope: !82, type: !7)
// CHECK:STDOUT: !84 = !DILocation(line: 3, column: 1, scope: !82)
// CHECK:STDOUT: !85 = !{!83}
// CHECK:STDOUT: !86 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963", scope: null, file: !4, line: 15, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !103)
// CHECK:STDOUT: !87 = !DILocalVariable(arg: 1, scope: !86, type: !9)
// CHECK:STDOUT: !92 = !DILocation(line: 17, column: 7, scope: !86)
// CHECK:STDOUT: !95 = !DILocation(line: 17, column: 39, scope: !86)
// CHECK:STDOUT: !96 = !DILocation(line: 17, column: 32, scope: !86)
// CHECK:STDOUT: !97 = !DILocation(line: 18, column: 7, scope: !86)
// CHECK:STDOUT: !100 = !DILocation(line: 18, column: 39, scope: !86)
// CHECK:STDOUT: !101 = !DILocation(line: 18, column: 32, scope: !86)
// CHECK:STDOUT: !102 = !DILocation(line: 16, column: 5, scope: !86)
// CHECK:STDOUT: !103 = !{!87}
// CHECK:STDOUT: !104 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.0f3e15a21cc8e963", scope: null, file: !4, line: 24, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !112)
// CHECK:STDOUT: !105 = !DILocalVariable(arg: 1, scope: !104, type: !7)
// CHECK:STDOUT: !110 = !DILocation(line: 24, column: 39, scope: !104)
// CHECK:STDOUT: !111 = !DILocation(line: 24, column: 32, scope: !104)
// CHECK:STDOUT: !112 = !{!105}
// CHECK:STDOUT: !113 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !114 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.1254a680b8a9ab43", scope: null, file: !113, line: 32, type: !65, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !120)
// CHECK:STDOUT: !115 = !DILocalVariable(arg: 1, scope: !114, type: !9)
// CHECK:STDOUT: !119 = !DILocation(line: 32, column: 1, scope: !114)
// CHECK:STDOUT: !120 = !{!115}
// CHECK:STDOUT: !121 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.MyResult.4c1ee9441c3f523b.Main:Try.Core.a4a224ad0e73390f", scope: null, file: !4, line: 15, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !140)
// CHECK:STDOUT: !122 = !DILocalVariable(arg: 1, scope: !121, type: !9)
// CHECK:STDOUT: !127 = !DILocation(line: 17, column: 7, scope: !121)
// CHECK:STDOUT: !130 = !DILocation(line: 17, column: 39, scope: !121)
// CHECK:STDOUT: !131 = !{!9, !8}
// CHECK:STDOUT: !132 = !DISubroutineType(types: !131)
// CHECK:STDOUT: !133 = !DILocation(line: 17, column: 32, scope: !121)
// CHECK:STDOUT: !134 = !DILocation(line: 18, column: 7, scope: !121)
// CHECK:STDOUT: !137 = !DILocation(line: 18, column: 39, scope: !121)
// CHECK:STDOUT: !138 = !DILocation(line: 18, column: 32, scope: !121)
// CHECK:STDOUT: !139 = !DILocation(line: 16, column: 5, scope: !121)
// CHECK:STDOUT: !140 = !{!122}
// CHECK:STDOUT: !141 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.MyResult.4c1ee9441c3f523b.Main:Try.Core.a4a224ad0e73390f", scope: null, file: !4, line: 24, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !149)
// CHECK:STDOUT: !142 = !DILocalVariable(arg: 1, scope: !141, type: !7)
// CHECK:STDOUT: !147 = !DILocation(line: 24, column: 39, scope: !141)
// CHECK:STDOUT: !148 = !DILocation(line: 24, column: 32, scope: !141)
// CHECK:STDOUT: !149 = !{!142}
// CHECK:STDOUT: !150 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ea2d16b10e4f16f2", scope: null, file: !113, line: 32, type: !65, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !156)
// CHECK:STDOUT: !151 = !DILocalVariable(arg: 1, scope: !150, type: !9)
// CHECK:STDOUT: !155 = !DILocation(line: 32, column: 1, scope: !150)
// CHECK:STDOUT: !156 = !{!151}
// CHECK:STDOUT: !157 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !158 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !157, line: 19, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !162)
// CHECK:STDOUT: !159 = !DILocalVariable(arg: 1, scope: !158, type: !7)
// CHECK:STDOUT: !160 = !DILocation(line: 19, column: 1, scope: !158)
// CHECK:STDOUT: !161 = !DILocation(line: 20, column: 21, scope: !158)
// CHECK:STDOUT: !162 = !{!159}
// CHECK:STDOUT: !163 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !157, line: 19, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !166)
// CHECK:STDOUT: !164 = !DILocalVariable(arg: 1, scope: !163, type: !7)
// CHECK:STDOUT: !165 = !DILocation(line: 19, column: 1, scope: !163)
// CHECK:STDOUT: !166 = !{!164}
// CHECK:STDOUT: !167 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.MyResult.Main.0f3e15a21cc8e963", scope: null, file: !4, line: 3, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !170)
// CHECK:STDOUT: !168 = !DILocalVariable(arg: 1, scope: !167, type: !7)
// CHECK:STDOUT: !169 = !DILocation(line: 3, column: 1, scope: !167)
// CHECK:STDOUT: !170 = !{!168}
// CHECK:STDOUT: !171 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.a4a224ad0e73390f", scope: null, file: !157, line: 19, type: !132, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !175)
// CHECK:STDOUT: !172 = !DILocalVariable(arg: 1, scope: !171, type: !8)
// CHECK:STDOUT: !173 = !DILocation(line: 19, column: 1, scope: !171)
// CHECK:STDOUT: !174 = !DILocation(line: 20, column: 21, scope: !171)
// CHECK:STDOUT: !175 = !{!172}
// CHECK:STDOUT: !176 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.a4a224ad0e73390f", scope: null, file: !157, line: 19, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !179)
// CHECK:STDOUT: !177 = !DILocalVariable(arg: 1, scope: !176, type: !7)
// CHECK:STDOUT: !178 = !DILocation(line: 19, column: 1, scope: !176)
// CHECK:STDOUT: !179 = !{!177}
// CHECK:STDOUT:
