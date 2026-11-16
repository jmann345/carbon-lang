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
// CHECK:STDOUT:
// CHECK:STDOUT: @MyResult.val.ef8.loc3_35.7 = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [8 x i8] zeroinitializer }>
// CHECK:STDOUT: @ControlFlow.val.43d.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.d96.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @MyResult.val.8a4.loc3_35.7 = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @ControlFlow.val.41a.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.305.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [8 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall32.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %r) #0 !dbg !18 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CPropagateOnly.Main.a60fe376c70c9253(ptr %return, ptr %r), !dbg !24
// CHECK:STDOUT:   ret void, !dbg !25
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall64.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %r) #0 !dbg !27 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CPropagateOnly.Main.c64c75a66b8ec74c(ptr %return, ptr %r), !dbg !33
// CHECK:STDOUT:   ret void, !dbg !34
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeErr64.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %tag) #0 !dbg !36 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.a4a224ad0e73390f(ptr %return, i32 %tag), !dbg !42
// CHECK:STDOUT:   ret void, !dbg !43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadErr64.Main(ptr %r) #0 !dbg !45 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc62_27.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %r, i32 0, i32 0, !dbg !51
// CHECK:STDOUT:   %.loc62_27.4 = load i8, ptr %.loc62_27.3.discriminant, align 1, !dbg !51
// CHECK:STDOUT:   %.loc62_27.41 = trunc i8 %.loc62_27.4 to i1, !dbg !51
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc62 = icmp eq i1 false, %.loc62_27.41, !dbg !51
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc62, label %match.case.then.loc62, label %match.case.else.loc62, !dbg !51
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc62:                            ; preds = %entry
// CHECK:STDOUT:   %.loc62_27.7.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %r, i32 0, i32 1, !dbg !51
// CHECK:STDOUT:   %.loc62_27.8.Success = getelementptr inbounds nuw [8 x i8], ptr %.loc62_27.7.payload, i32 0, i32 0, !dbg !51
// CHECK:STDOUT:   %tuple.elem0.loc62.tuple.elem = getelementptr inbounds nuw { i64 }, ptr %.loc62_27.8.Success, i32 0, i32 0, !dbg !51
// CHECK:STDOUT:   %.loc62_27.9 = load i64, ptr %tuple.elem0.loc62.tuple.elem, align 8, !dbg !51
// CHECK:STDOUT:   ret i32 0, !dbg !53
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc62:                            ; preds = %entry
// CHECK:STDOUT:   %.loc63_27.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %r, i32 0, i32 0, !dbg !54
// CHECK:STDOUT:   %.loc63_27.4 = load i8, ptr %.loc63_27.3.discriminant, align 1, !dbg !54
// CHECK:STDOUT:   %.loc63_27.42 = trunc i8 %.loc63_27.4 to i1, !dbg !54
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc63 = icmp eq i1 true, %.loc63_27.42, !dbg !54
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc63, label %match.case.then.loc63, label %match.done, !dbg !54
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc63:                            ; preds = %match.case.else.loc62
// CHECK:STDOUT:   %.loc63_27.7.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %r, i32 0, i32 1, !dbg !54
// CHECK:STDOUT:   %.loc63_27.8.Failure = getelementptr inbounds nuw [8 x i8], ptr %.loc63_27.7.payload, i32 0, i32 0, !dbg !54
// CHECK:STDOUT:   %tuple.elem0.loc63.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc63_27.8.Failure, i32 0, i32 0, !dbg !54
// CHECK:STDOUT:   %.loc63_27.9 = load i32, ptr %tuple.elem0.loc63.tuple.elem, align 4, !dbg !54
// CHECK:STDOUT:   ret i32 %.loc63_27.9, !dbg !57
// CHECK:STDOUT:
// CHECK:STDOUT: match.done:                                       ; preds = %match.case.else.loc62
// CHECK:STDOUT:   ret i32 -1, !dbg !59
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.294984b7f996c3ff:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !61 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !63
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !63
// CHECK:STDOUT:   ret void, !dbg !63
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.fbfec9237e340416:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !67 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !69
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e33fb34f447ca54e:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !71 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc31_35.1.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !73
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.81569afdc15c6da4(ptr %.loc31_35.1.payload), !dbg !73
// CHECK:STDOUT:   %.loc31_35.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !73
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc31_35.4.discriminant), !dbg !73
// CHECK:STDOUT:   ret void, !dbg !73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.dfcd38aebaea6da4:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !77 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !79
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.27c414d4bd6d10a2:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !81 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i64 }, ptr %self, i32 0, i32 0, !dbg !83
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %tuple.elem0.tuple.elem), !dbg !83
// CHECK:STDOUT:   ret void, !dbg !83
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.54ea55a49cc0ed1d:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !87 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !89
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.1d85cbdc79ab1b14:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !91 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc31_35.1.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 1, !dbg !93
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.82992ead44d239d9(ptr %.loc31_35.1.payload), !dbg !93
// CHECK:STDOUT:   %.loc31_35.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 0, !dbg !93
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc31_35.4.discriminant), !dbg !93
// CHECK:STDOUT:   ret void, !dbg !93
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.4c2dcbdc8f40effe:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !95 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !97
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CPropagateOnly.Main.a60fe376c70c9253(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %r) #0 !dbg !99 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc31_35.3.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !104
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc31_35.3.temp), !dbg !104
// CHECK:STDOUT:   call void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %.loc31_35.3.temp, ptr %r), !dbg !104
// CHECK:STDOUT:   %.loc31_35.7.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc31_35.3.temp, i32 0, i32 0, !dbg !104
// CHECK:STDOUT:   %.loc31_35.8 = load i8, ptr %.loc31_35.7.discriminant, align 1, !dbg !104
// CHECK:STDOUT:   %.loc31_35.81 = trunc i8 %.loc31_35.8 to i1, !dbg !104
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc31_35.81, !dbg !104
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc31_35.1, label %.loc31_35.2, !dbg !104
// CHECK:STDOUT:
// CHECK:STDOUT: .loc31_35.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc31_35.11.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc31_35.3.temp, i32 0, i32 1, !dbg !104
// CHECK:STDOUT:   %.loc31_35.12.Break = getelementptr inbounds nuw [4 x i8], ptr %.loc31_35.11.payload, i32 0, i32 0, !dbg !104
// CHECK:STDOUT:   %tuple.elem0.loc31_35.1.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc31_35.12.Break, i32 0, i32 0, !dbg !104
// CHECK:STDOUT:   %.loc31_35.13 = load i32, ptr %tuple.elem0.loc31_35.1.tuple.elem, align 4, !dbg !104
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %.loc31_35.13), !dbg !104
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %.loc31_35.3.temp), !dbg !104
// CHECK:STDOUT:   ret void, !dbg !104
// CHECK:STDOUT:
// CHECK:STDOUT: .loc31_35.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc31_35.17.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc31_35.3.temp, i32 0, i32 1, !dbg !104
// CHECK:STDOUT:   %.loc31_35.18.Continue = getelementptr inbounds nuw [4 x i8], ptr %.loc31_35.17.payload, i32 0, i32 0, !dbg !104
// CHECK:STDOUT:   %tuple.elem0.loc31_35.2.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc31_35.18.Continue, i32 0, i32 0, !dbg !104
// CHECK:STDOUT:   %.loc31_35.19 = load i32, ptr %tuple.elem0.loc31_35.2.tuple.elem, align 4, !dbg !104
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 0), !dbg !107
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %.loc31_35.3.temp), !dbg !104
// CHECK:STDOUT:   ret void, !dbg !108
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CPropagateOnly.Main.c64c75a66b8ec74c(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %r) #0 !dbg !110 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc31_35.3.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !115
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc31_35.3.temp), !dbg !115
// CHECK:STDOUT:   call void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f"(ptr %.loc31_35.3.temp, ptr %r), !dbg !115
// CHECK:STDOUT:   %.loc31_35.7.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %.loc31_35.3.temp, i32 0, i32 0, !dbg !115
// CHECK:STDOUT:   %.loc31_35.8 = load i8, ptr %.loc31_35.7.discriminant, align 1, !dbg !115
// CHECK:STDOUT:   %.loc31_35.81 = trunc i8 %.loc31_35.8 to i1, !dbg !115
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc31_35.81, !dbg !115
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc31_35.1, label %.loc31_35.2, !dbg !115
// CHECK:STDOUT:
// CHECK:STDOUT: .loc31_35.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc31_35.11.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %.loc31_35.3.temp, i32 0, i32 1, !dbg !115
// CHECK:STDOUT:   %.loc31_35.12.Break = getelementptr inbounds nuw [8 x i8], ptr %.loc31_35.11.payload, i32 0, i32 0, !dbg !115
// CHECK:STDOUT:   %tuple.elem0.loc31_35.1.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc31_35.12.Break, i32 0, i32 0, !dbg !115
// CHECK:STDOUT:   %.loc31_35.13 = load i32, ptr %tuple.elem0.loc31_35.1.tuple.elem, align 4, !dbg !115
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f"(ptr %return, i32 %.loc31_35.13), !dbg !115
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.136fa28ad22616ab(ptr %.loc31_35.3.temp), !dbg !115
// CHECK:STDOUT:   ret void, !dbg !115
// CHECK:STDOUT:
// CHECK:STDOUT: .loc31_35.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc31_35.17.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %.loc31_35.3.temp, i32 0, i32 1, !dbg !115
// CHECK:STDOUT:   %.loc31_35.18.Continue = getelementptr inbounds nuw [8 x i8], ptr %.loc31_35.17.payload, i32 0, i32 0, !dbg !115
// CHECK:STDOUT:   %tuple.elem0.loc31_35.2.tuple.elem = getelementptr inbounds nuw { i64 }, ptr %.loc31_35.18.Continue, i32 0, i32 0, !dbg !115
// CHECK:STDOUT:   %.loc31_35.19 = load i64, ptr %tuple.elem0.loc31_35.2.tuple.elem, align 8, !dbg !115
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f"(ptr %return, i32 0), !dbg !118
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.136fa28ad22616ab(ptr %.loc31_35.3.temp), !dbg !115
// CHECK:STDOUT:   ret void, !dbg !119
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.MyResult.Main.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %_) #0 !dbg !121 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_35.1.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 0, !dbg !123
// CHECK:STDOUT:   %.loc3_35.4.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 1, !dbg !123
// CHECK:STDOUT:   %.loc3_35.5.Failure = getelementptr inbounds nuw [8 x i8], ptr %.loc3_35.4.payload, i32 0, i32 0, !dbg !123
// CHECK:STDOUT:   %.loc6_1.1.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !123
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @MyResult.val.ef8.loc3_35.7, i64 16, i1 false), !dbg !123
// CHECK:STDOUT:   store { i32 } %.loc6_1.1.tuple.init, ptr %.loc3_35.5.Failure, align 4, !dbg !123
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc3_35.5.Failure, i32 0, i32 0, !dbg !123
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !123
// CHECK:STDOUT:   ret void, !dbg !123
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !126 {
// CHECK:STDOUT:   ret void, !dbg !131
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.81569afdc15c6da4(ptr %t) #0 !dbg !133 {
// CHECK:STDOUT:   call void @"_COp.fbfec9237e340416:core.SubobjectDestroy.Core"(ptr %t), !dbg !137
// CHECK:STDOUT:   ret void, !dbg !138
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.32da17a238977846(ptr %t) #0 !dbg !140 {
// CHECK:STDOUT:   ret void, !dbg !145
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !147 {
// CHECK:STDOUT:   ret void, !dbg !152
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.82992ead44d239d9(ptr %t) #0 !dbg !154 {
// CHECK:STDOUT:   call void @"_COp.54ea55a49cc0ed1d:core.SubobjectDestroy.Core"(ptr %t), !dbg !158
// CHECK:STDOUT:   ret void, !dbg !159
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %self) #0 !dbg !161 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_27.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !167
// CHECK:STDOUT:   %.loc17_27.4 = load i8, ptr %.loc17_27.3.discriminant, align 1, !dbg !167
// CHECK:STDOUT:   %.loc17_27.41 = trunc i8 %.loc17_27.4 to i1, !dbg !167
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc17 = icmp eq i1 false, %.loc17_27.41, !dbg !167
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc17, label %match.case.then.loc17, label %match.case.else.loc17, !dbg !167
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc17:                            ; preds = %entry
// CHECK:STDOUT:   %.loc17_27.7.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !167
// CHECK:STDOUT:   %.loc17_27.8.Success = getelementptr inbounds nuw [4 x i8], ptr %.loc17_27.7.payload, i32 0, i32 0, !dbg !167
// CHECK:STDOUT:   %tuple.elem0.loc17.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc17_27.8.Success, i32 0, i32 0, !dbg !167
// CHECK:STDOUT:   %.loc17_27.9 = load i32, ptr %tuple.elem0.loc17.tuple.elem, align 4, !dbg !167
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %.loc17_27.9), !dbg !170
// CHECK:STDOUT:   ret void, !dbg !171
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc17:                            ; preds = %entry
// CHECK:STDOUT:   %.loc18_27.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !172
// CHECK:STDOUT:   %.loc18_27.4 = load i8, ptr %.loc18_27.3.discriminant, align 1, !dbg !172
// CHECK:STDOUT:   %.loc18_27.42 = trunc i8 %.loc18_27.4 to i1, !dbg !172
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc18 = icmp eq i1 true, %.loc18_27.42, !dbg !172
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc18, label %match.case.then.loc18, label %match.done, !dbg !172
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc18:                            ; preds = %match.case.else.loc17
// CHECK:STDOUT:   %.loc18_27.7.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !172
// CHECK:STDOUT:   %.loc18_27.8.Failure = getelementptr inbounds nuw [4 x i8], ptr %.loc18_27.7.payload, i32 0, i32 0, !dbg !172
// CHECK:STDOUT:   %tuple.elem0.loc18.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc18_27.8.Failure, i32 0, i32 0, !dbg !172
// CHECK:STDOUT:   %.loc18_27.9 = load i32, ptr %tuple.elem0.loc18.tuple.elem, align 4, !dbg !172
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %.loc18_27.9), !dbg !175
// CHECK:STDOUT:   ret void, !dbg !176
// CHECK:STDOUT:
// CHECK:STDOUT: match.done:                                       ; preds = %match.case.else.loc17
// CHECK:STDOUT:   call void @_CDiverge.Main.a9c369c80517c4e9(ptr %return), !dbg !178
// CHECK:STDOUT:   ret void, !dbg !181
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %e) #0 !dbg !183 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %e), !dbg !189
// CHECK:STDOUT:   ret void, !dbg !190
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %t) #0 !dbg !192 {
// CHECK:STDOUT:   call void @"_COp.dfcd38aebaea6da4:core.SubobjectDestroy.Core"(ptr %t), !dbg !196
// CHECK:STDOUT:   ret void, !dbg !197
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f"(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %self) #0 !dbg !199 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_27.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 0, !dbg !205
// CHECK:STDOUT:   %.loc17_27.4 = load i8, ptr %.loc17_27.3.discriminant, align 1, !dbg !205
// CHECK:STDOUT:   %.loc17_27.41 = trunc i8 %.loc17_27.4 to i1, !dbg !205
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc17 = icmp eq i1 false, %.loc17_27.41, !dbg !205
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc17, label %match.case.then.loc17, label %match.case.else.loc17, !dbg !205
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc17:                            ; preds = %entry
// CHECK:STDOUT:   %.loc17_27.7.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 1, !dbg !205
// CHECK:STDOUT:   %.loc17_27.8.Success = getelementptr inbounds nuw [8 x i8], ptr %.loc17_27.7.payload, i32 0, i32 0, !dbg !205
// CHECK:STDOUT:   %tuple.elem0.loc17.tuple.elem = getelementptr inbounds nuw { i64 }, ptr %.loc17_27.8.Success, i32 0, i32 0, !dbg !205
// CHECK:STDOUT:   %.loc17_27.9 = load i64, ptr %tuple.elem0.loc17.tuple.elem, align 8, !dbg !205
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.a4a224ad0e73390f(ptr %return, i64 %.loc17_27.9), !dbg !208
// CHECK:STDOUT:   ret void, !dbg !211
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc17:                            ; preds = %entry
// CHECK:STDOUT:   %.loc18_27.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 0, !dbg !212
// CHECK:STDOUT:   %.loc18_27.4 = load i8, ptr %.loc18_27.3.discriminant, align 1, !dbg !212
// CHECK:STDOUT:   %.loc18_27.42 = trunc i8 %.loc18_27.4 to i1, !dbg !212
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc18 = icmp eq i1 true, %.loc18_27.42, !dbg !212
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc18, label %match.case.then.loc18, label %match.done, !dbg !212
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc18:                            ; preds = %match.case.else.loc17
// CHECK:STDOUT:   %.loc18_27.7.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 1, !dbg !212
// CHECK:STDOUT:   %.loc18_27.8.Failure = getelementptr inbounds nuw [8 x i8], ptr %.loc18_27.7.payload, i32 0, i32 0, !dbg !212
// CHECK:STDOUT:   %tuple.elem0.loc18.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc18_27.8.Failure, i32 0, i32 0, !dbg !212
// CHECK:STDOUT:   %.loc18_27.9 = load i32, ptr %tuple.elem0.loc18.tuple.elem, align 4, !dbg !212
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.a4a224ad0e73390f(ptr %return, i32 %.loc18_27.9), !dbg !215
// CHECK:STDOUT:   ret void, !dbg !216
// CHECK:STDOUT:
// CHECK:STDOUT: match.done:                                       ; preds = %match.case.else.loc17
// CHECK:STDOUT:   call void @_CDiverge.Main.c67e0cf85097b68f(ptr %return), !dbg !218
// CHECK:STDOUT:   ret void, !dbg !219
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f"(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %e) #0 !dbg !221 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.a4a224ad0e73390f(ptr %return, i32 %e), !dbg !227
// CHECK:STDOUT:   ret void, !dbg !228
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.136fa28ad22616ab(ptr %t) #0 !dbg !230 {
// CHECK:STDOUT:   call void @"_COp.4c2dcbdc8f40effe:core.SubobjectDestroy.Core"(ptr %t), !dbg !234
// CHECK:STDOUT:   ret void, !dbg !235
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !238 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !240
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !240
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !240
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !241
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.43d.anon, i64 8, i1 false), !dbg !240
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Continue, align 4, !dbg !240
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Continue, i32 0, i32 0, !dbg !241
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !241
// CHECK:STDOUT:   ret void, !dbg !240
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !243 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !245
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !245
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !245
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !245
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.d96.anon, i64 8, i1 false), !dbg !245
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !245
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Break, i32 0, i32 0, !dbg !245
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !245
// CHECK:STDOUT:   ret void, !dbg !245
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDiverge.Main.a9c369c80517c4e9(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return) #0 !dbg !247 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDiverge.Main.a9c369c80517c4e9(ptr %return), !dbg !250
// CHECK:STDOUT:   ret void, !dbg !251
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !252 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_35.1.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !254
// CHECK:STDOUT:   %.loc3_35.4.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !254
// CHECK:STDOUT:   %.loc3_35.5.Failure = getelementptr inbounds nuw [4 x i8], ptr %.loc3_35.4.payload, i32 0, i32 0, !dbg !254
// CHECK:STDOUT:   %.loc6_1.1.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !254
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @MyResult.val.8a4.loc3_35.7, i64 8, i1 false), !dbg !254
// CHECK:STDOUT:   store { i32 } %.loc6_1.1.tuple.init, ptr %.loc3_35.5.Failure, align 4, !dbg !254
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc3_35.5.Failure, i32 0, i32 0, !dbg !254
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !254
// CHECK:STDOUT:   ret void, !dbg !254
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i64 %_) #0 !dbg !256 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 0, !dbg !258
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 1, !dbg !258
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw [8 x i8], ptr %payload, i32 0, i32 0, !dbg !258
// CHECK:STDOUT:   %tuple.init = insertvalue { i64 } poison, i64 %_, 0, !dbg !259
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @ControlFlow.val.41a.anon, i64 16, i1 false), !dbg !258
// CHECK:STDOUT:   store { i64 } %tuple.init, ptr %Continue, align 8, !dbg !258
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i64 }, ptr %Continue, i32 0, i32 0, !dbg !259
// CHECK:STDOUT:   store i64 %_, ptr %tuple.elem, align 8, !dbg !259
// CHECK:STDOUT:   ret void, !dbg !258
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %_) #0 !dbg !261 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 0, !dbg !263
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 1, !dbg !263
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw [8 x i8], ptr %payload, i32 0, i32 0, !dbg !263
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !263
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @ControlFlow.val.305.anon, i64 16, i1 false), !dbg !263
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !263
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Break, i32 0, i32 0, !dbg !263
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !263
// CHECK:STDOUT:   ret void, !dbg !263
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDiverge.Main.c67e0cf85097b68f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return) #0 !dbg !265 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDiverge.Main.c67e0cf85097b68f(ptr %return), !dbg !268
// CHECK:STDOUT:   ret void, !dbg !269
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.32da17a238977846, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.6bbbd78cfb4d91d7, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.136fa28ad22616ab, { 1, 0 }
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
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 1, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!9, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!9, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !{!7, !9}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !16 = !{null, !9}
// CHECK:STDOUT: !17 = !DISubroutineType(types: !16)
// CHECK:STDOUT: !18 = distinct !DISubprogram(name: "Call32", linkageName: "_CCall32.Main", scope: null, file: !4, line: 37, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !26)
// CHECK:STDOUT: !19 = !DILocalVariable(arg: 1, scope: !18, type: !9)
// CHECK:STDOUT: !24 = !DILocation(line: 38, column: 10, scope: !18)
// CHECK:STDOUT: !25 = !DILocation(line: 38, column: 3, scope: !18)
// CHECK:STDOUT: !26 = !{!19}
// CHECK:STDOUT: !27 = distinct !DISubprogram(name: "Call64", linkageName: "_CCall64.Main", scope: null, file: !4, line: 41, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !35)
// CHECK:STDOUT: !28 = !DILocalVariable(arg: 1, scope: !27, type: !9)
// CHECK:STDOUT: !33 = !DILocation(line: 42, column: 10, scope: !27)
// CHECK:STDOUT: !34 = !DILocation(line: 42, column: 3, scope: !27)
// CHECK:STDOUT: !35 = !{!28}
// CHECK:STDOUT: !36 = distinct !DISubprogram(name: "MakeErr64", linkageName: "_CMakeErr64.Main", scope: null, file: !4, line: 48, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !44)
// CHECK:STDOUT: !37 = !DILocalVariable(arg: 1, scope: !36, type: !7)
// CHECK:STDOUT: !42 = !DILocation(line: 49, column: 10, scope: !36)
// CHECK:STDOUT: !43 = !DILocation(line: 49, column: 3, scope: !36)
// CHECK:STDOUT: !44 = !{!37}
// CHECK:STDOUT: !45 = distinct !DISubprogram(name: "ReadErr64", linkageName: "_CReadErr64.Main", scope: null, file: !4, line: 54, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !60)
// CHECK:STDOUT: !46 = !DILocalVariable(arg: 1, scope: !45, type: !9)
// CHECK:STDOUT: !51 = !DILocation(line: 62, column: 5, scope: !45)
// CHECK:STDOUT: !53 = !DILocation(line: 62, column: 32, scope: !45)
// CHECK:STDOUT: !54 = !DILocation(line: 63, column: 5, scope: !45)
// CHECK:STDOUT: !57 = !DILocation(line: 63, column: 32, scope: !45)
// CHECK:STDOUT: !59 = !DILocation(line: 66, column: 3, scope: !45)
// CHECK:STDOUT: !60 = !{!46}
// CHECK:STDOUT: !61 = distinct !DISubprogram(name: "Op", linkageName: "_COp.294984b7f996c3ff:core.SubobjectDestroy.Core", scope: null, file: !4, line: 31, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !66)
// CHECK:STDOUT: !62 = !DILocalVariable(arg: 1, scope: !61, type: !9)
// CHECK:STDOUT: !63 = !DILocation(line: 31, column: 34, scope: !61)
// CHECK:STDOUT: !64 = !{null, !7}
// CHECK:STDOUT: !65 = !DISubroutineType(types: !64)
// CHECK:STDOUT: !66 = !{!62}
// CHECK:STDOUT: !67 = distinct !DISubprogram(name: "Op", linkageName: "_COp.fbfec9237e340416:core.SubobjectDestroy.Core", scope: null, file: !4, line: 31, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !70)
// CHECK:STDOUT: !68 = !DILocalVariable(arg: 1, scope: !67, type: !9)
// CHECK:STDOUT: !69 = !DILocation(line: 31, column: 34, scope: !67)
// CHECK:STDOUT: !70 = !{!68}
// CHECK:STDOUT: !71 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e33fb34f447ca54e:core.SubobjectDestroy.Core", scope: null, file: !4, line: 31, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !76)
// CHECK:STDOUT: !72 = !DILocalVariable(arg: 1, scope: !71, type: !9)
// CHECK:STDOUT: !73 = !DILocation(line: 31, column: 34, scope: !71)
// CHECK:STDOUT: !74 = !{null, !6}
// CHECK:STDOUT: !75 = !DISubroutineType(types: !74)
// CHECK:STDOUT: !76 = !{!72}
// CHECK:STDOUT: !77 = distinct !DISubprogram(name: "Op", linkageName: "_COp.dfcd38aebaea6da4:core.SubobjectDestroy.Core", scope: null, file: !4, line: 31, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !80)
// CHECK:STDOUT: !78 = !DILocalVariable(arg: 1, scope: !77, type: !9)
// CHECK:STDOUT: !79 = !DILocation(line: 31, column: 34, scope: !77)
// CHECK:STDOUT: !80 = !{!78}
// CHECK:STDOUT: !81 = distinct !DISubprogram(name: "Op", linkageName: "_COp.27c414d4bd6d10a2:core.SubobjectDestroy.Core", scope: null, file: !4, line: 31, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !86)
// CHECK:STDOUT: !82 = !DILocalVariable(arg: 1, scope: !81, type: !9)
// CHECK:STDOUT: !83 = !DILocation(line: 31, column: 34, scope: !81)
// CHECK:STDOUT: !84 = !{null, !8}
// CHECK:STDOUT: !85 = !DISubroutineType(types: !84)
// CHECK:STDOUT: !86 = !{!82}
// CHECK:STDOUT: !87 = distinct !DISubprogram(name: "Op", linkageName: "_COp.54ea55a49cc0ed1d:core.SubobjectDestroy.Core", scope: null, file: !4, line: 31, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !90)
// CHECK:STDOUT: !88 = !DILocalVariable(arg: 1, scope: !87, type: !9)
// CHECK:STDOUT: !89 = !DILocation(line: 31, column: 34, scope: !87)
// CHECK:STDOUT: !90 = !{!88}
// CHECK:STDOUT: !91 = distinct !DISubprogram(name: "Op", linkageName: "_COp.1d85cbdc79ab1b14:core.SubobjectDestroy.Core", scope: null, file: !4, line: 31, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !94)
// CHECK:STDOUT: !92 = !DILocalVariable(arg: 1, scope: !91, type: !9)
// CHECK:STDOUT: !93 = !DILocation(line: 31, column: 34, scope: !91)
// CHECK:STDOUT: !94 = !{!92}
// CHECK:STDOUT: !95 = distinct !DISubprogram(name: "Op", linkageName: "_COp.4c2dcbdc8f40effe:core.SubobjectDestroy.Core", scope: null, file: !4, line: 31, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !98)
// CHECK:STDOUT: !96 = !DILocalVariable(arg: 1, scope: !95, type: !9)
// CHECK:STDOUT: !97 = !DILocation(line: 31, column: 34, scope: !95)
// CHECK:STDOUT: !98 = !{!96}
// CHECK:STDOUT: !99 = distinct !DISubprogram(name: "PropagateOnly", linkageName: "_CPropagateOnly.Main.a60fe376c70c9253", scope: null, file: !4, line: 30, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !109)
// CHECK:STDOUT: !100 = !DILocalVariable(arg: 1, scope: !99, type: !9)
// CHECK:STDOUT: !104 = !DILocation(line: 31, column: 34, scope: !99)
// CHECK:STDOUT: !107 = !DILocation(line: 32, column: 10, scope: !99)
// CHECK:STDOUT: !108 = !DILocation(line: 32, column: 3, scope: !99)
// CHECK:STDOUT: !109 = !{!100}
// CHECK:STDOUT: !110 = distinct !DISubprogram(name: "PropagateOnly", linkageName: "_CPropagateOnly.Main.c64c75a66b8ec74c", scope: null, file: !4, line: 30, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !120)
// CHECK:STDOUT: !111 = !DILocalVariable(arg: 1, scope: !110, type: !9)
// CHECK:STDOUT: !115 = !DILocation(line: 31, column: 34, scope: !110)
// CHECK:STDOUT: !118 = !DILocation(line: 32, column: 10, scope: !110)
// CHECK:STDOUT: !119 = !DILocation(line: 32, column: 3, scope: !110)
// CHECK:STDOUT: !120 = !{!111}
// CHECK:STDOUT: !121 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.MyResult.Main.a4a224ad0e73390f", scope: null, file: !4, line: 3, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !124)
// CHECK:STDOUT: !122 = !DILocalVariable(arg: 1, scope: !121, type: !7)
// CHECK:STDOUT: !123 = !DILocation(line: 3, column: 1, scope: !121)
// CHECK:STDOUT: !124 = !{!122}
// CHECK:STDOUT: !125 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !126 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !125, line: 36, type: !65, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !132)
// CHECK:STDOUT: !127 = !DILocalVariable(arg: 1, scope: !126, type: !7)
// CHECK:STDOUT: !131 = !DILocation(line: 36, column: 1, scope: !126)
// CHECK:STDOUT: !132 = !{!127}
// CHECK:STDOUT: !133 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.81569afdc15c6da4", scope: null, file: !125, line: 36, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !139)
// CHECK:STDOUT: !134 = !DILocalVariable(arg: 1, scope: !133, type: !9)
// CHECK:STDOUT: !137 = !DILocation(line: 38, column: 5, scope: !133)
// CHECK:STDOUT: !138 = !DILocation(line: 36, column: 1, scope: !133)
// CHECK:STDOUT: !139 = !{!134}
// CHECK:STDOUT: !140 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.32da17a238977846", scope: null, file: !125, line: 36, type: !75, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !146)
// CHECK:STDOUT: !141 = !DILocalVariable(arg: 1, scope: !140, type: !6)
// CHECK:STDOUT: !145 = !DILocation(line: 36, column: 1, scope: !140)
// CHECK:STDOUT: !146 = !{!141}
// CHECK:STDOUT: !147 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !125, line: 36, type: !85, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !153)
// CHECK:STDOUT: !148 = !DILocalVariable(arg: 1, scope: !147, type: !8)
// CHECK:STDOUT: !152 = !DILocation(line: 36, column: 1, scope: !147)
// CHECK:STDOUT: !153 = !{!148}
// CHECK:STDOUT: !154 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.82992ead44d239d9", scope: null, file: !125, line: 36, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !160)
// CHECK:STDOUT: !155 = !DILocalVariable(arg: 1, scope: !154, type: !9)
// CHECK:STDOUT: !158 = !DILocation(line: 38, column: 5, scope: !154)
// CHECK:STDOUT: !159 = !DILocation(line: 36, column: 1, scope: !154)
// CHECK:STDOUT: !160 = !{!155}
// CHECK:STDOUT: !161 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", scope: null, file: !4, line: 15, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !182)
// CHECK:STDOUT: !162 = !DILocalVariable(arg: 1, scope: !161, type: !9)
// CHECK:STDOUT: !167 = !DILocation(line: 17, column: 7, scope: !161)
// CHECK:STDOUT: !170 = !DILocation(line: 17, column: 39, scope: !161)
// CHECK:STDOUT: !171 = !DILocation(line: 17, column: 32, scope: !161)
// CHECK:STDOUT: !172 = !DILocation(line: 18, column: 7, scope: !161)
// CHECK:STDOUT: !175 = !DILocation(line: 18, column: 39, scope: !161)
// CHECK:STDOUT: !176 = !DILocation(line: 18, column: 32, scope: !161)
// CHECK:STDOUT: !178 = !DILocation(line: 22, column: 12, scope: !161)
// CHECK:STDOUT: !179 = !{!9}
// CHECK:STDOUT: !180 = !DISubroutineType(types: !179)
// CHECK:STDOUT: !181 = !DILocation(line: 22, column: 5, scope: !161)
// CHECK:STDOUT: !182 = !{!162}
// CHECK:STDOUT: !183 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", scope: null, file: !4, line: 24, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !191)
// CHECK:STDOUT: !184 = !DILocalVariable(arg: 1, scope: !183, type: !7)
// CHECK:STDOUT: !189 = !DILocation(line: 24, column: 39, scope: !183)
// CHECK:STDOUT: !190 = !DILocation(line: 24, column: 32, scope: !183)
// CHECK:STDOUT: !191 = !{!184}
// CHECK:STDOUT: !192 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.6bbbd78cfb4d91d7", scope: null, file: !125, line: 36, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !198)
// CHECK:STDOUT: !193 = !DILocalVariable(arg: 1, scope: !192, type: !9)
// CHECK:STDOUT: !196 = !DILocation(line: 38, column: 5, scope: !192)
// CHECK:STDOUT: !197 = !DILocation(line: 36, column: 1, scope: !192)
// CHECK:STDOUT: !198 = !{!193}
// CHECK:STDOUT: !199 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f", scope: null, file: !4, line: 15, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !220)
// CHECK:STDOUT: !200 = !DILocalVariable(arg: 1, scope: !199, type: !9)
// CHECK:STDOUT: !205 = !DILocation(line: 17, column: 7, scope: !199)
// CHECK:STDOUT: !208 = !DILocation(line: 17, column: 39, scope: !199)
// CHECK:STDOUT: !209 = !{!9, !8}
// CHECK:STDOUT: !210 = !DISubroutineType(types: !209)
// CHECK:STDOUT: !211 = !DILocation(line: 17, column: 32, scope: !199)
// CHECK:STDOUT: !212 = !DILocation(line: 18, column: 7, scope: !199)
// CHECK:STDOUT: !215 = !DILocation(line: 18, column: 39, scope: !199)
// CHECK:STDOUT: !216 = !DILocation(line: 18, column: 32, scope: !199)
// CHECK:STDOUT: !218 = !DILocation(line: 22, column: 12, scope: !199)
// CHECK:STDOUT: !219 = !DILocation(line: 22, column: 5, scope: !199)
// CHECK:STDOUT: !220 = !{!200}
// CHECK:STDOUT: !221 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f", scope: null, file: !4, line: 24, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !229)
// CHECK:STDOUT: !222 = !DILocalVariable(arg: 1, scope: !221, type: !7)
// CHECK:STDOUT: !227 = !DILocation(line: 24, column: 39, scope: !221)
// CHECK:STDOUT: !228 = !DILocation(line: 24, column: 32, scope: !221)
// CHECK:STDOUT: !229 = !{!222}
// CHECK:STDOUT: !230 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.136fa28ad22616ab", scope: null, file: !125, line: 36, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !236)
// CHECK:STDOUT: !231 = !DILocalVariable(arg: 1, scope: !230, type: !9)
// CHECK:STDOUT: !234 = !DILocation(line: 38, column: 5, scope: !230)
// CHECK:STDOUT: !235 = !DILocation(line: 36, column: 1, scope: !230)
// CHECK:STDOUT: !236 = !{!231}
// CHECK:STDOUT: !237 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !238 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !237, line: 21, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !242)
// CHECK:STDOUT: !239 = !DILocalVariable(arg: 1, scope: !238, type: !7)
// CHECK:STDOUT: !240 = !DILocation(line: 21, column: 1, scope: !238)
// CHECK:STDOUT: !241 = !DILocation(line: 22, column: 21, scope: !238)
// CHECK:STDOUT: !242 = !{!239}
// CHECK:STDOUT: !243 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !237, line: 21, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !246)
// CHECK:STDOUT: !244 = !DILocalVariable(arg: 1, scope: !243, type: !7)
// CHECK:STDOUT: !245 = !DILocation(line: 21, column: 1, scope: !243)
// CHECK:STDOUT: !246 = !{!244}
// CHECK:STDOUT: !247 = distinct !DISubprogram(name: "Diverge", linkageName: "_CDiverge.Main.a9c369c80517c4e9", scope: null, file: !4, line: 11, type: !180, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !250 = !DILocation(line: 11, column: 45, scope: !247)
// CHECK:STDOUT: !251 = !DILocation(line: 11, column: 38, scope: !247)
// CHECK:STDOUT: !252 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.MyResult.Main.0f3e15a21cc8e963", scope: null, file: !4, line: 3, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !255)
// CHECK:STDOUT: !253 = !DILocalVariable(arg: 1, scope: !252, type: !7)
// CHECK:STDOUT: !254 = !DILocation(line: 3, column: 1, scope: !252)
// CHECK:STDOUT: !255 = !{!253}
// CHECK:STDOUT: !256 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.a4a224ad0e73390f", scope: null, file: !237, line: 21, type: !210, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !260)
// CHECK:STDOUT: !257 = !DILocalVariable(arg: 1, scope: !256, type: !8)
// CHECK:STDOUT: !258 = !DILocation(line: 21, column: 1, scope: !256)
// CHECK:STDOUT: !259 = !DILocation(line: 22, column: 21, scope: !256)
// CHECK:STDOUT: !260 = !{!257}
// CHECK:STDOUT: !261 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.a4a224ad0e73390f", scope: null, file: !237, line: 21, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !264)
// CHECK:STDOUT: !262 = !DILocalVariable(arg: 1, scope: !261, type: !7)
// CHECK:STDOUT: !263 = !DILocation(line: 21, column: 1, scope: !261)
// CHECK:STDOUT: !264 = !{!262}
// CHECK:STDOUT: !265 = distinct !DISubprogram(name: "Diverge", linkageName: "_CDiverge.Main.c67e0cf85097b68f", scope: null, file: !4, line: 11, type: !180, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !268 = !DILocation(line: 11, column: 45, scope: !265)
// CHECK:STDOUT: !269 = !DILocation(line: 11, column: 38, scope: !265)
// CHECK:STDOUT:
