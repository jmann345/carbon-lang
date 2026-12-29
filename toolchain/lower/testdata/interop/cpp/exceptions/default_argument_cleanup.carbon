// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/none.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu --no-debug-info --cpp-exceptions=catch
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/exceptions/default_argument_cleanup.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/exceptions/default_argument_cleanup.carbon

// --- default_argument_cleanup.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct First {
  First() noexcept;
  ~First() noexcept;
};
struct Last {
  Last() noexcept;
  ~Last() noexcept(false);
};
void Quiet(const First& = First{}) noexcept;
void Finish(const Last& = (First{}, Last{})) noexcept;
''';

// Both defaults require a thunk. Only Finish needs a handler. If ~Last
// throws, ~First runs before the handler reports the boundary and rethrows.
fn F() {
  Cpp.Quiet();
  Cpp.Finish();
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'default_argument_cleanup.carbon'
// CHECK:STDOUT: source_filename = "default_argument_cleanup.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.First = type { i8 }
// CHECK:STDOUT: %struct.Last = type { i8 }
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [73 x i8] c"carbon: C++ exception escaped into Carbon through `Finish`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CF.Main() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Z5QuietRK5First.carbon_thunk.()
// CHECK:STDOUT:   call void @_Z6FinishRK4Last.carbon_thunk.()
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z5QuietRK5First.carbon_thunk.() #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %ref.tmp = alloca %struct.First, align 1
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ref.tmp)
// CHECK:STDOUT:   call void @_ZN5FirstC1Ev(ptr noundef nonnull align 1 dereferenceable(1) %ref.tmp) #0
// CHECK:STDOUT:   call void @_Z5QuietRK5First(ptr noundef nonnull align 1 dereferenceable(1) %ref.tmp) #0
// CHECK:STDOUT:   call void @_ZN5FirstD1Ev(ptr noundef nonnull align 1 dereferenceable(1) %ref.tmp) #0
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %ref.tmp)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z6FinishRK4Last.carbon_thunk.() #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %agg.tmp.ensured = alloca %struct.First, align 1
// CHECK:STDOUT:   %ref.tmp = alloca %struct.Last, align 1
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   call void @_ZN5FirstC1Ev(ptr noundef nonnull align 1 dereferenceable(1) %agg.tmp.ensured) #0
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ref.tmp)
// CHECK:STDOUT:   call void @_ZN4LastC1Ev(ptr noundef nonnull align 1 dereferenceable(1) %ref.tmp) #0
// CHECK:STDOUT:   call void @_Z6FinishRK4Last(ptr noundef nonnull align 1 dereferenceable(1) %ref.tmp) #0
// CHECK:STDOUT:   invoke void @_ZN4LastD1Ev(ptr noundef nonnull align 1 dereferenceable(1) %ref.tmp)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %ref.tmp)
// CHECK:STDOUT:   call void @_ZN5FirstD1Ev(ptr noundef nonnull align 1 dereferenceable(1) %agg.tmp.ensured) #0
// CHECK:STDOUT:   br label %try.cont
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %0 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %1 = extractvalue { ptr, i32 } %0, 0
// CHECK:STDOUT:   store ptr %1, ptr %exn.slot, align 8
// CHECK:STDOUT:   %2 = extractvalue { ptr, i32 } %0, 1
// CHECK:STDOUT:   store i32 %2, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %ref.tmp)
// CHECK:STDOUT:   call void @_ZN5FirstD1Ev(ptr noundef nonnull align 1 dereferenceable(1) %agg.tmp.ensured) #0
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %3 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 72) #0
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
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare void @_Z5QuietRK5First(ptr noundef nonnull align 1 dereferenceable(1)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare void @_ZN5FirstC1Ev(ptr noundef nonnull align 1 dereferenceable(1)) unnamed_addr #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare void @_ZN5FirstD1Ev(ptr noundef nonnull align 1 dereferenceable(1)) unnamed_addr #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.end.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare void @_Z6FinishRK4Last(ptr noundef nonnull align 1 dereferenceable(1)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare void @_ZN4LastC1Ev(ptr noundef nonnull align 1 dereferenceable(1)) unnamed_addr #2
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZN4LastD1Ev(ptr noundef nonnull align 1 dereferenceable(1)) unnamed_addr #4
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @__gxx_personality_v0(...)
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @__cxa_begin_catch(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare noundef i64 @write(i32 noundef, ptr noundef, i64 noundef) #2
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
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZN5FirstC1Ev, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZN5FirstD1Ev, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.end.p0, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #4 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { noreturn }
// CHECK:STDOUT: attributes #7 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.module.flags = !{!6, !7, !8, !9}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!12}
// CHECK:STDOUT:
// CHECK:STDOUT: !4 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !5 = !{!"omnipotent char", !4, i64 0}
// CHECK:STDOUT: !6 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !7 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !8 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !9 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !10 = !{!"int", !5, i64 0}
// CHECK:STDOUT: !11 = !{!"__libc_errno", !10, i64 0}
// CHECK:STDOUT: !12 = !{!11, !10, i64 0}
// CHECK:STDOUT:
