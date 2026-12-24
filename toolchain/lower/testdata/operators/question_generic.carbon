// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/operators/question_generic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/operators/question_generic.carbon

// The instantiated-generic `?` golden (fork/b2/plan.md §3, the B2a exit
// criterion as revised; risk R-1's falsifiers): a generic `?` body checked
// under §2.2's symbolic-choice destroy answer, monomorphized at concrete
// arguments. The specific's CFG must carry the concrete discriminant test,
// payload access, `FromBreak` call and early `ret`, and a destroy call of
// the temporary on BOTH exclusive paths: a generic body always makes it, and
// for these arguments it reaches only empty definitions. The concrete
// baseline (lower/testdata/operators/question.carbon `_CBasic.Main`) makes no
// destroy call, because its types are trivially destructible. Falsification
// is a destroy call that does work, or a USER `Destroy` impl invoked on the
// propagation path. `adapter_payload.carbon` is the S1 admitted-exception
// probe: a payload adapter carrying a user `Core.Destroy` impl — the concrete
// re-derivation answers `NonTrivial` for the choice (which is why §2.2's
// symbolic answer is `NonTrivial`-deferred, never `Trivial`), and the
// choice's synthesized destroy op stays a placeholder no-op that runs no
// member destructor, so the user impl is never invoked on the propagation
// path. The adapter's OWN destroy witness is its declared impl, not a
// synthesized one: no `_COp…core.Destroy.Core` definition for `Tag` is emitted.

// --- generic.carbon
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

// The restored W-071 discharge body (check golden
// check/testdata/operators/question.carbon, generic split): `?` on a
// facet-bound operand, carrier `Core.ControlFlow(R.ContinueType, i32)` —
// symbolic at check time, concrete in the instantiation below.
fn PropagateOnly[R: Core.Try where .BreakType = i32](r: R) -> R {
  let unused c: R.ContinueType = r?;
  return R.FromBreak(0);
}

// The concrete instantiation that lowers the specific: `R` deduced as
// `MyResult(i32, i32)` (param-to-param forwarding, the
// match/choice_generic_scrutinee.carbon `Classify`/`F` shape).
fn Call(r: MyResult(i32, i32)) -> MyResult(i32, i32) {
  return PropagateOnly(r);
}

// --- adapter_payload.carbon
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

// The S1 admitted-exception shape: an SF-6-admissible payload adapter (over
// `i32`) that carries a USER `Core.Destroy` impl. The payload allowlist does
// not query destroy witnesses, so this passes SF-6; the concrete destroy
// re-derivation of `MyResult(Tag, i32)` finds the user witness for `Tag`
// (through impl lookup, custom_witness.cpp `GetDestroyFormatForOneType`)
// and answers `NonTrivial`.
// While member destruction in destroy-op synthesis is a placeholder, the
// lowered destroy calls on the propagation path (on `MyResult`/`ControlFlow`
// temporaries, never on a `Tag` object) remain calls to EMPTY no-op bodies
// that never invoke `Tag.as.Destroy.impl.Op` — §2.2's revisit note carries
// the future obligation.
class Tag {
  adapt i32;
}

// The upstream user-impl shape (lower/testdata/var/destroy_control_flow.carbon
// `impl as Core.DestroyImpl { fn Op(self); }`), with a defined no-op body so the
// golden can prove it is never called on the propagation path.
impl Tag as Core.DestroyImpl {
  // CHECK:STDERR:        ╭─┤ adapter_payload.carbon:[[@LINE+6]]:9
  // CHECK:STDERR: ->     │   fn Op(self) {}
  // CHECK:STDERR:        ·         ━━┳━
  // CHECK:STDERR:        ·           ┗━━┫ warning: binding `self` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  fn Op(self) {}
}

fn PropagateOnly[R: Core.Try where .BreakType = i32](r: R) -> R {
  let unused c: R.ContinueType = r?;
  return R.FromBreak(0);
}

fn CallAdapter(r: MyResult(Tag, i32)) -> MyResult(Tag, i32) {
  return PropagateOnly(r);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'generic.carbon'
// CHECK:STDOUT: source_filename = "generic.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @ControlFlow.val.43d.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.d96.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @MyResult.val.8a4.loc3_35.7 = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %r) #0 !dbg !11 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CPropagateOnly.Main.2e27bbf8ee681d1d(ptr %return, ptr %r), !dbg !17
// CHECK:STDOUT:   ret void, !dbg !18
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CPropagateOnly.Main.2e27bbf8ee681d1d(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %r) #0 !dbg !20 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc38_35.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !25
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc38_35.1.temp), !dbg !25
// CHECK:STDOUT:   call void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %.loc38_35.1.temp, ptr %r), !dbg !25
// CHECK:STDOUT:   %.loc38_35.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc38_35.1.temp, i64 0, !dbg !25
// CHECK:STDOUT:   %.loc38_35.6 = load i8, ptr %.loc38_35.5.discriminant, align 1, !dbg !25
// CHECK:STDOUT:   %.loc38_35.61 = trunc i8 %.loc38_35.6 to i1, !dbg !25
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc38_35.61, !dbg !25
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc38_35.1, label %.loc38_35.2, !dbg !25
// CHECK:STDOUT:
// CHECK:STDOUT: .loc38_35.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc38_35.9.payload = getelementptr inbounds nuw i8, ptr %.loc38_35.1.temp, i64 4, !dbg !25
// CHECK:STDOUT:   %.loc38_35.10.Break = getelementptr inbounds nuw i8, ptr %.loc38_35.9.payload, i64 0, !dbg !25
// CHECK:STDOUT:   %tuple.elem0.loc38_35.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc38_35.10.Break, i64 0, !dbg !25
// CHECK:STDOUT:   %.loc38_35.11 = load i32, ptr %tuple.elem0.loc38_35.1.tuple.elem, align 4, !dbg !25
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %.loc38_35.11), !dbg !25
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a5322383fe32c376(ptr %.loc38_35.1.temp), !dbg !25
// CHECK:STDOUT:   ret void, !dbg !25
// CHECK:STDOUT:
// CHECK:STDOUT: .loc38_35.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc38_35.15.payload = getelementptr inbounds nuw i8, ptr %.loc38_35.1.temp, i64 4, !dbg !25
// CHECK:STDOUT:   %.loc38_35.16.Continue = getelementptr inbounds nuw i8, ptr %.loc38_35.15.payload, i64 0, !dbg !25
// CHECK:STDOUT:   %tuple.elem0.loc38_35.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc38_35.16.Continue, i64 0, !dbg !25
// CHECK:STDOUT:   %.loc38_35.17 = load i32, ptr %tuple.elem0.loc38_35.2.tuple.elem, align 4, !dbg !25
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 0), !dbg !32
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a5322383fe32c376(ptr %.loc38_35.1.temp), !dbg !25
// CHECK:STDOUT:   ret void, !dbg !33
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %self) #0 !dbg !35 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_27.3.discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !41
// CHECK:STDOUT:   %.loc19_27.4 = load i8, ptr %.loc19_27.3.discriminant, align 1, !dbg !41
// CHECK:STDOUT:   %.loc19_27.41 = trunc i8 %.loc19_27.4 to i1, !dbg !41
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc19 = icmp eq i1 false, %.loc19_27.41, !dbg !41
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc19, label %match.case.then.loc19, label %match.case.else.loc19, !dbg !41
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc19:                            ; preds = %entry
// CHECK:STDOUT:   %.loc19_27.7.payload = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !41
// CHECK:STDOUT:   %.loc19_27.8.Success = getelementptr inbounds nuw i8, ptr %.loc19_27.7.payload, i64 0, !dbg !41
// CHECK:STDOUT:   %tuple.elem0.loc19.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc19_27.8.Success, i64 0, !dbg !41
// CHECK:STDOUT:   %.loc19_27.9 = load i32, ptr %tuple.elem0.loc19.tuple.elem, align 4, !dbg !41
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %.loc19_27.9), !dbg !44
// CHECK:STDOUT:   ret void, !dbg !45
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc19:                            ; preds = %entry
// CHECK:STDOUT:   %.loc20_27.3.discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !46
// CHECK:STDOUT:   %.loc20_27.4 = load i8, ptr %.loc20_27.3.discriminant, align 1, !dbg !46
// CHECK:STDOUT:   %.loc20_27.42 = trunc i8 %.loc20_27.4 to i1, !dbg !46
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc20 = icmp eq i1 true, %.loc20_27.42, !dbg !46
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc20, label %match.case.then.loc20, label %match.done, !dbg !46
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc20:                            ; preds = %match.case.else.loc19
// CHECK:STDOUT:   %.loc20_27.7.payload = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !46
// CHECK:STDOUT:   %.loc20_27.8.Failure = getelementptr inbounds nuw i8, ptr %.loc20_27.7.payload, i64 0, !dbg !46
// CHECK:STDOUT:   %tuple.elem0.loc20.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc20_27.8.Failure, i64 0, !dbg !46
// CHECK:STDOUT:   %.loc20_27.9 = load i32, ptr %tuple.elem0.loc20.tuple.elem, align 4, !dbg !46
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %.loc20_27.9), !dbg !49
// CHECK:STDOUT:   ret void, !dbg !50
// CHECK:STDOUT:
// CHECK:STDOUT: match.done:                                       ; preds = %match.case.else.loc19
// CHECK:STDOUT:   call void @_CDiverge.Main.a9c369c80517c4e9(ptr %return), !dbg !52
// CHECK:STDOUT:   ret void, !dbg !55
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %e) #0 !dbg !57 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr %return, i32 %e), !dbg !63
// CHECK:STDOUT:   ret void, !dbg !64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.a5322383fe32c376(ptr %t) #0 !dbg !67 {
// CHECK:STDOUT:   ret void, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !75 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !77
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !77
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !77
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !78
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.43d.anon, i64 8, i1 false), !dbg !77
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Continue, align 4, !dbg !77
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Continue, i64 0, !dbg !78
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !78
// CHECK:STDOUT:   ret void, !dbg !77
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !80 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !82
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !82
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !82
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !82
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.d96.anon, i64 8, i1 false), !dbg !82
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !82
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Break, i64 0, !dbg !82
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !82
// CHECK:STDOUT:   ret void, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDiverge.Main.a9c369c80517c4e9(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return) #0 !dbg !84 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDiverge.Main.a9c369c80517c4e9(ptr %return), !dbg !87
// CHECK:STDOUT:   ret void, !dbg !88
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.MyResult.Main.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !89 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_35.1.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !91
// CHECK:STDOUT:   %.loc3_35.4.payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !91
// CHECK:STDOUT:   %.loc3_35.5.Failure = getelementptr inbounds nuw i8, ptr %.loc3_35.4.payload, i64 0, !dbg !91
// CHECK:STDOUT:   %.loc6_1.1.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !91
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @MyResult.val.8a4.loc3_35.7, i64 8, i1 false), !dbg !91
// CHECK:STDOUT:   store { i32 } %.loc6_1.1.tuple.init, ptr %.loc3_35.5.Failure, align 4, !dbg !91
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc3_35.5.Failure, i64 0, !dbg !91
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !91
// CHECK:STDOUT:   ret void, !dbg !91
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.a5322383fe32c376, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "generic.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{!8, !8}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !4, line: 45, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !19)
// CHECK:STDOUT: !12 = !DILocalVariable(arg: 1, scope: !11, type: !8)
// CHECK:STDOUT: !17 = !DILocation(line: 46, column: 10, scope: !11)
// CHECK:STDOUT: !18 = !DILocation(line: 46, column: 3, scope: !11)
// CHECK:STDOUT: !19 = !{!12}
// CHECK:STDOUT: !20 = distinct !DISubprogram(name: "PropagateOnly", linkageName: "_CPropagateOnly.Main.2e27bbf8ee681d1d", scope: null, file: !4, line: 37, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !34)
// CHECK:STDOUT: !21 = !DILocalVariable(arg: 1, scope: !20, type: !8)
// CHECK:STDOUT: !25 = !DILocation(line: 38, column: 34, scope: !20)
// CHECK:STDOUT: !26 = !{!8, !7}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = !{null, !8}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !32 = !DILocation(line: 39, column: 10, scope: !20)
// CHECK:STDOUT: !33 = !DILocation(line: 39, column: 3, scope: !20)
// CHECK:STDOUT: !34 = !{!21}
// CHECK:STDOUT: !35 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", scope: null, file: !4, line: 17, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !56)
// CHECK:STDOUT: !36 = !DILocalVariable(arg: 1, scope: !35, type: !8)
// CHECK:STDOUT: !41 = !DILocation(line: 19, column: 7, scope: !35)
// CHECK:STDOUT: !44 = !DILocation(line: 19, column: 39, scope: !35)
// CHECK:STDOUT: !45 = !DILocation(line: 19, column: 32, scope: !35)
// CHECK:STDOUT: !46 = !DILocation(line: 20, column: 7, scope: !35)
// CHECK:STDOUT: !49 = !DILocation(line: 20, column: 39, scope: !35)
// CHECK:STDOUT: !50 = !DILocation(line: 20, column: 32, scope: !35)
// CHECK:STDOUT: !52 = !DILocation(line: 28, column: 12, scope: !35)
// CHECK:STDOUT: !53 = !{!8}
// CHECK:STDOUT: !54 = !DISubroutineType(types: !53)
// CHECK:STDOUT: !55 = !DILocation(line: 28, column: 5, scope: !35)
// CHECK:STDOUT: !56 = !{!36}
// CHECK:STDOUT: !57 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.0f3e15a21cc8e963", scope: null, file: !4, line: 30, type: !27, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !65)
// CHECK:STDOUT: !58 = !DILocalVariable(arg: 1, scope: !57, type: !7)
// CHECK:STDOUT: !63 = !DILocation(line: 30, column: 39, scope: !57)
// CHECK:STDOUT: !64 = !DILocation(line: 30, column: 32, scope: !57)
// CHECK:STDOUT: !65 = !{!58}
// CHECK:STDOUT: !66 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !67 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.a5322383fe32c376", scope: null, file: !66, line: 32, type: !29, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !73)
// CHECK:STDOUT: !68 = !DILocalVariable(arg: 1, scope: !67, type: !8)
// CHECK:STDOUT: !72 = !DILocation(line: 32, column: 1, scope: !67)
// CHECK:STDOUT: !73 = !{!68}
// CHECK:STDOUT: !74 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !75 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !74, line: 19, type: !27, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !79)
// CHECK:STDOUT: !76 = !DILocalVariable(arg: 1, scope: !75, type: !7)
// CHECK:STDOUT: !77 = !DILocation(line: 19, column: 1, scope: !75)
// CHECK:STDOUT: !78 = !DILocation(line: 20, column: 21, scope: !75)
// CHECK:STDOUT: !79 = !{!76}
// CHECK:STDOUT: !80 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !74, line: 19, type: !27, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !83)
// CHECK:STDOUT: !81 = !DILocalVariable(arg: 1, scope: !80, type: !7)
// CHECK:STDOUT: !82 = !DILocation(line: 19, column: 1, scope: !80)
// CHECK:STDOUT: !83 = !{!81}
// CHECK:STDOUT: !84 = distinct !DISubprogram(name: "Diverge", linkageName: "_CDiverge.Main.a9c369c80517c4e9", scope: null, file: !4, line: 13, type: !54, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !87 = !DILocation(line: 13, column: 45, scope: !84)
// CHECK:STDOUT: !88 = !DILocation(line: 13, column: 38, scope: !84)
// CHECK:STDOUT: !89 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.MyResult.Main.0f3e15a21cc8e963", scope: null, file: !4, line: 3, type: !27, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !92)
// CHECK:STDOUT: !90 = !DILocalVariable(arg: 1, scope: !89, type: !7)
// CHECK:STDOUT: !91 = !DILocation(line: 3, column: 1, scope: !89)
// CHECK:STDOUT: !92 = !{!90}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'adapter_payload.carbon'
// CHECK:STDOUT: source_filename = "adapter_payload.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @ControlFlow.val.3a3.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.29f.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @MyResult.val.0c4.loc3_35.7 = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Tag.Main:DestroyImpl.Core"(i32 %self) #0 !dbg !97 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !100
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_COp:thunk:DestroyImpl.dd2c1c1f807fa2b2.Core:Tag.Main:DestroyImpl.Core"(ptr %self) #1 !dbg !102 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc52 = load i32, ptr %self, align 4, !dbg !105
// CHECK:STDOUT:   call void @"_COp.Tag.Main:DestroyImpl.Core"(i32 %.loc52), !dbg !105
// CHECK:STDOUT:   ret void, !dbg !105
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallAdapter.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %r) #0 !dbg !107 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CPropagateOnly.Main.94fac07b1339c5c0(ptr %return, ptr %r), !dbg !113
// CHECK:STDOUT:   ret void, !dbg !114
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.0fbd086e97a8a622:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !116 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !118
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6e80de553bf2108f(ptr %tuple.elem0.tuple.elem), !dbg !118
// CHECK:STDOUT:   ret void, !dbg !118
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.9b2af1c212eda544:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !120 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !122
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.38a6005d7bad3f34:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !124 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc56_35.1.payload = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !126
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c1a1c7d5f62669f9(ptr %.loc56_35.1.payload), !dbg !126
// CHECK:STDOUT:   %.loc56_35.4.discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !126
// CHECK:STDOUT:   ret void, !dbg !126
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.3f0194f025c285c4:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !128 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !130
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CPropagateOnly.Main.94fac07b1339c5c0(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %r) #0 !dbg !132 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc56_35.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !137
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc56_35.1.temp), !dbg !137
// CHECK:STDOUT:   call void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.d6a5cdd154589f84"(ptr %.loc56_35.1.temp, ptr %r), !dbg !137
// CHECK:STDOUT:   %.loc56_35.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc56_35.1.temp, i64 0, !dbg !137
// CHECK:STDOUT:   %.loc56_35.6 = load i8, ptr %.loc56_35.5.discriminant, align 1, !dbg !137
// CHECK:STDOUT:   %.loc56_35.61 = trunc i8 %.loc56_35.6 to i1, !dbg !137
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc56_35.61, !dbg !137
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc56_35.1, label %.loc56_35.2, !dbg !137
// CHECK:STDOUT:
// CHECK:STDOUT: .loc56_35.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc56_35.9.payload = getelementptr inbounds nuw i8, ptr %.loc56_35.1.temp, i64 4, !dbg !137
// CHECK:STDOUT:   %.loc56_35.10.Break = getelementptr inbounds nuw i8, ptr %.loc56_35.9.payload, i64 0, !dbg !137
// CHECK:STDOUT:   %tuple.elem0.loc56_35.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc56_35.10.Break, i64 0, !dbg !137
// CHECK:STDOUT:   %.loc56_35.11 = load i32, ptr %tuple.elem0.loc56_35.1.tuple.elem, align 4, !dbg !137
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.d6a5cdd154589f84"(ptr %return, i32 %.loc56_35.11), !dbg !137
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.06c7bdf5ea33083f(ptr %.loc56_35.1.temp), !dbg !137
// CHECK:STDOUT:   ret void, !dbg !137
// CHECK:STDOUT:
// CHECK:STDOUT: .loc56_35.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc56_35.15.payload = getelementptr inbounds nuw i8, ptr %.loc56_35.1.temp, i64 4, !dbg !137
// CHECK:STDOUT:   %.loc56_35.16.Continue = getelementptr inbounds nuw i8, ptr %.loc56_35.15.payload, i64 0, !dbg !137
// CHECK:STDOUT:   %tuple.elem0.loc56_35.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc56_35.16.Continue, i64 0, !dbg !137
// CHECK:STDOUT:   %.loc56_35.17 = load i32, ptr %tuple.elem0.loc56_35.2.tuple.elem, align 4, !dbg !137
// CHECK:STDOUT:   call void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.d6a5cdd154589f84"(ptr %return, i32 0), !dbg !140
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.06c7bdf5ea33083f(ptr %.loc56_35.1.temp), !dbg !137
// CHECK:STDOUT:   ret void, !dbg !141
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.6e80de553bf2108f(ptr %t) #0 !dbg !143 {
// CHECK:STDOUT:   call void @"_COp:thunk:DestroyImpl.dd2c1c1f807fa2b2.Core:Tag.Main:DestroyImpl.Core"(ptr %t), !dbg !146
// CHECK:STDOUT:   ret void, !dbg !148
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.c1a1c7d5f62669f9(ptr %t) #0 !dbg !150 {
// CHECK:STDOUT:   call void @"_COp.9b2af1c212eda544:core.SubobjectDestroy.Core"(ptr %t), !dbg !154
// CHECK:STDOUT:   ret void, !dbg !155
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.d6a5cdd154589f84"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %self) #0 !dbg !157 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_27.3.discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !163
// CHECK:STDOUT:   %.loc17_27.4 = load i8, ptr %.loc17_27.3.discriminant, align 1, !dbg !163
// CHECK:STDOUT:   %.loc17_27.41 = trunc i8 %.loc17_27.4 to i1, !dbg !163
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc17 = icmp eq i1 false, %.loc17_27.41, !dbg !163
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc17, label %match.case.then.loc17, label %match.case.else.loc17, !dbg !163
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc17:                            ; preds = %entry
// CHECK:STDOUT:   %.loc17_27.7.payload = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !163
// CHECK:STDOUT:   %.loc17_27.8.Success = getelementptr inbounds nuw i8, ptr %.loc17_27.7.payload, i64 0, !dbg !163
// CHECK:STDOUT:   %tuple.elem0.loc17.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc17_27.8.Success, i64 0, !dbg !163
// CHECK:STDOUT:   %.loc17_27.9 = load i32, ptr %tuple.elem0.loc17.tuple.elem, align 4, !dbg !163
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.d6a5cdd154589f84(ptr %return, i32 %.loc17_27.9), !dbg !166
// CHECK:STDOUT:   ret void, !dbg !167
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc17:                            ; preds = %entry
// CHECK:STDOUT:   %.loc18_27.3.discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !168
// CHECK:STDOUT:   %.loc18_27.4 = load i8, ptr %.loc18_27.3.discriminant, align 1, !dbg !168
// CHECK:STDOUT:   %.loc18_27.42 = trunc i8 %.loc18_27.4 to i1, !dbg !168
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc18 = icmp eq i1 true, %.loc18_27.42, !dbg !168
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc18, label %match.case.then.loc18, label %match.done, !dbg !168
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc18:                            ; preds = %match.case.else.loc17
// CHECK:STDOUT:   %.loc18_27.7.payload = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !168
// CHECK:STDOUT:   %.loc18_27.8.Failure = getelementptr inbounds nuw i8, ptr %.loc18_27.7.payload, i64 0, !dbg !168
// CHECK:STDOUT:   %tuple.elem0.loc18.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc18_27.8.Failure, i64 0, !dbg !168
// CHECK:STDOUT:   %.loc18_27.9 = load i32, ptr %tuple.elem0.loc18.tuple.elem, align 4, !dbg !168
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.d6a5cdd154589f84(ptr %return, i32 %.loc18_27.9), !dbg !171
// CHECK:STDOUT:   ret void, !dbg !172
// CHECK:STDOUT:
// CHECK:STDOUT: match.done:                                       ; preds = %match.case.else.loc17
// CHECK:STDOUT:   call void @_CDiverge.Main.ea9612602785a78a(ptr %return), !dbg !174
// CHECK:STDOUT:   ret void, !dbg !175
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.d6a5cdd154589f84"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %e) #0 !dbg !177 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CFailure.MyResult.Main.d6a5cdd154589f84(ptr %return, i32 %e), !dbg !183
// CHECK:STDOUT:   ret void, !dbg !184
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.06c7bdf5ea33083f(ptr %t) #0 !dbg !186 {
// CHECK:STDOUT:   call void @"_COp.3f0194f025c285c4:core.SubobjectDestroy.Core"(ptr %t), !dbg !190
// CHECK:STDOUT:   ret void, !dbg !191
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.d6a5cdd154589f84(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !193 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !195
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !195
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !195
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !196
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.3a3.anon, i64 8, i1 false), !dbg !195
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Continue, align 4, !dbg !195
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Continue, i64 0, !dbg !196
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !196
// CHECK:STDOUT:   ret void, !dbg !195
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.d6a5cdd154589f84(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !198 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !200
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !200
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !200
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !200
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.29f.anon, i64 8, i1 false), !dbg !200
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !200
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Break, i64 0, !dbg !200
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !200
// CHECK:STDOUT:   ret void, !dbg !200
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDiverge.Main.ea9612602785a78a(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return) #0 !dbg !202 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDiverge.Main.ea9612602785a78a(ptr %return), !dbg !205
// CHECK:STDOUT:   ret void, !dbg !206
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.MyResult.Main.d6a5cdd154589f84(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !207 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_35.1.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !209
// CHECK:STDOUT:   %.loc3_35.4.payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !209
// CHECK:STDOUT:   %.loc3_35.5.Failure = getelementptr inbounds nuw i8, ptr %.loc3_35.4.payload, i64 0, !dbg !209
// CHECK:STDOUT:   %.loc6_1.1.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !209
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @MyResult.val.0c4.loc3_35.7, i64 8, i1 false), !dbg !209
// CHECK:STDOUT:   store { i32 } %.loc6_1.1.tuple.init, ptr %.loc3_35.5.Failure, align 4, !dbg !209
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc3_35.5.Failure, i64 0, !dbg !209
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !209
// CHECK:STDOUT:   ret void, !dbg !209
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @"_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.d6a5cdd154589f84", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.06c7bdf5ea33083f, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!94}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{!8, !8}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !26 = !{!8, !7}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = !{null, !8}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !53 = !{!8}
// CHECK:STDOUT: !54 = !DISubroutineType(types: !53)
// CHECK:STDOUT: !66 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !74 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !93 = !DIFile(filename: "adapter_payload.carbon", directory: "")
// CHECK:STDOUT: !94 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !93, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !95 = !{null, !7}
// CHECK:STDOUT: !96 = !DISubroutineType(types: !95)
// CHECK:STDOUT: !97 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Tag.Main:DestroyImpl.Core", scope: null, file: !93, line: 52, type: !96, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !101)
// CHECK:STDOUT: !98 = !DILocalVariable(arg: 1, scope: !97, type: !7)
// CHECK:STDOUT: !100 = !DILocation(line: 52, column: 3, scope: !97)
// CHECK:STDOUT: !101 = !{!98}
// CHECK:STDOUT: !102 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:DestroyImpl.dd2c1c1f807fa2b2.Core:Tag.Main:DestroyImpl.Core", scope: null, file: !93, line: 52, type: !96, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !106)
// CHECK:STDOUT: !103 = !DILocalVariable(arg: 1, scope: !102, type: !7)
// CHECK:STDOUT: !105 = !DILocation(line: 52, column: 3, scope: !102)
// CHECK:STDOUT: !106 = !{!103}
// CHECK:STDOUT: !107 = distinct !DISubprogram(name: "CallAdapter", linkageName: "_CCallAdapter.Main", scope: null, file: !93, line: 60, type: !10, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !115)
// CHECK:STDOUT: !108 = !DILocalVariable(arg: 1, scope: !107, type: !8)
// CHECK:STDOUT: !113 = !DILocation(line: 61, column: 10, scope: !107)
// CHECK:STDOUT: !114 = !DILocation(line: 61, column: 3, scope: !107)
// CHECK:STDOUT: !115 = !{!108}
// CHECK:STDOUT: !116 = distinct !DISubprogram(name: "Op", linkageName: "_COp.0fbd086e97a8a622:core.SubobjectDestroy.Core", scope: null, file: !93, line: 56, type: !29, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !119)
// CHECK:STDOUT: !117 = !DILocalVariable(arg: 1, scope: !116, type: !8)
// CHECK:STDOUT: !118 = !DILocation(line: 56, column: 34, scope: !116)
// CHECK:STDOUT: !119 = !{!117}
// CHECK:STDOUT: !120 = distinct !DISubprogram(name: "Op", linkageName: "_COp.9b2af1c212eda544:core.SubobjectDestroy.Core", scope: null, file: !93, line: 56, type: !29, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !123)
// CHECK:STDOUT: !121 = !DILocalVariable(arg: 1, scope: !120, type: !8)
// CHECK:STDOUT: !122 = !DILocation(line: 56, column: 34, scope: !120)
// CHECK:STDOUT: !123 = !{!121}
// CHECK:STDOUT: !124 = distinct !DISubprogram(name: "Op", linkageName: "_COp.38a6005d7bad3f34:core.SubobjectDestroy.Core", scope: null, file: !93, line: 56, type: !29, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !127)
// CHECK:STDOUT: !125 = !DILocalVariable(arg: 1, scope: !124, type: !8)
// CHECK:STDOUT: !126 = !DILocation(line: 56, column: 34, scope: !124)
// CHECK:STDOUT: !127 = !{!125}
// CHECK:STDOUT: !128 = distinct !DISubprogram(name: "Op", linkageName: "_COp.3f0194f025c285c4:core.SubobjectDestroy.Core", scope: null, file: !93, line: 56, type: !29, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !131)
// CHECK:STDOUT: !129 = !DILocalVariable(arg: 1, scope: !128, type: !8)
// CHECK:STDOUT: !130 = !DILocation(line: 56, column: 34, scope: !128)
// CHECK:STDOUT: !131 = !{!129}
// CHECK:STDOUT: !132 = distinct !DISubprogram(name: "PropagateOnly", linkageName: "_CPropagateOnly.Main.94fac07b1339c5c0", scope: null, file: !93, line: 55, type: !10, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !142)
// CHECK:STDOUT: !133 = !DILocalVariable(arg: 1, scope: !132, type: !8)
// CHECK:STDOUT: !137 = !DILocation(line: 56, column: 34, scope: !132)
// CHECK:STDOUT: !140 = !DILocation(line: 57, column: 10, scope: !132)
// CHECK:STDOUT: !141 = !DILocation(line: 57, column: 3, scope: !132)
// CHECK:STDOUT: !142 = !{!133}
// CHECK:STDOUT: !143 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.6e80de553bf2108f", scope: null, file: !66, line: 32, type: !96, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !149)
// CHECK:STDOUT: !144 = !DILocalVariable(arg: 1, scope: !143, type: !7)
// CHECK:STDOUT: !146 = !DILocation(line: 33, column: 5, scope: !143)
// CHECK:STDOUT: !148 = !DILocation(line: 32, column: 1, scope: !143)
// CHECK:STDOUT: !149 = !{!144}
// CHECK:STDOUT: !150 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.c1a1c7d5f62669f9", scope: null, file: !66, line: 32, type: !29, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !156)
// CHECK:STDOUT: !151 = !DILocalVariable(arg: 1, scope: !150, type: !8)
// CHECK:STDOUT: !154 = !DILocation(line: 34, column: 5, scope: !150)
// CHECK:STDOUT: !155 = !DILocation(line: 32, column: 1, scope: !150)
// CHECK:STDOUT: !156 = !{!151}
// CHECK:STDOUT: !157 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.MyResult.f15b7207a8078ef6.Main:Try.Core.d6a5cdd154589f84", scope: null, file: !93, line: 15, type: !10, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !176)
// CHECK:STDOUT: !158 = !DILocalVariable(arg: 1, scope: !157, type: !8)
// CHECK:STDOUT: !163 = !DILocation(line: 17, column: 7, scope: !157)
// CHECK:STDOUT: !166 = !DILocation(line: 17, column: 39, scope: !157)
// CHECK:STDOUT: !167 = !DILocation(line: 17, column: 32, scope: !157)
// CHECK:STDOUT: !168 = !DILocation(line: 18, column: 7, scope: !157)
// CHECK:STDOUT: !171 = !DILocation(line: 18, column: 39, scope: !157)
// CHECK:STDOUT: !172 = !DILocation(line: 18, column: 32, scope: !157)
// CHECK:STDOUT: !174 = !DILocation(line: 22, column: 12, scope: !157)
// CHECK:STDOUT: !175 = !DILocation(line: 22, column: 5, scope: !157)
// CHECK:STDOUT: !176 = !{!158}
// CHECK:STDOUT: !177 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.MyResult.f15b7207a8078ef6.Main:Try.Core.d6a5cdd154589f84", scope: null, file: !93, line: 24, type: !27, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !185)
// CHECK:STDOUT: !178 = !DILocalVariable(arg: 1, scope: !177, type: !7)
// CHECK:STDOUT: !183 = !DILocation(line: 24, column: 39, scope: !177)
// CHECK:STDOUT: !184 = !DILocation(line: 24, column: 32, scope: !177)
// CHECK:STDOUT: !185 = !{!178}
// CHECK:STDOUT: !186 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.06c7bdf5ea33083f", scope: null, file: !66, line: 32, type: !29, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !192)
// CHECK:STDOUT: !187 = !DILocalVariable(arg: 1, scope: !186, type: !8)
// CHECK:STDOUT: !190 = !DILocation(line: 34, column: 5, scope: !186)
// CHECK:STDOUT: !191 = !DILocation(line: 32, column: 1, scope: !186)
// CHECK:STDOUT: !192 = !{!187}
// CHECK:STDOUT: !193 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.d6a5cdd154589f84", scope: null, file: !74, line: 19, type: !27, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !197)
// CHECK:STDOUT: !194 = !DILocalVariable(arg: 1, scope: !193, type: !7)
// CHECK:STDOUT: !195 = !DILocation(line: 19, column: 1, scope: !193)
// CHECK:STDOUT: !196 = !DILocation(line: 20, column: 21, scope: !193)
// CHECK:STDOUT: !197 = !{!194}
// CHECK:STDOUT: !198 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.d6a5cdd154589f84", scope: null, file: !74, line: 19, type: !27, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !201)
// CHECK:STDOUT: !199 = !DILocalVariable(arg: 1, scope: !198, type: !7)
// CHECK:STDOUT: !200 = !DILocation(line: 19, column: 1, scope: !198)
// CHECK:STDOUT: !201 = !{!199}
// CHECK:STDOUT: !202 = distinct !DISubprogram(name: "Diverge", linkageName: "_CDiverge.Main.ea9612602785a78a", scope: null, file: !93, line: 11, type: !54, spFlags: DISPFlagDefinition, unit: !94)
// CHECK:STDOUT: !205 = !DILocation(line: 11, column: 45, scope: !202)
// CHECK:STDOUT: !206 = !DILocation(line: 11, column: 38, scope: !202)
// CHECK:STDOUT: !207 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.MyResult.Main.d6a5cdd154589f84", scope: null, file: !93, line: 3, type: !27, spFlags: DISPFlagDefinition, unit: !94, retainedNodes: !210)
// CHECK:STDOUT: !208 = !DILocalVariable(arg: 1, scope: !207, type: !7)
// CHECK:STDOUT: !209 = !DILocation(line: 3, column: 1, scope: !207)
// CHECK:STDOUT: !210 = !{!208}
// CHECK:STDOUT:
