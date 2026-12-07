// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/operators/question_result.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/operators/question_result.carbon

// The postfix `?` desugar over the prelude `Core.Result(T, E)`, lowered (the
// operators/question.carbon shape with the user `MyResult` replaced by the
// prelude choice and its `final impl ... as Try`): the prelude `Branch`
// call materializing the `Core.ControlFlow(i32, i32)` carrier, the `i8`
// discriminant load compared against `Break`'s discriminant (1), the
// conditional branch, the break path's payload load + prelude `FromBreak`
// call + early `ret` through the return slot, and the continue path's
// payload load as the expression's value. `Unit` additionally lowers a
// `Core.Result((), i32)` — the zero-sized `Success(())` payload (D-EH-2).

// --- propagate.carbon
library "[[@TEST_NAME]]";

fn Open(n: i32) -> Core.Result(i32, i32) {
  if (n > 0) { return Core.Result(i32, i32).Success(n); }
  return Core.Result(i32, i32).Failure(n);
}

fn Basic(n: i32) -> Core.Result(i32, i32) {
  var f: i32 = Open(n)?;
  return Core.Result(i32, i32).Success(f + 1);
}

fn Chain(n: i32) -> Core.Result(i32, i32) {
  var t: i32 = Open(Open(n)?)?;
  return Core.Result(i32, i32).Success(t);
}

// --- unit.carbon
library "[[@TEST_NAME]]";

fn Check(n: i32) -> Core.Result((), i32) {
  if (n > 0) { return Core.Result((), i32).Success(()); }
  return Core.Result((), i32).Failure(n);
}

fn Unit(n: i32) -> Core.Result((), i32) {
  Check(n)?;
  return Core.Result((), i32).Success(());
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'propagate.carbon'
// CHECK:STDOUT: source_filename = "propagate.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Result.val.b01.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @Result.val.aae.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @ControlFlow.val.43d.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.d96.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_COpen.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %n) #0 !dbg !13 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.call = icmp sgt i32 %n, 0, !dbg !18
// CHECK:STDOUT:   br i1 %Int.as.OrderedWith.impl.Greater.call, label %if.then, label %if.else, !dbg !19
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.0f3e15a21cc8e963(ptr %return, i32 %n), !dbg !21
// CHECK:STDOUT:   ret void, !dbg !22
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CFailure.Result.Core.0f3e15a21cc8e963(ptr %return, i32 %n), !dbg !24
// CHECK:STDOUT:   ret void, !dbg !25
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CBasic.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %n) #0 !dbg !27 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %f.var = alloca i32, align 4, !dbg !32
// CHECK:STDOUT:   %.loc9_22.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !34
// CHECK:STDOUT:   %.loc9_23.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !34
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %f.var), !dbg !32
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc9_22.1.temp), !dbg !34
// CHECK:STDOUT:   call void @_COpen.Main(ptr %.loc9_22.1.temp, i32 %n), !dbg !34
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc9_23.1.temp), !dbg !34
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963"(ptr %.loc9_23.1.temp, ptr %.loc9_22.1.temp), !dbg !34
// CHECK:STDOUT:   %.loc9_23.5.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc9_23.1.temp, i32 0, i32 0, !dbg !34
// CHECK:STDOUT:   %.loc9_23.6 = load i8, ptr %.loc9_23.5.discriminant, align 1, !dbg !34
// CHECK:STDOUT:   %.loc9_23.61 = trunc i8 %.loc9_23.6 to i1, !dbg !34
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc9_23.61, !dbg !34
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc9_23.1, label %.loc9_23.2, !dbg !34
// CHECK:STDOUT:
// CHECK:STDOUT: .loc9_23.1:                                       ; preds = %entry
// CHECK:STDOUT:   %.loc9_23.9.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc9_23.1.temp, i32 0, i32 1, !dbg !34
// CHECK:STDOUT:   %.loc9_23.10.Break = getelementptr inbounds nuw [4 x i8], ptr %.loc9_23.9.payload, i32 0, i32 0, !dbg !34
// CHECK:STDOUT:   %tuple.elem0.loc9_23.1.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc9_23.10.Break, i32 0, i32 0, !dbg !34
// CHECK:STDOUT:   %.loc9_23.11 = load i32, ptr %tuple.elem0.loc9_23.1.tuple.elem, align 4, !dbg !34
// CHECK:STDOUT:   call void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %.loc9_23.11), !dbg !34
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %.loc9_23.1.temp), !dbg !34
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a9f7281c5fe25045(ptr %.loc9_22.1.temp), !dbg !34
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %f.var), !dbg !32
// CHECK:STDOUT:   ret void, !dbg !34
// CHECK:STDOUT:
// CHECK:STDOUT: .loc9_23.2:                                       ; preds = %entry
// CHECK:STDOUT:   %.loc9_23.15.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc9_23.1.temp, i32 0, i32 1, !dbg !34
// CHECK:STDOUT:   %.loc9_23.16.Continue = getelementptr inbounds nuw [4 x i8], ptr %.loc9_23.15.payload, i32 0, i32 0, !dbg !34
// CHECK:STDOUT:   %tuple.elem0.loc9_23.2.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc9_23.16.Continue, i32 0, i32 0, !dbg !34
// CHECK:STDOUT:   %.loc9_23.17 = load i32, ptr %tuple.elem0.loc9_23.2.tuple.elem, align 4, !dbg !34
// CHECK:STDOUT:   store i32 %.loc9_23.17, ptr %f.var, align 4, !dbg !32
// CHECK:STDOUT:   %.loc10_40 = load i32, ptr %f.var, align 4, !dbg !40
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc10_40, 1, !dbg !40
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.0f3e15a21cc8e963(ptr %return, i32 %Int.as.AddWith.impl.Op.call), !dbg !41
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %.loc9_23.1.temp), !dbg !34
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a9f7281c5fe25045(ptr %.loc9_22.1.temp), !dbg !34
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %f.var), !dbg !32
// CHECK:STDOUT:   ret void, !dbg !42
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.294984b7f996c3ff:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !44 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !46
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !46
// CHECK:STDOUT:   ret void, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.fbfec9237e340416:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e33fb34f447ca54e:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !52 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_23.1.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !54
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.81569afdc15c6da4(ptr %.loc9_23.1.payload), !dbg !54
// CHECK:STDOUT:   %.loc9_23.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !54
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc9_23.4.discriminant), !dbg !54
// CHECK:STDOUT:   ret void, !dbg !54
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.dfcd38aebaea6da4:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !58 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.145e0df2f214d23b:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !62 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6bcdea630c5254f8:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !66 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_22.1.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !68
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c8da2a201dae71df(ptr %.loc9_22.1.payload), !dbg !68
// CHECK:STDOUT:   %.loc9_22.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !68
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc9_22.4.discriminant), !dbg !68
// CHECK:STDOUT:   ret void, !dbg !68
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.355fc5607c40740a:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !70 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CChain.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %n) #0 !dbg !74 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %t.var = alloca i32, align 4, !dbg !79
// CHECK:STDOUT:   %.loc14_27.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !81
// CHECK:STDOUT:   %.loc14_28.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !81
// CHECK:STDOUT:   %.loc14_29.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !82
// CHECK:STDOUT:   %.loc14_30.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !82
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %t.var), !dbg !79
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc14_27.1.temp), !dbg !81
// CHECK:STDOUT:   call void @_COpen.Main(ptr %.loc14_27.1.temp, i32 %n), !dbg !81
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc14_28.1.temp), !dbg !81
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963"(ptr %.loc14_28.1.temp, ptr %.loc14_27.1.temp), !dbg !81
// CHECK:STDOUT:   %.loc14_28.5.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc14_28.1.temp, i32 0, i32 0, !dbg !81
// CHECK:STDOUT:   %.loc14_28.6 = load i8, ptr %.loc14_28.5.discriminant, align 1, !dbg !81
// CHECK:STDOUT:   %.loc14_28.61 = trunc i8 %.loc14_28.6 to i1, !dbg !81
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc14_28 = icmp eq i1 true, %.loc14_28.61, !dbg !81
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc14_28, label %.loc14_28.1, label %.loc14_28.2, !dbg !81
// CHECK:STDOUT:
// CHECK:STDOUT: .loc14_28.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc14_28.9.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc14_28.1.temp, i32 0, i32 1, !dbg !81
// CHECK:STDOUT:   %.loc14_28.10.Break = getelementptr inbounds nuw [4 x i8], ptr %.loc14_28.9.payload, i32 0, i32 0, !dbg !81
// CHECK:STDOUT:   %tuple.elem0.loc14_28.1.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc14_28.10.Break, i32 0, i32 0, !dbg !81
// CHECK:STDOUT:   %.loc14_28.11 = load i32, ptr %tuple.elem0.loc14_28.1.tuple.elem, align 4, !dbg !81
// CHECK:STDOUT:   call void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %.loc14_28.11), !dbg !81
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %.loc14_28.1.temp), !dbg !81
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a9f7281c5fe25045(ptr %.loc14_27.1.temp), !dbg !81
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %t.var), !dbg !79
// CHECK:STDOUT:   ret void, !dbg !81
// CHECK:STDOUT:
// CHECK:STDOUT: .loc14_28.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc14_28.15.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc14_28.1.temp, i32 0, i32 1, !dbg !81
// CHECK:STDOUT:   %.loc14_28.16.Continue = getelementptr inbounds nuw [4 x i8], ptr %.loc14_28.15.payload, i32 0, i32 0, !dbg !81
// CHECK:STDOUT:   %tuple.elem0.loc14_28.2.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc14_28.16.Continue, i32 0, i32 0, !dbg !81
// CHECK:STDOUT:   %.loc14_28.17 = load i32, ptr %tuple.elem0.loc14_28.2.tuple.elem, align 4, !dbg !81
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc14_29.1.temp), !dbg !82
// CHECK:STDOUT:   call void @_COpen.Main(ptr %.loc14_29.1.temp, i32 %.loc14_28.17), !dbg !82
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc14_30.1.temp), !dbg !82
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963"(ptr %.loc14_30.1.temp, ptr %.loc14_29.1.temp), !dbg !82
// CHECK:STDOUT:   %.loc14_30.5.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc14_30.1.temp, i32 0, i32 0, !dbg !82
// CHECK:STDOUT:   %.loc14_30.6 = load i8, ptr %.loc14_30.5.discriminant, align 1, !dbg !82
// CHECK:STDOUT:   %.loc14_30.62 = trunc i8 %.loc14_30.6 to i1, !dbg !82
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc14_30 = icmp eq i1 true, %.loc14_30.62, !dbg !82
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc14_30, label %.loc14_30.1, label %.loc14_30.2, !dbg !82
// CHECK:STDOUT:
// CHECK:STDOUT: .loc14_30.1:                                      ; preds = %.loc14_28.2
// CHECK:STDOUT:   %.loc14_30.9.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc14_30.1.temp, i32 0, i32 1, !dbg !82
// CHECK:STDOUT:   %.loc14_30.10.Break = getelementptr inbounds nuw [4 x i8], ptr %.loc14_30.9.payload, i32 0, i32 0, !dbg !82
// CHECK:STDOUT:   %tuple.elem0.loc14_30.1.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc14_30.10.Break, i32 0, i32 0, !dbg !82
// CHECK:STDOUT:   %.loc14_30.11 = load i32, ptr %tuple.elem0.loc14_30.1.tuple.elem, align 4, !dbg !82
// CHECK:STDOUT:   call void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963"(ptr %return, i32 %.loc14_30.11), !dbg !82
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %.loc14_30.1.temp), !dbg !82
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a9f7281c5fe25045(ptr %.loc14_29.1.temp), !dbg !82
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %.loc14_28.1.temp), !dbg !81
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a9f7281c5fe25045(ptr %.loc14_27.1.temp), !dbg !81
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %t.var), !dbg !79
// CHECK:STDOUT:   ret void, !dbg !82
// CHECK:STDOUT:
// CHECK:STDOUT: .loc14_30.2:                                      ; preds = %.loc14_28.2
// CHECK:STDOUT:   %.loc14_30.15.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc14_30.1.temp, i32 0, i32 1, !dbg !82
// CHECK:STDOUT:   %.loc14_30.16.Continue = getelementptr inbounds nuw [4 x i8], ptr %.loc14_30.15.payload, i32 0, i32 0, !dbg !82
// CHECK:STDOUT:   %tuple.elem0.loc14_30.2.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc14_30.16.Continue, i32 0, i32 0, !dbg !82
// CHECK:STDOUT:   %.loc14_30.17 = load i32, ptr %tuple.elem0.loc14_30.2.tuple.elem, align 4, !dbg !82
// CHECK:STDOUT:   store i32 %.loc14_30.17, ptr %t.var, align 4, !dbg !79
// CHECK:STDOUT:   %.loc15_40 = load i32, ptr %t.var, align 4, !dbg !84
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.0f3e15a21cc8e963(ptr %return, i32 %.loc15_40), !dbg !85
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %.loc14_30.1.temp), !dbg !82
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a9f7281c5fe25045(ptr %.loc14_29.1.temp), !dbg !82
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %.loc14_28.1.temp), !dbg !81
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a9f7281c5fe25045(ptr %.loc14_27.1.temp), !dbg !81
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %t.var), !dbg !79
// CHECK:STDOUT:   ret void, !dbg !86
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.Result.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !89 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !91
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !91
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !91
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !92
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Result.val.b01.anon, i64 8, i1 false), !dbg !91
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Success, align 4, !dbg !91
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Success, i32 0, i32 0, !dbg !92
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !92
// CHECK:STDOUT:   ret void, !dbg !91
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.Result.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !94 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !96
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !96
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !96
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !96
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Result.val.aae.anon, i64 8, i1 false), !dbg !96
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Failure, align 4, !dbg !96
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Failure, i32 0, i32 0, !dbg !96
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !96
// CHECK:STDOUT:   ret void, !dbg !96
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %self) #0 !dbg !98 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !104
// CHECK:STDOUT:   %1 = load i8, ptr %discriminant, align 1, !dbg !104
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !104
// CHECK:STDOUT:   %3 = icmp eq i1 false, %2, !dbg !104
// CHECK:STDOUT:   br i1 %3, label %4, label %6, !dbg !104
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !104
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !104
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Success, i32 0, i32 0, !dbg !104
// CHECK:STDOUT:   %5 = load i32, ptr %tuple.elem, align 4, !dbg !104
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %5), !dbg !107
// CHECK:STDOUT:   ret void, !dbg !108
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %0
// CHECK:STDOUT:   %discriminant1 = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !109
// CHECK:STDOUT:   %7 = load i8, ptr %discriminant1, align 1, !dbg !109
// CHECK:STDOUT:   %8 = trunc i8 %7 to i1, !dbg !109
// CHECK:STDOUT:   %9 = icmp eq i1 true, %8, !dbg !109
// CHECK:STDOUT:   br i1 %9, label %10, label %12, !dbg !109
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %6
// CHECK:STDOUT:   %payload2 = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !109
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw [4 x i8], ptr %payload2, i32 0, i32 0, !dbg !109
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw { i32 }, ptr %Failure, i32 0, i32 0, !dbg !109
// CHECK:STDOUT:   %11 = load i32, ptr %tuple.elem3, align 4, !dbg !109
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr %return, i32 %11), !dbg !112
// CHECK:STDOUT:   ret void, !dbg !113
// CHECK:STDOUT:
// CHECK:STDOUT: 12:                                               ; preds = %6
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963"(ptr %return, ptr %self), !dbg !115
// CHECK:STDOUT:   ret void, !dbg !116
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %b) #0 !dbg !118 {
// CHECK:STDOUT:   call void @_CFailure.Result.Core.0f3e15a21cc8e963(ptr %return, i32 %b), !dbg !124
// CHECK:STDOUT:   ret void, !dbg !125
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.6bbbd78cfb4d91d7(ptr %t) #0 !dbg !128 {
// CHECK:STDOUT:   call void @"_COp.dfcd38aebaea6da4:core.SubobjectDestroy.Core"(ptr %t), !dbg !132
// CHECK:STDOUT:   ret void, !dbg !133
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.a9f7281c5fe25045(ptr %t) #0 !dbg !135 {
// CHECK:STDOUT:   call void @"_COp.355fc5607c40740a:core.SubobjectDestroy.Core"(ptr %t), !dbg !139
// CHECK:STDOUT:   ret void, !dbg !140
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !142 {
// CHECK:STDOUT:   ret void, !dbg !147
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.81569afdc15c6da4(ptr %t) #0 !dbg !149 {
// CHECK:STDOUT:   call void @"_COp.fbfec9237e340416:core.SubobjectDestroy.Core"(ptr %t), !dbg !153
// CHECK:STDOUT:   ret void, !dbg !154
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.32da17a238977846(ptr %t) #0 !dbg !156 {
// CHECK:STDOUT:   ret void, !dbg !161
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.c8da2a201dae71df(ptr %t) #0 !dbg !163 {
// CHECK:STDOUT:   call void @"_COp.145e0df2f214d23b:core.SubobjectDestroy.Core"(ptr %t), !dbg !167
// CHECK:STDOUT:   ret void, !dbg !168
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !171 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !173
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !173
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !173
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !174
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.43d.anon, i64 8, i1 false), !dbg !173
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Continue, align 4, !dbg !173
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Continue, i32 0, i32 0, !dbg !174
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !174
// CHECK:STDOUT:   ret void, !dbg !173
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.0f3e15a21cc8e963(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !176 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !178
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !178
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !178
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !178
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.d96.anon, i64 8, i1 false), !dbg !178
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !178
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Break, i32 0, i32 0, !dbg !178
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !178
// CHECK:STDOUT:   ret void, !dbg !178
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSuccess.Result.Core.0f3e15a21cc8e963, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 7, 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963", { 0, 3, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963", { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.6bbbd78cfb4d91d7, { 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.a9f7281c5fe25045, { 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.32da17a238977846, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 0, 1, 3, 2 }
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
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 1, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{!8, !6}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = !{null, !8}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = distinct !DISubprogram(name: "Open", linkageName: "_COpen.Main", scope: null, file: !4, line: 3, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !26)
// CHECK:STDOUT: !14 = !DILocalVariable(arg: 1, scope: !13, type: !6)
// CHECK:STDOUT: !18 = !DILocation(line: 4, column: 7, scope: !13)
// CHECK:STDOUT: !19 = !DILocation(line: 4, column: 6, scope: !13)
// CHECK:STDOUT: !21 = !DILocation(line: 4, column: 23, scope: !13)
// CHECK:STDOUT: !22 = !DILocation(line: 4, column: 16, scope: !13)
// CHECK:STDOUT: !24 = !DILocation(line: 5, column: 10, scope: !13)
// CHECK:STDOUT: !25 = !DILocation(line: 5, column: 3, scope: !13)
// CHECK:STDOUT: !26 = !{!14}
// CHECK:STDOUT: !27 = distinct !DISubprogram(name: "Basic", linkageName: "_CBasic.Main", scope: null, file: !4, line: 8, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !43)
// CHECK:STDOUT: !28 = !DILocalVariable(arg: 1, scope: !27, type: !6)
// CHECK:STDOUT: !32 = !DILocation(line: 9, column: 3, scope: !27)
// CHECK:STDOUT: !34 = !DILocation(line: 9, column: 16, scope: !27)
// CHECK:STDOUT: !35 = !{!8, !8}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !37 = !{null, !6}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !40 = !DILocation(line: 10, column: 40, scope: !27)
// CHECK:STDOUT: !41 = !DILocation(line: 10, column: 10, scope: !27)
// CHECK:STDOUT: !42 = !DILocation(line: 10, column: 3, scope: !27)
// CHECK:STDOUT: !43 = !{!28}
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "Op", linkageName: "_COp.294984b7f996c3ff:core.SubobjectDestroy.Core", scope: null, file: !4, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !47)
// CHECK:STDOUT: !45 = !DILocalVariable(arg: 1, scope: !44, type: !8)
// CHECK:STDOUT: !46 = !DILocation(line: 9, column: 16, scope: !44)
// CHECK:STDOUT: !47 = !{!45}
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "Op", linkageName: "_COp.fbfec9237e340416:core.SubobjectDestroy.Core", scope: null, file: !4, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !51)
// CHECK:STDOUT: !49 = !DILocalVariable(arg: 1, scope: !48, type: !8)
// CHECK:STDOUT: !50 = !DILocation(line: 9, column: 16, scope: !48)
// CHECK:STDOUT: !51 = !{!49}
// CHECK:STDOUT: !52 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e33fb34f447ca54e:core.SubobjectDestroy.Core", scope: null, file: !4, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !57)
// CHECK:STDOUT: !53 = !DILocalVariable(arg: 1, scope: !52, type: !8)
// CHECK:STDOUT: !54 = !DILocation(line: 9, column: 16, scope: !52)
// CHECK:STDOUT: !55 = !{null, !7}
// CHECK:STDOUT: !56 = !DISubroutineType(types: !55)
// CHECK:STDOUT: !57 = !{!53}
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "Op", linkageName: "_COp.dfcd38aebaea6da4:core.SubobjectDestroy.Core", scope: null, file: !4, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !61)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 1, scope: !58, type: !8)
// CHECK:STDOUT: !60 = !DILocation(line: 9, column: 16, scope: !58)
// CHECK:STDOUT: !61 = !{!59}
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "Op", linkageName: "_COp.145e0df2f214d23b:core.SubobjectDestroy.Core", scope: null, file: !4, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !65)
// CHECK:STDOUT: !63 = !DILocalVariable(arg: 1, scope: !62, type: !8)
// CHECK:STDOUT: !64 = !DILocation(line: 9, column: 16, scope: !62)
// CHECK:STDOUT: !65 = !{!63}
// CHECK:STDOUT: !66 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6bcdea630c5254f8:core.SubobjectDestroy.Core", scope: null, file: !4, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !69)
// CHECK:STDOUT: !67 = !DILocalVariable(arg: 1, scope: !66, type: !8)
// CHECK:STDOUT: !68 = !DILocation(line: 9, column: 16, scope: !66)
// CHECK:STDOUT: !69 = !{!67}
// CHECK:STDOUT: !70 = distinct !DISubprogram(name: "Op", linkageName: "_COp.355fc5607c40740a:core.SubobjectDestroy.Core", scope: null, file: !4, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !73)
// CHECK:STDOUT: !71 = !DILocalVariable(arg: 1, scope: !70, type: !8)
// CHECK:STDOUT: !72 = !DILocation(line: 9, column: 16, scope: !70)
// CHECK:STDOUT: !73 = !{!71}
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "Chain", linkageName: "_CChain.Main", scope: null, file: !4, line: 13, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !87)
// CHECK:STDOUT: !75 = !DILocalVariable(arg: 1, scope: !74, type: !6)
// CHECK:STDOUT: !79 = !DILocation(line: 14, column: 3, scope: !74)
// CHECK:STDOUT: !81 = !DILocation(line: 14, column: 21, scope: !74)
// CHECK:STDOUT: !82 = !DILocation(line: 14, column: 16, scope: !74)
// CHECK:STDOUT: !84 = !DILocation(line: 15, column: 40, scope: !74)
// CHECK:STDOUT: !85 = !DILocation(line: 15, column: 10, scope: !74)
// CHECK:STDOUT: !86 = !DILocation(line: 15, column: 3, scope: !74)
// CHECK:STDOUT: !87 = !{!75}
// CHECK:STDOUT: !88 = !DIFile(filename: "{{.*}}/prelude/types/result.carbon", directory: "")
// CHECK:STDOUT: !89 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.Result.Core.0f3e15a21cc8e963", scope: null, file: !88, line: 28, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !93)
// CHECK:STDOUT: !90 = !DILocalVariable(arg: 1, scope: !89, type: !6)
// CHECK:STDOUT: !91 = !DILocation(line: 28, column: 1, scope: !89)
// CHECK:STDOUT: !92 = !DILocation(line: 29, column: 20, scope: !89)
// CHECK:STDOUT: !93 = !{!90}
// CHECK:STDOUT: !94 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.Result.Core.0f3e15a21cc8e963", scope: null, file: !88, line: 28, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !97)
// CHECK:STDOUT: !95 = !DILocalVariable(arg: 1, scope: !94, type: !6)
// CHECK:STDOUT: !96 = !DILocation(line: 28, column: 1, scope: !94)
// CHECK:STDOUT: !97 = !{!95}
// CHECK:STDOUT: !98 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963", scope: null, file: !88, line: 42, type: !36, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !117)
// CHECK:STDOUT: !99 = !DILocalVariable(arg: 1, scope: !98, type: !8)
// CHECK:STDOUT: !104 = !DILocation(line: 44, column: 7, scope: !98)
// CHECK:STDOUT: !107 = !DILocation(line: 44, column: 39, scope: !98)
// CHECK:STDOUT: !108 = !DILocation(line: 44, column: 32, scope: !98)
// CHECK:STDOUT: !109 = !DILocation(line: 45, column: 7, scope: !98)
// CHECK:STDOUT: !112 = !DILocation(line: 45, column: 39, scope: !98)
// CHECK:STDOUT: !113 = !DILocation(line: 45, column: 32, scope: !98)
// CHECK:STDOUT: !115 = !DILocation(line: 49, column: 12, scope: !98)
// CHECK:STDOUT: !116 = !DILocation(line: 49, column: 5, scope: !98)
// CHECK:STDOUT: !117 = !{!99}
// CHECK:STDOUT: !118 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.0f3e15a21cc8e963", scope: null, file: !88, line: 51, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !126)
// CHECK:STDOUT: !119 = !DILocalVariable(arg: 1, scope: !118, type: !6)
// CHECK:STDOUT: !124 = !DILocation(line: 51, column: 39, scope: !118)
// CHECK:STDOUT: !125 = !DILocation(line: 51, column: 32, scope: !118)
// CHECK:STDOUT: !126 = !{!119}
// CHECK:STDOUT: !127 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !128 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.6bbbd78cfb4d91d7", scope: null, file: !127, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !134)
// CHECK:STDOUT: !129 = !DILocalVariable(arg: 1, scope: !128, type: !8)
// CHECK:STDOUT: !132 = !DILocation(line: 38, column: 5, scope: !128)
// CHECK:STDOUT: !133 = !DILocation(line: 36, column: 1, scope: !128)
// CHECK:STDOUT: !134 = !{!129}
// CHECK:STDOUT: !135 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.a9f7281c5fe25045", scope: null, file: !127, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !141)
// CHECK:STDOUT: !136 = !DILocalVariable(arg: 1, scope: !135, type: !8)
// CHECK:STDOUT: !139 = !DILocation(line: 38, column: 5, scope: !135)
// CHECK:STDOUT: !140 = !DILocation(line: 36, column: 1, scope: !135)
// CHECK:STDOUT: !141 = !{!136}
// CHECK:STDOUT: !142 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !127, line: 36, type: !38, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !148)
// CHECK:STDOUT: !143 = !DILocalVariable(arg: 1, scope: !142, type: !6)
// CHECK:STDOUT: !147 = !DILocation(line: 36, column: 1, scope: !142)
// CHECK:STDOUT: !148 = !{!143}
// CHECK:STDOUT: !149 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.81569afdc15c6da4", scope: null, file: !127, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !155)
// CHECK:STDOUT: !150 = !DILocalVariable(arg: 1, scope: !149, type: !8)
// CHECK:STDOUT: !153 = !DILocation(line: 38, column: 5, scope: !149)
// CHECK:STDOUT: !154 = !DILocation(line: 36, column: 1, scope: !149)
// CHECK:STDOUT: !155 = !{!150}
// CHECK:STDOUT: !156 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.32da17a238977846", scope: null, file: !127, line: 36, type: !56, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !162)
// CHECK:STDOUT: !157 = !DILocalVariable(arg: 1, scope: !156, type: !7)
// CHECK:STDOUT: !161 = !DILocation(line: 36, column: 1, scope: !156)
// CHECK:STDOUT: !162 = !{!157}
// CHECK:STDOUT: !163 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.c8da2a201dae71df", scope: null, file: !127, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !169)
// CHECK:STDOUT: !164 = !DILocalVariable(arg: 1, scope: !163, type: !8)
// CHECK:STDOUT: !167 = !DILocation(line: 38, column: 5, scope: !163)
// CHECK:STDOUT: !168 = !DILocation(line: 36, column: 1, scope: !163)
// CHECK:STDOUT: !169 = !{!164}
// CHECK:STDOUT: !170 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !171 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !170, line: 21, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !175)
// CHECK:STDOUT: !172 = !DILocalVariable(arg: 1, scope: !171, type: !6)
// CHECK:STDOUT: !173 = !DILocation(line: 21, column: 1, scope: !171)
// CHECK:STDOUT: !174 = !DILocation(line: 22, column: 21, scope: !171)
// CHECK:STDOUT: !175 = !{!172}
// CHECK:STDOUT: !176 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.0f3e15a21cc8e963", scope: null, file: !170, line: 21, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !179)
// CHECK:STDOUT: !177 = !DILocalVariable(arg: 1, scope: !176, type: !6)
// CHECK:STDOUT: !178 = !DILocation(line: 21, column: 1, scope: !176)
// CHECK:STDOUT: !179 = !{!177}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'unit.carbon'
// CHECK:STDOUT: source_filename = "unit.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Result.val.3f0.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @Result.val.6b5.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @ControlFlow.val.544.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.ea2.anon = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCheck.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %n) #0 !dbg !182 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.call = icmp sgt i32 %n, 0, !dbg !187
// CHECK:STDOUT:   br i1 %Int.as.OrderedWith.impl.Greater.call, label %if.then, label %if.else, !dbg !188
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.e1061524bf6d3ff6(ptr %return), !dbg !189
// CHECK:STDOUT:   ret void, !dbg !192
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CFailure.Result.Core.e1061524bf6d3ff6(ptr %return, i32 %n), !dbg !194
// CHECK:STDOUT:   ret void, !dbg !195
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUnit.Main(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %n) #0 !dbg !197 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_10.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !203
// CHECK:STDOUT:   %.loc9_11.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !203
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc9_10.1.temp), !dbg !203
// CHECK:STDOUT:   call void @_CCheck.Main(ptr %.loc9_10.1.temp, i32 %n), !dbg !203
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc9_11.1.temp), !dbg !203
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.e1061524bf6d3ff6"(ptr %.loc9_11.1.temp, ptr %.loc9_10.1.temp), !dbg !203
// CHECK:STDOUT:   %.loc9_11.5.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc9_11.1.temp, i32 0, i32 0, !dbg !203
// CHECK:STDOUT:   %.loc9_11.6 = load i8, ptr %.loc9_11.5.discriminant, align 1, !dbg !203
// CHECK:STDOUT:   %.loc9_11.61 = trunc i8 %.loc9_11.6 to i1, !dbg !203
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc9_11.61, !dbg !203
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc9_11.1, label %.loc9_11.2, !dbg !203
// CHECK:STDOUT:
// CHECK:STDOUT: .loc9_11.1:                                       ; preds = %entry
// CHECK:STDOUT:   %.loc9_11.9.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc9_11.1.temp, i32 0, i32 1, !dbg !203
// CHECK:STDOUT:   %.loc9_11.10.Break = getelementptr inbounds nuw [4 x i8], ptr %.loc9_11.9.payload, i32 0, i32 0, !dbg !203
// CHECK:STDOUT:   %tuple.elem0.loc9_11.1.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc9_11.10.Break, i32 0, i32 0, !dbg !203
// CHECK:STDOUT:   %.loc9_11.11 = load i32, ptr %tuple.elem0.loc9_11.1.tuple.elem, align 4, !dbg !203
// CHECK:STDOUT:   call void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.e1061524bf6d3ff6"(ptr %return, i32 %.loc9_11.11), !dbg !203
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8ad33909635a521f(ptr %.loc9_11.1.temp), !dbg !203
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.44c951707f4314b3(ptr %.loc9_10.1.temp), !dbg !203
// CHECK:STDOUT:   ret void, !dbg !203
// CHECK:STDOUT:
// CHECK:STDOUT: .loc9_11.2:                                       ; preds = %entry
// CHECK:STDOUT:   %.loc9_11.15.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %.loc9_11.1.temp, i32 0, i32 1, !dbg !203
// CHECK:STDOUT:   %.loc9_11.16.Continue = getelementptr inbounds nuw [4 x i8], ptr %.loc9_11.15.payload, i32 0, i32 0, !dbg !203
// CHECK:STDOUT:   %tuple.elem0.loc9_11.2.tuple.elem = getelementptr inbounds nuw { {} }, ptr %.loc9_11.16.Continue, i32 0, i32 0, !dbg !203
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8ad33909635a521f(ptr %.loc9_11.1.temp), !dbg !203
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.44c951707f4314b3(ptr %.loc9_10.1.temp), !dbg !203
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.e1061524bf6d3ff6(ptr %return), !dbg !204
// CHECK:STDOUT:   ret void, !dbg !205
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.9fb0584d149a4ffd:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !207 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { {} }, ptr %self, i32 0, i32 0, !dbg !209
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9045abb8230cbcdf(ptr %tuple.elem0.tuple.elem), !dbg !209
// CHECK:STDOUT:   ret void, !dbg !209
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.294984b7f996c3ff:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !211 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !213
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !213
// CHECK:STDOUT:   ret void, !dbg !213
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a9b66efa4cd82eee:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !215 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !217
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6e41e2f1b9d3e871:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !219 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_11.1.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !221
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e0e95c1814d76524(ptr %.loc9_11.1.payload), !dbg !221
// CHECK:STDOUT:   %.loc9_11.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !221
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc9_11.4.discriminant), !dbg !221
// CHECK:STDOUT:   ret void, !dbg !221
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.794b50e3f3c1fd8d:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !223 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !225
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.9f5025466bc0f284:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !227 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !229
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.7a5000dea27e50ef:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !231 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_10.1.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !233
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.40b1a74dec175bed(ptr %.loc9_10.1.payload), !dbg !233
// CHECK:STDOUT:   %.loc9_10.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !233
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc9_10.4.discriminant), !dbg !233
// CHECK:STDOUT:   ret void, !dbg !233
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.1fbfc262df7bd12c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !235 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !237
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.Result.Core.e1061524bf6d3ff6(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return) #0 !dbg !239 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !240
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !240
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !240
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Result.val.3f0.anon, i64 8, i1 false), !dbg !240
// CHECK:STDOUT:   store { {} } poison, ptr %Success, align 1, !dbg !240
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { {} }, ptr %Success, i32 0, i32 0, !dbg !241
// CHECK:STDOUT:   ret void, !dbg !240
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.Result.Core.e1061524bf6d3ff6(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !242 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !244
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !244
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !244
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !244
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Result.val.6b5.anon, i64 8, i1 false), !dbg !244
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Failure, align 4, !dbg !244
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Failure, i32 0, i32 0, !dbg !244
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !244
// CHECK:STDOUT:   ret void, !dbg !244
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.e1061524bf6d3ff6"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %self) #0 !dbg !246 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !252
// CHECK:STDOUT:   %1 = load i8, ptr %discriminant, align 1, !dbg !252
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !252
// CHECK:STDOUT:   %3 = icmp eq i1 false, %2, !dbg !252
// CHECK:STDOUT:   br i1 %3, label %4, label %5, !dbg !252
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !252
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !252
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { {} }, ptr %Success, i32 0, i32 0, !dbg !252
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.e1061524bf6d3ff6(ptr %return), !dbg !255
// CHECK:STDOUT:   ret void, !dbg !256
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %0
// CHECK:STDOUT:   %discriminant1 = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !257
// CHECK:STDOUT:   %6 = load i8, ptr %discriminant1, align 1, !dbg !257
// CHECK:STDOUT:   %7 = trunc i8 %6 to i1, !dbg !257
// CHECK:STDOUT:   %8 = icmp eq i1 true, %7, !dbg !257
// CHECK:STDOUT:   br i1 %8, label %9, label %11, !dbg !257
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %5
// CHECK:STDOUT:   %payload2 = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !257
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw [4 x i8], ptr %payload2, i32 0, i32 0, !dbg !257
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw { i32 }, ptr %Failure, i32 0, i32 0, !dbg !257
// CHECK:STDOUT:   %10 = load i32, ptr %tuple.elem3, align 4, !dbg !257
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.e1061524bf6d3ff6(ptr %return, i32 %10), !dbg !260
// CHECK:STDOUT:   ret void, !dbg !261
// CHECK:STDOUT:
// CHECK:STDOUT: 11:                                               ; preds = %5
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.e1061524bf6d3ff6"(ptr %return, ptr %self), !dbg !263
// CHECK:STDOUT:   ret void, !dbg !264
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.e1061524bf6d3ff6"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %b) #0 !dbg !266 {
// CHECK:STDOUT:   call void @_CFailure.Result.Core.e1061524bf6d3ff6(ptr %return, i32 %b), !dbg !272
// CHECK:STDOUT:   ret void, !dbg !273
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.8ad33909635a521f(ptr %t) #0 !dbg !275 {
// CHECK:STDOUT:   call void @"_COp.794b50e3f3c1fd8d:core.SubobjectDestroy.Core"(ptr %t), !dbg !279
// CHECK:STDOUT:   ret void, !dbg !280
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.44c951707f4314b3(ptr %t) #0 !dbg !282 {
// CHECK:STDOUT:   call void @"_COp.1fbfc262df7bd12c:core.SubobjectDestroy.Core"(ptr %t), !dbg !286
// CHECK:STDOUT:   ret void, !dbg !287
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.9045abb8230cbcdf(ptr %t) #0 !dbg !289 {
// CHECK:STDOUT:   ret void, !dbg !294
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !296 {
// CHECK:STDOUT:   ret void, !dbg !301
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.e0e95c1814d76524(ptr %t) #0 !dbg !303 {
// CHECK:STDOUT:   call void @"_COp.a9b66efa4cd82eee:core.SubobjectDestroy.Core"(ptr %t), !dbg !307
// CHECK:STDOUT:   ret void, !dbg !308
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.32da17a238977846(ptr %t) #0 !dbg !310 {
// CHECK:STDOUT:   ret void, !dbg !315
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.40b1a74dec175bed(ptr %t) #0 !dbg !317 {
// CHECK:STDOUT:   call void @"_COp.9f5025466bc0f284:core.SubobjectDestroy.Core"(ptr %t), !dbg !321
// CHECK:STDOUT:   ret void, !dbg !322
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.e1061524bf6d3ff6(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return) #0 !dbg !324 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !325
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !325
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !325
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.544.anon, i64 8, i1 false), !dbg !325
// CHECK:STDOUT:   store { {} } poison, ptr %Continue, align 1, !dbg !325
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { {} }, ptr %Continue, i32 0, i32 0, !dbg !326
// CHECK:STDOUT:   ret void, !dbg !325
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.e1061524bf6d3ff6(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !327 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !329
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !329
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw [4 x i8], ptr %payload, i32 0, i32 0, !dbg !329
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !329
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @ControlFlow.val.ea2.anon, i64 8, i1 false), !dbg !329
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Break, align 4, !dbg !329
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Break, i32 0, i32 0, !dbg !329
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !329
// CHECK:STDOUT:   ret void, !dbg !329
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSuccess.Result.Core.e1061524bf6d3ff6, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.8ad33909635a521f, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.44c951707f4314b3, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.32da17a238977846, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 0, 1, 3, 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!181}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 1, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{!8, !6}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = !{null, !8}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !35 = !{!8, !8}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !37 = !{null, !6}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !55 = !{null, !7}
// CHECK:STDOUT: !56 = !DISubroutineType(types: !55)
// CHECK:STDOUT: !88 = !DIFile(filename: "{{.*}}/prelude/types/result.carbon", directory: "")
// CHECK:STDOUT: !127 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !170 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !180 = !DIFile(filename: "unit.carbon", directory: "")
// CHECK:STDOUT: !181 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !180, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !182 = distinct !DISubprogram(name: "Check", linkageName: "_CCheck.Main", scope: null, file: !180, line: 3, type: !10, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !196)
// CHECK:STDOUT: !183 = !DILocalVariable(arg: 1, scope: !182, type: !6)
// CHECK:STDOUT: !187 = !DILocation(line: 4, column: 7, scope: !182)
// CHECK:STDOUT: !188 = !DILocation(line: 4, column: 6, scope: !182)
// CHECK:STDOUT: !189 = !DILocation(line: 4, column: 23, scope: !182)
// CHECK:STDOUT: !190 = !{!8}
// CHECK:STDOUT: !191 = !DISubroutineType(types: !190)
// CHECK:STDOUT: !192 = !DILocation(line: 4, column: 16, scope: !182)
// CHECK:STDOUT: !194 = !DILocation(line: 5, column: 10, scope: !182)
// CHECK:STDOUT: !195 = !DILocation(line: 5, column: 3, scope: !182)
// CHECK:STDOUT: !196 = !{!183}
// CHECK:STDOUT: !197 = distinct !DISubprogram(name: "Unit", linkageName: "_CUnit.Main", scope: null, file: !180, line: 8, type: !10, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !206)
// CHECK:STDOUT: !198 = !DILocalVariable(arg: 1, scope: !197, type: !6)
// CHECK:STDOUT: !203 = !DILocation(line: 9, column: 3, scope: !197)
// CHECK:STDOUT: !204 = !DILocation(line: 10, column: 10, scope: !197)
// CHECK:STDOUT: !205 = !DILocation(line: 10, column: 3, scope: !197)
// CHECK:STDOUT: !206 = !{!198}
// CHECK:STDOUT: !207 = distinct !DISubprogram(name: "Op", linkageName: "_COp.9fb0584d149a4ffd:core.SubobjectDestroy.Core", scope: null, file: !180, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !210)
// CHECK:STDOUT: !208 = !DILocalVariable(arg: 1, scope: !207, type: !8)
// CHECK:STDOUT: !209 = !DILocation(line: 9, column: 3, scope: !207)
// CHECK:STDOUT: !210 = !{!208}
// CHECK:STDOUT: !211 = distinct !DISubprogram(name: "Op", linkageName: "_COp.294984b7f996c3ff:core.SubobjectDestroy.Core", scope: null, file: !180, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !214)
// CHECK:STDOUT: !212 = !DILocalVariable(arg: 1, scope: !211, type: !8)
// CHECK:STDOUT: !213 = !DILocation(line: 9, column: 3, scope: !211)
// CHECK:STDOUT: !214 = !{!212}
// CHECK:STDOUT: !215 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a9b66efa4cd82eee:core.SubobjectDestroy.Core", scope: null, file: !180, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !218)
// CHECK:STDOUT: !216 = !DILocalVariable(arg: 1, scope: !215, type: !8)
// CHECK:STDOUT: !217 = !DILocation(line: 9, column: 3, scope: !215)
// CHECK:STDOUT: !218 = !{!216}
// CHECK:STDOUT: !219 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6e41e2f1b9d3e871:core.SubobjectDestroy.Core", scope: null, file: !180, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !222)
// CHECK:STDOUT: !220 = !DILocalVariable(arg: 1, scope: !219, type: !8)
// CHECK:STDOUT: !221 = !DILocation(line: 9, column: 3, scope: !219)
// CHECK:STDOUT: !222 = !{!220}
// CHECK:STDOUT: !223 = distinct !DISubprogram(name: "Op", linkageName: "_COp.794b50e3f3c1fd8d:core.SubobjectDestroy.Core", scope: null, file: !180, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !226)
// CHECK:STDOUT: !224 = !DILocalVariable(arg: 1, scope: !223, type: !8)
// CHECK:STDOUT: !225 = !DILocation(line: 9, column: 3, scope: !223)
// CHECK:STDOUT: !226 = !{!224}
// CHECK:STDOUT: !227 = distinct !DISubprogram(name: "Op", linkageName: "_COp.9f5025466bc0f284:core.SubobjectDestroy.Core", scope: null, file: !180, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !230)
// CHECK:STDOUT: !228 = !DILocalVariable(arg: 1, scope: !227, type: !8)
// CHECK:STDOUT: !229 = !DILocation(line: 9, column: 3, scope: !227)
// CHECK:STDOUT: !230 = !{!228}
// CHECK:STDOUT: !231 = distinct !DISubprogram(name: "Op", linkageName: "_COp.7a5000dea27e50ef:core.SubobjectDestroy.Core", scope: null, file: !180, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !234)
// CHECK:STDOUT: !232 = !DILocalVariable(arg: 1, scope: !231, type: !8)
// CHECK:STDOUT: !233 = !DILocation(line: 9, column: 3, scope: !231)
// CHECK:STDOUT: !234 = !{!232}
// CHECK:STDOUT: !235 = distinct !DISubprogram(name: "Op", linkageName: "_COp.1fbfc262df7bd12c:core.SubobjectDestroy.Core", scope: null, file: !180, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !238)
// CHECK:STDOUT: !236 = !DILocalVariable(arg: 1, scope: !235, type: !8)
// CHECK:STDOUT: !237 = !DILocation(line: 9, column: 3, scope: !235)
// CHECK:STDOUT: !238 = !{!236}
// CHECK:STDOUT: !239 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.Result.Core.e1061524bf6d3ff6", scope: null, file: !88, line: 28, type: !191, spFlags: DISPFlagDefinition, unit: !181)
// CHECK:STDOUT: !240 = !DILocation(line: 28, column: 1, scope: !239)
// CHECK:STDOUT: !241 = !DILocation(line: 29, column: 20, scope: !239)
// CHECK:STDOUT: !242 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.Result.Core.e1061524bf6d3ff6", scope: null, file: !88, line: 28, type: !10, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !245)
// CHECK:STDOUT: !243 = !DILocalVariable(arg: 1, scope: !242, type: !6)
// CHECK:STDOUT: !244 = !DILocation(line: 28, column: 1, scope: !242)
// CHECK:STDOUT: !245 = !{!243}
// CHECK:STDOUT: !246 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.e1061524bf6d3ff6", scope: null, file: !88, line: 42, type: !36, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !265)
// CHECK:STDOUT: !247 = !DILocalVariable(arg: 1, scope: !246, type: !8)
// CHECK:STDOUT: !252 = !DILocation(line: 44, column: 7, scope: !246)
// CHECK:STDOUT: !255 = !DILocation(line: 44, column: 39, scope: !246)
// CHECK:STDOUT: !256 = !DILocation(line: 44, column: 32, scope: !246)
// CHECK:STDOUT: !257 = !DILocation(line: 45, column: 7, scope: !246)
// CHECK:STDOUT: !260 = !DILocation(line: 45, column: 39, scope: !246)
// CHECK:STDOUT: !261 = !DILocation(line: 45, column: 32, scope: !246)
// CHECK:STDOUT: !263 = !DILocation(line: 49, column: 12, scope: !246)
// CHECK:STDOUT: !264 = !DILocation(line: 49, column: 5, scope: !246)
// CHECK:STDOUT: !265 = !{!247}
// CHECK:STDOUT: !266 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.e1061524bf6d3ff6", scope: null, file: !88, line: 51, type: !10, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !274)
// CHECK:STDOUT: !267 = !DILocalVariable(arg: 1, scope: !266, type: !6)
// CHECK:STDOUT: !272 = !DILocation(line: 51, column: 39, scope: !266)
// CHECK:STDOUT: !273 = !DILocation(line: 51, column: 32, scope: !266)
// CHECK:STDOUT: !274 = !{!267}
// CHECK:STDOUT: !275 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.8ad33909635a521f", scope: null, file: !127, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !281)
// CHECK:STDOUT: !276 = !DILocalVariable(arg: 1, scope: !275, type: !8)
// CHECK:STDOUT: !279 = !DILocation(line: 38, column: 5, scope: !275)
// CHECK:STDOUT: !280 = !DILocation(line: 36, column: 1, scope: !275)
// CHECK:STDOUT: !281 = !{!276}
// CHECK:STDOUT: !282 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.44c951707f4314b3", scope: null, file: !127, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !288)
// CHECK:STDOUT: !283 = !DILocalVariable(arg: 1, scope: !282, type: !8)
// CHECK:STDOUT: !286 = !DILocation(line: 38, column: 5, scope: !282)
// CHECK:STDOUT: !287 = !DILocation(line: 36, column: 1, scope: !282)
// CHECK:STDOUT: !288 = !{!283}
// CHECK:STDOUT: !289 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.9045abb8230cbcdf", scope: null, file: !127, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !295)
// CHECK:STDOUT: !290 = !DILocalVariable(arg: 1, scope: !289, type: !8)
// CHECK:STDOUT: !294 = !DILocation(line: 36, column: 1, scope: !289)
// CHECK:STDOUT: !295 = !{!290}
// CHECK:STDOUT: !296 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !127, line: 36, type: !38, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !302)
// CHECK:STDOUT: !297 = !DILocalVariable(arg: 1, scope: !296, type: !6)
// CHECK:STDOUT: !301 = !DILocation(line: 36, column: 1, scope: !296)
// CHECK:STDOUT: !302 = !{!297}
// CHECK:STDOUT: !303 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.e0e95c1814d76524", scope: null, file: !127, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !309)
// CHECK:STDOUT: !304 = !DILocalVariable(arg: 1, scope: !303, type: !8)
// CHECK:STDOUT: !307 = !DILocation(line: 38, column: 5, scope: !303)
// CHECK:STDOUT: !308 = !DILocation(line: 36, column: 1, scope: !303)
// CHECK:STDOUT: !309 = !{!304}
// CHECK:STDOUT: !310 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.32da17a238977846", scope: null, file: !127, line: 36, type: !56, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !316)
// CHECK:STDOUT: !311 = !DILocalVariable(arg: 1, scope: !310, type: !7)
// CHECK:STDOUT: !315 = !DILocation(line: 36, column: 1, scope: !310)
// CHECK:STDOUT: !316 = !{!311}
// CHECK:STDOUT: !317 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.40b1a74dec175bed", scope: null, file: !127, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !323)
// CHECK:STDOUT: !318 = !DILocalVariable(arg: 1, scope: !317, type: !8)
// CHECK:STDOUT: !321 = !DILocation(line: 38, column: 5, scope: !317)
// CHECK:STDOUT: !322 = !DILocation(line: 36, column: 1, scope: !317)
// CHECK:STDOUT: !323 = !{!318}
// CHECK:STDOUT: !324 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.e1061524bf6d3ff6", scope: null, file: !170, line: 21, type: !191, spFlags: DISPFlagDefinition, unit: !181)
// CHECK:STDOUT: !325 = !DILocation(line: 21, column: 1, scope: !324)
// CHECK:STDOUT: !326 = !DILocation(line: 22, column: 21, scope: !324)
// CHECK:STDOUT: !327 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.e1061524bf6d3ff6", scope: null, file: !170, line: 21, type: !10, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !330)
// CHECK:STDOUT: !328 = !DILocalVariable(arg: 1, scope: !327, type: !6)
// CHECK:STDOUT: !329 = !DILocation(line: 21, column: 1, scope: !327)
// CHECK:STDOUT: !330 = !{!328}
// CHECK:STDOUT:
