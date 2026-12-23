// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu --no-debug-info --cpp-exceptions=none
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/function/import/constexpr.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/function/import/constexpr.carbon

// --- short_result.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
constexpr short Half(short x) { return x / 2; }
''';

// The thunk for `Half` writes its result to a return slot. It is not called for
// a constant argument, so the value is stored here.
fn InitVar() {
  var unused x: i16 = Cpp.Half(10);
}

fn Assign(p: i16*) {
  *p = Cpp.Half(12);
}

fn UseValue() -> i32 {
  return Cpp.Half(14) as i32;
}

fn Return() -> i16 {
  return Cpp.Half(16);
}

// The thunk is called for an argument that is not a constant.
fn CallAtRuntime(n: i16) -> i16 {
  var unused x: i16 = Cpp.Half(n);
  return Cpp.Half(n);
}

// --- template.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
constexpr short Half(short x) { return x / 2; }
''';

// Whether the call is constant is known only in the specific.
fn InTemplate(template N: i16) -> i16 {
  var x: i16 = Cpp.Half(N);
  x = Cpp.Half(N);
  return Cpp.Half(N);
}

fn Run() {
  InTemplate(10);
  InTemplate(12);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'short_result.carbon'
// CHECK:STDOUT: source_filename = "short_result.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z4Halfs = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @int_10.2fd = internal constant i16 10
// CHECK:STDOUT: @int_12.6bf = internal constant i16 12
// CHECK:STDOUT: @int_6 = internal constant i16 6
// CHECK:STDOUT: @int_14.863 = internal constant i16 14
// CHECK:STDOUT: @int_7.a6b = internal constant i16 7
// CHECK:STDOUT: @int_16.83c = internal constant i16 16
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CInitVar.Main() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %x.var = alloca i16, align 2
// CHECK:STDOUT:   %.loc11_32.3.temp = alloca i16, align 2
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %x.var)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc11_32.3.temp)
// CHECK:STDOUT:   store i16 10, ptr %.loc11_32.3.temp, align 2
// CHECK:STDOUT:   store i16 5, ptr %x.var, align 2
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z4Halfs.carbon_thunk._(ptr noundef %x, ptr noundef %return) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %x.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %x, ptr %x.addr, align 8, !tbaa !20
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !20
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !20
// CHECK:STDOUT:   %1 = load ptr, ptr %x.addr, align 8, !tbaa !20
// CHECK:STDOUT:   %2 = load i16, ptr %1, align 2, !tbaa !21
// CHECK:STDOUT:   %call = call noundef i16 @_Z4Halfs(i16 noundef signext %2)
// CHECK:STDOUT:   store i16 %call, ptr %0, align 2, !tbaa !21
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CAssign.Main(ptr %p) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc15_17.3.temp = alloca i16, align 2
// CHECK:STDOUT:   %.loc15_19.1.temp = alloca i16, align 2
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc15_17.3.temp)
// CHECK:STDOUT:   store i16 12, ptr %.loc15_17.3.temp, align 2
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc15_19.1.temp)
// CHECK:STDOUT:   store i16 6, ptr %.loc15_19.1.temp, align 2
// CHECK:STDOUT:   store i16 6, ptr %p, align 2
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseValue.Main() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_19.3.temp = alloca i16, align 2
// CHECK:STDOUT:   %.loc19_21.1.temp = alloca i16, align 2
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc19_19.3.temp)
// CHECK:STDOUT:   store i16 14, ptr %.loc19_19.3.temp, align 2
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc19_21.1.temp)
// CHECK:STDOUT:   store i16 7, ptr %.loc19_21.1.temp, align 2
// CHECK:STDOUT:   ret i32 7
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i16 @_CReturn.Main() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc23_19.3.temp = alloca i16, align 2
// CHECK:STDOUT:   %.loc23_21.1.temp = alloca i16, align 2
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc23_19.3.temp)
// CHECK:STDOUT:   store i16 16, ptr %.loc23_19.3.temp, align 2
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc23_21.1.temp)
// CHECK:STDOUT:   ret i16 8
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i16 @_CCallAtRuntime.Main(i16 %n) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %x.var = alloca i16, align 2
// CHECK:STDOUT:   %.loc28_32.1.temp = alloca i16, align 2
// CHECK:STDOUT:   %.loc29_19.1.temp = alloca i16, align 2
// CHECK:STDOUT:   %.loc29_20.1.temp = alloca i16, align 2
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %x.var)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc28_32.1.temp)
// CHECK:STDOUT:   store i16 %n, ptr %.loc28_32.1.temp, align 2
// CHECK:STDOUT:   call void @_Z4Halfs.carbon_thunk._(ptr %.loc28_32.1.temp, ptr %x.var)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc29_19.1.temp)
// CHECK:STDOUT:   store i16 %n, ptr %.loc29_19.1.temp, align 2
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc29_20.1.temp)
// CHECK:STDOUT:   call void @_Z4Halfs.carbon_thunk._(ptr %.loc29_19.1.temp, ptr %.loc29_20.1.temp)
// CHECK:STDOUT:   %0 = load i16, ptr %.loc29_20.1.temp, align 2
// CHECK:STDOUT:   ret i16 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i16 @_Z4Halfs(i16 noundef %x) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %x.addr = alloca i16, align 2
// CHECK:STDOUT:   store i16 %x, ptr %x.addr, align 2, !tbaa !21
// CHECK:STDOUT:   %0 = load i16, ptr %x.addr, align 2, !tbaa !21
// CHECK:STDOUT:   %conv = sext i16 %0 to i32
// CHECK:STDOUT:   %div = sdiv i32 %conv, 2
// CHECK:STDOUT:   %conv1 = trunc i32 %div to i16
// CHECK:STDOUT:   ret i16 %conv1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #3 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.module.flags = !{!22, !23, !24, !25}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!28}
// CHECK:STDOUT:
// CHECK:STDOUT: !15 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !16 = !{!"omnipotent char", !15, i64 0}
// CHECK:STDOUT: !17 = !{!"short", !16, i64 0}
// CHECK:STDOUT: !18 = !{!"any pointer", !16, i64 0}
// CHECK:STDOUT: !19 = !{!"p1 short", !18, i64 0}
// CHECK:STDOUT: !20 = !{!19, !19, i64 0}
// CHECK:STDOUT: !21 = !{!17, !17, i64 0}
// CHECK:STDOUT: !22 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !23 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !24 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !25 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !26 = !{!"int", !16, i64 0}
// CHECK:STDOUT: !27 = !{!"__libc_errno", !26, i64 0}
// CHECK:STDOUT: !28 = !{!27, !26, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'template.carbon'
// CHECK:STDOUT: source_filename = "template.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z4Halfs = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @int_10.2fd = internal constant i16 10
// CHECK:STDOUT: @int_5 = internal constant i16 5
// CHECK:STDOUT: @int_12.6bf = internal constant i16 12
// CHECK:STDOUT: @int_6 = internal constant i16 6
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %InTemplate.call.loc16 = call i16 @_CInTemplate.Main.f8cfa7cfeb08a6a2()
// CHECK:STDOUT:   %InTemplate.call.loc17 = call i16 @_CInTemplate.Main.d7e680862d7b00cc()
// CHECK:STDOUT:   ret i32 0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z4Halfs.carbon_thunk._(ptr noundef %x, ptr noundef %return) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %x.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %x, ptr %x.addr, align 8, !tbaa !20
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !20
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !20
// CHECK:STDOUT:   %1 = load ptr, ptr %x.addr, align 8, !tbaa !20
// CHECK:STDOUT:   %2 = load i16, ptr %1, align 2, !tbaa !21
// CHECK:STDOUT:   %call = call noundef i16 @_Z4Halfs(i16 noundef signext %2)
// CHECK:STDOUT:   store i16 %call, ptr %0, align 2, !tbaa !21
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i16 @_CInTemplate.Main.f8cfa7cfeb08a6a2() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %x.var = alloca i16, align 2
// CHECK:STDOUT:   %.22e884.10.temp = alloca i16, align 2
// CHECK:STDOUT:   %.22e884.8.temp = alloca i16, align 2
// CHECK:STDOUT:   %.22e884.9.temp = alloca i16, align 2
// CHECK:STDOUT:   %.22e884.6.temp = alloca i16, align 2
// CHECK:STDOUT:   %.22e884.7.temp = alloca i16, align 2
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %x.var)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.22e884.10.temp)
// CHECK:STDOUT:   store i16 10, ptr %.22e884.10.temp, align 2
// CHECK:STDOUT:   store i16 5, ptr %x.var, align 2
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.22e884.8.temp)
// CHECK:STDOUT:   store i16 10, ptr %.22e884.8.temp, align 2
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.22e884.9.temp)
// CHECK:STDOUT:   store i16 5, ptr %.22e884.9.temp, align 2
// CHECK:STDOUT:   store i16 5, ptr %x.var, align 2
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.22e884.6.temp)
// CHECK:STDOUT:   store i16 10, ptr %.22e884.6.temp, align 2
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.22e884.7.temp)
// CHECK:STDOUT:   ret i16 5
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i16 @_CInTemplate.Main.d7e680862d7b00cc() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %x.var = alloca i16, align 2
// CHECK:STDOUT:   %.22e884.5.temp = alloca i16, align 2
// CHECK:STDOUT:   %.22e884.3.temp = alloca i16, align 2
// CHECK:STDOUT:   %.22e884.4.temp = alloca i16, align 2
// CHECK:STDOUT:   %.22e884.1.temp = alloca i16, align 2
// CHECK:STDOUT:   %.22e884.2.temp = alloca i16, align 2
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %x.var)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.22e884.5.temp)
// CHECK:STDOUT:   store i16 12, ptr %.22e884.5.temp, align 2
// CHECK:STDOUT:   store i16 6, ptr %x.var, align 2
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.22e884.3.temp)
// CHECK:STDOUT:   store i16 12, ptr %.22e884.3.temp, align 2
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.22e884.4.temp)
// CHECK:STDOUT:   store i16 6, ptr %.22e884.4.temp, align 2
// CHECK:STDOUT:   store i16 6, ptr %x.var, align 2
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.22e884.1.temp)
// CHECK:STDOUT:   store i16 12, ptr %.22e884.1.temp, align 2
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.22e884.2.temp)
// CHECK:STDOUT:   ret i16 6
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i16 @_Z4Halfs(i16 noundef %x) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %x.addr = alloca i16, align 2
// CHECK:STDOUT:   store i16 %x, ptr %x.addr, align 2, !tbaa !21
// CHECK:STDOUT:   %0 = load i16, ptr %x.addr, align 2, !tbaa !21
// CHECK:STDOUT:   %conv = sext i16 %0 to i32
// CHECK:STDOUT:   %div = sdiv i32 %conv, 2
// CHECK:STDOUT:   %conv1 = trunc i32 %div to i16
// CHECK:STDOUT:   ret i16 %conv1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #3 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.module.flags = !{!22, !23, !24, !25}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!28}
// CHECK:STDOUT:
// CHECK:STDOUT: !15 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !16 = !{!"omnipotent char", !15, i64 0}
// CHECK:STDOUT: !17 = !{!"short", !16, i64 0}
// CHECK:STDOUT: !18 = !{!"any pointer", !16, i64 0}
// CHECK:STDOUT: !19 = !{!"p1 short", !18, i64 0}
// CHECK:STDOUT: !20 = !{!19, !19, i64 0}
// CHECK:STDOUT: !21 = !{!17, !17, i64 0}
// CHECK:STDOUT: !22 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !23 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !24 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !25 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !26 = !{!"int", !16, i64 0}
// CHECK:STDOUT: !27 = !{!"__libc_errno", !26, i64 0}
// CHECK:STDOUT: !28 = !{!27, !26, i64 0}
// CHECK:STDOUT:
