// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --no-debug-info
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/class_in_function.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/class_in_function.carbon

// Each class has its own instance of the template, and the class has the same
// name in each file and before and after the end of its function.

// --- count.h

template <typename T> int Count(const T&) noexcept {
  static int n = 0;
  return ++n;
}

struct Animal {
  virtual ~Animal();
  virtual int Legs() const noexcept;
};

// --- lib.carbon

library "[[@TEST_NAME]]";

import Cpp library "count.h";

fn First() -> auto {
  class Local { var i: i32; }
  if (Cpp.Count({.i = 1} as Local) == 1) {
    class Local { var i: i32; }
    Cpp.Count({.i = 2} as Local);
  }
  return {.i = 3} as Local;
}

fn Second() -> auto {
  class Local { var i: i32; }
  return {.i = 4} as Local;
}

// --- use_class_of_library.carbon

library "[[@TEST_NAME]]";

import library "lib";
import Cpp library "count.h";

fn Use() {
  Cpp.Count(First());
  Cpp.Count(Second());
}

// --- virtual_function.carbon

library "[[@TEST_NAME]]";

import Cpp library "count.h";

fn Use() {
  class Dog {
    extend base: Cpp.Animal;
    override fn Legs(unused self) -> i32 { return 4; }
  }
  // CHECK:STDERR:        ╭─┤ virtual_function.carbon:[[@LINE+6]]:7
  // CHECK:STDERR: ->     │   var dog: Dog = {.base = Cpp.Animal.Animal()};
  // CHECK:STDERR:        ·       ━━━━┳━━━
  // CHECK:STDERR:        ·           ┗━━┫ warning: binding `dog` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var dog: Dog = {.base = Cpp.Animal.Animal()};
}

// --- function_in_function.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
int Call(int (*f)(int), int n) noexcept;
''';

fn First() -> i32 {
  fn Double(n: i32) -> i32 { return n * 2; }
  return Cpp.Call(Double, 1);
}

fn Second() -> i32 {
  fn Double(n: i32) -> i32 { return n + n; }
  return Cpp.Call(Double, Cpp.Call(fn (n: i32) -> i32 { return n; }, 2));
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'lib.carbon'
// CHECK:STDOUT: source_filename = "lib.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z5CountIN6Carbon4Main5LocalB21locale399a6cfdbb1123bEEiRKT_ = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z5CountIN6Carbon4Main5LocalB21local55d2a0c7477c9c67EEiRKT_ = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZZ5CountIN6Carbon4Main5LocalB21locale399a6cfdbb1123bEEiRKT_E1n = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZZ5CountIN6Carbon4Main5LocalB21local55d2a0c7477c9c67EEiRKT_E1n = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @Local.val.698 = internal constant { i32 } { i32 1 }
// CHECK:STDOUT: @Local.val.aa0 = internal constant { i32 } { i32 2 }
// CHECK:STDOUT: @Local.val.698.loc8_26.1 = internal constant { i32 } { i32 1 }
// CHECK:STDOUT: @Local.val.aa0.loc10_24.1 = internal constant { i32 } { i32 2 }
// CHECK:STDOUT: @Local.val.bb7.loc12_27 = internal constant { i32 } { i32 3 }
// CHECK:STDOUT: @Local.val.d5b.loc17_27 = internal constant { i32 } { i32 4 }
// CHECK:STDOUT: @_ZZ5CountIN6Carbon4Main5LocalB21locale399a6cfdbb1123bEEiRKT_E1n = linkonce_odr dso_local global i32 0, comdat, align 4
// CHECK:STDOUT: @_ZZ5CountIN6Carbon4Main5LocalB21local55d2a0c7477c9c67EEiRKT_E1n = linkonce_odr dso_local global i32 0, comdat, align 4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CFirst.Main(ptr sret({ i32 }) %return) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_24.3.temp = alloca { i32 }, align 4
// CHECK:STDOUT:   %.loc10_22.3.temp = alloca { i32 }, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc8_24.3.temp)
// CHECK:STDOUT:   %.loc8_24.4.i = getelementptr inbounds nuw i8, ptr %.loc8_24.3.temp, i64 0
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc8_24.3.temp, ptr align 4 @Local.val.698.loc8_26.1, i64 4, i1 false)
// CHECK:STDOUT:   %Count__carbon_thunk.call.loc8 = call i32 @_Z5CountIN6Carbon4Main5LocalB21locale399a6cfdbb1123bEEiRKT_.carbon_thunk._(ptr @Local.val.698.loc8_26.1)
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call = icmp eq i32 %Count__carbon_thunk.call.loc8, 1
// CHECK:STDOUT:   br i1 %Int.as.EqWith.impl.Equal.call, label %if.then, label %if.else
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc10_22.3.temp)
// CHECK:STDOUT:   %.loc10_22.4.i = getelementptr inbounds nuw i8, ptr %.loc10_22.3.temp, i64 0
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc10_22.3.temp, ptr align 4 @Local.val.aa0.loc10_24.1, i64 4, i1 false)
// CHECK:STDOUT:   %Count__carbon_thunk.call.loc10 = call i32 @_Z5CountIN6Carbon4Main5LocalB21local55d2a0c7477c9c67EEiRKT_.carbon_thunk._(ptr @Local.val.aa0.loc10_24.1)
// CHECK:STDOUT:   br label %if.else
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %if.then, %entry
// CHECK:STDOUT:   %.loc12_17.3.i = getelementptr inbounds nuw i8, ptr %return, i64 0
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Local.val.bb7.loc12_27, i64 4, i1 false)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_Z5CountIN6Carbon4Main5LocalB21locale399a6cfdbb1123bEEiRKT_.carbon_thunk._(ptr noundef %0) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !10
// CHECK:STDOUT:   %1 = load ptr, ptr %.addr, align 8, !tbaa !10
// CHECK:STDOUT:   %call = call noundef i32 @_Z5CountIN6Carbon4Main5LocalB21locale399a6cfdbb1123bEEiRKT_(ptr noundef nonnull align 4 dereferenceable(4) %1) #0
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_Z5CountIN6Carbon4Main5LocalB21local55d2a0c7477c9c67EEiRKT_.carbon_thunk._(ptr noundef %0) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !15
// CHECK:STDOUT:   %1 = load ptr, ptr %.addr, align 8, !tbaa !15
// CHECK:STDOUT:   %call = call noundef i32 @_Z5CountIN6Carbon4Main5LocalB21local55d2a0c7477c9c67EEiRKT_(ptr noundef nonnull align 4 dereferenceable(4) %1) #0
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CSecond.Main(ptr sret({ i32 }) %return) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_17.3.i = getelementptr inbounds nuw i8, ptr %return, i64 0
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Local.val.d5b.loc17_27, i64 4, i1 false)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z5CountIN6Carbon4Main5LocalB21locale399a6cfdbb1123bEEiRKT_(ptr noundef nonnull align 4 dereferenceable(4) %0) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !10
// CHECK:STDOUT:   %1 = load i32, ptr @_ZZ5CountIN6Carbon4Main5LocalB21locale399a6cfdbb1123bEEiRKT_E1n, align 4, !tbaa !13
// CHECK:STDOUT:   %inc = add nsw i32 %1, 1
// CHECK:STDOUT:   store i32 %inc, ptr @_ZZ5CountIN6Carbon4Main5LocalB21locale399a6cfdbb1123bEEiRKT_E1n, align 4, !tbaa !13
// CHECK:STDOUT:   ret i32 %inc
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z5CountIN6Carbon4Main5LocalB21local55d2a0c7477c9c67EEiRKT_(ptr noundef nonnull align 4 dereferenceable(4) %0) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !15
// CHECK:STDOUT:   %1 = load i32, ptr @_ZZ5CountIN6Carbon4Main5LocalB21local55d2a0c7477c9c67EEiRKT_E1n, align 4, !tbaa !13
// CHECK:STDOUT:   %inc = add nsw i32 %1, 1
// CHECK:STDOUT:   store i32 %inc, ptr @_ZZ5CountIN6Carbon4Main5LocalB21local55d2a0c7477c9c67EEiRKT_E1n, align 4, !tbaa !13
// CHECK:STDOUT:   ret i32 %inc
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #3 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.module.flags = !{!17, !18, !19, !20}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!22}
// CHECK:STDOUT:
// CHECK:STDOUT: !6 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !7 = !{!"omnipotent char", !6, i64 0}
// CHECK:STDOUT: !8 = !{!"any pointer", !7, i64 0}
// CHECK:STDOUT: !9 = !{!"p1 _ZTSN6Carbon4Main5LocalB21locale399a6cfdbb1123bE", !8, i64 0}
// CHECK:STDOUT: !10 = !{!9, !9, i64 0}
// CHECK:STDOUT: !11 = !{!"int", !7, i64 0}
// CHECK:STDOUT: !13 = !{!11, !11, i64 0}
// CHECK:STDOUT: !14 = !{!"p1 _ZTSN6Carbon4Main5LocalB21local55d2a0c7477c9c67E", !8, i64 0}
// CHECK:STDOUT: !15 = !{!14, !14, i64 0}
// CHECK:STDOUT: !17 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !18 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !19 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !20 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !21 = !{!"__libc_errno", !11, i64 0}
// CHECK:STDOUT: !22 = !{!21, !11, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use_class_of_library.carbon'
// CHECK:STDOUT: source_filename = "use_class_of_library.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z5CountIN6Carbon4Main5LocalB21locale399a6cfdbb1123bEEiRKT_ = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z5CountIN6Carbon4Main5LocalB21local1adb06d408ed0378EEiRKT_ = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZZ5CountIN6Carbon4Main5LocalB21locale399a6cfdbb1123bEEiRKT_E1n = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZZ5CountIN6Carbon4Main5LocalB21local1adb06d408ed0378EEiRKT_E1n = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZZ5CountIN6Carbon4Main5LocalB21locale399a6cfdbb1123bEEiRKT_E1n = linkonce_odr dso_local global i32 0, comdat, align 4
// CHECK:STDOUT: @_ZZ5CountIN6Carbon4Main5LocalB21local1adb06d408ed0378EEiRKT_E1n = linkonce_odr dso_local global i32 0, comdat, align 4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_19.1.temp = alloca { i32 }, align 4
// CHECK:STDOUT:   %.loc9_20.1.temp = alloca { i32 }, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc8_19.1.temp)
// CHECK:STDOUT:   call void @_CFirst.Main(ptr %.loc8_19.1.temp)
// CHECK:STDOUT:   %Count__carbon_thunk.call.loc8 = call i32 @_Z5CountIN6Carbon4Main5LocalB21locale399a6cfdbb1123bEEiRKT_.carbon_thunk._(ptr %.loc8_19.1.temp)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc9_20.1.temp)
// CHECK:STDOUT:   call void @_CSecond.Main(ptr %.loc9_20.1.temp)
// CHECK:STDOUT:   %Count__carbon_thunk.call.loc9 = call i32 @_Z5CountIN6Carbon4Main5LocalB21local1adb06d408ed0378EEiRKT_.carbon_thunk._(ptr %.loc9_20.1.temp)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CFirst.Main(ptr sret({ i32 }))
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_Z5CountIN6Carbon4Main5LocalB21locale399a6cfdbb1123bEEiRKT_.carbon_thunk._(ptr noundef %0) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !10
// CHECK:STDOUT:   %1 = load ptr, ptr %.addr, align 8, !tbaa !10
// CHECK:STDOUT:   %call = call noundef i32 @_Z5CountIN6Carbon4Main5LocalB21locale399a6cfdbb1123bEEiRKT_(ptr noundef nonnull align 4 dereferenceable(4) %1) #0
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CSecond.Main(ptr sret({ i32 }))
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_Z5CountIN6Carbon4Main5LocalB21local1adb06d408ed0378EEiRKT_.carbon_thunk._(ptr noundef %0) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !26
// CHECK:STDOUT:   %1 = load ptr, ptr %.addr, align 8, !tbaa !26
// CHECK:STDOUT:   %call = call noundef i32 @_Z5CountIN6Carbon4Main5LocalB21local1adb06d408ed0378EEiRKT_(ptr noundef nonnull align 4 dereferenceable(4) %1) #0
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z5CountIN6Carbon4Main5LocalB21locale399a6cfdbb1123bEEiRKT_(ptr noundef nonnull align 4 dereferenceable(4) %0) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !10
// CHECK:STDOUT:   %1 = load i32, ptr @_ZZ5CountIN6Carbon4Main5LocalB21locale399a6cfdbb1123bEEiRKT_E1n, align 4, !tbaa !13
// CHECK:STDOUT:   %inc = add nsw i32 %1, 1
// CHECK:STDOUT:   store i32 %inc, ptr @_ZZ5CountIN6Carbon4Main5LocalB21locale399a6cfdbb1123bEEiRKT_E1n, align 4, !tbaa !13
// CHECK:STDOUT:   ret i32 %inc
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z5CountIN6Carbon4Main5LocalB21local1adb06d408ed0378EEiRKT_(ptr noundef nonnull align 4 dereferenceable(4) %0) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !26
// CHECK:STDOUT:   %1 = load i32, ptr @_ZZ5CountIN6Carbon4Main5LocalB21local1adb06d408ed0378EEiRKT_E1n, align 4, !tbaa !13
// CHECK:STDOUT:   %inc = add nsw i32 %1, 1
// CHECK:STDOUT:   store i32 %inc, ptr @_ZZ5CountIN6Carbon4Main5LocalB21local1adb06d408ed0378EEiRKT_E1n, align 4, !tbaa !13
// CHECK:STDOUT:   ret i32 %inc
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #3 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.module.flags = !{!17, !18, !19, !20}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!22}
// CHECK:STDOUT:
// CHECK:STDOUT: !6 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !7 = !{!"omnipotent char", !6, i64 0}
// CHECK:STDOUT: !8 = !{!"any pointer", !7, i64 0}
// CHECK:STDOUT: !9 = !{!"p1 _ZTSN6Carbon4Main5LocalB21locale399a6cfdbb1123bE", !8, i64 0}
// CHECK:STDOUT: !10 = !{!9, !9, i64 0}
// CHECK:STDOUT: !11 = !{!"int", !7, i64 0}
// CHECK:STDOUT: !13 = !{!11, !11, i64 0}
// CHECK:STDOUT: !17 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !18 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !19 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !20 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !21 = !{!"__libc_errno", !11, i64 0}
// CHECK:STDOUT: !22 = !{!21, !11, i64 0}
// CHECK:STDOUT: !25 = !{!"p1 _ZTSN6Carbon4Main5LocalB21local1adb06d408ed0378E", !8, i64 0}
// CHECK:STDOUT: !26 = !{!25, !25, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'virtual_function.carbon'
// CHECK:STDOUT: source_filename = "virtual_function.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6Carbon4Main3DogB21local7d9e3f7c519c7469D2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6Carbon4Main3DogB21local7d9e3f7c519c7469D0Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6AnimalC2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTVN6Carbon4Main3DogB21local7d9e3f7c519c7469E = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTIN6Carbon4Main3DogB21local7d9e3f7c519c7469E = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTSN6Carbon4Main3DogB21local7d9e3f7c519c7469E = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV6Animal = available_externally constant { [5 x ptr] } { [5 x ptr] [ptr null, ptr @_ZTI6Animal, ptr @_ZN6AnimalD1Ev, ptr @_ZN6AnimalD0Ev, ptr @_ZNK6Animal4LegsEv] }, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main3DogB21local7d9e3f7c519c7469E = linkonce_odr dso_local constant { [5 x ptr] } { [5 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main3DogB21local7d9e3f7c519c7469E, ptr @_ZN6Carbon4Main3DogB21local7d9e3f7c519c7469D2Ev, ptr @_ZN6Carbon4Main3DogB21local7d9e3f7c519c7469D0Ev, ptr @_ZNK6Carbon4Main3DogB21local7d9e3f7c519c74694LegsEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTI6Animal = external constant ptr
// CHECK:STDOUT: @_ZTIN6Carbon4Main3DogB21local7d9e3f7c519c7469E = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTSN6Carbon4Main3DogB21local7d9e3f7c519c7469E, ptr @_ZTI6Animal }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv120__si_class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTSN6Carbon4Main3DogB21local7d9e3f7c519c7469E = linkonce_odr dso_local constant [43 x i8] c"N6Carbon4Main3DogB21local7d9e3f7c519c7469E\00", comdat, align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %dog.var = alloca { [8 x i8] }, align 8
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %dog.var)
// CHECK:STDOUT:   %.loc17_46.1.base = getelementptr inbounds nuw i8, ptr %dog.var, i64 0
// CHECK:STDOUT:   call void @_ZN6AnimalC1Ev.carbon_thunk.(ptr %.loc17_46.1.base)
// CHECK:STDOUT:   %.loc17_46.7.base = getelementptr inbounds nuw i8, ptr %dog.var, i64 0
// CHECK:STDOUT:   %.loc17_46.8.vptr = getelementptr inbounds nuw i8, ptr %.loc17_46.7.base, i64 0
// CHECK:STDOUT:   store ptr getelementptr inbounds inrange(-16, 24) (i8, ptr @_ZTVN6Carbon4Main3DogB21local7d9e3f7c519c7469E, i64 16), ptr %.loc17_46.8.vptr, align 8
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4fbf13194941c44b(ptr %dog.var)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Animal4LegsEv.carbon_thunk._(ptr noundef nonnull align 8 dereferenceable(8) %this) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !33
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !33, !nonnull !35, !align !36
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !38
// CHECK:STDOUT:   %vfn = getelementptr inbounds i8, ptr %vtable, i64 16
// CHECK:STDOUT:   %1 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   %call = call noundef i32 %1(ptr noundef nonnull align 8 dereferenceable(8) %0) #0
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CLegs.Dog:enclosed.94e065284a2f2c46"(ptr %self) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 4
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr i32 @"_CLegs:thunk:Animal.Cpp:Dog:enclosed.94e065284a2f2c46"(ptr %self) #2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.Legs.call = call i32 @"_CLegs.Dog:enclosed.94e065284a2f2c46"(ptr %self)
// CHECK:STDOUT:   ret i32 %Dog.Legs.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CLegs:cpp_thunk.Dog:enclosed.94e065284a2f2c46"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.Legs.call = call i32 @"_CLegs.Dog:enclosed.94e065284a2f2c46"(ptr %self)
// CHECK:STDOUT:   store i32 %Dog.Legs.call, ptr %_, align 4
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6AnimalC1Ev.carbon_thunk.(ptr noundef %return) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !33
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !33
// CHECK:STDOUT:   call void @_ZN6AnimalC2Ev(ptr noundef nonnull align 8 dereferenceable(8) %0) #0
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare void @_ZN6AnimalD1Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8)) unnamed_addr #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.9c05f9db4a727c5b:core.SubobjectDestroy.Core"(ptr %self) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_3.1.base = getelementptr inbounds nuw i8, ptr %self, i64 0
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.80419090f09e79f1(ptr %.loc17_3.1.base)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.635e530e9bdedb8a:core.SubobjectDestroy.Core"(ptr %self) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_3.1.base = getelementptr inbounds nuw i8, ptr %self, i64 0
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.80419090f09e79f1(ptr %.loc17_3.1.base)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Dog:enclosed.2c1bab29ee3077db"(ptr %self) #2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4fbf13194941c44b(ptr %t) #0 {
// CHECK:STDOUT:   call void @"_COp.635e530e9bdedb8a:core.SubobjectDestroy.Core"(ptr %t)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.80419090f09e79f1(ptr %t) #0 {
// CHECK:STDOUT:   call void @_ZN6AnimalD1Ev(ptr %t)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare void @_ZN6AnimalD0Ev(ptr noundef nonnull align 8 dereferenceable(8)) unnamed_addr #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare noundef i32 @_ZNK6Animal4LegsEv(ptr noundef nonnull align 8 dereferenceable(8)) unnamed_addr #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN6Carbon4Main3DogB21local7d9e3f7c519c7469D2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %this) unnamed_addr #5 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !40
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_C__destroy_thunk:thunk.Dog:enclosed.2c1bab29ee3077db"(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   call void @_ZN6AnimalD2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %this1) #0
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN6Carbon4Main3DogB21local7d9e3f7c519c7469D0Ev(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #5 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !40
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_ZN6Carbon4Main3DogB21local7d9e3f7c519c7469D2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %this1) #0
// CHECK:STDOUT:   call void @_ZdlPvm(ptr allocptr noundef %this1, i64 noundef 8) #7
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main3DogB21local7d9e3f7c519c74694LegsEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #1 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !40
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CLegs:cpp_thunk.Dog:enclosed.94e065284a2f2c46"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN6AnimalC2Ev(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #5 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !33
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   store ptr getelementptr inbounds inrange(-16, 24) (i8, ptr @_ZTV6Animal, i64 16), ptr %this1, align 8, !tbaa !38
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare void @_ZN6AnimalD2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8)) unnamed_addr #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nobuiltin nounwind
// CHECK:STDOUT: declare void @_ZdlPvm(ptr allocptr noundef, i64 noundef) #6
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZN6AnimalD1Ev, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.80419090f09e79f1, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZN6Carbon4Main3DogB21local7d9e3f7c519c7469D2Ev, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #5 = { inlinehint mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { nobuiltin nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #7 = { builtin nounwind allockind("free") "alloc-family"="_Znwm" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.module.flags = !{!17, !18, !19, !20}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!22}
// CHECK:STDOUT:
// CHECK:STDOUT: !6 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !7 = !{!"omnipotent char", !6, i64 0}
// CHECK:STDOUT: !8 = !{!"any pointer", !7, i64 0}
// CHECK:STDOUT: !11 = !{!"int", !7, i64 0}
// CHECK:STDOUT: !17 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !18 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !19 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !20 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !21 = !{!"__libc_errno", !11, i64 0}
// CHECK:STDOUT: !22 = !{!21, !11, i64 0}
// CHECK:STDOUT: !32 = !{!"p1 _ZTS6Animal", !8, i64 0}
// CHECK:STDOUT: !33 = !{!32, !32, i64 0}
// CHECK:STDOUT: !35 = !{}
// CHECK:STDOUT: !36 = !{i64 8}
// CHECK:STDOUT: !37 = !{!"vtable pointer", !6, i64 0}
// CHECK:STDOUT: !38 = !{!37, !37, i64 0}
// CHECK:STDOUT: !39 = !{!"p1 _ZTSN6Carbon4Main3DogB21local7d9e3f7c519c7469E", !8, i64 0}
// CHECK:STDOUT: !40 = !{!39, !39, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'function_in_function.carbon'
// CHECK:STDOUT: source_filename = "function_in_function.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CFirst.Main() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Call.call = call i32 @_Z4CallPFiiEi(ptr @"_CDouble:enclosed.71f0682fac7f81a9", i32 1)
// CHECK:STDOUT:   ret i32 %Call.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CDouble:enclosed.71f0682fac7f81a9"(i32 %n) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Int.as.MulWith.impl.Op.call = mul i32 %n, 2
// CHECK:STDOUT:   ret i32 %Int.as.MulWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CDouble:cpp_thunk:enclosed.71f0682fac7f81a9"(i32 noundef %_, ptr noundef nonnull align 4 dereferenceable(4) %_1) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Double.call = call i32 @"_CDouble:enclosed.71f0682fac7f81a9"(i32 %_)
// CHECK:STDOUT:   store i32 %Double.call, ptr %_1, align 4
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare noundef i32 @_Z4CallPFiiEi(ptr noundef, i32 noundef) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CSecond.Main() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Call.call.loc15_71 = call i32 @_Z4CallPFiiEi(ptr @"_Cfn:enclosed.4aa985f23baf4a30", i32 2)
// CHECK:STDOUT:   %Call.call.loc15_72 = call i32 @_Z4CallPFiiEi(ptr @"_CDouble:enclosed.a7c66186b2074938", i32 %Call.call.loc15_71)
// CHECK:STDOUT:   ret i32 %Call.call.loc15_72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CDouble:enclosed.a7c66186b2074938"(i32 %n) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %n, %n
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_Cfn:enclosed.4aa985f23baf4a30"(i32 %n) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 %n
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_Cfn:cpp_thunk:enclosed.4aa985f23baf4a30"(i32 noundef %_, ptr noundef nonnull align 4 dereferenceable(4) %_1) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %fn.call = call i32 @"_Cfn:enclosed.4aa985f23baf4a30"(i32 %_)
// CHECK:STDOUT:   store i32 %fn.call, ptr %_1, align 4
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CDouble:cpp_thunk:enclosed.a7c66186b2074938"(i32 noundef %_, ptr noundef nonnull align 4 dereferenceable(4) %_1) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Double.call = call i32 @"_CDouble:enclosed.a7c66186b2074938"(i32 %_)
// CHECK:STDOUT:   store i32 %Double.call, ptr %_1, align 4
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.module.flags = !{!17, !18, !19, !20}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!22}
// CHECK:STDOUT:
// CHECK:STDOUT: !6 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !7 = !{!"omnipotent char", !6, i64 0}
// CHECK:STDOUT: !11 = !{!"int", !7, i64 0}
// CHECK:STDOUT: !17 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !18 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !19 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !20 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !21 = !{!"__libc_errno", !11, i64 0}
// CHECK:STDOUT: !22 = !{!21, !11, i64 0}
// CHECK:STDOUT:
