// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/exceptions/catching_thunk.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/exceptions/catching_thunk.carbon

// The catching thunk, lowered (docs/design/error_handling.md, "Catching
// imports"; fork/eh/plan.md §4.B): inside the still-`noexcept` thunk the
// callee is `invoke`d with a `landingpad ... catch ptr null` handler that
// stores `__cxa_current_primary_exception()` through the error out-pointer and
// returns the discriminant 1, while the success path stores the return value
// through the return out-pointer and returns 0; the Carbon caller compares
// the discriminant with 0 (`icmp`/`br`) and constructs the `Success` or `Failure`
// alternative of `Core.Result(i32, Cpp.Exception)` in each block into ONE
// shared `alloca` (no `phi`: both blocks store into the same slot, and the
// convergence block reads it). `G` is the
// `void` callee shape: no return out-pointer. `M` is the member-callee shape:
// the catching thunk takes the object (`const C&` / `C&`) as its first
// parameter and calls the method on it inside the `try`.

// --- catching_thunk.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
int may_throw_int();
void may_throw();
struct C {
  int get() const;
  int mutate();
};
''';

fn F() -> Core.Result(i32, Cpp.Exception) {
  return Core.Result(i32, Cpp.Exception).Success(Cpp.may_throw_int()?);
}

fn G() -> Core.Result((), Cpp.Exception) {
  Cpp.may_throw()?;
  return Core.Result((), Cpp.Exception).Success(());
}

fn M(c: Cpp.C, p: Cpp.C*) -> Core.Result(i32, Cpp.Exception) {
  var a: i32 = c.get()?;
  var b: i32 = p->mutate()?;
  return Core.Result(i32, Cpp.Exception).Success(a + b);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'catching_thunk.carbon'
// CHECK:STDOUT: source_filename = "catching_thunk.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @Result.val.917.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> zeroinitializer
// CHECK:STDOUT: @Result.val.6fa.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [8 x i8] zeroinitializer }>
// CHECK:STDOUT: @Result.val.fd3.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> zeroinitializer
// CHECK:STDOUT: @Result.val.acc.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [8 x i8] zeroinitializer }>
// CHECK:STDOUT: @ControlFlow.val.3af.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.914.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [8 x i8] zeroinitializer }>
// CHECK:STDOUT: @ControlFlow.val.e15.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> zeroinitializer
// CHECK:STDOUT: @ControlFlow.val.6a2.anon = internal constant <{ <{ i1, [7 x i8] }>, [8 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [8 x i8] zeroinitializer }>
// CHECK:STDOUT: @.str = private unnamed_addr constant [80 x i8] c"carbon: C++ exception escaped into Carbon through `may_throw_int`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.1 = private unnamed_addr constant [76 x i8] c"carbon: C++ exception escaped into Carbon through `may_throw`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.2 = private unnamed_addr constant [73 x i8] c"carbon: C++ exception escaped into Carbon through `C::get`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.3 = private unnamed_addr constant [76 x i8] c"carbon: C++ exception escaped into Carbon through `C::mutate`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CF.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return) #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_68.1.temp = alloca i32, align 4, !dbg !28
// CHECK:STDOUT:   %.loc16_68.2.temp = alloca ptr, align 8, !dbg !28
// CHECK:STDOUT:   %.loc16_68.9.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !28
// CHECK:STDOUT:   %.loc16_69.1.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !28
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_68.1.temp), !dbg !28
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_68.2.temp), !dbg !28
// CHECK:STDOUT:   %may_throw_int__carbon_catching_thunk.call = call i32 @_Z13may_throw_intv.carbon_thunk_catch.(ptr %.loc16_68.1.temp, ptr %.loc16_68.2.temp), !dbg !28
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call = icmp eq i32 %may_throw_int__carbon_catching_thunk.call, 0, !dbg !28
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_68.9.temp), !dbg !28
// CHECK:STDOUT:   br i1 %Int.as.EqWith.impl.Equal.call, label %.loc16_68.1, label %.loc16_68.2, !dbg !28
// CHECK:STDOUT:
// CHECK:STDOUT: .loc16_68.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc16_68.10 = load i32, ptr %.loc16_68.1.temp, align 4, !dbg !28
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.2f5f6ffb74f6c037(ptr %.loc16_68.9.temp, i32 %.loc16_68.10), !dbg !28
// CHECK:STDOUT:   br label %.loc16_68.3, !dbg !28
// CHECK:STDOUT:
// CHECK:STDOUT: .loc16_68.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc16_68.13 = load ptr, ptr %.loc16_68.2.temp, align 8, !dbg !28
// CHECK:STDOUT:   call void @_CFailure.Result.Core.2f5f6ffb74f6c037(ptr %.loc16_68.9.temp, ptr %.loc16_68.13), !dbg !28
// CHECK:STDOUT:   br label %.loc16_68.3, !dbg !28
// CHECK:STDOUT:
// CHECK:STDOUT: .loc16_68.3:                                      ; preds = %.loc16_68.2, %.loc16_68.1
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_69.1.temp), !dbg !28
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037"(ptr %.loc16_69.1.temp, ptr %.loc16_68.9.temp), !dbg !28
// CHECK:STDOUT:   %.loc16_69.5.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %.loc16_69.1.temp, i32 0, i32 0, !dbg !28
// CHECK:STDOUT:   %.loc16_69.6 = load i8, ptr %.loc16_69.5.discriminant, align 1, !dbg !28
// CHECK:STDOUT:   %.loc16_69.61 = trunc i8 %.loc16_69.6 to i1, !dbg !28
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc16_69.61, !dbg !28
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc16_69.1, label %.loc16_69.2, !dbg !28
// CHECK:STDOUT:
// CHECK:STDOUT: .loc16_69.1:                                      ; preds = %.loc16_68.3
// CHECK:STDOUT:   %.loc16_69.9.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %.loc16_69.1.temp, i32 0, i32 1, !dbg !28
// CHECK:STDOUT:   %.loc16_69.10.Break = getelementptr inbounds nuw [8 x i8], ptr %.loc16_69.9.payload, i32 0, i32 0, !dbg !28
// CHECK:STDOUT:   %tuple.elem0.loc16_69.1.tuple.elem = getelementptr inbounds nuw { ptr }, ptr %.loc16_69.10.Break, i32 0, i32 0, !dbg !28
// CHECK:STDOUT:   %.loc16_69.11 = load ptr, ptr %tuple.elem0.loc16_69.1.tuple.elem, align 8, !dbg !28
// CHECK:STDOUT:   call void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037"(ptr %return, ptr %.loc16_69.11), !dbg !28
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f206c339b7f3341b(ptr %.loc16_69.1.temp), !dbg !28
// CHECK:STDOUT:   ret void, !dbg !28
// CHECK:STDOUT:
// CHECK:STDOUT: .loc16_69.2:                                      ; preds = %.loc16_68.3
// CHECK:STDOUT:   %.loc16_69.15.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %.loc16_69.1.temp, i32 0, i32 1, !dbg !28
// CHECK:STDOUT:   %.loc16_69.16.Continue = getelementptr inbounds nuw [8 x i8], ptr %.loc16_69.15.payload, i32 0, i32 0, !dbg !28
// CHECK:STDOUT:   %tuple.elem0.loc16_69.2.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc16_69.16.Continue, i32 0, i32 0, !dbg !28
// CHECK:STDOUT:   %.loc16_69.17 = load i32, ptr %tuple.elem0.loc16_69.2.tuple.elem, align 4, !dbg !28
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.2f5f6ffb74f6c037(ptr %return, i32 %.loc16_69.17), !dbg !33
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f206c339b7f3341b(ptr %.loc16_69.1.temp), !dbg !28
// CHECK:STDOUT:   ret void, !dbg !34
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_Z13may_throw_intv.carbon_thunk.() #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   %call = invoke noundef i32 @_Z13may_throw_intv()
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %0 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %1 = extractvalue { ptr, i32 } %0, 0
// CHECK:STDOUT:   store ptr %1, ptr %exn.slot, align 8
// CHECK:STDOUT:   %2 = extractvalue { ptr, i32 } %0, 1
// CHECK:STDOUT:   store i32 %2, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %3 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 79) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %4 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %5 = extractvalue { ptr, i32 } %4, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %5) #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_Z13may_throw_intv.carbon_thunk_catch.(ptr noundef %return, ptr noundef %error) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %error.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !253
// CHECK:STDOUT:   store ptr %error, ptr %error.addr, align 8, !tbaa !255
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !253
// CHECK:STDOUT:   %call = invoke noundef i32 @_Z13may_throw_intv()
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   store i32 %call, ptr %0, align 4, !tbaa !256
// CHECK:STDOUT:   store i32 0, ptr %retval, align 4
// CHECK:STDOUT:   br label %return3
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %1 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %2 = extractvalue { ptr, i32 } %1, 0
// CHECK:STDOUT:   store ptr %2, ptr %exn.slot, align 8
// CHECK:STDOUT:   %3 = extractvalue { ptr, i32 } %1, 1
// CHECK:STDOUT:   store i32 %3, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %4 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call ptr @__cxa_current_primary_exception() #0
// CHECK:STDOUT:   %5 = load ptr, ptr %error.addr, align 8, !tbaa !255
// CHECK:STDOUT:   store ptr %call1, ptr %5, align 8, !tbaa !257
// CHECK:STDOUT:   store i32 1, ptr %retval, align 4
// CHECK:STDOUT:   invoke void @__cxa_end_catch()
// CHECK:STDOUT:           to label %invoke.cont2 unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont2:                                     ; preds = %catch
// CHECK:STDOUT:   br label %return3
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: return3:                                          ; preds = %invoke.cont2, %invoke.cont
// CHECK:STDOUT:   %6 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %6
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %7 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %8 = extractvalue { ptr, i32 } %7, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %8) #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.294984b7f996c3ff:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !35 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !37
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !37
// CHECK:STDOUT:   ret void, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.b42e053a7828cd54:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !41 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { ptr }, ptr %self, i32 0, i32 0, !dbg !43
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c391f69986bb3473(ptr %tuple.elem0.tuple.elem), !dbg !43
// CHECK:STDOUT:   ret void, !dbg !43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.3ddc8d9d71cdbee4:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !45 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !47
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f0d64e57e7169316:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !49 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_69.1.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 1, !dbg !51
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.101bf57f2b0fdd88(ptr %.loc16_69.1.payload), !dbg !51
// CHECK:STDOUT:   %.loc16_69.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 0, !dbg !51
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc16_69.4.discriminant), !dbg !51
// CHECK:STDOUT:   ret void, !dbg !51
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.9bebfbe9638ca173:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !55 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !57
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CG.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return) #0 !dbg !59 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_17.1.temp = alloca ptr, align 8, !dbg !62
// CHECK:STDOUT:   %.loc20_17.8.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !62
// CHECK:STDOUT:   %.loc20_18.1.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !62
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_17.1.temp), !dbg !62
// CHECK:STDOUT:   %may_throw__carbon_catching_thunk.call = call i32 @_Z9may_throwv.carbon_thunk_catch.(ptr %.loc20_17.1.temp), !dbg !62
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call = icmp eq i32 %may_throw__carbon_catching_thunk.call, 0, !dbg !62
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_17.8.temp), !dbg !62
// CHECK:STDOUT:   br i1 %Int.as.EqWith.impl.Equal.call, label %.loc20_17.1, label %.loc20_17.2, !dbg !62
// CHECK:STDOUT:
// CHECK:STDOUT: .loc20_17.1:                                      ; preds = %entry
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.ee51b1618614817f(ptr %.loc20_17.8.temp), !dbg !62
// CHECK:STDOUT:   br label %.loc20_17.3, !dbg !62
// CHECK:STDOUT:
// CHECK:STDOUT: .loc20_17.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc20_17.11 = load ptr, ptr %.loc20_17.1.temp, align 8, !dbg !62
// CHECK:STDOUT:   call void @_CFailure.Result.Core.ee51b1618614817f(ptr %.loc20_17.8.temp, ptr %.loc20_17.11), !dbg !62
// CHECK:STDOUT:   br label %.loc20_17.3, !dbg !62
// CHECK:STDOUT:
// CHECK:STDOUT: .loc20_17.3:                                      ; preds = %.loc20_17.2, %.loc20_17.1
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_18.1.temp), !dbg !62
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.ee51b1618614817f"(ptr %.loc20_18.1.temp, ptr %.loc20_17.8.temp), !dbg !62
// CHECK:STDOUT:   %.loc20_18.5.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %.loc20_18.1.temp, i32 0, i32 0, !dbg !62
// CHECK:STDOUT:   %.loc20_18.6 = load i8, ptr %.loc20_18.5.discriminant, align 1, !dbg !62
// CHECK:STDOUT:   %.loc20_18.61 = trunc i8 %.loc20_18.6 to i1, !dbg !62
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc20_18.61, !dbg !62
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc20_18.1, label %.loc20_18.2, !dbg !62
// CHECK:STDOUT:
// CHECK:STDOUT: .loc20_18.1:                                      ; preds = %.loc20_17.3
// CHECK:STDOUT:   %.loc20_18.9.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %.loc20_18.1.temp, i32 0, i32 1, !dbg !62
// CHECK:STDOUT:   %.loc20_18.10.Break = getelementptr inbounds nuw [8 x i8], ptr %.loc20_18.9.payload, i32 0, i32 0, !dbg !62
// CHECK:STDOUT:   %tuple.elem0.loc20_18.1.tuple.elem = getelementptr inbounds nuw { ptr }, ptr %.loc20_18.10.Break, i32 0, i32 0, !dbg !62
// CHECK:STDOUT:   %.loc20_18.11 = load ptr, ptr %tuple.elem0.loc20_18.1.tuple.elem, align 8, !dbg !62
// CHECK:STDOUT:   call void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.ee51b1618614817f"(ptr %return, ptr %.loc20_18.11), !dbg !62
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2e0d9f3173cd6702(ptr %.loc20_18.1.temp), !dbg !62
// CHECK:STDOUT:   ret void, !dbg !62
// CHECK:STDOUT:
// CHECK:STDOUT: .loc20_18.2:                                      ; preds = %.loc20_17.3
// CHECK:STDOUT:   %.loc20_18.15.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %.loc20_18.1.temp, i32 0, i32 1, !dbg !62
// CHECK:STDOUT:   %.loc20_18.16.Continue = getelementptr inbounds nuw [8 x i8], ptr %.loc20_18.15.payload, i32 0, i32 0, !dbg !62
// CHECK:STDOUT:   %tuple.elem0.loc20_18.2.tuple.elem = getelementptr inbounds nuw { {} }, ptr %.loc20_18.16.Continue, i32 0, i32 0, !dbg !62
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2e0d9f3173cd6702(ptr %.loc20_18.1.temp), !dbg !62
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.ee51b1618614817f(ptr %return), !dbg !63
// CHECK:STDOUT:   ret void, !dbg !64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z9may_throwv.carbon_thunk.() #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   invoke void @_Z9may_throwv()
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   br label %try.cont
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %0 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %1 = extractvalue { ptr, i32 } %0, 0
// CHECK:STDOUT:   store ptr %1, ptr %exn.slot, align 8
// CHECK:STDOUT:   %2 = extractvalue { ptr, i32 } %0, 1
// CHECK:STDOUT:   store i32 %2, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %3 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.1, i64 noundef 75) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %4 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %5 = extractvalue { ptr, i32 } %4, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %5) #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_Z9may_throwv.carbon_thunk_catch.(ptr noundef %error) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %error.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %error, ptr %error.addr, align 8, !tbaa !255
// CHECK:STDOUT:   invoke void @_Z9may_throwv()
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   store i32 0, ptr %retval, align 4
// CHECK:STDOUT:   br label %return
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %0 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %1 = extractvalue { ptr, i32 } %0, 0
// CHECK:STDOUT:   store ptr %1, ptr %exn.slot, align 8
// CHECK:STDOUT:   %2 = extractvalue { ptr, i32 } %0, 1
// CHECK:STDOUT:   store i32 %2, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %3 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call = call ptr @__cxa_current_primary_exception() #0
// CHECK:STDOUT:   %4 = load ptr, ptr %error.addr, align 8, !tbaa !255
// CHECK:STDOUT:   store ptr %call, ptr %4, align 8, !tbaa !257
// CHECK:STDOUT:   store i32 1, ptr %retval, align 4
// CHECK:STDOUT:   invoke void @__cxa_end_catch()
// CHECK:STDOUT:           to label %invoke.cont1 unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont1:                                     ; preds = %catch
// CHECK:STDOUT:   br label %return
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: return:                                           ; preds = %invoke.cont1, %invoke.cont
// CHECK:STDOUT:   %5 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %5
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %6 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %7 = extractvalue { ptr, i32 } %6, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %7) #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.9fb0584d149a4ffd:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !65 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { {} }, ptr %self, i32 0, i32 0, !dbg !67
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9045abb8230cbcdf(ptr %tuple.elem0.tuple.elem), !dbg !67
// CHECK:STDOUT:   ret void, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.53b43632e8dfcd8c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !69 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !71
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.1fea4939b5feaadc:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !73 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_18.1.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 1, !dbg !75
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.05976bf358f2c15d(ptr %.loc20_18.1.payload), !dbg !75
// CHECK:STDOUT:   %.loc20_18.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 0, !dbg !75
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc20_18.4.discriminant), !dbg !75
// CHECK:STDOUT:   ret void, !dbg !75
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.8d5aaad467ee1ee2:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !77 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !79
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CM.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %c, ptr %p) #0 !dbg !81 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.var = alloca i32, align 4, !dbg !88
// CHECK:STDOUT:   %.loc25_22.1.temp = alloca i32, align 4, !dbg !89
// CHECK:STDOUT:   %.loc25_22.2.temp = alloca ptr, align 8, !dbg !89
// CHECK:STDOUT:   %.loc25_22.9.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !89
// CHECK:STDOUT:   %.loc25_23.1.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !89
// CHECK:STDOUT:   %b.var = alloca i32, align 4, !dbg !91
// CHECK:STDOUT:   %.loc26_26.1.temp = alloca i32, align 4, !dbg !92
// CHECK:STDOUT:   %.loc26_26.2.temp = alloca ptr, align 8, !dbg !92
// CHECK:STDOUT:   %.loc26_26.9.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !92
// CHECK:STDOUT:   %.loc26_27.1.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !92
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %a.var), !dbg !88
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc25_22.1.temp), !dbg !89
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc25_22.2.temp), !dbg !89
// CHECK:STDOUT:   %get__carbon_catching_thunk.call = call i32 @_ZNK1C3getEv.carbon_thunk_catch._(ptr %c, ptr %.loc25_22.1.temp, ptr %.loc25_22.2.temp), !dbg !89
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call.loc25 = icmp eq i32 %get__carbon_catching_thunk.call, 0, !dbg !89
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc25_22.9.temp), !dbg !89
// CHECK:STDOUT:   br i1 %Int.as.EqWith.impl.Equal.call.loc25, label %.loc25_22.1, label %.loc25_22.2, !dbg !89
// CHECK:STDOUT:
// CHECK:STDOUT: .loc25_22.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc25_22.10 = load i32, ptr %.loc25_22.1.temp, align 4, !dbg !89
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.2f5f6ffb74f6c037(ptr %.loc25_22.9.temp, i32 %.loc25_22.10), !dbg !89
// CHECK:STDOUT:   br label %.loc25_22.3, !dbg !89
// CHECK:STDOUT:
// CHECK:STDOUT: .loc25_22.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc25_22.13 = load ptr, ptr %.loc25_22.2.temp, align 8, !dbg !89
// CHECK:STDOUT:   call void @_CFailure.Result.Core.2f5f6ffb74f6c037(ptr %.loc25_22.9.temp, ptr %.loc25_22.13), !dbg !89
// CHECK:STDOUT:   br label %.loc25_22.3, !dbg !89
// CHECK:STDOUT:
// CHECK:STDOUT: .loc25_22.3:                                      ; preds = %.loc25_22.2, %.loc25_22.1
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc25_23.1.temp), !dbg !89
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037"(ptr %.loc25_23.1.temp, ptr %.loc25_22.9.temp), !dbg !89
// CHECK:STDOUT:   %.loc25_23.5.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %.loc25_23.1.temp, i32 0, i32 0, !dbg !89
// CHECK:STDOUT:   %.loc25_23.6 = load i8, ptr %.loc25_23.5.discriminant, align 1, !dbg !89
// CHECK:STDOUT:   %.loc25_23.61 = trunc i8 %.loc25_23.6 to i1, !dbg !89
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc25 = icmp eq i1 true, %.loc25_23.61, !dbg !89
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc25, label %.loc25_23.1, label %.loc25_23.2, !dbg !89
// CHECK:STDOUT:
// CHECK:STDOUT: .loc25_23.1:                                      ; preds = %.loc25_22.3
// CHECK:STDOUT:   %.loc25_23.9.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %.loc25_23.1.temp, i32 0, i32 1, !dbg !89
// CHECK:STDOUT:   %.loc25_23.10.Break = getelementptr inbounds nuw [8 x i8], ptr %.loc25_23.9.payload, i32 0, i32 0, !dbg !89
// CHECK:STDOUT:   %tuple.elem0.loc25_23.1.tuple.elem = getelementptr inbounds nuw { ptr }, ptr %.loc25_23.10.Break, i32 0, i32 0, !dbg !89
// CHECK:STDOUT:   %.loc25_23.11 = load ptr, ptr %tuple.elem0.loc25_23.1.tuple.elem, align 8, !dbg !89
// CHECK:STDOUT:   call void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037"(ptr %return, ptr %.loc25_23.11), !dbg !89
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f206c339b7f3341b(ptr %.loc25_23.1.temp), !dbg !89
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %a.var), !dbg !88
// CHECK:STDOUT:   ret void, !dbg !89
// CHECK:STDOUT:
// CHECK:STDOUT: .loc25_23.2:                                      ; preds = %.loc25_22.3
// CHECK:STDOUT:   %.loc25_23.15.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %.loc25_23.1.temp, i32 0, i32 1, !dbg !89
// CHECK:STDOUT:   %.loc25_23.16.Continue = getelementptr inbounds nuw [8 x i8], ptr %.loc25_23.15.payload, i32 0, i32 0, !dbg !89
// CHECK:STDOUT:   %tuple.elem0.loc25_23.2.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc25_23.16.Continue, i32 0, i32 0, !dbg !89
// CHECK:STDOUT:   %.loc25_23.17 = load i32, ptr %tuple.elem0.loc25_23.2.tuple.elem, align 4, !dbg !89
// CHECK:STDOUT:   store i32 %.loc25_23.17, ptr %a.var, align 4, !dbg !88
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !91
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc26_26.1.temp), !dbg !92
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc26_26.2.temp), !dbg !92
// CHECK:STDOUT:   %mutate__carbon_catching_thunk.call = call i32 @_ZN1C6mutateEv.carbon_thunk_catch.r(ptr %p, ptr %.loc26_26.1.temp, ptr %.loc26_26.2.temp), !dbg !92
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call.loc26 = icmp eq i32 %mutate__carbon_catching_thunk.call, 0, !dbg !92
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc26_26.9.temp), !dbg !92
// CHECK:STDOUT:   br i1 %Int.as.EqWith.impl.Equal.call.loc26, label %.loc26_26.1, label %.loc26_26.2, !dbg !92
// CHECK:STDOUT:
// CHECK:STDOUT: .loc26_26.1:                                      ; preds = %.loc25_23.2
// CHECK:STDOUT:   %.loc26_26.10 = load i32, ptr %.loc26_26.1.temp, align 4, !dbg !92
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.2f5f6ffb74f6c037(ptr %.loc26_26.9.temp, i32 %.loc26_26.10), !dbg !92
// CHECK:STDOUT:   br label %.loc26_26.3, !dbg !92
// CHECK:STDOUT:
// CHECK:STDOUT: .loc26_26.2:                                      ; preds = %.loc25_23.2
// CHECK:STDOUT:   %.loc26_26.13 = load ptr, ptr %.loc26_26.2.temp, align 8, !dbg !92
// CHECK:STDOUT:   call void @_CFailure.Result.Core.2f5f6ffb74f6c037(ptr %.loc26_26.9.temp, ptr %.loc26_26.13), !dbg !92
// CHECK:STDOUT:   br label %.loc26_26.3, !dbg !92
// CHECK:STDOUT:
// CHECK:STDOUT: .loc26_26.3:                                      ; preds = %.loc26_26.2, %.loc26_26.1
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc26_27.1.temp), !dbg !92
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037"(ptr %.loc26_27.1.temp, ptr %.loc26_26.9.temp), !dbg !92
// CHECK:STDOUT:   %.loc26_27.5.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %.loc26_27.1.temp, i32 0, i32 0, !dbg !92
// CHECK:STDOUT:   %.loc26_27.6 = load i8, ptr %.loc26_27.5.discriminant, align 1, !dbg !92
// CHECK:STDOUT:   %.loc26_27.62 = trunc i8 %.loc26_27.6 to i1, !dbg !92
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc26 = icmp eq i1 true, %.loc26_27.62, !dbg !92
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc26, label %.loc26_27.1, label %.loc26_27.2, !dbg !92
// CHECK:STDOUT:
// CHECK:STDOUT: .loc26_27.1:                                      ; preds = %.loc26_26.3
// CHECK:STDOUT:   %.loc26_27.9.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %.loc26_27.1.temp, i32 0, i32 1, !dbg !92
// CHECK:STDOUT:   %.loc26_27.10.Break = getelementptr inbounds nuw [8 x i8], ptr %.loc26_27.9.payload, i32 0, i32 0, !dbg !92
// CHECK:STDOUT:   %tuple.elem0.loc26_27.1.tuple.elem = getelementptr inbounds nuw { ptr }, ptr %.loc26_27.10.Break, i32 0, i32 0, !dbg !92
// CHECK:STDOUT:   %.loc26_27.11 = load ptr, ptr %tuple.elem0.loc26_27.1.tuple.elem, align 8, !dbg !92
// CHECK:STDOUT:   call void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037"(ptr %return, ptr %.loc26_27.11), !dbg !92
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f206c339b7f3341b(ptr %.loc26_27.1.temp), !dbg !92
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %b.var), !dbg !91
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f206c339b7f3341b(ptr %.loc25_23.1.temp), !dbg !89
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %a.var), !dbg !88
// CHECK:STDOUT:   ret void, !dbg !92
// CHECK:STDOUT:
// CHECK:STDOUT: .loc26_27.2:                                      ; preds = %.loc26_26.3
// CHECK:STDOUT:   %.loc26_27.15.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %.loc26_27.1.temp, i32 0, i32 1, !dbg !92
// CHECK:STDOUT:   %.loc26_27.16.Continue = getelementptr inbounds nuw [8 x i8], ptr %.loc26_27.15.payload, i32 0, i32 0, !dbg !92
// CHECK:STDOUT:   %tuple.elem0.loc26_27.2.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc26_27.16.Continue, i32 0, i32 0, !dbg !92
// CHECK:STDOUT:   %.loc26_27.17 = load i32, ptr %tuple.elem0.loc26_27.2.tuple.elem, align 4, !dbg !92
// CHECK:STDOUT:   store i32 %.loc26_27.17, ptr %b.var, align 4, !dbg !91
// CHECK:STDOUT:   %.loc27_50 = load i32, ptr %a.var, align 4, !dbg !94
// CHECK:STDOUT:   %.loc27_54 = load i32, ptr %b.var, align 4, !dbg !95
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc27_50, %.loc27_54, !dbg !94
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.2f5f6ffb74f6c037(ptr %return, i32 %Int.as.AddWith.impl.Op.call), !dbg !96
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f206c339b7f3341b(ptr %.loc26_27.1.temp), !dbg !92
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %b.var), !dbg !91
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f206c339b7f3341b(ptr %.loc25_23.1.temp), !dbg !89
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %a.var), !dbg !88
// CHECK:STDOUT:   ret void, !dbg !97
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK1C3getEv.carbon_thunk._(ptr noundef nonnull align 1 dereferenceable(1) %this) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !259
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !259, !nonnull !261
// CHECK:STDOUT:   %call = invoke noundef i32 @_ZNK1C3getEv(ptr noundef nonnull align 1 dereferenceable(1) %0)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %1 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %2 = extractvalue { ptr, i32 } %1, 0
// CHECK:STDOUT:   store ptr %2, ptr %exn.slot, align 8
// CHECK:STDOUT:   %3 = extractvalue { ptr, i32 } %1, 1
// CHECK:STDOUT:   store i32 %3, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %4 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.2, i64 noundef 72) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %5 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %6 = extractvalue { ptr, i32 } %5, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %6) #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK1C3getEv.carbon_thunk_catch._(ptr noundef nonnull align 1 dereferenceable(1) %this, ptr noundef %return, ptr noundef %error) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %error.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !259
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !253
// CHECK:STDOUT:   store ptr %error, ptr %error.addr, align 8, !tbaa !255
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !253
// CHECK:STDOUT:   %1 = load ptr, ptr %this.addr, align 8, !tbaa !259, !nonnull !261
// CHECK:STDOUT:   %call = invoke noundef i32 @_ZNK1C3getEv(ptr noundef nonnull align 1 dereferenceable(1) %1)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   store i32 %call, ptr %0, align 4, !tbaa !256
// CHECK:STDOUT:   store i32 0, ptr %retval, align 4
// CHECK:STDOUT:   br label %return3
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %2 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %3 = extractvalue { ptr, i32 } %2, 0
// CHECK:STDOUT:   store ptr %3, ptr %exn.slot, align 8
// CHECK:STDOUT:   %4 = extractvalue { ptr, i32 } %2, 1
// CHECK:STDOUT:   store i32 %4, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %5 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call ptr @__cxa_current_primary_exception() #0
// CHECK:STDOUT:   %6 = load ptr, ptr %error.addr, align 8, !tbaa !255
// CHECK:STDOUT:   store ptr %call1, ptr %6, align 8, !tbaa !257
// CHECK:STDOUT:   store i32 1, ptr %retval, align 4
// CHECK:STDOUT:   invoke void @__cxa_end_catch()
// CHECK:STDOUT:           to label %invoke.cont2 unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont2:                                     ; preds = %catch
// CHECK:STDOUT:   br label %return3
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: return3:                                          ; preds = %invoke.cont2, %invoke.cont
// CHECK:STDOUT:   %7 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %7
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %8 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %9 = extractvalue { ptr, i32 } %8, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %9) #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZN1C6mutateEv.carbon_thunk.r(ptr noundef nonnull align 1 dereferenceable(1) %this) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !259
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !259, !nonnull !261
// CHECK:STDOUT:   %call = invoke noundef i32 @_ZN1C6mutateEv(ptr noundef nonnull align 1 dereferenceable(1) %0)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %1 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %2 = extractvalue { ptr, i32 } %1, 0
// CHECK:STDOUT:   store ptr %2, ptr %exn.slot, align 8
// CHECK:STDOUT:   %3 = extractvalue { ptr, i32 } %1, 1
// CHECK:STDOUT:   store i32 %3, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %4 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.3, i64 noundef 75) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %5 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %6 = extractvalue { ptr, i32 } %5, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %6) #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZN1C6mutateEv.carbon_thunk_catch.r(ptr noundef nonnull align 1 dereferenceable(1) %this, ptr noundef %return, ptr noundef %error) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %error.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !259
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !253
// CHECK:STDOUT:   store ptr %error, ptr %error.addr, align 8, !tbaa !255
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !253
// CHECK:STDOUT:   %1 = load ptr, ptr %this.addr, align 8, !tbaa !259, !nonnull !261
// CHECK:STDOUT:   %call = invoke noundef i32 @_ZN1C6mutateEv(ptr noundef nonnull align 1 dereferenceable(1) %1)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   store i32 %call, ptr %0, align 4, !tbaa !256
// CHECK:STDOUT:   store i32 0, ptr %retval, align 4
// CHECK:STDOUT:   br label %return3
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %2 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %3 = extractvalue { ptr, i32 } %2, 0
// CHECK:STDOUT:   store ptr %3, ptr %exn.slot, align 8
// CHECK:STDOUT:   %4 = extractvalue { ptr, i32 } %2, 1
// CHECK:STDOUT:   store i32 %4, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %5 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call ptr @__cxa_current_primary_exception() #0
// CHECK:STDOUT:   %6 = load ptr, ptr %error.addr, align 8, !tbaa !255
// CHECK:STDOUT:   store ptr %call1, ptr %6, align 8, !tbaa !257
// CHECK:STDOUT:   store i32 1, ptr %retval, align 4
// CHECK:STDOUT:   invoke void @__cxa_end_catch()
// CHECK:STDOUT:           to label %invoke.cont2 unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont2:                                     ; preds = %catch
// CHECK:STDOUT:   br label %return3
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: return3:                                          ; preds = %invoke.cont2, %invoke.cont
// CHECK:STDOUT:   %7 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %7
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %8 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %9 = extractvalue { ptr, i32 } %8, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %9) #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.Result.Core.2f5f6ffb74f6c037(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %_) #0 !dbg !100 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 0, !dbg !102
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 1, !dbg !102
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw [8 x i8], ptr %payload, i32 0, i32 0, !dbg !102
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !103
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @Result.val.917.anon, i64 16, i1 false), !dbg !102
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Success, align 4, !dbg !102
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Success, i32 0, i32 0, !dbg !103
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !103
// CHECK:STDOUT:   ret void, !dbg !102
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.Result.Core.2f5f6ffb74f6c037(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %_) #0 !dbg !105 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 0, !dbg !107
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 1, !dbg !107
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw [8 x i8], ptr %payload, i32 0, i32 0, !dbg !107
// CHECK:STDOUT:   %tuple.init = insertvalue { ptr } poison, ptr %_, 0, !dbg !107
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @Result.val.6fa.anon, i64 16, i1 false), !dbg !107
// CHECK:STDOUT:   store { ptr } %tuple.init, ptr %Failure, align 8, !dbg !107
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { ptr }, ptr %Failure, i32 0, i32 0, !dbg !107
// CHECK:STDOUT:   store ptr %_, ptr %tuple.elem, align 8, !dbg !107
// CHECK:STDOUT:   ret void, !dbg !107
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037"(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %self) #0 !dbg !109 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 0, !dbg !115
// CHECK:STDOUT:   %1 = load i8, ptr %discriminant, align 1, !dbg !115
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !115
// CHECK:STDOUT:   %3 = icmp eq i1 false, %2, !dbg !115
// CHECK:STDOUT:   br i1 %3, label %4, label %6, !dbg !115
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 1, !dbg !115
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw [8 x i8], ptr %payload, i32 0, i32 0, !dbg !115
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Success, i32 0, i32 0, !dbg !115
// CHECK:STDOUT:   %5 = load i32, ptr %tuple.elem, align 4, !dbg !115
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.2f5f6ffb74f6c037(ptr %return, i32 %5), !dbg !118
// CHECK:STDOUT:   ret void, !dbg !119
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %0
// CHECK:STDOUT:   %discriminant1 = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 0, !dbg !120
// CHECK:STDOUT:   %7 = load i8, ptr %discriminant1, align 1, !dbg !120
// CHECK:STDOUT:   %8 = trunc i8 %7 to i1, !dbg !120
// CHECK:STDOUT:   %9 = icmp eq i1 true, %8, !dbg !120
// CHECK:STDOUT:   br i1 %9, label %10, label %12, !dbg !120
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %6
// CHECK:STDOUT:   %payload2 = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 1, !dbg !120
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw [8 x i8], ptr %payload2, i32 0, i32 0, !dbg !120
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw { ptr }, ptr %Failure, i32 0, i32 0, !dbg !120
// CHECK:STDOUT:   %11 = load ptr, ptr %tuple.elem3, align 8, !dbg !120
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.2f5f6ffb74f6c037(ptr %return, ptr %11), !dbg !123
// CHECK:STDOUT:   ret void, !dbg !124
// CHECK:STDOUT:
// CHECK:STDOUT: 12:                                               ; preds = %6
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037"(ptr %return, ptr %self), !dbg !126
// CHECK:STDOUT:   ret void, !dbg !127
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037"(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %b) #0 !dbg !129 {
// CHECK:STDOUT:   call void @_CFailure.Result.Core.2f5f6ffb74f6c037(ptr %return, ptr %b), !dbg !135
// CHECK:STDOUT:   ret void, !dbg !136
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f206c339b7f3341b(ptr %t) #0 !dbg !139 {
// CHECK:STDOUT:   call void @"_COp.9bebfbe9638ca173:core.SubobjectDestroy.Core"(ptr %t), !dbg !143
// CHECK:STDOUT:   ret void, !dbg !144
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !146 {
// CHECK:STDOUT:   ret void, !dbg !151
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.c391f69986bb3473(ptr %t) #0 !dbg !153 {
// CHECK:STDOUT:   ret void, !dbg !158
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.101bf57f2b0fdd88(ptr %t) #0 !dbg !160 {
// CHECK:STDOUT:   call void @"_COp.3ddc8d9d71cdbee4:core.SubobjectDestroy.Core"(ptr %t), !dbg !164
// CHECK:STDOUT:   ret void, !dbg !165
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.32da17a238977846(ptr %t) #0 !dbg !167 {
// CHECK:STDOUT:   ret void, !dbg !172
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.Result.Core.ee51b1618614817f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return) #0 !dbg !174 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 0, !dbg !175
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 1, !dbg !175
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw [8 x i8], ptr %payload, i32 0, i32 0, !dbg !175
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @Result.val.fd3.anon, i64 16, i1 false), !dbg !175
// CHECK:STDOUT:   store { {} } poison, ptr %Success, align 1, !dbg !175
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { {} }, ptr %Success, i32 0, i32 0, !dbg !176
// CHECK:STDOUT:   ret void, !dbg !175
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.Result.Core.ee51b1618614817f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %_) #0 !dbg !177 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 0, !dbg !179
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 1, !dbg !179
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw [8 x i8], ptr %payload, i32 0, i32 0, !dbg !179
// CHECK:STDOUT:   %tuple.init = insertvalue { ptr } poison, ptr %_, 0, !dbg !179
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @Result.val.acc.anon, i64 16, i1 false), !dbg !179
// CHECK:STDOUT:   store { ptr } %tuple.init, ptr %Failure, align 8, !dbg !179
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { ptr }, ptr %Failure, i32 0, i32 0, !dbg !179
// CHECK:STDOUT:   store ptr %_, ptr %tuple.elem, align 8, !dbg !179
// CHECK:STDOUT:   ret void, !dbg !179
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.ee51b1618614817f"(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %self) #0 !dbg !181 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 0, !dbg !187
// CHECK:STDOUT:   %1 = load i8, ptr %discriminant, align 1, !dbg !187
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !187
// CHECK:STDOUT:   %3 = icmp eq i1 false, %2, !dbg !187
// CHECK:STDOUT:   br i1 %3, label %4, label %5, !dbg !187
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 1, !dbg !187
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw [8 x i8], ptr %payload, i32 0, i32 0, !dbg !187
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { {} }, ptr %Success, i32 0, i32 0, !dbg !187
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.ee51b1618614817f(ptr %return), !dbg !190
// CHECK:STDOUT:   ret void, !dbg !191
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %0
// CHECK:STDOUT:   %discriminant1 = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 0, !dbg !192
// CHECK:STDOUT:   %6 = load i8, ptr %discriminant1, align 1, !dbg !192
// CHECK:STDOUT:   %7 = trunc i8 %6 to i1, !dbg !192
// CHECK:STDOUT:   %8 = icmp eq i1 true, %7, !dbg !192
// CHECK:STDOUT:   br i1 %8, label %9, label %11, !dbg !192
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %5
// CHECK:STDOUT:   %payload2 = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 1, !dbg !192
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw [8 x i8], ptr %payload2, i32 0, i32 0, !dbg !192
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw { ptr }, ptr %Failure, i32 0, i32 0, !dbg !192
// CHECK:STDOUT:   %10 = load ptr, ptr %tuple.elem3, align 8, !dbg !192
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.ee51b1618614817f(ptr %return, ptr %10), !dbg !195
// CHECK:STDOUT:   ret void, !dbg !196
// CHECK:STDOUT:
// CHECK:STDOUT: 11:                                               ; preds = %5
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.ee51b1618614817f"(ptr %return, ptr %self), !dbg !198
// CHECK:STDOUT:   ret void, !dbg !199
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.ee51b1618614817f"(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %b) #0 !dbg !201 {
// CHECK:STDOUT:   call void @_CFailure.Result.Core.ee51b1618614817f(ptr %return, ptr %b), !dbg !207
// CHECK:STDOUT:   ret void, !dbg !208
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.2e0d9f3173cd6702(ptr %t) #0 !dbg !210 {
// CHECK:STDOUT:   call void @"_COp.8d5aaad467ee1ee2:core.SubobjectDestroy.Core"(ptr %t), !dbg !214
// CHECK:STDOUT:   ret void, !dbg !215
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.9045abb8230cbcdf(ptr %t) #0 !dbg !217 {
// CHECK:STDOUT:   ret void, !dbg !222
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.05976bf358f2c15d(ptr %t) #0 !dbg !224 {
// CHECK:STDOUT:   call void @"_COp.53b43632e8dfcd8c:core.SubobjectDestroy.Core"(ptr %t), !dbg !228
// CHECK:STDOUT:   ret void, !dbg !229
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.2f5f6ffb74f6c037(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %_) #0 !dbg !232 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 0, !dbg !234
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 1, !dbg !234
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw [8 x i8], ptr %payload, i32 0, i32 0, !dbg !234
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !235
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @ControlFlow.val.3af.anon, i64 16, i1 false), !dbg !234
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Continue, align 4, !dbg !234
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { i32 }, ptr %Continue, i32 0, i32 0, !dbg !235
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !235
// CHECK:STDOUT:   ret void, !dbg !234
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.2f5f6ffb74f6c037(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %_) #0 !dbg !237 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 0, !dbg !239
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 1, !dbg !239
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw [8 x i8], ptr %payload, i32 0, i32 0, !dbg !239
// CHECK:STDOUT:   %tuple.init = insertvalue { ptr } poison, ptr %_, 0, !dbg !239
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @ControlFlow.val.914.anon, i64 16, i1 false), !dbg !239
// CHECK:STDOUT:   store { ptr } %tuple.init, ptr %Break, align 8, !dbg !239
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { ptr }, ptr %Break, i32 0, i32 0, !dbg !239
// CHECK:STDOUT:   store ptr %_, ptr %tuple.elem, align 8, !dbg !239
// CHECK:STDOUT:   ret void, !dbg !239
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.ee51b1618614817f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return) #0 !dbg !241 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 0, !dbg !242
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 1, !dbg !242
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw [8 x i8], ptr %payload, i32 0, i32 0, !dbg !242
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @ControlFlow.val.e15.anon, i64 16, i1 false), !dbg !242
// CHECK:STDOUT:   store { {} } poison, ptr %Continue, align 1, !dbg !242
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { {} }, ptr %Continue, i32 0, i32 0, !dbg !243
// CHECK:STDOUT:   ret void, !dbg !242
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.ee51b1618614817f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %_) #0 !dbg !244 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 0, !dbg !246
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 1, !dbg !246
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw [8 x i8], ptr %payload, i32 0, i32 0, !dbg !246
// CHECK:STDOUT:   %tuple.init = insertvalue { ptr } poison, ptr %_, 0, !dbg !246
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @ControlFlow.val.6a2.anon, i64 16, i1 false), !dbg !246
// CHECK:STDOUT:   store { ptr } %tuple.init, ptr %Break, align 8, !dbg !246
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw { ptr }, ptr %Break, i32 0, i32 0, !dbg !246
// CHECK:STDOUT:   store ptr %_, ptr %tuple.elem, align 8, !dbg !246
// CHECK:STDOUT:   ret void, !dbg !246
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare noundef i32 @_Z13may_throw_intv() #3
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @__gxx_personality_v0(...)
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @__cxa_begin_catch(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare noundef i64 @write(i32 noundef, ptr noundef, i64 noundef) #4
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @__cxa_rethrow()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noinline noreturn nounwind uwtable
// CHECK:STDOUT: define linkonce_odr hidden void @__clang_call_terminate(ptr noundef %0) #5 comdat {
// CHECK:STDOUT:   %2 = call ptr @__cxa_begin_catch(ptr %0) #0
// CHECK:STDOUT:   call void @_ZSt9terminatev() #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZSt9terminatev()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare ptr @__cxa_current_primary_exception() #4
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @__cxa_end_catch()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_Z9may_throwv() #3
// CHECK:STDOUT:
// CHECK:STDOUT: declare noundef i32 @_ZNK1C3getEv(ptr noundef nonnull align 1 dereferenceable(1)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: declare noundef i32 @_ZN1C6mutateEv(ptr noundef nonnull align 1 dereferenceable(1)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 16, 15, 14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSuccess.Result.Core.2f5f6ffb74f6c037, { 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CFailure.Result.Core.2f5f6ffb74f6c037, { 0, 3, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037", { 0, 3, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037", { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f206c339b7f3341b, { 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.32da17a238977846, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSuccess.Result.Core.ee51b1618614817f, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.2e0d9f3173cd6702, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 0, 1, 2, 3, 7, 6, 5, 4 }
// CHECK:STDOUT: uselistorder ptr @_Z13may_throw_intv, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__gxx_personality_v0, { 7, 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_begin_catch, { 7, 8, 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @write, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_rethrow, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__clang_call_terminate, { 7, 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_current_primary_exception, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_end_catch, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_Z9may_throwv, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZNK1C3getEv, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZN1C6mutateEv, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #3 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { noreturn }
// CHECK:STDOUT: attributes #7 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!262, !263, !264, !265, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!267}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "catching_thunk.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 1, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{!8}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !15 = !{null, !8}
// CHECK:STDOUT: !16 = !DISubroutineType(types: !15)
// CHECK:STDOUT: !21 = !{!8, !8, !8}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !4, line: 15, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !28 = !DILocation(line: 16, column: 50, scope: !25)
// CHECK:STDOUT: !29 = !{!8, !6}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !31 = !{!8, !8}
// CHECK:STDOUT: !32 = !DISubroutineType(types: !31)
// CHECK:STDOUT: !33 = !DILocation(line: 16, column: 10, scope: !25)
// CHECK:STDOUT: !34 = !DILocation(line: 16, column: 3, scope: !25)
// CHECK:STDOUT: !35 = distinct !DISubprogram(name: "Op", linkageName: "_COp.294984b7f996c3ff:core.SubobjectDestroy.Core", scope: null, file: !4, line: 16, type: !16, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !40)
// CHECK:STDOUT: !36 = !DILocalVariable(arg: 1, scope: !35, type: !8)
// CHECK:STDOUT: !37 = !DILocation(line: 16, column: 50, scope: !35)
// CHECK:STDOUT: !38 = !{null, !6}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !40 = !{!36}
// CHECK:STDOUT: !41 = distinct !DISubprogram(name: "Op", linkageName: "_COp.b42e053a7828cd54:core.SubobjectDestroy.Core", scope: null, file: !4, line: 16, type: !16, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !44)
// CHECK:STDOUT: !42 = !DILocalVariable(arg: 1, scope: !41, type: !8)
// CHECK:STDOUT: !43 = !DILocation(line: 16, column: 50, scope: !41)
// CHECK:STDOUT: !44 = !{!42}
// CHECK:STDOUT: !45 = distinct !DISubprogram(name: "Op", linkageName: "_COp.3ddc8d9d71cdbee4:core.SubobjectDestroy.Core", scope: null, file: !4, line: 16, type: !16, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !48)
// CHECK:STDOUT: !46 = !DILocalVariable(arg: 1, scope: !45, type: !8)
// CHECK:STDOUT: !47 = !DILocation(line: 16, column: 50, scope: !45)
// CHECK:STDOUT: !48 = !{!46}
// CHECK:STDOUT: !49 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f0d64e57e7169316:core.SubobjectDestroy.Core", scope: null, file: !4, line: 16, type: !16, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !54)
// CHECK:STDOUT: !50 = !DILocalVariable(arg: 1, scope: !49, type: !8)
// CHECK:STDOUT: !51 = !DILocation(line: 16, column: 50, scope: !49)
// CHECK:STDOUT: !52 = !{null, !7}
// CHECK:STDOUT: !53 = !DISubroutineType(types: !52)
// CHECK:STDOUT: !54 = !{!50}
// CHECK:STDOUT: !55 = distinct !DISubprogram(name: "Op", linkageName: "_COp.9bebfbe9638ca173:core.SubobjectDestroy.Core", scope: null, file: !4, line: 16, type: !16, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !58)
// CHECK:STDOUT: !56 = !DILocalVariable(arg: 1, scope: !55, type: !8)
// CHECK:STDOUT: !57 = !DILocation(line: 16, column: 50, scope: !55)
// CHECK:STDOUT: !58 = !{!56}
// CHECK:STDOUT: !59 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main", scope: null, file: !4, line: 19, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !62 = !DILocation(line: 20, column: 3, scope: !59)
// CHECK:STDOUT: !63 = !DILocation(line: 21, column: 10, scope: !59)
// CHECK:STDOUT: !64 = !DILocation(line: 21, column: 3, scope: !59)
// CHECK:STDOUT: !65 = distinct !DISubprogram(name: "Op", linkageName: "_COp.9fb0584d149a4ffd:core.SubobjectDestroy.Core", scope: null, file: !4, line: 20, type: !16, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !68)
// CHECK:STDOUT: !66 = !DILocalVariable(arg: 1, scope: !65, type: !8)
// CHECK:STDOUT: !67 = !DILocation(line: 20, column: 3, scope: !65)
// CHECK:STDOUT: !68 = !{!66}
// CHECK:STDOUT: !69 = distinct !DISubprogram(name: "Op", linkageName: "_COp.53b43632e8dfcd8c:core.SubobjectDestroy.Core", scope: null, file: !4, line: 20, type: !16, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !72)
// CHECK:STDOUT: !70 = !DILocalVariable(arg: 1, scope: !69, type: !8)
// CHECK:STDOUT: !71 = !DILocation(line: 20, column: 3, scope: !69)
// CHECK:STDOUT: !72 = !{!70}
// CHECK:STDOUT: !73 = distinct !DISubprogram(name: "Op", linkageName: "_COp.1fea4939b5feaadc:core.SubobjectDestroy.Core", scope: null, file: !4, line: 20, type: !16, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !76)
// CHECK:STDOUT: !74 = !DILocalVariable(arg: 1, scope: !73, type: !8)
// CHECK:STDOUT: !75 = !DILocation(line: 20, column: 3, scope: !73)
// CHECK:STDOUT: !76 = !{!74}
// CHECK:STDOUT: !77 = distinct !DISubprogram(name: "Op", linkageName: "_COp.8d5aaad467ee1ee2:core.SubobjectDestroy.Core", scope: null, file: !4, line: 20, type: !16, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !80)
// CHECK:STDOUT: !78 = !DILocalVariable(arg: 1, scope: !77, type: !8)
// CHECK:STDOUT: !79 = !DILocation(line: 20, column: 3, scope: !77)
// CHECK:STDOUT: !80 = !{!78}
// CHECK:STDOUT: !81 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main", scope: null, file: !4, line: 24, type: !22, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !98)
// CHECK:STDOUT: !82 = !DILocalVariable(arg: 1, scope: !81, type: !8)
// CHECK:STDOUT: !83 = !DILocalVariable(arg: 2, scope: !81, type: !8)
// CHECK:STDOUT: !88 = !DILocation(line: 25, column: 3, scope: !81)
// CHECK:STDOUT: !89 = !DILocation(line: 25, column: 16, scope: !81)
// CHECK:STDOUT: !91 = !DILocation(line: 26, column: 3, scope: !81)
// CHECK:STDOUT: !92 = !DILocation(line: 26, column: 16, scope: !81)
// CHECK:STDOUT: !94 = !DILocation(line: 27, column: 50, scope: !81)
// CHECK:STDOUT: !95 = !DILocation(line: 27, column: 54, scope: !81)
// CHECK:STDOUT: !96 = !DILocation(line: 27, column: 10, scope: !81)
// CHECK:STDOUT: !97 = !DILocation(line: 27, column: 3, scope: !81)
// CHECK:STDOUT: !98 = !{!82, !83}
// CHECK:STDOUT: !99 = !DIFile(filename: "{{.*}}/prelude/types/result.carbon", directory: "")
// CHECK:STDOUT: !100 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.Result.Core.2f5f6ffb74f6c037", scope: null, file: !99, line: 28, type: !30, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !104)
// CHECK:STDOUT: !101 = !DILocalVariable(arg: 1, scope: !100, type: !6)
// CHECK:STDOUT: !102 = !DILocation(line: 28, column: 1, scope: !100)
// CHECK:STDOUT: !103 = !DILocation(line: 29, column: 20, scope: !100)
// CHECK:STDOUT: !104 = !{!101}
// CHECK:STDOUT: !105 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.Result.Core.2f5f6ffb74f6c037", scope: null, file: !99, line: 28, type: !32, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !108)
// CHECK:STDOUT: !106 = !DILocalVariable(arg: 1, scope: !105, type: !8)
// CHECK:STDOUT: !107 = !DILocation(line: 28, column: 1, scope: !105)
// CHECK:STDOUT: !108 = !{!106}
// CHECK:STDOUT: !109 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037", scope: null, file: !99, line: 42, type: !32, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !128)
// CHECK:STDOUT: !110 = !DILocalVariable(arg: 1, scope: !109, type: !8)
// CHECK:STDOUT: !115 = !DILocation(line: 44, column: 7, scope: !109)
// CHECK:STDOUT: !118 = !DILocation(line: 44, column: 39, scope: !109)
// CHECK:STDOUT: !119 = !DILocation(line: 44, column: 32, scope: !109)
// CHECK:STDOUT: !120 = !DILocation(line: 45, column: 7, scope: !109)
// CHECK:STDOUT: !123 = !DILocation(line: 45, column: 39, scope: !109)
// CHECK:STDOUT: !124 = !DILocation(line: 45, column: 32, scope: !109)
// CHECK:STDOUT: !126 = !DILocation(line: 49, column: 12, scope: !109)
// CHECK:STDOUT: !127 = !DILocation(line: 49, column: 5, scope: !109)
// CHECK:STDOUT: !128 = !{!110}
// CHECK:STDOUT: !129 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037", scope: null, file: !99, line: 51, type: !32, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !137)
// CHECK:STDOUT: !130 = !DILocalVariable(arg: 1, scope: !129, type: !8)
// CHECK:STDOUT: !135 = !DILocation(line: 51, column: 39, scope: !129)
// CHECK:STDOUT: !136 = !DILocation(line: 51, column: 32, scope: !129)
// CHECK:STDOUT: !137 = !{!130}
// CHECK:STDOUT: !138 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !139 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f206c339b7f3341b", scope: null, file: !138, line: 36, type: !16, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !145)
// CHECK:STDOUT: !140 = !DILocalVariable(arg: 1, scope: !139, type: !8)
// CHECK:STDOUT: !143 = !DILocation(line: 38, column: 5, scope: !139)
// CHECK:STDOUT: !144 = !DILocation(line: 36, column: 1, scope: !139)
// CHECK:STDOUT: !145 = !{!140}
// CHECK:STDOUT: !146 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !138, line: 36, type: !39, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !152)
// CHECK:STDOUT: !147 = !DILocalVariable(arg: 1, scope: !146, type: !6)
// CHECK:STDOUT: !151 = !DILocation(line: 36, column: 1, scope: !146)
// CHECK:STDOUT: !152 = !{!147}
// CHECK:STDOUT: !153 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.c391f69986bb3473", scope: null, file: !138, line: 36, type: !16, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !159)
// CHECK:STDOUT: !154 = !DILocalVariable(arg: 1, scope: !153, type: !8)
// CHECK:STDOUT: !158 = !DILocation(line: 36, column: 1, scope: !153)
// CHECK:STDOUT: !159 = !{!154}
// CHECK:STDOUT: !160 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.101bf57f2b0fdd88", scope: null, file: !138, line: 36, type: !16, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !166)
// CHECK:STDOUT: !161 = !DILocalVariable(arg: 1, scope: !160, type: !8)
// CHECK:STDOUT: !164 = !DILocation(line: 38, column: 5, scope: !160)
// CHECK:STDOUT: !165 = !DILocation(line: 36, column: 1, scope: !160)
// CHECK:STDOUT: !166 = !{!161}
// CHECK:STDOUT: !167 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.32da17a238977846", scope: null, file: !138, line: 36, type: !53, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !173)
// CHECK:STDOUT: !168 = !DILocalVariable(arg: 1, scope: !167, type: !7)
// CHECK:STDOUT: !172 = !DILocation(line: 36, column: 1, scope: !167)
// CHECK:STDOUT: !173 = !{!168}
// CHECK:STDOUT: !174 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.Result.Core.ee51b1618614817f", scope: null, file: !99, line: 28, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !175 = !DILocation(line: 28, column: 1, scope: !174)
// CHECK:STDOUT: !176 = !DILocation(line: 29, column: 20, scope: !174)
// CHECK:STDOUT: !177 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.Result.Core.ee51b1618614817f", scope: null, file: !99, line: 28, type: !32, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !180)
// CHECK:STDOUT: !178 = !DILocalVariable(arg: 1, scope: !177, type: !8)
// CHECK:STDOUT: !179 = !DILocation(line: 28, column: 1, scope: !177)
// CHECK:STDOUT: !180 = !{!178}
// CHECK:STDOUT: !181 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.ee51b1618614817f", scope: null, file: !99, line: 42, type: !32, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !200)
// CHECK:STDOUT: !182 = !DILocalVariable(arg: 1, scope: !181, type: !8)
// CHECK:STDOUT: !187 = !DILocation(line: 44, column: 7, scope: !181)
// CHECK:STDOUT: !190 = !DILocation(line: 44, column: 39, scope: !181)
// CHECK:STDOUT: !191 = !DILocation(line: 44, column: 32, scope: !181)
// CHECK:STDOUT: !192 = !DILocation(line: 45, column: 7, scope: !181)
// CHECK:STDOUT: !195 = !DILocation(line: 45, column: 39, scope: !181)
// CHECK:STDOUT: !196 = !DILocation(line: 45, column: 32, scope: !181)
// CHECK:STDOUT: !198 = !DILocation(line: 49, column: 12, scope: !181)
// CHECK:STDOUT: !199 = !DILocation(line: 49, column: 5, scope: !181)
// CHECK:STDOUT: !200 = !{!182}
// CHECK:STDOUT: !201 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.ee51b1618614817f", scope: null, file: !99, line: 51, type: !32, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !209)
// CHECK:STDOUT: !202 = !DILocalVariable(arg: 1, scope: !201, type: !8)
// CHECK:STDOUT: !207 = !DILocation(line: 51, column: 39, scope: !201)
// CHECK:STDOUT: !208 = !DILocation(line: 51, column: 32, scope: !201)
// CHECK:STDOUT: !209 = !{!202}
// CHECK:STDOUT: !210 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.2e0d9f3173cd6702", scope: null, file: !138, line: 36, type: !16, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !216)
// CHECK:STDOUT: !211 = !DILocalVariable(arg: 1, scope: !210, type: !8)
// CHECK:STDOUT: !214 = !DILocation(line: 38, column: 5, scope: !210)
// CHECK:STDOUT: !215 = !DILocation(line: 36, column: 1, scope: !210)
// CHECK:STDOUT: !216 = !{!211}
// CHECK:STDOUT: !217 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.9045abb8230cbcdf", scope: null, file: !138, line: 36, type: !16, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !223)
// CHECK:STDOUT: !218 = !DILocalVariable(arg: 1, scope: !217, type: !8)
// CHECK:STDOUT: !222 = !DILocation(line: 36, column: 1, scope: !217)
// CHECK:STDOUT: !223 = !{!218}
// CHECK:STDOUT: !224 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.05976bf358f2c15d", scope: null, file: !138, line: 36, type: !16, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !230)
// CHECK:STDOUT: !225 = !DILocalVariable(arg: 1, scope: !224, type: !8)
// CHECK:STDOUT: !228 = !DILocation(line: 38, column: 5, scope: !224)
// CHECK:STDOUT: !229 = !DILocation(line: 36, column: 1, scope: !224)
// CHECK:STDOUT: !230 = !{!225}
// CHECK:STDOUT: !231 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !232 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.2f5f6ffb74f6c037", scope: null, file: !231, line: 21, type: !30, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !236)
// CHECK:STDOUT: !233 = !DILocalVariable(arg: 1, scope: !232, type: !6)
// CHECK:STDOUT: !234 = !DILocation(line: 21, column: 1, scope: !232)
// CHECK:STDOUT: !235 = !DILocation(line: 22, column: 21, scope: !232)
// CHECK:STDOUT: !236 = !{!233}
// CHECK:STDOUT: !237 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.2f5f6ffb74f6c037", scope: null, file: !231, line: 21, type: !32, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !240)
// CHECK:STDOUT: !238 = !DILocalVariable(arg: 1, scope: !237, type: !8)
// CHECK:STDOUT: !239 = !DILocation(line: 21, column: 1, scope: !237)
// CHECK:STDOUT: !240 = !{!238}
// CHECK:STDOUT: !241 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.ee51b1618614817f", scope: null, file: !231, line: 21, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !242 = !DILocation(line: 21, column: 1, scope: !241)
// CHECK:STDOUT: !243 = !DILocation(line: 22, column: 21, scope: !241)
// CHECK:STDOUT: !244 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.ee51b1618614817f", scope: null, file: !231, line: 21, type: !32, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !247)
// CHECK:STDOUT: !245 = !DILocalVariable(arg: 1, scope: !244, type: !8)
// CHECK:STDOUT: !246 = !DILocation(line: 21, column: 1, scope: !244)
// CHECK:STDOUT: !247 = !{!245}
// CHECK:STDOUT: !248 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !249 = !{!"omnipotent char", !248, i64 0}
// CHECK:STDOUT: !250 = !{!"int", !249, i64 0}
// CHECK:STDOUT: !251 = !{!"any pointer", !249, i64 0}
// CHECK:STDOUT: !252 = !{!"p1 int", !251, i64 0}
// CHECK:STDOUT: !253 = !{!252, !252, i64 0}
// CHECK:STDOUT: !254 = !{!"any p2 pointer", !251, i64 0}
// CHECK:STDOUT: !255 = !{!254, !254, i64 0}
// CHECK:STDOUT: !256 = !{!250, !250, i64 0}
// CHECK:STDOUT: !257 = !{!251, !251, i64 0}
// CHECK:STDOUT: !258 = !{!"p1 _ZTS1C", !251, i64 0}
// CHECK:STDOUT: !259 = !{!258, !258, i64 0}
// CHECK:STDOUT: !261 = !{}
// CHECK:STDOUT: !262 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !263 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !264 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !265 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !266 = !{!"__libc_errno", !250, i64 0}
// CHECK:STDOUT: !267 = !{!266, !250, i64 0}
// CHECK:STDOUT:
