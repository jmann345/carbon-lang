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
// CHECK:STDOUT: define void @_CF.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return) #0 !dbg !23 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_68.1.temp = alloca i32, align 4, !dbg !26
// CHECK:STDOUT:   %.loc16_68.2.temp = alloca ptr, align 8, !dbg !26
// CHECK:STDOUT:   %.loc16_68.9.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !26
// CHECK:STDOUT:   %.loc16_69.1.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !26
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_68.1.temp), !dbg !26
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_68.2.temp), !dbg !26
// CHECK:STDOUT:   %may_throw_int__carbon_catching_thunk.call = call i32 @_Z13may_throw_intv.carbon_thunk_catch.(ptr %.loc16_68.1.temp, ptr %.loc16_68.2.temp), !dbg !26
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call = icmp eq i32 %may_throw_int__carbon_catching_thunk.call, 0, !dbg !26
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_68.9.temp), !dbg !26
// CHECK:STDOUT:   br i1 %Int.as.EqWith.impl.Equal.call, label %.loc16_68.1, label %.loc16_68.2, !dbg !26
// CHECK:STDOUT:
// CHECK:STDOUT: .loc16_68.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc16_68.10 = load i32, ptr %.loc16_68.1.temp, align 4, !dbg !26
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.2f5f6ffb74f6c037(ptr %.loc16_68.9.temp, i32 %.loc16_68.10), !dbg !26
// CHECK:STDOUT:   br label %.loc16_68.3, !dbg !26
// CHECK:STDOUT:
// CHECK:STDOUT: .loc16_68.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc16_68.13 = load ptr, ptr %.loc16_68.2.temp, align 8, !dbg !26
// CHECK:STDOUT:   call void @_CFailure.Result.Core.2f5f6ffb74f6c037(ptr %.loc16_68.9.temp, ptr %.loc16_68.13), !dbg !26
// CHECK:STDOUT:   br label %.loc16_68.3, !dbg !26
// CHECK:STDOUT:
// CHECK:STDOUT: .loc16_68.3:                                      ; preds = %.loc16_68.2, %.loc16_68.1
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_69.1.temp), !dbg !26
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037"(ptr %.loc16_69.1.temp, ptr %.loc16_68.9.temp), !dbg !26
// CHECK:STDOUT:   %.loc16_69.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc16_69.1.temp, i64 0, !dbg !26
// CHECK:STDOUT:   %.loc16_69.6 = load i8, ptr %.loc16_69.5.discriminant, align 1, !dbg !26
// CHECK:STDOUT:   %.loc16_69.61 = trunc i8 %.loc16_69.6 to i1, !dbg !26
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc16_69.61, !dbg !26
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc16_69.1, label %.loc16_69.2, !dbg !26
// CHECK:STDOUT:
// CHECK:STDOUT: .loc16_69.1:                                      ; preds = %.loc16_68.3
// CHECK:STDOUT:   %.loc16_69.9.payload = getelementptr inbounds nuw i8, ptr %.loc16_69.1.temp, i64 8, !dbg !26
// CHECK:STDOUT:   %.loc16_69.10.Break = getelementptr inbounds nuw i8, ptr %.loc16_69.9.payload, i64 0, !dbg !26
// CHECK:STDOUT:   %tuple.elem0.loc16_69.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc16_69.10.Break, i64 0, !dbg !26
// CHECK:STDOUT:   %.loc16_69.11 = load ptr, ptr %tuple.elem0.loc16_69.1.tuple.elem, align 8, !dbg !26
// CHECK:STDOUT:   call void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037"(ptr %return, ptr %.loc16_69.11), !dbg !26
// CHECK:STDOUT:   ret void, !dbg !26
// CHECK:STDOUT:
// CHECK:STDOUT: .loc16_69.2:                                      ; preds = %.loc16_68.3
// CHECK:STDOUT:   %.loc16_69.13.payload = getelementptr inbounds nuw i8, ptr %.loc16_69.1.temp, i64 8, !dbg !26
// CHECK:STDOUT:   %.loc16_69.14.Continue = getelementptr inbounds nuw i8, ptr %.loc16_69.13.payload, i64 0, !dbg !26
// CHECK:STDOUT:   %tuple.elem0.loc16_69.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc16_69.14.Continue, i64 0, !dbg !26
// CHECK:STDOUT:   %.loc16_69.15 = load i32, ptr %tuple.elem0.loc16_69.2.tuple.elem, align 4, !dbg !26
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.2f5f6ffb74f6c037(ptr %return, i32 %.loc16_69.15), !dbg !31
// CHECK:STDOUT:   ret void, !dbg !32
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
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !154
// CHECK:STDOUT:   store ptr %error, ptr %error.addr, align 8, !tbaa !156
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !154
// CHECK:STDOUT:   %call = invoke noundef i32 @_Z13may_throw_intv()
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   store i32 %call, ptr %0, align 4, !tbaa !157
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
// CHECK:STDOUT:   %5 = load ptr, ptr %error.addr, align 8, !tbaa !156
// CHECK:STDOUT:   store ptr %call1, ptr %5, align 8, !tbaa !158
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
// CHECK:STDOUT: define void @_CG.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return) #0 !dbg !33 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_17.1.temp = alloca ptr, align 8, !dbg !36
// CHECK:STDOUT:   %.loc20_17.8.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !36
// CHECK:STDOUT:   %.loc20_18.1.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !36
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_17.1.temp), !dbg !36
// CHECK:STDOUT:   %may_throw__carbon_catching_thunk.call = call i32 @_Z9may_throwv.carbon_thunk_catch.(ptr %.loc20_17.1.temp), !dbg !36
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call = icmp eq i32 %may_throw__carbon_catching_thunk.call, 0, !dbg !36
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_17.8.temp), !dbg !36
// CHECK:STDOUT:   br i1 %Int.as.EqWith.impl.Equal.call, label %.loc20_17.1, label %.loc20_17.2, !dbg !36
// CHECK:STDOUT:
// CHECK:STDOUT: .loc20_17.1:                                      ; preds = %entry
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.ee51b1618614817f(ptr %.loc20_17.8.temp), !dbg !36
// CHECK:STDOUT:   br label %.loc20_17.3, !dbg !36
// CHECK:STDOUT:
// CHECK:STDOUT: .loc20_17.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc20_17.11 = load ptr, ptr %.loc20_17.1.temp, align 8, !dbg !36
// CHECK:STDOUT:   call void @_CFailure.Result.Core.ee51b1618614817f(ptr %.loc20_17.8.temp, ptr %.loc20_17.11), !dbg !36
// CHECK:STDOUT:   br label %.loc20_17.3, !dbg !36
// CHECK:STDOUT:
// CHECK:STDOUT: .loc20_17.3:                                      ; preds = %.loc20_17.2, %.loc20_17.1
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_18.1.temp), !dbg !36
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.ee51b1618614817f"(ptr %.loc20_18.1.temp, ptr %.loc20_17.8.temp), !dbg !36
// CHECK:STDOUT:   %.loc20_18.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc20_18.1.temp, i64 0, !dbg !36
// CHECK:STDOUT:   %.loc20_18.6 = load i8, ptr %.loc20_18.5.discriminant, align 1, !dbg !36
// CHECK:STDOUT:   %.loc20_18.61 = trunc i8 %.loc20_18.6 to i1, !dbg !36
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc20_18.61, !dbg !36
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc20_18.1, label %.loc20_18.2, !dbg !36
// CHECK:STDOUT:
// CHECK:STDOUT: .loc20_18.1:                                      ; preds = %.loc20_17.3
// CHECK:STDOUT:   %.loc20_18.9.payload = getelementptr inbounds nuw i8, ptr %.loc20_18.1.temp, i64 8, !dbg !36
// CHECK:STDOUT:   %.loc20_18.10.Break = getelementptr inbounds nuw i8, ptr %.loc20_18.9.payload, i64 0, !dbg !36
// CHECK:STDOUT:   %tuple.elem0.loc20_18.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc20_18.10.Break, i64 0, !dbg !36
// CHECK:STDOUT:   %.loc20_18.11 = load ptr, ptr %tuple.elem0.loc20_18.1.tuple.elem, align 8, !dbg !36
// CHECK:STDOUT:   call void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.ee51b1618614817f"(ptr %return, ptr %.loc20_18.11), !dbg !36
// CHECK:STDOUT:   ret void, !dbg !36
// CHECK:STDOUT:
// CHECK:STDOUT: .loc20_18.2:                                      ; preds = %.loc20_17.3
// CHECK:STDOUT:   %.loc20_18.13.payload = getelementptr inbounds nuw i8, ptr %.loc20_18.1.temp, i64 8, !dbg !36
// CHECK:STDOUT:   %.loc20_18.14.Continue = getelementptr inbounds nuw i8, ptr %.loc20_18.13.payload, i64 0, !dbg !36
// CHECK:STDOUT:   %tuple.elem0.loc20_18.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc20_18.14.Continue, i64 0, !dbg !36
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.ee51b1618614817f(ptr %return), !dbg !37
// CHECK:STDOUT:   ret void, !dbg !38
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
// CHECK:STDOUT:   store ptr %error, ptr %error.addr, align 8, !tbaa !156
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
// CHECK:STDOUT:   %4 = load ptr, ptr %error.addr, align 8, !tbaa !156
// CHECK:STDOUT:   store ptr %call, ptr %4, align 8, !tbaa !158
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
// CHECK:STDOUT: define void @_CM.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %c, ptr %p) #0 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.var = alloca i32, align 4, !dbg !46
// CHECK:STDOUT:   %.loc25_22.1.temp = alloca i32, align 4, !dbg !47
// CHECK:STDOUT:   %.loc25_22.2.temp = alloca ptr, align 8, !dbg !47
// CHECK:STDOUT:   %.loc25_22.9.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !47
// CHECK:STDOUT:   %.loc25_23.1.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !47
// CHECK:STDOUT:   %b.var = alloca i32, align 4, !dbg !49
// CHECK:STDOUT:   %.loc26_26.1.temp = alloca i32, align 4, !dbg !50
// CHECK:STDOUT:   %.loc26_26.2.temp = alloca ptr, align 8, !dbg !50
// CHECK:STDOUT:   %.loc26_26.9.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !50
// CHECK:STDOUT:   %.loc26_27.1.temp = alloca <{ <{ i1, [7 x i8] }>, [8 x i8] }>, align 8, !dbg !50
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %a.var), !dbg !46
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc25_22.1.temp), !dbg !47
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc25_22.2.temp), !dbg !47
// CHECK:STDOUT:   %get__carbon_catching_thunk.call = call i32 @_ZNK1C3getEv.carbon_thunk_catch._(ptr %c, ptr %.loc25_22.1.temp, ptr %.loc25_22.2.temp), !dbg !47
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call.loc25 = icmp eq i32 %get__carbon_catching_thunk.call, 0, !dbg !47
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc25_22.9.temp), !dbg !47
// CHECK:STDOUT:   br i1 %Int.as.EqWith.impl.Equal.call.loc25, label %.loc25_22.1, label %.loc25_22.2, !dbg !47
// CHECK:STDOUT:
// CHECK:STDOUT: .loc25_22.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc25_22.10 = load i32, ptr %.loc25_22.1.temp, align 4, !dbg !47
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.2f5f6ffb74f6c037(ptr %.loc25_22.9.temp, i32 %.loc25_22.10), !dbg !47
// CHECK:STDOUT:   br label %.loc25_22.3, !dbg !47
// CHECK:STDOUT:
// CHECK:STDOUT: .loc25_22.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc25_22.13 = load ptr, ptr %.loc25_22.2.temp, align 8, !dbg !47
// CHECK:STDOUT:   call void @_CFailure.Result.Core.2f5f6ffb74f6c037(ptr %.loc25_22.9.temp, ptr %.loc25_22.13), !dbg !47
// CHECK:STDOUT:   br label %.loc25_22.3, !dbg !47
// CHECK:STDOUT:
// CHECK:STDOUT: .loc25_22.3:                                      ; preds = %.loc25_22.2, %.loc25_22.1
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc25_23.1.temp), !dbg !47
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037"(ptr %.loc25_23.1.temp, ptr %.loc25_22.9.temp), !dbg !47
// CHECK:STDOUT:   %.loc25_23.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc25_23.1.temp, i64 0, !dbg !47
// CHECK:STDOUT:   %.loc25_23.6 = load i8, ptr %.loc25_23.5.discriminant, align 1, !dbg !47
// CHECK:STDOUT:   %.loc25_23.61 = trunc i8 %.loc25_23.6 to i1, !dbg !47
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc25 = icmp eq i1 true, %.loc25_23.61, !dbg !47
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc25, label %.loc25_23.1, label %.loc25_23.2, !dbg !47
// CHECK:STDOUT:
// CHECK:STDOUT: .loc25_23.1:                                      ; preds = %.loc25_22.3
// CHECK:STDOUT:   %.loc25_23.9.payload = getelementptr inbounds nuw i8, ptr %.loc25_23.1.temp, i64 8, !dbg !47
// CHECK:STDOUT:   %.loc25_23.10.Break = getelementptr inbounds nuw i8, ptr %.loc25_23.9.payload, i64 0, !dbg !47
// CHECK:STDOUT:   %tuple.elem0.loc25_23.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc25_23.10.Break, i64 0, !dbg !47
// CHECK:STDOUT:   %.loc25_23.11 = load ptr, ptr %tuple.elem0.loc25_23.1.tuple.elem, align 8, !dbg !47
// CHECK:STDOUT:   call void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037"(ptr %return, ptr %.loc25_23.11), !dbg !47
// CHECK:STDOUT:   ret void, !dbg !47
// CHECK:STDOUT:
// CHECK:STDOUT: .loc25_23.2:                                      ; preds = %.loc25_22.3
// CHECK:STDOUT:   %.loc25_23.13.payload = getelementptr inbounds nuw i8, ptr %.loc25_23.1.temp, i64 8, !dbg !47
// CHECK:STDOUT:   %.loc25_23.14.Continue = getelementptr inbounds nuw i8, ptr %.loc25_23.13.payload, i64 0, !dbg !47
// CHECK:STDOUT:   %tuple.elem0.loc25_23.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc25_23.14.Continue, i64 0, !dbg !47
// CHECK:STDOUT:   %.loc25_23.15 = load i32, ptr %tuple.elem0.loc25_23.2.tuple.elem, align 4, !dbg !47
// CHECK:STDOUT:   store i32 %.loc25_23.15, ptr %a.var, align 4, !dbg !46
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !49
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc26_26.1.temp), !dbg !50
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc26_26.2.temp), !dbg !50
// CHECK:STDOUT:   %mutate__carbon_catching_thunk.call = call i32 @_ZN1C6mutateEv.carbon_thunk_catch.r(ptr %p, ptr %.loc26_26.1.temp, ptr %.loc26_26.2.temp), !dbg !50
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call.loc26 = icmp eq i32 %mutate__carbon_catching_thunk.call, 0, !dbg !50
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc26_26.9.temp), !dbg !50
// CHECK:STDOUT:   br i1 %Int.as.EqWith.impl.Equal.call.loc26, label %.loc26_26.1, label %.loc26_26.2, !dbg !50
// CHECK:STDOUT:
// CHECK:STDOUT: .loc26_26.1:                                      ; preds = %.loc25_23.2
// CHECK:STDOUT:   %.loc26_26.10 = load i32, ptr %.loc26_26.1.temp, align 4, !dbg !50
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.2f5f6ffb74f6c037(ptr %.loc26_26.9.temp, i32 %.loc26_26.10), !dbg !50
// CHECK:STDOUT:   br label %.loc26_26.3, !dbg !50
// CHECK:STDOUT:
// CHECK:STDOUT: .loc26_26.2:                                      ; preds = %.loc25_23.2
// CHECK:STDOUT:   %.loc26_26.13 = load ptr, ptr %.loc26_26.2.temp, align 8, !dbg !50
// CHECK:STDOUT:   call void @_CFailure.Result.Core.2f5f6ffb74f6c037(ptr %.loc26_26.9.temp, ptr %.loc26_26.13), !dbg !50
// CHECK:STDOUT:   br label %.loc26_26.3, !dbg !50
// CHECK:STDOUT:
// CHECK:STDOUT: .loc26_26.3:                                      ; preds = %.loc26_26.2, %.loc26_26.1
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc26_27.1.temp), !dbg !50
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037"(ptr %.loc26_27.1.temp, ptr %.loc26_26.9.temp), !dbg !50
// CHECK:STDOUT:   %.loc26_27.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc26_27.1.temp, i64 0, !dbg !50
// CHECK:STDOUT:   %.loc26_27.6 = load i8, ptr %.loc26_27.5.discriminant, align 1, !dbg !50
// CHECK:STDOUT:   %.loc26_27.62 = trunc i8 %.loc26_27.6 to i1, !dbg !50
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc26 = icmp eq i1 true, %.loc26_27.62, !dbg !50
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc26, label %.loc26_27.1, label %.loc26_27.2, !dbg !50
// CHECK:STDOUT:
// CHECK:STDOUT: .loc26_27.1:                                      ; preds = %.loc26_26.3
// CHECK:STDOUT:   %.loc26_27.9.payload = getelementptr inbounds nuw i8, ptr %.loc26_27.1.temp, i64 8, !dbg !50
// CHECK:STDOUT:   %.loc26_27.10.Break = getelementptr inbounds nuw i8, ptr %.loc26_27.9.payload, i64 0, !dbg !50
// CHECK:STDOUT:   %tuple.elem0.loc26_27.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc26_27.10.Break, i64 0, !dbg !50
// CHECK:STDOUT:   %.loc26_27.11 = load ptr, ptr %tuple.elem0.loc26_27.1.tuple.elem, align 8, !dbg !50
// CHECK:STDOUT:   call void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037"(ptr %return, ptr %.loc26_27.11), !dbg !50
// CHECK:STDOUT:   ret void, !dbg !50
// CHECK:STDOUT:
// CHECK:STDOUT: .loc26_27.2:                                      ; preds = %.loc26_26.3
// CHECK:STDOUT:   %.loc26_27.13.payload = getelementptr inbounds nuw i8, ptr %.loc26_27.1.temp, i64 8, !dbg !50
// CHECK:STDOUT:   %.loc26_27.14.Continue = getelementptr inbounds nuw i8, ptr %.loc26_27.13.payload, i64 0, !dbg !50
// CHECK:STDOUT:   %tuple.elem0.loc26_27.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc26_27.14.Continue, i64 0, !dbg !50
// CHECK:STDOUT:   %.loc26_27.15 = load i32, ptr %tuple.elem0.loc26_27.2.tuple.elem, align 4, !dbg !50
// CHECK:STDOUT:   store i32 %.loc26_27.15, ptr %b.var, align 4, !dbg !49
// CHECK:STDOUT:   %.loc27_50 = load i32, ptr %a.var, align 4, !dbg !52
// CHECK:STDOUT:   %.loc27_54 = load i32, ptr %b.var, align 4, !dbg !53
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc27_50, %.loc27_54, !dbg !52
// CHECK:STDOUT:   call void @_CSuccess.Result.Core.2f5f6ffb74f6c037(ptr %return, i32 %Int.as.AddWith.impl.Op.call), !dbg !54
// CHECK:STDOUT:   ret void, !dbg !55
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK1C3getEv.carbon_thunk._(ptr noundef nonnull align 1 dereferenceable(1) %this) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !160
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !160, !nonnull !162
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !160
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !154
// CHECK:STDOUT:   store ptr %error, ptr %error.addr, align 8, !tbaa !156
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !154
// CHECK:STDOUT:   %1 = load ptr, ptr %this.addr, align 8, !tbaa !160, !nonnull !162
// CHECK:STDOUT:   %call = invoke noundef i32 @_ZNK1C3getEv(ptr noundef nonnull align 1 dereferenceable(1) %1)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   store i32 %call, ptr %0, align 4, !tbaa !157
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
// CHECK:STDOUT:   %6 = load ptr, ptr %error.addr, align 8, !tbaa !156
// CHECK:STDOUT:   store ptr %call1, ptr %6, align 8, !tbaa !158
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !160
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !160, !nonnull !162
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !160
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !154
// CHECK:STDOUT:   store ptr %error, ptr %error.addr, align 8, !tbaa !156
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !154
// CHECK:STDOUT:   %1 = load ptr, ptr %this.addr, align 8, !tbaa !160, !nonnull !162
// CHECK:STDOUT:   %call = invoke noundef i32 @_ZN1C6mutateEv(ptr noundef nonnull align 1 dereferenceable(1) %1)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   store i32 %call, ptr %0, align 4, !tbaa !157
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
// CHECK:STDOUT:   %6 = load ptr, ptr %error.addr, align 8, !tbaa !156
// CHECK:STDOUT:   store ptr %call1, ptr %6, align 8, !tbaa !158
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
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.Result.Core.2f5f6ffb74f6c037(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %_) #0 !dbg !58 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !60
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !60
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !60
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !61
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @Result.val.917.anon, i64 16, i1 false), !dbg !60
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Success, align 4, !dbg !60
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Success, i64 0, !dbg !61
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !61
// CHECK:STDOUT:   ret void, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.Result.Core.2f5f6ffb74f6c037(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %_) #0 !dbg !63 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !65
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !65
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !65
// CHECK:STDOUT:   %tuple.init = insertvalue { ptr } poison, ptr %_, 0, !dbg !65
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @Result.val.6fa.anon, i64 16, i1 false), !dbg !65
// CHECK:STDOUT:   store { ptr } %tuple.init, ptr %Failure, align 8, !dbg !65
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !65
// CHECK:STDOUT:   store ptr %_, ptr %tuple.elem, align 8, !dbg !65
// CHECK:STDOUT:   ret void, !dbg !65
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037"(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %self) #0 !dbg !67 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !73
// CHECK:STDOUT:   %1 = load i8, ptr %discriminant, align 1, !dbg !73
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !73
// CHECK:STDOUT:   %3 = icmp eq i1 false, %2, !dbg !73
// CHECK:STDOUT:   br i1 %3, label %4, label %6, !dbg !73
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !73
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !73
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Success, i64 0, !dbg !73
// CHECK:STDOUT:   %5 = load i32, ptr %tuple.elem, align 4, !dbg !73
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.2f5f6ffb74f6c037(ptr %return, i32 %5), !dbg !76
// CHECK:STDOUT:   ret void, !dbg !77
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %0
// CHECK:STDOUT:   %discriminant1 = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !78
// CHECK:STDOUT:   %7 = load i8, ptr %discriminant1, align 1, !dbg !78
// CHECK:STDOUT:   %8 = trunc i8 %7 to i1, !dbg !78
// CHECK:STDOUT:   %9 = icmp eq i1 true, %8, !dbg !78
// CHECK:STDOUT:   br i1 %9, label %10, label %12, !dbg !78
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %6
// CHECK:STDOUT:   %payload2 = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !78
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw i8, ptr %payload2, i64 0, !dbg !78
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !78
// CHECK:STDOUT:   %11 = load ptr, ptr %tuple.elem3, align 8, !dbg !78
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.2f5f6ffb74f6c037(ptr %return, ptr %11), !dbg !81
// CHECK:STDOUT:   ret void, !dbg !82
// CHECK:STDOUT:
// CHECK:STDOUT: 12:                                               ; preds = %6
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037"(ptr %return, ptr %self), !dbg !84
// CHECK:STDOUT:   ret void, !dbg !85
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037"(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %b) #0 !dbg !87 {
// CHECK:STDOUT:   call void @_CFailure.Result.Core.2f5f6ffb74f6c037(ptr %return, ptr %b), !dbg !93
// CHECK:STDOUT:   ret void, !dbg !94
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSuccess.Result.Core.ee51b1618614817f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return) #0 !dbg !96 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !97
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !97
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !97
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @Result.val.fd3.anon, i64 16, i1 false), !dbg !97
// CHECK:STDOUT:   store { {} } poison, ptr %Success, align 1, !dbg !97
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Success, i64 0, !dbg !98
// CHECK:STDOUT:   ret void, !dbg !97
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFailure.Result.Core.ee51b1618614817f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %_) #0 !dbg !99 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !101
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !101
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !101
// CHECK:STDOUT:   %tuple.init = insertvalue { ptr } poison, ptr %_, 0, !dbg !101
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @Result.val.acc.anon, i64 16, i1 false), !dbg !101
// CHECK:STDOUT:   store { ptr } %tuple.init, ptr %Failure, align 8, !dbg !101
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !101
// CHECK:STDOUT:   store ptr %_, ptr %tuple.elem, align 8, !dbg !101
// CHECK:STDOUT:   ret void, !dbg !101
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.ee51b1618614817f"(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %self) #0 !dbg !103 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !109
// CHECK:STDOUT:   %1 = load i8, ptr %discriminant, align 1, !dbg !109
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !109
// CHECK:STDOUT:   %3 = icmp eq i1 false, %2, !dbg !109
// CHECK:STDOUT:   br i1 %3, label %4, label %5, !dbg !109
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !109
// CHECK:STDOUT:   %Success = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !109
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Success, i64 0, !dbg !109
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.ee51b1618614817f(ptr %return), !dbg !112
// CHECK:STDOUT:   ret void, !dbg !113
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %0
// CHECK:STDOUT:   %discriminant1 = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !114
// CHECK:STDOUT:   %6 = load i8, ptr %discriminant1, align 1, !dbg !114
// CHECK:STDOUT:   %7 = trunc i8 %6 to i1, !dbg !114
// CHECK:STDOUT:   %8 = icmp eq i1 true, %7, !dbg !114
// CHECK:STDOUT:   br i1 %8, label %9, label %11, !dbg !114
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %5
// CHECK:STDOUT:   %payload2 = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !114
// CHECK:STDOUT:   %Failure = getelementptr inbounds nuw i8, ptr %payload2, i64 0, !dbg !114
// CHECK:STDOUT:   %tuple.elem3 = getelementptr inbounds nuw i8, ptr %Failure, i64 0, !dbg !114
// CHECK:STDOUT:   %10 = load ptr, ptr %tuple.elem3, align 8, !dbg !114
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.ee51b1618614817f(ptr %return, ptr %10), !dbg !117
// CHECK:STDOUT:   ret void, !dbg !118
// CHECK:STDOUT:
// CHECK:STDOUT: 11:                                               ; preds = %5
// CHECK:STDOUT:   call void @"_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.ee51b1618614817f"(ptr %return, ptr %self), !dbg !120
// CHECK:STDOUT:   ret void, !dbg !121
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.ee51b1618614817f"(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %b) #0 !dbg !123 {
// CHECK:STDOUT:   call void @_CFailure.Result.Core.ee51b1618614817f(ptr %return, ptr %b), !dbg !129
// CHECK:STDOUT:   ret void, !dbg !130
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.2f5f6ffb74f6c037(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, i32 %_) #0 !dbg !133 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !135
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !135
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !135
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !136
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @ControlFlow.val.3af.anon, i64 16, i1 false), !dbg !135
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Continue, align 4, !dbg !135
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Continue, i64 0, !dbg !136
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem, align 4, !dbg !136
// CHECK:STDOUT:   ret void, !dbg !135
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.2f5f6ffb74f6c037(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %_) #0 !dbg !138 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !140
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !140
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !140
// CHECK:STDOUT:   %tuple.init = insertvalue { ptr } poison, ptr %_, 0, !dbg !140
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @ControlFlow.val.914.anon, i64 16, i1 false), !dbg !140
// CHECK:STDOUT:   store { ptr } %tuple.init, ptr %Break, align 8, !dbg !140
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Break, i64 0, !dbg !140
// CHECK:STDOUT:   store ptr %_, ptr %tuple.elem, align 8, !dbg !140
// CHECK:STDOUT:   ret void, !dbg !140
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.ee51b1618614817f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return) #0 !dbg !142 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !143
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !143
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !143
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @ControlFlow.val.e15.anon, i64 16, i1 false), !dbg !143
// CHECK:STDOUT:   store { {} } poison, ptr %Continue, align 1, !dbg !143
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Continue, i64 0, !dbg !144
// CHECK:STDOUT:   ret void, !dbg !143
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.ee51b1618614817f(ptr sret(<{ <{ i1, [7 x i8] }>, [8 x i8] }>) %return, ptr %_) #0 !dbg !145 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !147
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !147
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !147
// CHECK:STDOUT:   %tuple.init = insertvalue { ptr } poison, ptr %_, 0, !dbg !147
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @ControlFlow.val.6a2.anon, i64 16, i1 false), !dbg !147
// CHECK:STDOUT:   store { ptr } %tuple.init, ptr %Break, align 8, !dbg !147
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Break, i64 0, !dbg !147
// CHECK:STDOUT:   store ptr %_, ptr %tuple.elem, align 8, !dbg !147
// CHECK:STDOUT:   ret void, !dbg !147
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
// CHECK:STDOUT: uselistorder ptr @_CSuccess.Result.Core.ee51b1618614817f, { 1, 0 }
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
// CHECK:STDOUT: !llvm.module.flags = !{!163, !164, !165, !166, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!168}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "catching_thunk.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{!8}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !19 = !{!8, !8, !8}
// CHECK:STDOUT: !20 = !DISubroutineType(types: !19)
// CHECK:STDOUT: !23 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !4, line: 15, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !26 = !DILocation(line: 16, column: 50, scope: !23)
// CHECK:STDOUT: !27 = !{!8, !6}
// CHECK:STDOUT: !28 = !DISubroutineType(types: !27)
// CHECK:STDOUT: !29 = !{!8, !8}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !31 = !DILocation(line: 16, column: 10, scope: !23)
// CHECK:STDOUT: !32 = !DILocation(line: 16, column: 3, scope: !23)
// CHECK:STDOUT: !33 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main", scope: null, file: !4, line: 19, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !36 = !DILocation(line: 20, column: 3, scope: !33)
// CHECK:STDOUT: !37 = !DILocation(line: 21, column: 10, scope: !33)
// CHECK:STDOUT: !38 = !DILocation(line: 21, column: 3, scope: !33)
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "M", linkageName: "_CM.Main", scope: null, file: !4, line: 24, type: !20, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !56)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !8)
// CHECK:STDOUT: !41 = !DILocalVariable(arg: 2, scope: !39, type: !8)
// CHECK:STDOUT: !46 = !DILocation(line: 25, column: 3, scope: !39)
// CHECK:STDOUT: !47 = !DILocation(line: 25, column: 16, scope: !39)
// CHECK:STDOUT: !49 = !DILocation(line: 26, column: 3, scope: !39)
// CHECK:STDOUT: !50 = !DILocation(line: 26, column: 16, scope: !39)
// CHECK:STDOUT: !52 = !DILocation(line: 27, column: 50, scope: !39)
// CHECK:STDOUT: !53 = !DILocation(line: 27, column: 54, scope: !39)
// CHECK:STDOUT: !54 = !DILocation(line: 27, column: 10, scope: !39)
// CHECK:STDOUT: !55 = !DILocation(line: 27, column: 3, scope: !39)
// CHECK:STDOUT: !56 = !{!40, !41}
// CHECK:STDOUT: !57 = !DIFile(filename: "{{.*}}/prelude/types/result.carbon", directory: "")
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.Result.Core.2f5f6ffb74f6c037", scope: null, file: !57, line: 28, type: !28, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !62)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 1, scope: !58, type: !6)
// CHECK:STDOUT: !60 = !DILocation(line: 28, column: 1, scope: !58)
// CHECK:STDOUT: !61 = !DILocation(line: 29, column: 20, scope: !58)
// CHECK:STDOUT: !62 = !{!59}
// CHECK:STDOUT: !63 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.Result.Core.2f5f6ffb74f6c037", scope: null, file: !57, line: 28, type: !30, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !66)
// CHECK:STDOUT: !64 = !DILocalVariable(arg: 1, scope: !63, type: !8)
// CHECK:STDOUT: !65 = !DILocation(line: 28, column: 1, scope: !63)
// CHECK:STDOUT: !66 = !{!64}
// CHECK:STDOUT: !67 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037", scope: null, file: !57, line: 42, type: !30, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !86)
// CHECK:STDOUT: !68 = !DILocalVariable(arg: 1, scope: !67, type: !8)
// CHECK:STDOUT: !73 = !DILocation(line: 44, column: 7, scope: !67)
// CHECK:STDOUT: !76 = !DILocation(line: 44, column: 39, scope: !67)
// CHECK:STDOUT: !77 = !DILocation(line: 44, column: 32, scope: !67)
// CHECK:STDOUT: !78 = !DILocation(line: 45, column: 7, scope: !67)
// CHECK:STDOUT: !81 = !DILocation(line: 45, column: 39, scope: !67)
// CHECK:STDOUT: !82 = !DILocation(line: 45, column: 32, scope: !67)
// CHECK:STDOUT: !84 = !DILocation(line: 49, column: 12, scope: !67)
// CHECK:STDOUT: !85 = !DILocation(line: 49, column: 5, scope: !67)
// CHECK:STDOUT: !86 = !{!68}
// CHECK:STDOUT: !87 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.2f5f6ffb74f6c037", scope: null, file: !57, line: 51, type: !30, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !95)
// CHECK:STDOUT: !88 = !DILocalVariable(arg: 1, scope: !87, type: !8)
// CHECK:STDOUT: !93 = !DILocation(line: 51, column: 39, scope: !87)
// CHECK:STDOUT: !94 = !DILocation(line: 51, column: 32, scope: !87)
// CHECK:STDOUT: !95 = !{!88}
// CHECK:STDOUT: !96 = distinct !DISubprogram(name: "Success", linkageName: "_CSuccess.Result.Core.ee51b1618614817f", scope: null, file: !57, line: 28, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !97 = !DILocation(line: 28, column: 1, scope: !96)
// CHECK:STDOUT: !98 = !DILocation(line: 29, column: 20, scope: !96)
// CHECK:STDOUT: !99 = distinct !DISubprogram(name: "Failure", linkageName: "_CFailure.Result.Core.ee51b1618614817f", scope: null, file: !57, line: 28, type: !30, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !102)
// CHECK:STDOUT: !100 = !DILocalVariable(arg: 1, scope: !99, type: !8)
// CHECK:STDOUT: !101 = !DILocation(line: 28, column: 1, scope: !99)
// CHECK:STDOUT: !102 = !{!100}
// CHECK:STDOUT: !103 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.Result.f15b7207a8078ef6.Core:Try.Core.ee51b1618614817f", scope: null, file: !57, line: 42, type: !30, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !122)
// CHECK:STDOUT: !104 = !DILocalVariable(arg: 1, scope: !103, type: !8)
// CHECK:STDOUT: !109 = !DILocation(line: 44, column: 7, scope: !103)
// CHECK:STDOUT: !112 = !DILocation(line: 44, column: 39, scope: !103)
// CHECK:STDOUT: !113 = !DILocation(line: 44, column: 32, scope: !103)
// CHECK:STDOUT: !114 = !DILocation(line: 45, column: 7, scope: !103)
// CHECK:STDOUT: !117 = !DILocation(line: 45, column: 39, scope: !103)
// CHECK:STDOUT: !118 = !DILocation(line: 45, column: 32, scope: !103)
// CHECK:STDOUT: !120 = !DILocation(line: 49, column: 12, scope: !103)
// CHECK:STDOUT: !121 = !DILocation(line: 49, column: 5, scope: !103)
// CHECK:STDOUT: !122 = !{!104}
// CHECK:STDOUT: !123 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.Result.f15b7207a8078ef6.Core:Try.Core.ee51b1618614817f", scope: null, file: !57, line: 51, type: !30, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !131)
// CHECK:STDOUT: !124 = !DILocalVariable(arg: 1, scope: !123, type: !8)
// CHECK:STDOUT: !129 = !DILocation(line: 51, column: 39, scope: !123)
// CHECK:STDOUT: !130 = !DILocation(line: 51, column: 32, scope: !123)
// CHECK:STDOUT: !131 = !{!124}
// CHECK:STDOUT: !132 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !133 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.2f5f6ffb74f6c037", scope: null, file: !132, line: 19, type: !28, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !137)
// CHECK:STDOUT: !134 = !DILocalVariable(arg: 1, scope: !133, type: !6)
// CHECK:STDOUT: !135 = !DILocation(line: 19, column: 1, scope: !133)
// CHECK:STDOUT: !136 = !DILocation(line: 20, column: 21, scope: !133)
// CHECK:STDOUT: !137 = !{!134}
// CHECK:STDOUT: !138 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.2f5f6ffb74f6c037", scope: null, file: !132, line: 19, type: !30, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !141)
// CHECK:STDOUT: !139 = !DILocalVariable(arg: 1, scope: !138, type: !8)
// CHECK:STDOUT: !140 = !DILocation(line: 19, column: 1, scope: !138)
// CHECK:STDOUT: !141 = !{!139}
// CHECK:STDOUT: !142 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.ee51b1618614817f", scope: null, file: !132, line: 19, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !143 = !DILocation(line: 19, column: 1, scope: !142)
// CHECK:STDOUT: !144 = !DILocation(line: 20, column: 21, scope: !142)
// CHECK:STDOUT: !145 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.ee51b1618614817f", scope: null, file: !132, line: 19, type: !30, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !148)
// CHECK:STDOUT: !146 = !DILocalVariable(arg: 1, scope: !145, type: !8)
// CHECK:STDOUT: !147 = !DILocation(line: 19, column: 1, scope: !145)
// CHECK:STDOUT: !148 = !{!146}
// CHECK:STDOUT: !149 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !150 = !{!"omnipotent char", !149, i64 0}
// CHECK:STDOUT: !151 = !{!"int", !150, i64 0}
// CHECK:STDOUT: !152 = !{!"any pointer", !150, i64 0}
// CHECK:STDOUT: !153 = !{!"p1 int", !152, i64 0}
// CHECK:STDOUT: !154 = !{!153, !153, i64 0}
// CHECK:STDOUT: !155 = !{!"any p2 pointer", !152, i64 0}
// CHECK:STDOUT: !156 = !{!155, !155, i64 0}
// CHECK:STDOUT: !157 = !{!151, !151, i64 0}
// CHECK:STDOUT: !158 = !{!152, !152, i64 0}
// CHECK:STDOUT: !159 = !{!"p1 _ZTS1C", !152, i64 0}
// CHECK:STDOUT: !160 = !{!159, !159, i64 0}
// CHECK:STDOUT: !162 = !{}
// CHECK:STDOUT: !163 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !164 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !165 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !166 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !167 = !{!"__libc_errno", !151, i64 0}
// CHECK:STDOUT: !168 = !{!167, !151, i64 0}
// CHECK:STDOUT:
