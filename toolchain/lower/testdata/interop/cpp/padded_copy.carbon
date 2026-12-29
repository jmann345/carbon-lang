// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --no-debug-info
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/padded_copy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/padded_copy.carbon

// --- padded_copy.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Plain {
  int n;
  signed char m;
  ~Plain();
};
struct Word { volatile int n; };
struct Device : Word {
  signed char m;
  Device(const Device&) = default;
  ~Device();
};
struct Custom {
  int n;
  signed char m;
  Custom(const Custom&) noexcept;
  ~Custom();
};
''';

// The destination may be a base subobject. The last three bytes of each
// eight-byte object can belong to another member of the derived class.
fn ViaCopy[T: Core.Copy](dst: T*, src: T*) {
  *dst = *src;
}

// Only Device needs a volatile copy. Custom must call its constructor.
fn Use(p: Cpp.Plain*, q: Cpp.Plain*, d: Cpp.Device*, e: Cpp.Device*,
       c: Cpp.Custom*, s: Cpp.Custom*) {
  ViaCopy(p, q);
  ViaCopy(d, e);
  ViaCopy(c, s);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'padded_copy.carbon'
// CHECK:STDOUT: source_filename = "padded_copy.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr %p, ptr %q, ptr %d, ptr %e, ptr %c, ptr %s) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CViaCopy.Main.4c08a5f158cffb01(ptr %p, ptr %q)
// CHECK:STDOUT:   call void @_CViaCopy.Main.9f2d1403a2a6b87b(ptr %d, ptr %e)
// CHECK:STDOUT:   call void @_CViaCopy.Main.675793cba7dca9c4(ptr %c, ptr %s)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN5PlainC1ERKS_.carbon_thunk._(ptr noundef %0, ptr noundef %return) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !13
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !13
// CHECK:STDOUT:   %1 = load ptr, ptr %return.addr, align 8, !tbaa !13
// CHECK:STDOUT:   %2 = load ptr, ptr %.addr, align 8, !tbaa !13
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %1, ptr align 4 %2, i64 8, i1 false), !tbaa.struct !18
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_COp:thunk:Copy.046aa63d5256d8b6.Core:Plain.Cpp"(ptr sret([8 x i8]) %return, ptr %self) #2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 1 %self, i64 5, i1 false)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6DeviceC1ERKS_.carbon_thunk._(ptr noundef %0, ptr noundef %return) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !20
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !20
// CHECK:STDOUT:   %1 = load ptr, ptr %return.addr, align 8, !tbaa !20
// CHECK:STDOUT:   %2 = load ptr, ptr %.addr, align 8, !tbaa !20
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %1, ptr align 4 %2, i64 8, i1 false)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_COp:thunk:Copy.7cf1ff970bff25ce.Core:Device.Cpp"(ptr sret([8 x i8]) %return, ptr %self) #2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 1 %self, i64 5, i1 true)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6CustomC1ERKS_.carbon_thunk._(ptr noundef %0, ptr noundef %return) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !24
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !24
// CHECK:STDOUT:   %1 = load ptr, ptr %return.addr, align 8, !tbaa !24
// CHECK:STDOUT:   %2 = load ptr, ptr %.addr, align 8, !tbaa !24
// CHECK:STDOUT:   call void @_ZN6CustomC1ERKS_(ptr noundef nonnull align 4 dereferenceable(5) %1, ptr noundef nonnull align 4 dereferenceable(5) %2) #0
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_COp:thunk:Copy.90d0f1374ca88065.Core:Custom.Cpp"(ptr sret([8 x i8]) %return, ptr %self) #2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_ZN6CustomC1ERKS_.carbon_thunk._(ptr %self, ptr %return)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CViaCopy.Main.4c08a5f158cffb01(ptr %dst, ptr %src) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp:thunk:Copy.046aa63d5256d8b6.Core:Plain.Cpp"(ptr %dst, ptr %src)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CViaCopy.Main.9f2d1403a2a6b87b(ptr %dst, ptr %src) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp:thunk:Copy.7cf1ff970bff25ce.Core:Device.Cpp"(ptr %dst, ptr %src)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CViaCopy.Main.675793cba7dca9c4(ptr %dst, ptr %src) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp:thunk:Copy.90d0f1374ca88065.Core:Custom.Cpp"(ptr %dst, ptr %src)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare void @_ZN6CustomC1ERKS_(ptr noundef nonnull align 4 dereferenceable(5), ptr noundef nonnull align 4 dereferenceable(5)) unnamed_addr #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 3, 0, 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.module.flags = !{!26, !27, !28, !29}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!31}
// CHECK:STDOUT:
// CHECK:STDOUT: !9 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !10 = !{!"omnipotent char", !9, i64 0}
// CHECK:STDOUT: !11 = !{!"any pointer", !10, i64 0}
// CHECK:STDOUT: !12 = !{!"p1 _ZTS5Plain", !11, i64 0}
// CHECK:STDOUT: !13 = !{!12, !12, i64 0}
// CHECK:STDOUT: !14 = !{!"int", !10, i64 0}
// CHECK:STDOUT: !16 = !{!14, !14, i64 0}
// CHECK:STDOUT: !17 = !{!10, !10, i64 0}
// CHECK:STDOUT: !18 = !{i64 0, i64 4, !16, i64 4, i64 1, !17}
// CHECK:STDOUT: !19 = !{!"p1 _ZTS6Device", !11, i64 0}
// CHECK:STDOUT: !20 = !{!19, !19, i64 0}
// CHECK:STDOUT: !23 = !{!"p1 _ZTS6Custom", !11, i64 0}
// CHECK:STDOUT: !24 = !{!23, !23, i64 0}
// CHECK:STDOUT: !26 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !27 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !28 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !29 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !30 = !{!"__libc_errno", !14, i64 0}
// CHECK:STDOUT: !31 = !{!30, !14, i64 0}
// CHECK:STDOUT:
