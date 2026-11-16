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
// CHECK:STDOUT: define void @_COpen.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %n) #0 !dbg !18 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.call = icmp sgt i32 %n, 0, !dbg !23
// CHECK:STDOUT:   br i1 %Int.as.OrderedWith.impl.Greater.call, label %if.then, label %if.else, !dbg !24
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CSuccess.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %n), !dbg !26
// CHECK:STDOUT:   ret void, !dbg !27
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %n), !dbg !29
// CHECK:STDOUT:   ret void, !dbg !30
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CWide.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i64 %n) #0 !dbg !32 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.call = icmp sgt i64 %n, 0, !dbg !37
// CHECK:STDOUT:   br i1 %Int.as.OrderedWith.impl.Greater.call, label %if.then, label %if.else, !dbg !38
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CSuccess.MyResult.Main.a4a224ad0e73390f(ptr %return, i64 %n), !dbg !40
// CHECK:STDOUT:   ret void, !dbg !41
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.a4a224ad0e73390f(ptr %return, i32 0), !dbg !42
// CHECK:STDOUT:   ret void, !dbg !43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CBasic.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %n) #0 !dbg !45 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %f.var = alloca i32, align 4, !dbg !50
// CHECK:STDOUT:   %.loc44_22.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !52
// CHECK:STDOUT:   %.loc44_23.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !52
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %f.var), !dbg !50
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc44_22.1.temp), !dbg !52
// CHECK:STDOUT:   call void @_COpen.Main(ptr %.loc44_22.1.temp, i32 %n), !dbg !52
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc44_23.1.temp), !dbg !52
// CHECK:STDOUT:   call void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %.loc44_23.1.temp, ptr %.loc44_22.1.temp), !dbg !52
// CHECK:STDOUT:   %.loc44_23.5.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc44_23.1.temp, i32 0, i32 0, !dbg !52
// CHECK:STDOUT:   %.loc44_23.6 = load i8, ptr %.loc44_23.5.discriminant, align 1, !dbg !52
// CHECK:STDOUT:   %.loc44_23.61 = trunc i8 %.loc44_23.6 to i1, !dbg !52
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc44_23.61, !dbg !52
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc44_23.1, label %.loc44_23.2, !dbg !52
// CHECK:STDOUT:
// CHECK:STDOUT: .loc44_23.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc44_23.9.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc44_23.1.temp, i32 0, i32 1, !dbg !52
// CHECK:STDOUT:   %.loc44_23.10.Break = getelementptr inbounds nuw [4 x i8], ptr %.loc44_23.9.payload, i32 0, i32 0, !dbg !52
// CHECK:STDOUT:   %tuple.elem0.loc44_23.1.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc44_23.10.Break, i32 0, i32 0, !dbg !52
// CHECK:STDOUT:   %.loc44_23.11 = load i32, ptr %tuple.elem0.loc44_23.1.tuple.elem, align 4, !dbg !52
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %.loc44_23.11), !dbg !52
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %.loc44_23.1.temp), !dbg !52
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bd07fc1221d5d5aa(ptr %.loc44_22.1.temp), !dbg !52
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %f.var), !dbg !50
// CHECK:STDOUT:   ret void, !dbg !52
// CHECK:STDOUT:
// CHECK:STDOUT: .loc44_23.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc44_23.15.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc44_23.1.temp, i32 0, i32 1, !dbg !52
// CHECK:STDOUT:   %.loc44_23.16.Continue = getelementptr inbounds nuw [4 x i8], ptr %.loc44_23.15.payload, i32 0, i32 0, !dbg !52
// CHECK:STDOUT:   %tuple.elem0.loc44_23.2.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc44_23.16.Continue, i32 0, i32 0, !dbg !52
// CHECK:STDOUT:   %.loc44_23.17 = load i32, ptr %tuple.elem0.loc44_23.2.tuple.elem, align 4, !dbg !52
// CHECK:STDOUT:   store i32 %.loc44_23.17, ptr %f.var, align 4, !dbg !50
// CHECK:STDOUT:   %.loc45_37 = load i32, ptr %f.var, align 4, !dbg !58
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc45_37, 1, !dbg !58
// CHECK:STDOUT:   call void @_CSuccess.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %Int.as.AddWith.impl.Op.call), !dbg !59
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %.loc44_23.1.temp), !dbg !52
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bd07fc1221d5d5aa(ptr %.loc44_22.1.temp), !dbg !52
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %f.var), !dbg !50
// CHECK:STDOUT:   ret void, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.294984b7f996c3ff:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !62 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !64
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !64
// CHECK:STDOUT:   ret void, !dbg !64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.fbfec9237e340416:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !66 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !68
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e33fb34f447ca54e:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !70 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc44_23.1.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !72
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.81569afdc15c6da4(ptr %.loc44_23.1.payload), !dbg !72
// CHECK:STDOUT:   %.loc44_23.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !72
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc44_23.4.discriminant), !dbg !72
// CHECK:STDOUT:   ret void, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.dfcd38aebaea6da4:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !76 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !78
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.145e0df2f214d23b:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !80 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6bcdea630c5254f8:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !84 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc44_22.1.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !86
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c8da2a201dae71df(ptr %.loc44_22.1.payload), !dbg !86
// CHECK:STDOUT:   %.loc44_22.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !86
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc44_22.4.discriminant), !dbg !86
// CHECK:STDOUT:   ret void, !dbg !86
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.0b0ec726befdeb0c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !88 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CBoth.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %n, i64 %m) #0 !dbg !92 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %x.var = alloca i32, align 4, !dbg !99
// CHECK:STDOUT:   %.loc49_22.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !101
// CHECK:STDOUT:   %.loc49_23.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !101
// CHECK:STDOUT:   %y.var = alloca i64, align 8, !dbg !103
// CHECK:STDOUT:   %.loc50_22.1.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !105
// CHECK:STDOUT:   %.loc50_23.1.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !105
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %x.var), !dbg !99
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc49_22.1.temp), !dbg !101
// CHECK:STDOUT:   call void @_COpen.Main(ptr %.loc49_22.1.temp, i32 %n), !dbg !101
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc49_23.1.temp), !dbg !101
// CHECK:STDOUT:   call void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %.loc49_23.1.temp, ptr %.loc49_22.1.temp), !dbg !101
// CHECK:STDOUT:   %.loc49_23.5.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc49_23.1.temp, i32 0, i32 0, !dbg !101
// CHECK:STDOUT:   %.loc49_23.6 = load i8, ptr %.loc49_23.5.discriminant, align 1, !dbg !101
// CHECK:STDOUT:   %.loc49_23.61 = trunc i8 %.loc49_23.6 to i1, !dbg !101
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc49 = icmp eq i1 true, %.loc49_23.61, !dbg !101
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc49, label %.loc49_23.1, label %.loc49_23.2, !dbg !101
// CHECK:STDOUT:
// CHECK:STDOUT: .loc49_23.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc49_23.9.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc49_23.1.temp, i32 0, i32 1, !dbg !101
// CHECK:STDOUT:   %.loc49_23.10.Break = getelementptr inbounds nuw [4 x i8], ptr %.loc49_23.9.payload, i32 0, i32 0, !dbg !101
// CHECK:STDOUT:   %tuple.elem0.loc49_23.1.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc49_23.10.Break, i32 0, i32 0, !dbg !101
// CHECK:STDOUT:   %.loc49_23.11 = load i32, ptr %tuple.elem0.loc49_23.1.tuple.elem, align 4, !dbg !101
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f"(ptr %return, i32 %.loc49_23.11), !dbg !101
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %.loc49_23.1.temp), !dbg !101
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bd07fc1221d5d5aa(ptr %.loc49_22.1.temp), !dbg !101
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %x.var), !dbg !99
// CHECK:STDOUT:   ret void, !dbg !101
// CHECK:STDOUT:
// CHECK:STDOUT: .loc49_23.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc49_23.15.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc49_23.1.temp, i32 0, i32 1, !dbg !101
// CHECK:STDOUT:   %.loc49_23.16.Continue = getelementptr inbounds nuw [4 x i8], ptr %.loc49_23.15.payload, i32 0, i32 0, !dbg !101
// CHECK:STDOUT:   %tuple.elem0.loc49_23.2.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc49_23.16.Continue, i32 0, i32 0, !dbg !101
// CHECK:STDOUT:   %.loc49_23.17 = load i32, ptr %tuple.elem0.loc49_23.2.tuple.elem, align 4, !dbg !101
// CHECK:STDOUT:   store i32 %.loc49_23.17, ptr %x.var, align 4, !dbg !99
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %y.var), !dbg !103
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc50_22.1.temp), !dbg !105
// CHECK:STDOUT:   call void @_CWide.Main(ptr %.loc50_22.1.temp, i64 %m), !dbg !105
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc50_23.1.temp), !dbg !105
// CHECK:STDOUT:   call void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f"(ptr %.loc50_23.1.temp, ptr %.loc50_22.1.temp), !dbg !105
// CHECK:STDOUT:   %.loc50_23.5.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %.loc50_23.1.temp, i32 0, i32 0, !dbg !105
// CHECK:STDOUT:   %.loc50_23.6 = load i8, ptr %.loc50_23.5.discriminant, align 1, !dbg !105
// CHECK:STDOUT:   %.loc50_23.62 = trunc i8 %.loc50_23.6 to i1, !dbg !105
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc50 = icmp eq i1 true, %.loc50_23.62, !dbg !105
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc50, label %.loc50_23.1, label %.loc50_23.2, !dbg !105
// CHECK:STDOUT:
// CHECK:STDOUT: .loc50_23.1:                                      ; preds = %.loc49_23.2
// CHECK:STDOUT:   %.loc50_23.9.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %.loc50_23.1.temp, i32 0, i32 1, !dbg !105
// CHECK:STDOUT:   %.loc50_23.10.Break = getelementptr inbounds nuw [8 x i8], ptr %.loc50_23.9.payload, i32 0, i32 0, !dbg !105
// CHECK:STDOUT:   %tuple.elem0.loc50_23.1.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc50_23.10.Break, i32 0, i32 0, !dbg !105
// CHECK:STDOUT:   %.loc50_23.11 = load i32, ptr %tuple.elem0.loc50_23.1.tuple.elem, align 4, !dbg !105
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f"(ptr %return, i32 %.loc50_23.11), !dbg !105
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.136fa28ad22616ab(ptr %.loc50_23.1.temp), !dbg !105
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.fc23884a23178043(ptr %.loc50_22.1.temp), !dbg !105
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %y.var), !dbg !103
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %.loc49_23.1.temp), !dbg !101
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bd07fc1221d5d5aa(ptr %.loc49_22.1.temp), !dbg !101
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %x.var), !dbg !99
// CHECK:STDOUT:   ret void, !dbg !105
// CHECK:STDOUT:
// CHECK:STDOUT: .loc50_23.2:                                      ; preds = %.loc49_23.2
// CHECK:STDOUT:   %.loc50_23.15.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %.loc50_23.1.temp, i32 0, i32 1, !dbg !105
// CHECK:STDOUT:   %.loc50_23.16.Continue = getelementptr inbounds nuw [8 x i8], ptr %.loc50_23.15.payload, i32 0, i32 0, !dbg !105
// CHECK:STDOUT:   %tuple.elem0.loc50_23.2.tuple.elem = getelementptr inbounds nuw { i64 }, ptr %.loc50_23.16.Continue, i32 0, i32 0, !dbg !105
// CHECK:STDOUT:   %.loc50_23.17 = load i64, ptr %tuple.elem0.loc50_23.2.tuple.elem, align 8, !dbg !105
// CHECK:STDOUT:   store i64 %.loc50_23.17, ptr %y.var, align 8, !dbg !103
// CHECK:STDOUT:   %.loc51_42 = load i32, ptr %x.var, align 4, !dbg !110
// CHECK:STDOUT:   %Int.as.As.impl.Convert.call = sext i32 %.loc51_42 to i64, !dbg !110
// CHECK:STDOUT:   %.loc51_37 = load i64, ptr %y.var, align 8, !dbg !109
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i64 %.loc51_37, %Int.as.As.impl.Convert.call, !dbg !109
// CHECK:STDOUT:   call void @_CSuccess.MyResult.Main.a4a224ad0e73390f(ptr %return, i64 %Int.as.AddWith.impl.Op.call), !dbg !111
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.136fa28ad22616ab(ptr %.loc50_23.1.temp), !dbg !105
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.fc23884a23178043(ptr %.loc50_22.1.temp), !dbg !105
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %y.var), !dbg !103
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %.loc49_23.1.temp), !dbg !101
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bd07fc1221d5d5aa(ptr %.loc49_22.1.temp), !dbg !101
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %x.var), !dbg !99
// CHECK:STDOUT:   ret void, !dbg !112
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.27c414d4bd6d10a2:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !114 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i64 }, ptr %self, i32 0, i32 0, !dbg !116
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %tuple.elem0.tuple.elem), !dbg !116
// CHECK:STDOUT:   ret void, !dbg !116
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.54ea55a49cc0ed1d:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !118 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !120
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.1d85cbdc79ab1b14:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !122 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc50_23.1.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 1, !dbg !124
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.82992ead44d239d9(ptr %.loc50_23.1.payload), !dbg !124
// CHECK:STDOUT:   %.loc50_23.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 0, !dbg !124
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc50_23.4.discriminant), !dbg !124
// CHECK:STDOUT:   ret void, !dbg !124
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.4c2dcbdc8f40effe:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !126 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !128
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.5bfbc533f4e7314a:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !130 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !132
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.286631fc842f6a20:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !134 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc50_22.1.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 1, !dbg !136
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.dca5f583a493b2da(ptr %.loc50_22.1.payload), !dbg !136
// CHECK:STDOUT:   %.loc50_22.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 0, !dbg !136
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc50_22.4.discriminant), !dbg !136
// CHECK:STDOUT:   ret void, !dbg !136
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.98d610eca92646de:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !138 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !140
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.MyResult.Main.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !142 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_35.1.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !144
// CHECK:STDOUT:   %.loc3_35.4.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !144
// CHECK:STDOUT:   %.loc3_35.5.Success = getelementptr inbounds nuw [4 x i8], ptr %.loc3_35.4.payload, i32 0, i32 0, !dbg !144
// CHECK:STDOUT:   %.loc4_16.1.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !145
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @MyResult.val.dec.loc3_35.7, i64 8, i1 false), !dbg !144
// CHECK:STDOUT:   store { i32 } %.loc4_16.1.tuple.init, ptr %.loc3_35.5.Success, align 4, !dbg !144
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc3_35.5.Success, i32 0, i32 0, !dbg !145
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !145
// CHECK:STDOUT:   ret void, !dbg !144
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !147 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_35.1.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !149
// CHECK:STDOUT:   %.loc3_35.4.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !149
// CHECK:STDOUT:   %.loc3_35.5.Failure = getelementptr inbounds nuw [4 x i8], ptr %.loc3_35.4.payload, i32 0, i32 0, !dbg !149
// CHECK:STDOUT:   %.loc6_1.1.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !149
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @MyResult.val.8a4.loc3_35.7, i64 8, i1 false), !dbg !149
// CHECK:STDOUT:   store { i32 } %.loc6_1.1.tuple.init, ptr %.loc3_35.5.Failure, align 4, !dbg !149
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc3_35.5.Failure, i32 0, i32 0, !dbg !149
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !149
// CHECK:STDOUT:   ret void, !dbg !149
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.MyResult.Main.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i64 %_) #0 !dbg !151 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_35.1.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 0, !dbg !153
// CHECK:STDOUT:   %.loc3_35.4.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 1, !dbg !153
// CHECK:STDOUT:   %.loc3_35.5.Success = getelementptr inbounds nuw [8 x i8], ptr %.loc3_35.4.payload, i32 0, i32 0, !dbg !153
// CHECK:STDOUT:   %.loc4_16.1.tuple.init = insertvalue { i64 } poison, i64 %_, 0, !dbg !154
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @MyResult.val.2c7.loc3_35.7, i64 16, i1 false), !dbg !153
// CHECK:STDOUT:   store { i64 } %.loc4_16.1.tuple.init, ptr %.loc3_35.5.Success, align 8, !dbg !153
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i64 }, ptr %.loc3_35.5.Success, i32 0, i32 0, !dbg !154
// CHECK:STDOUT:   store i64 %_, ptr %tuple.elem0.tuple.elem, align 8, !dbg !154
// CHECK:STDOUT:   ret void, !dbg !153
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.MyResult.Main.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %_) #0 !dbg !156 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_35.1.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 0, !dbg !158
// CHECK:STDOUT:   %.loc3_35.4.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 1, !dbg !158
// CHECK:STDOUT:   %.loc3_35.5.Failure = getelementptr inbounds nuw [8 x i8], ptr %.loc3_35.4.payload, i32 0, i32 0, !dbg !158
// CHECK:STDOUT:   %.loc6_1.1.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !158
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @MyResult.val.ef8.loc3_35.7, i64 16, i1 false), !dbg !158
// CHECK:STDOUT:   store { i32 } %.loc6_1.1.tuple.init, ptr %.loc3_35.5.Failure, align 4, !dbg !158
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc3_35.5.Failure, i32 0, i32 0, !dbg !158
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !158
// CHECK:STDOUT:   ret void, !dbg !158
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %self) #0 !dbg !160 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_27.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !166
// CHECK:STDOUT:   %.loc19_27.4 = load i8, ptr %.loc19_27.3.discriminant, align 1, !dbg !166
// CHECK:STDOUT:   %.loc19_27.41 = trunc i8 %.loc19_27.4 to i1, !dbg !166
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc19 = icmp eq i1 false, %.loc19_27.41, !dbg !166
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc19, label %match.case.then.loc19, label %match.case.else.loc19, !dbg !166
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc19:                            ; preds = %entry
// CHECK:STDOUT:   %.loc19_27.7.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !166
// CHECK:STDOUT:   %.loc19_27.8.Success = getelementptr inbounds nuw [4 x i8], ptr %.loc19_27.7.payload, i32 0, i32 0, !dbg !166
// CHECK:STDOUT:   %tuple.elem0.loc19.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc19_27.8.Success, i32 0, i32 0, !dbg !166
// CHECK:STDOUT:   %.loc19_27.9 = load i32, ptr %tuple.elem0.loc19.tuple.elem, align 4, !dbg !166
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %.loc19_27.9), !dbg !169
// CHECK:STDOUT:   ret void, !dbg !170
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc19:                            ; preds = %entry
// CHECK:STDOUT:   %.loc20_27.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !171
// CHECK:STDOUT:   %.loc20_27.4 = load i8, ptr %.loc20_27.3.discriminant, align 1, !dbg !171
// CHECK:STDOUT:   %.loc20_27.42 = trunc i8 %.loc20_27.4 to i1, !dbg !171
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc20 = icmp eq i1 true, %.loc20_27.42, !dbg !171
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc20, label %match.case.then.loc20, label %match.done, !dbg !171
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc20:                            ; preds = %match.case.else.loc19
// CHECK:STDOUT:   %.loc20_27.7.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !171
// CHECK:STDOUT:   %.loc20_27.8.Failure = getelementptr inbounds nuw [4 x i8], ptr %.loc20_27.7.payload, i32 0, i32 0, !dbg !171
// CHECK:STDOUT:   %tuple.elem0.loc20.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc20_27.8.Failure, i32 0, i32 0, !dbg !171
// CHECK:STDOUT:   %.loc20_27.9 = load i32, ptr %tuple.elem0.loc20.tuple.elem, align 4, !dbg !171
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %.loc20_27.9), !dbg !174
// CHECK:STDOUT:   ret void, !dbg !175
// CHECK:STDOUT:
// CHECK:STDOUT: match.done:                                       ; preds = %match.case.else.loc19
// CHECK:STDOUT:   call void @_CDiverge.Main.a9c369c80517c4e9(ptr %return), !dbg !177
// CHECK:STDOUT:   ret void, !dbg !180
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %e) #0 !dbg !182 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %e), !dbg !188
// CHECK:STDOUT:   ret void, !dbg !189
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %t) #0 !dbg !192 {
// CHECK:STDOUT:   call void @"_COp.dfcd38aebaea6da4:core.SubobjectDestroy.Core"(ptr %t), !dbg !196
// CHECK:STDOUT:   ret void, !dbg !197
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.bd07fc1221d5d5aa(ptr %t) #0 !dbg !199 {
// CHECK:STDOUT:   call void @"_COp.0b0ec726befdeb0c:core.SubobjectDestroy.Core"(ptr %t), !dbg !203
// CHECK:STDOUT:   ret void, !dbg !204
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !206 {
// CHECK:STDOUT:   ret void, !dbg !211
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.81569afdc15c6da4(ptr %t) #0 !dbg !213 {
// CHECK:STDOUT:   call void @"_COp.fbfec9237e340416:core.SubobjectDestroy.Core"(ptr %t), !dbg !217
// CHECK:STDOUT:   ret void, !dbg !218
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.32da17a238977846(ptr %t) #0 !dbg !220 {
// CHECK:STDOUT:   ret void, !dbg !225
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.c8da2a201dae71df(ptr %t) #0 !dbg !227 {
// CHECK:STDOUT:   call void @"_COp.145e0df2f214d23b:core.SubobjectDestroy.Core"(ptr %t), !dbg !231
// CHECK:STDOUT:   ret void, !dbg !232
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f"(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %e) #0 !dbg !234 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.a4a224ad0e73390f(ptr %return, i32 %e), !dbg !240
// CHECK:STDOUT:   ret void, !dbg !241
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f"(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %self) #0 !dbg !243 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_27.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 0, !dbg !249
// CHECK:STDOUT:   %.loc19_27.4 = load i8, ptr %.loc19_27.3.discriminant, align 1, !dbg !249
// CHECK:STDOUT:   %.loc19_27.41 = trunc i8 %.loc19_27.4 to i1, !dbg !249
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc19 = icmp eq i1 false, %.loc19_27.41, !dbg !249
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc19, label %match.case.then.loc19, label %match.case.else.loc19, !dbg !249
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc19:                            ; preds = %entry
// CHECK:STDOUT:   %.loc19_27.7.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 1, !dbg !249
// CHECK:STDOUT:   %.loc19_27.8.Success = getelementptr inbounds nuw [8 x i8], ptr %.loc19_27.7.payload, i32 0, i32 0, !dbg !249
// CHECK:STDOUT:   %tuple.elem0.loc19.tuple.elem = getelementptr inbounds nuw { i64 }, ptr %.loc19_27.8.Success, i32 0, i32 0, !dbg !249
// CHECK:STDOUT:   %.loc19_27.9 = load i64, ptr %tuple.elem0.loc19.tuple.elem, align 8, !dbg !249
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.a4a224ad0e73390f(ptr %return, i64 %.loc19_27.9), !dbg !252
// CHECK:STDOUT:   ret void, !dbg !253
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc19:                            ; preds = %entry
// CHECK:STDOUT:   %.loc20_27.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 0, !dbg !254
// CHECK:STDOUT:   %.loc20_27.4 = load i8, ptr %.loc20_27.3.discriminant, align 1, !dbg !254
// CHECK:STDOUT:   %.loc20_27.42 = trunc i8 %.loc20_27.4 to i1, !dbg !254
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc20 = icmp eq i1 true, %.loc20_27.42, !dbg !254
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc20, label %match.case.then.loc20, label %match.done, !dbg !254
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc20:                            ; preds = %match.case.else.loc19
// CHECK:STDOUT:   %.loc20_27.7.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 1, !dbg !254
// CHECK:STDOUT:   %.loc20_27.8.Failure = getelementptr inbounds nuw [8 x i8], ptr %.loc20_27.7.payload, i32 0, i32 0, !dbg !254
// CHECK:STDOUT:   %tuple.elem0.loc20.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc20_27.8.Failure, i32 0, i32 0, !dbg !254
// CHECK:STDOUT:   %.loc20_27.9 = load i32, ptr %tuple.elem0.loc20.tuple.elem, align 4, !dbg !254
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.a4a224ad0e73390f(ptr %return, i32 %.loc20_27.9), !dbg !257
// CHECK:STDOUT:   ret void, !dbg !258
// CHECK:STDOUT:
// CHECK:STDOUT: match.done:                                       ; preds = %match.case.else.loc19
// CHECK:STDOUT:   call void @_CDiverge.Main.c67e0cf85097b68f(ptr %return), !dbg !260
// CHECK:STDOUT:   ret void, !dbg !261
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.136fa28ad22616ab(ptr %t) #0 !dbg !263 {
// CHECK:STDOUT:   call void @"_COp.4c2dcbdc8f40effe:core.SubobjectDestroy.Core"(ptr %t), !dbg !267
// CHECK:STDOUT:   ret void, !dbg !268
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.fc23884a23178043(ptr %t) #0 !dbg !270 {
// CHECK:STDOUT:   call void @"_COp.98d610eca92646de:core.SubobjectDestroy.Core"(ptr %t), !dbg !274
// CHECK:STDOUT:   ret void, !dbg !275
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !277 {
// CHECK:STDOUT:   ret void, !dbg !282
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.82992ead44d239d9(ptr %t) #0 !dbg !284 {
// CHECK:STDOUT:   call void @"_COp.54ea55a49cc0ed1d:core.SubobjectDestroy.Core"(ptr %t), !dbg !288
// CHECK:STDOUT:   ret void, !dbg !289
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.dca5f583a493b2da(ptr %t) #0 !dbg !291 {
// CHECK:STDOUT:   call void @"_COp.5bfbc533f4e7314a:core.SubobjectDestroy.Core"(ptr %t), !dbg !295
// CHECK:STDOUT:   ret void, !dbg !296
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !299 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !301
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !301
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !301
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !302
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.43d.anon, i64 8, i1 false), !dbg !301
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Continue, align 4, !dbg !301
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Continue, i32 0, i32 0, !dbg !302
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !302
// CHECK:STDOUT:   ret void, !dbg !301
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !304 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !306
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !306
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !306
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !306
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.d96.anon, i64 8, i1 false), !dbg !306
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !306
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Break, i32 0, i32 0, !dbg !306
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !306
// CHECK:STDOUT:   ret void, !dbg !306
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDiverge.Main.a9c369c80517c4e9(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return) #0 !dbg !308 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDiverge.Main.a9c369c80517c4e9(ptr %return), !dbg !311
// CHECK:STDOUT:   ret void, !dbg !312
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i64 %_) #0 !dbg !313 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 0, !dbg !315
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 1, !dbg !315
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw [8 x i8], ptr %payload, i32 0, i32 0, !dbg !315
// CHECK:STDOUT:   %tuple.init = insertvalue { i64 } poison, i64 %_, 0, !dbg !316
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @ControlFlow.val.41a.anon, i64 16, i1 false), !dbg !315
// CHECK:STDOUT:   store { i64 } %tuple.init, ptr %Continue, align 8, !dbg !315
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i64 }, ptr %Continue, i32 0, i32 0, !dbg !316
// CHECK:STDOUT:   store i64 %_, ptr %tuple.elem, align 8, !dbg !316
// CHECK:STDOUT:   ret void, !dbg !315
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.a4a224ad0e73390f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %_) #0 !dbg !318 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 0, !dbg !320
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 1, !dbg !320
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw [8 x i8], ptr %payload, i32 0, i32 0, !dbg !320
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !320
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @ControlFlow.val.305.anon, i64 16, i1 false), !dbg !320
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !320
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Break, i32 0, i32 0, !dbg !320
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !320
// CHECK:STDOUT:   ret void, !dbg !320
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDiverge.Main.c67e0cf85097b68f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return) #0 !dbg !322 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDiverge.Main.c67e0cf85097b68f(ptr %return), !dbg !325
// CHECK:STDOUT:   ret void, !dbg !326
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSuccess.MyResult.Main.0f3e15a21cc8e963, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSuccess.MyResult.Main.a4a224ad0e73390f, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 8, 7, 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.6bbbd78cfb4d91d7, { 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.bd07fc1221d5d5aa, { 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.32da17a238977846, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.136fa28ad22616ab, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.fc23884a23178043, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.7e9df21fc3951ad1, { 2, 1, 0 }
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
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 1, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!9, !7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!9, !8}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !{null, !9}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !16 = !{!9, !7, !8}
// CHECK:STDOUT: !17 = !DISubroutineType(types: !16)
// CHECK:STDOUT: !18 = distinct !DISubprogram(name: "Open", linkageName: "_COpen.Main", scope: null, file: !4, line: 33, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !31)
// CHECK:STDOUT: !19 = !DILocalVariable(arg: 1, scope: !18, type: !7)
// CHECK:STDOUT: !23 = !DILocation(line: 34, column: 7, scope: !18)
// CHECK:STDOUT: !24 = !DILocation(line: 34, column: 6, scope: !18)
// CHECK:STDOUT: !26 = !DILocation(line: 34, column: 23, scope: !18)
// CHECK:STDOUT: !27 = !DILocation(line: 34, column: 16, scope: !18)
// CHECK:STDOUT: !29 = !DILocation(line: 35, column: 10, scope: !18)
// CHECK:STDOUT: !30 = !DILocation(line: 35, column: 3, scope: !18)
// CHECK:STDOUT: !31 = !{!19}
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "Wide", linkageName: "_CWide.Main", scope: null, file: !4, line: 38, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !44)
// CHECK:STDOUT: !33 = !DILocalVariable(arg: 1, scope: !32, type: !8)
// CHECK:STDOUT: !37 = !DILocation(line: 39, column: 7, scope: !32)
// CHECK:STDOUT: !38 = !DILocation(line: 39, column: 6, scope: !32)
// CHECK:STDOUT: !40 = !DILocation(line: 39, column: 23, scope: !32)
// CHECK:STDOUT: !41 = !DILocation(line: 39, column: 16, scope: !32)
// CHECK:STDOUT: !42 = !DILocation(line: 40, column: 10, scope: !32)
// CHECK:STDOUT: !43 = !DILocation(line: 40, column: 3, scope: !32)
// CHECK:STDOUT: !44 = !{!33}
// CHECK:STDOUT: !45 = distinct !DISubprogram(name: "Basic", linkageName: "_CBasic.Main", scope: null, file: !4, line: 43, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !61)
// CHECK:STDOUT: !46 = !DILocalVariable(arg: 1, scope: !45, type: !7)
// CHECK:STDOUT: !50 = !DILocation(line: 44, column: 3, scope: !45)
// CHECK:STDOUT: !52 = !DILocation(line: 44, column: 16, scope: !45)
// CHECK:STDOUT: !53 = !{!9, !9}
// CHECK:STDOUT: !54 = !DISubroutineType(types: !53)
// CHECK:STDOUT: !55 = !{null, !7}
// CHECK:STDOUT: !56 = !DISubroutineType(types: !55)
// CHECK:STDOUT: !58 = !DILocation(line: 45, column: 37, scope: !45)
// CHECK:STDOUT: !59 = !DILocation(line: 45, column: 10, scope: !45)
// CHECK:STDOUT: !60 = !DILocation(line: 45, column: 3, scope: !45)
// CHECK:STDOUT: !61 = !{!46}
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "Op", linkageName: "_COp.294984b7f996c3ff:core.SubobjectDestroy.Core", scope: null, file: !4, line: 44, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !65)
// CHECK:STDOUT: !63 = !DILocalVariable(arg: 1, scope: !62, type: !9)
// CHECK:STDOUT: !64 = !DILocation(line: 44, column: 16, scope: !62)
// CHECK:STDOUT: !65 = !{!63}
// CHECK:STDOUT: !66 = distinct !DISubprogram(name: "Op", linkageName: "_COp.fbfec9237e340416:core.SubobjectDestroy.Core", scope: null, file: !4, line: 44, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !69)
// CHECK:STDOUT: !67 = !DILocalVariable(arg: 1, scope: !66, type: !9)
// CHECK:STDOUT: !68 = !DILocation(line: 44, column: 16, scope: !66)
// CHECK:STDOUT: !69 = !{!67}
// CHECK:STDOUT: !70 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e33fb34f447ca54e:core.SubobjectDestroy.Core", scope: null, file: !4, line: 44, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !75)
// CHECK:STDOUT: !71 = !DILocalVariable(arg: 1, scope: !70, type: !9)
// CHECK:STDOUT: !72 = !DILocation(line: 44, column: 16, scope: !70)
// CHECK:STDOUT: !73 = !{null, !6}
// CHECK:STDOUT: !74 = !DISubroutineType(types: !73)
// CHECK:STDOUT: !75 = !{!71}
// CHECK:STDOUT: !76 = distinct !DISubprogram(name: "Op", linkageName: "_COp.dfcd38aebaea6da4:core.SubobjectDestroy.Core", scope: null, file: !4, line: 44, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !79)
// CHECK:STDOUT: !77 = !DILocalVariable(arg: 1, scope: !76, type: !9)
// CHECK:STDOUT: !78 = !DILocation(line: 44, column: 16, scope: !76)
// CHECK:STDOUT: !79 = !{!77}
// CHECK:STDOUT: !80 = distinct !DISubprogram(name: "Op", linkageName: "_COp.145e0df2f214d23b:core.SubobjectDestroy.Core", scope: null, file: !4, line: 44, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !83)
// CHECK:STDOUT: !81 = !DILocalVariable(arg: 1, scope: !80, type: !9)
// CHECK:STDOUT: !82 = !DILocation(line: 44, column: 16, scope: !80)
// CHECK:STDOUT: !83 = !{!81}
// CHECK:STDOUT: !84 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6bcdea630c5254f8:core.SubobjectDestroy.Core", scope: null, file: !4, line: 44, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !87)
// CHECK:STDOUT: !85 = !DILocalVariable(arg: 1, scope: !84, type: !9)
// CHECK:STDOUT: !86 = !DILocation(line: 44, column: 16, scope: !84)
// CHECK:STDOUT: !87 = !{!85}
// CHECK:STDOUT: !88 = distinct !DISubprogram(name: "Op", linkageName: "_COp.0b0ec726befdeb0c:core.SubobjectDestroy.Core", scope: null, file: !4, line: 44, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !91)
// CHECK:STDOUT: !89 = !DILocalVariable(arg: 1, scope: !88, type: !9)
// CHECK:STDOUT: !90 = !DILocation(line: 44, column: 16, scope: !88)
// CHECK:STDOUT: !91 = !{!89}
// CHECK:STDOUT: !92 = distinct !DISubprogram(name: "Both", linkageName: "_CBoth.Main", scope: null, file: !4, line: 48, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !113)
// CHECK:STDOUT: !93 = !DILocalVariable(arg: 1, scope: !92, type: !7)
// CHECK:STDOUT: !94 = !DILocalVariable(arg: 2, scope: !92, type: !8)
// CHECK:STDOUT: !99 = !DILocation(line: 49, column: 3, scope: !92)
// CHECK:STDOUT: !101 = !DILocation(line: 49, column: 16, scope: !92)
// CHECK:STDOUT: !103 = !DILocation(line: 50, column: 3, scope: !92)
// CHECK:STDOUT: !105 = !DILocation(line: 50, column: 16, scope: !92)
// CHECK:STDOUT: !106 = !{null, !8}
// CHECK:STDOUT: !107 = !DISubroutineType(types: !106)
// CHECK:STDOUT: !109 = !DILocation(line: 51, column: 37, scope: !92)
// CHECK:STDOUT: !110 = !DILocation(line: 51, column: 42, scope: !92)
// CHECK:STDOUT: !111 = !DILocation(line: 51, column: 10, scope: !92)
// CHECK:STDOUT: !112 = !DILocation(line: 51, column: 3, scope: !92)
// CHECK:STDOUT: !113 = !{!93, !94}
// CHECK:STDOUT: !114 = distinct !DISubprogram(name: "Op", linkageName: "_COp.27c414d4bd6d10a2:core.SubobjectDestroy.Core", scope: null, file: !4, line: 50, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !117)
// CHECK:STDOUT: !115 = !DILocalVariable(arg: 1, scope: !114, type: !9)
// CHECK:STDOUT: !116 = !DILocation(line: 50, column: 16, scope: !114)
// CHECK:STDOUT: !117 = !{!115}
// CHECK:STDOUT: !118 = distinct !DISubprogram(name: "Op", linkageName: "_COp.54ea55a49cc0ed1d:core.SubobjectDestroy.Core", scope: null, file: !4, line: 50, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !121)
// CHECK:STDOUT: !119 = !DILocalVariable(arg: 1, scope: !118, type: !9)
// CHECK:STDOUT: !120 = !DILocation(line: 50, column: 16, scope: !118)
// CHECK:STDOUT: !121 = !{!119}
// CHECK:STDOUT: !122 = distinct !DISubprogram(name: "Op", linkageName: "_COp.1d85cbdc79ab1b14:core.SubobjectDestroy.Core", scope: null, file: !4, line: 50, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !125)
// CHECK:STDOUT: !123 = !DILocalVariable(arg: 1, scope: !122, type: !9)
// CHECK:STDOUT: !124 = !DILocation(line: 50, column: 16, scope: !122)
// CHECK:STDOUT: !125 = !{!123}
// CHECK:STDOUT: !126 = distinct !DISubprogram(name: "Op", linkageName: "_COp.4c2dcbdc8f40effe:core.SubobjectDestroy.Core", scope: null, file: !4, line: 50, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !129)
// CHECK:STDOUT: !127 = !DILocalVariable(arg: 1, scope: !126, type: !9)
// CHECK:STDOUT: !128 = !DILocation(line: 50, column: 16, scope: !126)
// CHECK:STDOUT: !129 = !{!127}
// CHECK:STDOUT: !130 = distinct !DISubprogram(name: "Op", linkageName: "_COp.5bfbc533f4e7314a:core.SubobjectDestroy.Core", scope: null, file: !4, line: 50, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !133)
// CHECK:STDOUT: !131 = !DILocalVariable(arg: 1, scope: !130, type: !9)
// CHECK:STDOUT: !132 = !DILocation(line: 50, column: 16, scope: !130)
// CHECK:STDOUT: !133 = !{!131}
// CHECK:STDOUT: !134 = distinct !DISubprogram(name: "Op", linkageName: "_COp.286631fc842f6a20:core.SubobjectDestroy.Core", scope: null, file: !4, line: 50, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !137)
// CHECK:STDOUT: !135 = !DILocalVariable(arg: 1, scope: !134, type: !9)
// CHECK:STDOUT: !136 = !DILocation(line: 50, column: 16, scope: !134)
// CHECK:STDOUT: !137 = !{!135}
// CHECK:STDOUT: !138 = distinct !DISubprogram(name: "Op", linkageName: "_COp.98d610eca92646de:core.SubobjectDestroy.Core", scope: null, file: !4, line: 50, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !141)
// CHECK:STDOUT: !139 = !DILocalVariable(arg: 1, scope: !138, type: !9)
// CHECK:STDOUT: !140 = !DILocation(line: 50, column: 16, scope: !138)
// CHECK:STDOUT: !141 = !{!139}
// CHECK:STDOUT: !142 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.MyResult.Main.0f3e15a21cc8e963", scope: null, file: !4, line: 3, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !146)
// CHECK:STDOUT: !143 = !DILocalVariable(arg: 1, scope: !142, type: !7)
// CHECK:STDOUT: !144 = !DILocation(line: 3, column: 1, scope: !142)
// CHECK:STDOUT: !145 = !DILocation(line: 4, column: 16, scope: !142)
// CHECK:STDOUT: !146 = !{!143}
// CHECK:STDOUT: !147 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.MyResult.Main.0f3e15a21cc8e963", scope: null, file: !4, line: 3, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !150)
// CHECK:STDOUT: !148 = !DILocalVariable(arg: 1, scope: !147, type: !7)
// CHECK:STDOUT: !149 = !DILocation(line: 3, column: 1, scope: !147)
// CHECK:STDOUT: !150 = !{!148}
// CHECK:STDOUT: !151 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.MyResult.Main.a4a224ad0e73390f", scope: null, file: !4, line: 3, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !155)
// CHECK:STDOUT: !152 = !DILocalVariable(arg: 1, scope: !151, type: !8)
// CHECK:STDOUT: !153 = !DILocation(line: 3, column: 1, scope: !151)
// CHECK:STDOUT: !154 = !DILocation(line: 4, column: 16, scope: !151)
// CHECK:STDOUT: !155 = !{!152}
// CHECK:STDOUT: !156 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.MyResult.Main.a4a224ad0e73390f", scope: null, file: !4, line: 3, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !159)
// CHECK:STDOUT: !157 = !DILocalVariable(arg: 1, scope: !156, type: !7)
// CHECK:STDOUT: !158 = !DILocation(line: 3, column: 1, scope: !156)
// CHECK:STDOUT: !159 = !{!157}
// CHECK:STDOUT: !160 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", scope: null, file: !4, line: 17, type: !54, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !181)
// CHECK:STDOUT: !161 = !DILocalVariable(arg: 1, scope: !160, type: !9)
// CHECK:STDOUT: !166 = !DILocation(line: 19, column: 7, scope: !160)
// CHECK:STDOUT: !169 = !DILocation(line: 19, column: 39, scope: !160)
// CHECK:STDOUT: !170 = !DILocation(line: 19, column: 32, scope: !160)
// CHECK:STDOUT: !171 = !DILocation(line: 20, column: 7, scope: !160)
// CHECK:STDOUT: !174 = !DILocation(line: 20, column: 39, scope: !160)
// CHECK:STDOUT: !175 = !DILocation(line: 20, column: 32, scope: !160)
// CHECK:STDOUT: !177 = !DILocation(line: 28, column: 12, scope: !160)
// CHECK:STDOUT: !178 = !{!9}
// CHECK:STDOUT: !179 = !DISubroutineType(types: !178)
// CHECK:STDOUT: !180 = !DILocation(line: 28, column: 5, scope: !160)
// CHECK:STDOUT: !181 = !{!161}
// CHECK:STDOUT: !182 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", scope: null, file: !4, line: 30, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !190)
// CHECK:STDOUT: !183 = !DILocalVariable(arg: 1, scope: !182, type: !7)
// CHECK:STDOUT: !188 = !DILocation(line: 30, column: 39, scope: !182)
// CHECK:STDOUT: !189 = !DILocation(line: 30, column: 32, scope: !182)
// CHECK:STDOUT: !190 = !{!183}
// CHECK:STDOUT: !191 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !192 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.6bbbd78cfb4d91d7", scope: null, file: !191, line: 36, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !198)
// CHECK:STDOUT: !193 = !DILocalVariable(arg: 1, scope: !192, type: !9)
// CHECK:STDOUT: !196 = !DILocation(line: 38, column: 5, scope: !192)
// CHECK:STDOUT: !197 = !DILocation(line: 36, column: 1, scope: !192)
// CHECK:STDOUT: !198 = !{!193}
// CHECK:STDOUT: !199 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.bd07fc1221d5d5aa", scope: null, file: !191, line: 36, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !205)
// CHECK:STDOUT: !200 = !DILocalVariable(arg: 1, scope: !199, type: !9)
// CHECK:STDOUT: !203 = !DILocation(line: 38, column: 5, scope: !199)
// CHECK:STDOUT: !204 = !DILocation(line: 36, column: 1, scope: !199)
// CHECK:STDOUT: !205 = !{!200}
// CHECK:STDOUT: !206 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !191, line: 36, type: !56, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !212)
// CHECK:STDOUT: !207 = !DILocalVariable(arg: 1, scope: !206, type: !7)
// CHECK:STDOUT: !211 = !DILocation(line: 36, column: 1, scope: !206)
// CHECK:STDOUT: !212 = !{!207}
// CHECK:STDOUT: !213 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.81569afdc15c6da4", scope: null, file: !191, line: 36, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !219)
// CHECK:STDOUT: !214 = !DILocalVariable(arg: 1, scope: !213, type: !9)
// CHECK:STDOUT: !217 = !DILocation(line: 38, column: 5, scope: !213)
// CHECK:STDOUT: !218 = !DILocation(line: 36, column: 1, scope: !213)
// CHECK:STDOUT: !219 = !{!214}
// CHECK:STDOUT: !220 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.32da17a238977846", scope: null, file: !191, line: 36, type: !74, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !226)
// CHECK:STDOUT: !221 = !DILocalVariable(arg: 1, scope: !220, type: !6)
// CHECK:STDOUT: !225 = !DILocation(line: 36, column: 1, scope: !220)
// CHECK:STDOUT: !226 = !{!221}
// CHECK:STDOUT: !227 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.c8da2a201dae71df", scope: null, file: !191, line: 36, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !233)
// CHECK:STDOUT: !228 = !DILocalVariable(arg: 1, scope: !227, type: !9)
// CHECK:STDOUT: !231 = !DILocation(line: 38, column: 5, scope: !227)
// CHECK:STDOUT: !232 = !DILocation(line: 36, column: 1, scope: !227)
// CHECK:STDOUT: !233 = !{!228}
// CHECK:STDOUT: !234 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f", scope: null, file: !4, line: 30, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !242)
// CHECK:STDOUT: !235 = !DILocalVariable(arg: 1, scope: !234, type: !7)
// CHECK:STDOUT: !240 = !DILocation(line: 30, column: 39, scope: !234)
// CHECK:STDOUT: !241 = !DILocation(line: 30, column: 32, scope: !234)
// CHECK:STDOUT: !242 = !{!235}
// CHECK:STDOUT: !243 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.a4a224ad0e73390f", scope: null, file: !4, line: 17, type: !54, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !262)
// CHECK:STDOUT: !244 = !DILocalVariable(arg: 1, scope: !243, type: !9)
// CHECK:STDOUT: !249 = !DILocation(line: 19, column: 7, scope: !243)
// CHECK:STDOUT: !252 = !DILocation(line: 19, column: 39, scope: !243)
// CHECK:STDOUT: !253 = !DILocation(line: 19, column: 32, scope: !243)
// CHECK:STDOUT: !254 = !DILocation(line: 20, column: 7, scope: !243)
// CHECK:STDOUT: !257 = !DILocation(line: 20, column: 39, scope: !243)
// CHECK:STDOUT: !258 = !DILocation(line: 20, column: 32, scope: !243)
// CHECK:STDOUT: !260 = !DILocation(line: 28, column: 12, scope: !243)
// CHECK:STDOUT: !261 = !DILocation(line: 28, column: 5, scope: !243)
// CHECK:STDOUT: !262 = !{!244}
// CHECK:STDOUT: !263 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.136fa28ad22616ab", scope: null, file: !191, line: 36, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !269)
// CHECK:STDOUT: !264 = !DILocalVariable(arg: 1, scope: !263, type: !9)
// CHECK:STDOUT: !267 = !DILocation(line: 38, column: 5, scope: !263)
// CHECK:STDOUT: !268 = !DILocation(line: 36, column: 1, scope: !263)
// CHECK:STDOUT: !269 = !{!264}
// CHECK:STDOUT: !270 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.fc23884a23178043", scope: null, file: !191, line: 36, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !276)
// CHECK:STDOUT: !271 = !DILocalVariable(arg: 1, scope: !270, type: !9)
// CHECK:STDOUT: !274 = !DILocation(line: 38, column: 5, scope: !270)
// CHECK:STDOUT: !275 = !DILocation(line: 36, column: 1, scope: !270)
// CHECK:STDOUT: !276 = !{!271}
// CHECK:STDOUT: !277 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !191, line: 36, type: !107, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !283)
// CHECK:STDOUT: !278 = !DILocalVariable(arg: 1, scope: !277, type: !8)
// CHECK:STDOUT: !282 = !DILocation(line: 36, column: 1, scope: !277)
// CHECK:STDOUT: !283 = !{!278}
// CHECK:STDOUT: !284 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.82992ead44d239d9", scope: null, file: !191, line: 36, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !290)
// CHECK:STDOUT: !285 = !DILocalVariable(arg: 1, scope: !284, type: !9)
// CHECK:STDOUT: !288 = !DILocation(line: 38, column: 5, scope: !284)
// CHECK:STDOUT: !289 = !DILocation(line: 36, column: 1, scope: !284)
// CHECK:STDOUT: !290 = !{!285}
// CHECK:STDOUT: !291 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.dca5f583a493b2da", scope: null, file: !191, line: 36, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !297)
// CHECK:STDOUT: !292 = !DILocalVariable(arg: 1, scope: !291, type: !9)
// CHECK:STDOUT: !295 = !DILocation(line: 38, column: 5, scope: !291)
// CHECK:STDOUT: !296 = !DILocation(line: 36, column: 1, scope: !291)
// CHECK:STDOUT: !297 = !{!292}
// CHECK:STDOUT: !298 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !299 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !298, line: 21, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !303)
// CHECK:STDOUT: !300 = !DILocalVariable(arg: 1, scope: !299, type: !7)
// CHECK:STDOUT: !301 = !DILocation(line: 21, column: 1, scope: !299)
// CHECK:STDOUT: !302 = !DILocation(line: 22, column: 21, scope: !299)
// CHECK:STDOUT: !303 = !{!300}
// CHECK:STDOUT: !304 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !298, line: 21, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !307)
// CHECK:STDOUT: !305 = !DILocalVariable(arg: 1, scope: !304, type: !7)
// CHECK:STDOUT: !306 = !DILocation(line: 21, column: 1, scope: !304)
// CHECK:STDOUT: !307 = !{!305}
// CHECK:STDOUT: !308 = distinct !DISubprogram(name: "Diverge", linkageName: "_CDiverge.Main.a9c369c80517c4e9", scope: null, file: !4, line: 13, type: !179, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !311 = !DILocation(line: 13, column: 45, scope: !308)
// CHECK:STDOUT: !312 = !DILocation(line: 13, column: 38, scope: !308)
// CHECK:STDOUT: !313 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.a4a224ad0e73390f", scope: null, file: !298, line: 21, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !317)
// CHECK:STDOUT: !314 = !DILocalVariable(arg: 1, scope: !313, type: !8)
// CHECK:STDOUT: !315 = !DILocation(line: 21, column: 1, scope: !313)
// CHECK:STDOUT: !316 = !DILocation(line: 22, column: 21, scope: !313)
// CHECK:STDOUT: !317 = !{!314}
// CHECK:STDOUT: !318 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.a4a224ad0e73390f", scope: null, file: !298, line: 21, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !321)
// CHECK:STDOUT: !319 = !DILocalVariable(arg: 1, scope: !318, type: !7)
// CHECK:STDOUT: !320 = !DILocation(line: 21, column: 1, scope: !318)
// CHECK:STDOUT: !321 = !{!319}
// CHECK:STDOUT: !322 = distinct !DISubprogram(name: "Diverge", linkageName: "_CDiverge.Main.c67e0cf85097b68f", scope: null, file: !4, line: 13, type: !179, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !325 = !DILocation(line: 13, column: 45, scope: !322)
// CHECK:STDOUT: !326 = !DILocation(line: 13, column: 38, scope: !322)
// CHECK:STDOUT:
