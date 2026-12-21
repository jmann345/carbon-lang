// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/operators/export_comparison.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/operators/export_comparison.carbon

// --- eq_and_ordered.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.EqWith(Meters) {
  fn Equal(self, other: Meters) -> bool { return self.value == other.value; }
}

impl Meters as Core.OrderedWith(Meters) {
  fn Less(self, other: Meters) -> bool { return self.value < other.value; }
  fn LessOrEquivalent(self, other: Meters) -> bool {
    return self.value <= other.value;
  }
  fn Greater(self, other: Meters) -> bool { return self.value > other.value; }
  fn GreaterOrEquivalent(self, other: Meters) -> bool {
    return self.value >= other.value;
  }
}

inline Cpp '''
inline int CompareInCpp(int a, int b) {
  Carbon::Meters x = Carbon::Meters::Make(a);
  Carbon::Meters y = Carbon::Meters::Make(b);
  return (x == y) + 2 * (x != y) + 4 * (x < y) + 8 * (x <= y) +
         16 * (x > y) + 32 * (x >= y);
}
''';

fn Run() -> i32 { return Cpp.CompareInCpp(1, 2); }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'eq_and_ordered.carbon'
// CHECK:STDOUT: source_filename = "eq_and_ordered.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %"class.Carbon::Main::Meters" = type { i32 }
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z12CompareInCppii = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [79 x i8] c"carbon: C++ exception escaped into Carbon through `CompareInCpp`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Meters.Main(ptr sret({ i32 }) %return, i32 %n) #0 !dbg !20 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_49.2.value = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !26
// CHECK:STDOUT:   store i32 %n, ptr %.loc7_49.2.value, align 4, !dbg !26
// CHECK:STDOUT:   ret void, !dbg !27
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @"_CEqual.Meters.Main:EqWith.b69bc498d15e4c3c.Core"(ptr %self, ptr %other) #0 !dbg !29 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_54.1.value = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !36
// CHECK:STDOUT:   %.loc11_54.2 = load i32, ptr %.loc11_54.1.value, align 4, !dbg !36
// CHECK:STDOUT:   %.loc11_69.1.value = getelementptr inbounds nuw { i32 }, ptr %other, i32 0, i32 0, !dbg !37
// CHECK:STDOUT:   %.loc11_69.2 = load i32, ptr %.loc11_69.1.value, align 4, !dbg !37
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call = icmp eq i32 %.loc11_54.2, %.loc11_69.2, !dbg !36
// CHECK:STDOUT:   ret i1 %Int.as.EqWith.impl.Equal.call, !dbg !38
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @"_CLess.Meters.Main:OrderedWith.b69bc498d15e4c3c.Core"(ptr %self, ptr %other) #0 !dbg !40 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc15_53.1.value = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !47
// CHECK:STDOUT:   %.loc15_53.2 = load i32, ptr %.loc15_53.1.value, align 4, !dbg !47
// CHECK:STDOUT:   %.loc15_67.1.value = getelementptr inbounds nuw { i32 }, ptr %other, i32 0, i32 0, !dbg !48
// CHECK:STDOUT:   %.loc15_67.2 = load i32, ptr %.loc15_67.1.value, align 4, !dbg !48
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.call = icmp slt i32 %.loc15_53.2, %.loc15_67.2, !dbg !47
// CHECK:STDOUT:   ret i1 %Int.as.OrderedWith.impl.Less.call, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @"_CLessOrEquivalent.Meters.Main:OrderedWith.b69bc498d15e4c3c.Core"(ptr %self, ptr %other) #0 !dbg !51 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_16.1.value = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !58
// CHECK:STDOUT:   %.loc17_16.2 = load i32, ptr %.loc17_16.1.value, align 4, !dbg !58
// CHECK:STDOUT:   %.loc17_31.1.value = getelementptr inbounds nuw { i32 }, ptr %other, i32 0, i32 0, !dbg !59
// CHECK:STDOUT:   %.loc17_31.2 = load i32, ptr %.loc17_31.1.value, align 4, !dbg !59
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.LessOrEquivalent.call = icmp sle i32 %.loc17_16.2, %.loc17_31.2, !dbg !58
// CHECK:STDOUT:   ret i1 %Int.as.OrderedWith.impl.LessOrEquivalent.call, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @"_CGreater.Meters.Main:OrderedWith.b69bc498d15e4c3c.Core"(ptr %self, ptr %other) #0 !dbg !62 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_56.1.value = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !69
// CHECK:STDOUT:   %.loc19_56.2 = load i32, ptr %.loc19_56.1.value, align 4, !dbg !69
// CHECK:STDOUT:   %.loc19_70.1.value = getelementptr inbounds nuw { i32 }, ptr %other, i32 0, i32 0, !dbg !70
// CHECK:STDOUT:   %.loc19_70.2 = load i32, ptr %.loc19_70.1.value, align 4, !dbg !70
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Greater.call = icmp sgt i32 %.loc19_56.2, %.loc19_70.2, !dbg !69
// CHECK:STDOUT:   ret i1 %Int.as.OrderedWith.impl.Greater.call, !dbg !71
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @"_CGreaterOrEquivalent.Meters.Main:OrderedWith.b69bc498d15e4c3c.Core"(ptr %self, ptr %other) #0 !dbg !73 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_16.1.value = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !80
// CHECK:STDOUT:   %.loc21_16.2 = load i32, ptr %.loc21_16.1.value, align 4, !dbg !80
// CHECK:STDOUT:   %.loc21_31.1.value = getelementptr inbounds nuw { i32 }, ptr %other, i32 0, i32 0, !dbg !81
// CHECK:STDOUT:   %.loc21_31.2 = load i32, ptr %.loc21_31.1.value, align 4, !dbg !81
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.GreaterOrEquivalent.call = icmp sge i32 %.loc21_16.2, %.loc21_31.2, !dbg !80
// CHECK:STDOUT:   ret i1 %Int.as.OrderedWith.impl.GreaterOrEquivalent.call, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake__carbon_thunk.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %_, ptr noundef nonnull align 4 dereferenceable(4) %_1) #1 !dbg !84 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_29.2 = load i32, ptr %_, align 4, !dbg !87
// CHECK:STDOUT:   call void @_CMake.Meters.Main(ptr %_1, i32 %.loc7_29.2), !dbg !87
// CHECK:STDOUT:   ret void, !dbg !87
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CEqual__carbon_thunk.EqWith.Equal.44e831d6e88fe267.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %self, ptr noundef nonnull align 4 dereferenceable(4) %_, ptr noundef nonnull align 1 dereferenceable(1) %_1) #1 !dbg !89 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Meters.as.EqWith.impl.Equal.call = call i1 @"_CEqual.Meters.Main:EqWith.b69bc498d15e4c3c.Core"(ptr %self, ptr %_), !dbg !94
// CHECK:STDOUT:   %0 = zext i1 %Meters.as.EqWith.impl.Equal.call to i8, !dbg !93
// CHECK:STDOUT:   store i8 %0, ptr %_1, align 1, !dbg !93
// CHECK:STDOUT:   ret void, !dbg !94
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CLess__carbon_thunk.OrderedWith.Less.b10bc09192253d04.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %self, ptr noundef nonnull align 4 dereferenceable(4) %_, ptr noundef nonnull align 1 dereferenceable(1) %_1) #1 !dbg !96 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Meters.as.OrderedWith.impl.Less.call = call i1 @"_CLess.Meters.Main:OrderedWith.b69bc498d15e4c3c.Core"(ptr %self, ptr %_), !dbg !101
// CHECK:STDOUT:   %0 = zext i1 %Meters.as.OrderedWith.impl.Less.call to i8, !dbg !100
// CHECK:STDOUT:   store i8 %0, ptr %_1, align 1, !dbg !100
// CHECK:STDOUT:   ret void, !dbg !101
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CLessOrEquivalent__carbon_thunk.OrderedWith.LessOrEquivalent.b10bc09192253d04.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %self, ptr noundef nonnull align 4 dereferenceable(4) %_, ptr noundef nonnull align 1 dereferenceable(1) %_1) #1 !dbg !103 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Meters.as.OrderedWith.impl.LessOrEquivalent.call = call i1 @"_CLessOrEquivalent.Meters.Main:OrderedWith.b69bc498d15e4c3c.Core"(ptr %self, ptr %_), !dbg !108
// CHECK:STDOUT:   %0 = zext i1 %Meters.as.OrderedWith.impl.LessOrEquivalent.call to i8, !dbg !107
// CHECK:STDOUT:   store i8 %0, ptr %_1, align 1, !dbg !107
// CHECK:STDOUT:   ret void, !dbg !108
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CGreater__carbon_thunk.OrderedWith.Greater.b10bc09192253d04.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %self, ptr noundef nonnull align 4 dereferenceable(4) %_, ptr noundef nonnull align 1 dereferenceable(1) %_1) #1 !dbg !110 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Meters.as.OrderedWith.impl.Greater.call = call i1 @"_CGreater.Meters.Main:OrderedWith.b69bc498d15e4c3c.Core"(ptr %self, ptr %_), !dbg !115
// CHECK:STDOUT:   %0 = zext i1 %Meters.as.OrderedWith.impl.Greater.call to i8, !dbg !114
// CHECK:STDOUT:   store i8 %0, ptr %_1, align 1, !dbg !114
// CHECK:STDOUT:   ret void, !dbg !115
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CGreaterOrEquivalent__carbon_thunk.OrderedWith.GreaterOrEquivalent.b10bc09192253d04.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %self, ptr noundef nonnull align 4 dereferenceable(4) %_, ptr noundef nonnull align 1 dereferenceable(1) %_1) #1 !dbg !117 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Meters.as.OrderedWith.impl.GreaterOrEquivalent.call = call i1 @"_CGreaterOrEquivalent.Meters.Main:OrderedWith.b69bc498d15e4c3c.Core"(ptr %self, ptr %_), !dbg !122
// CHECK:STDOUT:   %0 = zext i1 %Meters.as.OrderedWith.impl.GreaterOrEquivalent.call to i8, !dbg !121
// CHECK:STDOUT:   store i8 %0, ptr %_1, align 1, !dbg !121
// CHECK:STDOUT:   ret void, !dbg !122
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !124 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %CompareInCpp__carbon_thunk.call = call i32 @_Z12CompareInCppii.carbon_thunk.__(i32 1, i32 2), !dbg !127
// CHECK:STDOUT:   ret i32 %CompareInCpp__carbon_thunk.call, !dbg !128
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_Z12CompareInCppii.carbon_thunk.__(i32 noundef %a, i32 noundef %b) #2 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.addr = alloca i32, align 4
// CHECK:STDOUT:   %b.addr = alloca i32, align 4
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store i32 %a, ptr %a.addr, align 4, !tbaa !132
// CHECK:STDOUT:   store i32 %b, ptr %b.addr, align 4, !tbaa !132
// CHECK:STDOUT:   %0 = load i32, ptr %a.addr, align 4, !tbaa !132
// CHECK:STDOUT:   %1 = load i32, ptr %b.addr, align 4, !tbaa !132
// CHECK:STDOUT:   %call = invoke noundef i32 @_Z12CompareInCppii(i32 noundef %0, i32 noundef %1)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   ret i32 %call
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
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 78) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %6 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %7 = extractvalue { ptr, i32 } %6, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %7) #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z12CompareInCppii(i32 noundef %a, i32 noundef %b) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.addr = alloca i32, align 4
// CHECK:STDOUT:   %b.addr = alloca i32, align 4
// CHECK:STDOUT:   %x = alloca %"class.Carbon::Main::Meters", align 4
// CHECK:STDOUT:   %y = alloca %"class.Carbon::Main::Meters", align 4
// CHECK:STDOUT:   store i32 %a, ptr %a.addr, align 4, !tbaa !132
// CHECK:STDOUT:   store i32 %b, ptr %b.addr, align 4, !tbaa !132
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %x) #0
// CHECK:STDOUT:   %0 = load i32, ptr %a.addr, align 4, !tbaa !132
// CHECK:STDOUT:   %call = call i32 @_ZN6Carbon4Main6Meters4MakeEi(i32 noundef %0)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw %"class.Carbon::Main::Meters", ptr %x, i32 0, i32 0
// CHECK:STDOUT:   store i32 %call, ptr %coerce.dive, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %y) #0
// CHECK:STDOUT:   %1 = load i32, ptr %b.addr, align 4, !tbaa !132
// CHECK:STDOUT:   %call1 = call i32 @_ZN6Carbon4Main6Meters4MakeEi(i32 noundef %1)
// CHECK:STDOUT:   %coerce.dive2 = getelementptr inbounds nuw %"class.Carbon::Main::Meters", ptr %y, i32 0, i32 0
// CHECK:STDOUT:   store i32 %call1, ptr %coerce.dive2, align 4
// CHECK:STDOUT:   %call3 = call noundef zeroext i1 @_ZNK6Carbon4Main6MeterseqERKS1_(ptr noundef nonnull align 4 dereferenceable(4) %x, ptr noundef nonnull align 4 dereferenceable(4) %y)
// CHECK:STDOUT:   %conv = zext i1 %call3 to i32
// CHECK:STDOUT:   %call4 = call noundef zeroext i1 @_ZNK6Carbon4Main6MeterseqERKS1_(ptr noundef nonnull align 4 dereferenceable(4) %x, ptr noundef nonnull align 4 dereferenceable(4) %y)
// CHECK:STDOUT:   %lnot = xor i1 %call4, true
// CHECK:STDOUT:   %conv5 = zext i1 %lnot to i32
// CHECK:STDOUT:   %mul = mul nsw i32 2, %conv5
// CHECK:STDOUT:   %add = add nsw i32 %conv, %mul
// CHECK:STDOUT:   %call6 = call noundef zeroext i1 @_ZNK6Carbon4Main6MetersltERKS1_(ptr noundef nonnull align 4 dereferenceable(4) %x, ptr noundef nonnull align 4 dereferenceable(4) %y)
// CHECK:STDOUT:   %conv7 = zext i1 %call6 to i32
// CHECK:STDOUT:   %mul8 = mul nsw i32 4, %conv7
// CHECK:STDOUT:   %add9 = add nsw i32 %add, %mul8
// CHECK:STDOUT:   %call10 = call noundef zeroext i1 @_ZNK6Carbon4Main6MetersleERKS1_(ptr noundef nonnull align 4 dereferenceable(4) %x, ptr noundef nonnull align 4 dereferenceable(4) %y)
// CHECK:STDOUT:   %conv11 = zext i1 %call10 to i32
// CHECK:STDOUT:   %mul12 = mul nsw i32 8, %conv11
// CHECK:STDOUT:   %add13 = add nsw i32 %add9, %mul12
// CHECK:STDOUT:   %call14 = call noundef zeroext i1 @_ZNK6Carbon4Main6MetersgtERKS1_(ptr noundef nonnull align 4 dereferenceable(4) %x, ptr noundef nonnull align 4 dereferenceable(4) %y)
// CHECK:STDOUT:   %conv15 = zext i1 %call14 to i32
// CHECK:STDOUT:   %mul16 = mul nsw i32 16, %conv15
// CHECK:STDOUT:   %add17 = add nsw i32 %add13, %mul16
// CHECK:STDOUT:   %call18 = call noundef zeroext i1 @_ZNK6Carbon4Main6MetersgeERKS1_(ptr noundef nonnull align 4 dereferenceable(4) %x, ptr noundef nonnull align 4 dereferenceable(4) %y)
// CHECK:STDOUT:   %conv19 = zext i1 %call18 to i32
// CHECK:STDOUT:   %mul20 = mul nsw i32 32, %conv19
// CHECK:STDOUT:   %add21 = add nsw i32 %add17, %mul20
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %y) #0
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %x) #0
// CHECK:STDOUT:   ret i32 %add21
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @__gxx_personality_v0(...)
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @__cxa_begin_catch(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare noundef i64 @write(i32 noundef, ptr noundef, i64 noundef) #1
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @__cxa_rethrow()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noinline noreturn nounwind uwtable
// CHECK:STDOUT: define linkonce_odr hidden void @__clang_call_terminate(ptr noundef %0) #4 comdat {
// CHECK:STDOUT:   %2 = call ptr @__cxa_begin_catch(ptr %0) #0
// CHECK:STDOUT:   call void @_ZSt9terminatev() #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZSt9terminatev()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #5
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal i32 @_ZN6Carbon4Main6Meters4MakeEi(i32 noundef %0) #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %"class.Carbon::Main::Meters", align 4
// CHECK:STDOUT:   %.addr = alloca i32, align 4
// CHECK:STDOUT:   store i32 %0, ptr %.addr, align 4, !tbaa !132
// CHECK:STDOUT:   call void @_CMake__carbon_thunk.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %.addr, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw %"class.Carbon::Main::Meters", ptr %retval, i32 0, i32 0
// CHECK:STDOUT:   %1 = load i32, ptr %coerce.dive, align 4
// CHECK:STDOUT:   ret i32 %1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef zeroext i1 @_ZNK6Carbon4Main6MeterseqERKS1_(ptr noundef nonnull align 4 dereferenceable(4) %this, ptr noundef nonnull align 4 dereferenceable(4) %0) #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i1, align 1
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !136
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !136
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %1 = load ptr, ptr %.addr, align 8, !tbaa !136, !nonnull !137, !align !138
// CHECK:STDOUT:   call void @_CEqual__carbon_thunk.EqWith.Equal.44e831d6e88fe267.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %this1, ptr noundef nonnull align 4 dereferenceable(4) %1, ptr noundef nonnull align 1 dereferenceable(1) %retval)
// CHECK:STDOUT:   %2 = load i1, ptr %retval, align 1
// CHECK:STDOUT:   ret i1 %2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef zeroext i1 @_ZNK6Carbon4Main6MetersltERKS1_(ptr noundef nonnull align 4 dereferenceable(4) %this, ptr noundef nonnull align 4 dereferenceable(4) %0) #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i1, align 1
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !136
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !136
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %1 = load ptr, ptr %.addr, align 8, !tbaa !136, !nonnull !137, !align !138
// CHECK:STDOUT:   call void @_CLess__carbon_thunk.OrderedWith.Less.b10bc09192253d04.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %this1, ptr noundef nonnull align 4 dereferenceable(4) %1, ptr noundef nonnull align 1 dereferenceable(1) %retval)
// CHECK:STDOUT:   %2 = load i1, ptr %retval, align 1
// CHECK:STDOUT:   ret i1 %2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef zeroext i1 @_ZNK6Carbon4Main6MetersleERKS1_(ptr noundef nonnull align 4 dereferenceable(4) %this, ptr noundef nonnull align 4 dereferenceable(4) %0) #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i1, align 1
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !136
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !136
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %1 = load ptr, ptr %.addr, align 8, !tbaa !136, !nonnull !137, !align !138
// CHECK:STDOUT:   call void @_CLessOrEquivalent__carbon_thunk.OrderedWith.LessOrEquivalent.b10bc09192253d04.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %this1, ptr noundef nonnull align 4 dereferenceable(4) %1, ptr noundef nonnull align 1 dereferenceable(1) %retval)
// CHECK:STDOUT:   %2 = load i1, ptr %retval, align 1
// CHECK:STDOUT:   ret i1 %2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef zeroext i1 @_ZNK6Carbon4Main6MetersgtERKS1_(ptr noundef nonnull align 4 dereferenceable(4) %this, ptr noundef nonnull align 4 dereferenceable(4) %0) #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i1, align 1
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !136
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !136
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %1 = load ptr, ptr %.addr, align 8, !tbaa !136, !nonnull !137, !align !138
// CHECK:STDOUT:   call void @_CGreater__carbon_thunk.OrderedWith.Greater.b10bc09192253d04.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %this1, ptr noundef nonnull align 4 dereferenceable(4) %1, ptr noundef nonnull align 1 dereferenceable(1) %retval)
// CHECK:STDOUT:   %2 = load i1, ptr %retval, align 1
// CHECK:STDOUT:   ret i1 %2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef zeroext i1 @_ZNK6Carbon4Main6MetersgeERKS1_(ptr noundef nonnull align 4 dereferenceable(4) %this, ptr noundef nonnull align 4 dereferenceable(4) %0) #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i1, align 1
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !136
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !136
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %1 = load ptr, ptr %.addr, align 8, !tbaa !136, !nonnull !137, !align !138
// CHECK:STDOUT:   call void @_CGreaterOrEquivalent__carbon_thunk.OrderedWith.GreaterOrEquivalent.b10bc09192253d04.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %this1, ptr noundef nonnull align 4 dereferenceable(4) %1, ptr noundef nonnull align 1 dereferenceable(1) %retval)
// CHECK:STDOUT:   %2 = load i1, ptr %retval, align 1
// CHECK:STDOUT:   ret i1 %2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.end.p0(ptr captures(none)) #5
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZN6Carbon4Main6Meters4MakeEi, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZNK6Carbon4Main6MeterseqERKS1_, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.end.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { inlinehint mustprogress uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #6 = { noreturn }
// CHECK:STDOUT: attributes #7 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!140, !141, !142, !143, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!145}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "eq_and_ordered.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!7, !7, !7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !6, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !{null, !7, !7, !7}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !16 = !{!6}
// CHECK:STDOUT: !17 = !DISubroutineType(types: !16)
// CHECK:STDOUT: !20 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Meters.Main", scope: null, file: !4, line: 7, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !28)
// CHECK:STDOUT: !21 = !DILocalVariable(arg: 1, scope: !20, type: !6)
// CHECK:STDOUT: !26 = !DILocation(line: 7, column: 38, scope: !20)
// CHECK:STDOUT: !27 = !DILocation(line: 7, column: 31, scope: !20)
// CHECK:STDOUT: !28 = !{!21}
// CHECK:STDOUT: !29 = distinct !DISubprogram(name: "Equal", linkageName: "_CEqual.Meters.Main:EqWith.b69bc498d15e4c3c.Core", scope: null, file: !4, line: 11, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !39)
// CHECK:STDOUT: !30 = !DILocalVariable(arg: 1, scope: !29, type: !7)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 2, scope: !29, type: !7)
// CHECK:STDOUT: !36 = !DILocation(line: 11, column: 50, scope: !29)
// CHECK:STDOUT: !37 = !DILocation(line: 11, column: 64, scope: !29)
// CHECK:STDOUT: !38 = !DILocation(line: 11, column: 43, scope: !29)
// CHECK:STDOUT: !39 = !{!30, !31}
// CHECK:STDOUT: !40 = distinct !DISubprogram(name: "Less", linkageName: "_CLess.Meters.Main:OrderedWith.b69bc498d15e4c3c.Core", scope: null, file: !4, line: 15, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !50)
// CHECK:STDOUT: !41 = !DILocalVariable(arg: 1, scope: !40, type: !7)
// CHECK:STDOUT: !42 = !DILocalVariable(arg: 2, scope: !40, type: !7)
// CHECK:STDOUT: !47 = !DILocation(line: 15, column: 49, scope: !40)
// CHECK:STDOUT: !48 = !DILocation(line: 15, column: 62, scope: !40)
// CHECK:STDOUT: !49 = !DILocation(line: 15, column: 42, scope: !40)
// CHECK:STDOUT: !50 = !{!41, !42}
// CHECK:STDOUT: !51 = distinct !DISubprogram(name: "LessOrEquivalent", linkageName: "_CLessOrEquivalent.Meters.Main:OrderedWith.b69bc498d15e4c3c.Core", scope: null, file: !4, line: 16, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !61)
// CHECK:STDOUT: !52 = !DILocalVariable(arg: 1, scope: !51, type: !7)
// CHECK:STDOUT: !53 = !DILocalVariable(arg: 2, scope: !51, type: !7)
// CHECK:STDOUT: !58 = !DILocation(line: 17, column: 12, scope: !51)
// CHECK:STDOUT: !59 = !DILocation(line: 17, column: 26, scope: !51)
// CHECK:STDOUT: !60 = !DILocation(line: 17, column: 5, scope: !51)
// CHECK:STDOUT: !61 = !{!52, !53}
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "Greater", linkageName: "_CGreater.Meters.Main:OrderedWith.b69bc498d15e4c3c.Core", scope: null, file: !4, line: 19, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !72)
// CHECK:STDOUT: !63 = !DILocalVariable(arg: 1, scope: !62, type: !7)
// CHECK:STDOUT: !64 = !DILocalVariable(arg: 2, scope: !62, type: !7)
// CHECK:STDOUT: !69 = !DILocation(line: 19, column: 52, scope: !62)
// CHECK:STDOUT: !70 = !DILocation(line: 19, column: 65, scope: !62)
// CHECK:STDOUT: !71 = !DILocation(line: 19, column: 45, scope: !62)
// CHECK:STDOUT: !72 = !{!63, !64}
// CHECK:STDOUT: !73 = distinct !DISubprogram(name: "GreaterOrEquivalent", linkageName: "_CGreaterOrEquivalent.Meters.Main:OrderedWith.b69bc498d15e4c3c.Core", scope: null, file: !4, line: 20, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !83)
// CHECK:STDOUT: !74 = !DILocalVariable(arg: 1, scope: !73, type: !7)
// CHECK:STDOUT: !75 = !DILocalVariable(arg: 2, scope: !73, type: !7)
// CHECK:STDOUT: !80 = !DILocation(line: 21, column: 12, scope: !73)
// CHECK:STDOUT: !81 = !DILocation(line: 21, column: 26, scope: !73)
// CHECK:STDOUT: !82 = !DILocation(line: 21, column: 5, scope: !73)
// CHECK:STDOUT: !83 = !{!74, !75}
// CHECK:STDOUT: !84 = distinct !DISubprogram(name: "Make__carbon_thunk", linkageName: "_CMake__carbon_thunk.Meters.Main", scope: null, file: !4, line: 7, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !88)
// CHECK:STDOUT: !85 = !DILocalVariable(arg: 1, scope: !84, type: !6)
// CHECK:STDOUT: !86 = !DILocalVariable(arg: 2, scope: !84, type: !7)
// CHECK:STDOUT: !87 = !DILocation(line: 7, column: 3, scope: !84)
// CHECK:STDOUT: !88 = !{!85, !86}
// CHECK:STDOUT: !89 = distinct !DISubprogram(name: "Equal__carbon_thunk.EqWith.Equal.44e831d6e88fe267", linkageName: "_CEqual__carbon_thunk.EqWith.Equal.44e831d6e88fe267.Meters.Main", scope: null, file: !4, line: 10, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !95)
// CHECK:STDOUT: !90 = !DILocalVariable(arg: 1, scope: !89, type: !7)
// CHECK:STDOUT: !91 = !DILocalVariable(arg: 2, scope: !89, type: !7)
// CHECK:STDOUT: !92 = !DILocalVariable(arg: 3, scope: !89, type: !7)
// CHECK:STDOUT: !93 = !DILocation(line: 10, column: 1, scope: !89)
// CHECK:STDOUT: !94 = !DILocation(line: 11, column: 3, scope: !89)
// CHECK:STDOUT: !95 = !{!90, !91, !92}
// CHECK:STDOUT: !96 = distinct !DISubprogram(name: "Less__carbon_thunk.OrderedWith.Less.b10bc09192253d04", linkageName: "_CLess__carbon_thunk.OrderedWith.Less.b10bc09192253d04.Meters.Main", scope: null, file: !4, line: 14, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !102)
// CHECK:STDOUT: !97 = !DILocalVariable(arg: 1, scope: !96, type: !7)
// CHECK:STDOUT: !98 = !DILocalVariable(arg: 2, scope: !96, type: !7)
// CHECK:STDOUT: !99 = !DILocalVariable(arg: 3, scope: !96, type: !7)
// CHECK:STDOUT: !100 = !DILocation(line: 14, column: 1, scope: !96)
// CHECK:STDOUT: !101 = !DILocation(line: 15, column: 3, scope: !96)
// CHECK:STDOUT: !102 = !{!97, !98, !99}
// CHECK:STDOUT: !103 = distinct !DISubprogram(name: "LessOrEquivalent__carbon_thunk.OrderedWith.LessOrEquivalent.b10bc09192253d04", linkageName: "_CLessOrEquivalent__carbon_thunk.OrderedWith.LessOrEquivalent.b10bc09192253d04.Meters.Main", scope: null, file: !4, line: 14, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !109)
// CHECK:STDOUT: !104 = !DILocalVariable(arg: 1, scope: !103, type: !7)
// CHECK:STDOUT: !105 = !DILocalVariable(arg: 2, scope: !103, type: !7)
// CHECK:STDOUT: !106 = !DILocalVariable(arg: 3, scope: !103, type: !7)
// CHECK:STDOUT: !107 = !DILocation(line: 14, column: 1, scope: !103)
// CHECK:STDOUT: !108 = !DILocation(line: 16, column: 3, scope: !103)
// CHECK:STDOUT: !109 = !{!104, !105, !106}
// CHECK:STDOUT: !110 = distinct !DISubprogram(name: "Greater__carbon_thunk.OrderedWith.Greater.b10bc09192253d04", linkageName: "_CGreater__carbon_thunk.OrderedWith.Greater.b10bc09192253d04.Meters.Main", scope: null, file: !4, line: 14, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !116)
// CHECK:STDOUT: !111 = !DILocalVariable(arg: 1, scope: !110, type: !7)
// CHECK:STDOUT: !112 = !DILocalVariable(arg: 2, scope: !110, type: !7)
// CHECK:STDOUT: !113 = !DILocalVariable(arg: 3, scope: !110, type: !7)
// CHECK:STDOUT: !114 = !DILocation(line: 14, column: 1, scope: !110)
// CHECK:STDOUT: !115 = !DILocation(line: 19, column: 3, scope: !110)
// CHECK:STDOUT: !116 = !{!111, !112, !113}
// CHECK:STDOUT: !117 = distinct !DISubprogram(name: "GreaterOrEquivalent__carbon_thunk.OrderedWith.GreaterOrEquivalent.b10bc09192253d04", linkageName: "_CGreaterOrEquivalent__carbon_thunk.OrderedWith.GreaterOrEquivalent.b10bc09192253d04.Meters.Main", scope: null, file: !4, line: 14, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !123)
// CHECK:STDOUT: !118 = !DILocalVariable(arg: 1, scope: !117, type: !7)
// CHECK:STDOUT: !119 = !DILocalVariable(arg: 2, scope: !117, type: !7)
// CHECK:STDOUT: !120 = !DILocalVariable(arg: 3, scope: !117, type: !7)
// CHECK:STDOUT: !121 = !DILocation(line: 14, column: 1, scope: !117)
// CHECK:STDOUT: !122 = !DILocation(line: 20, column: 3, scope: !117)
// CHECK:STDOUT: !123 = !{!118, !119, !120}
// CHECK:STDOUT: !124 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !4, line: 34, type: !17, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !127 = !DILocation(line: 34, column: 26, scope: !124)
// CHECK:STDOUT: !128 = !DILocation(line: 34, column: 19, scope: !124)
// CHECK:STDOUT: !129 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !130 = !{!"omnipotent char", !129, i64 0}
// CHECK:STDOUT: !131 = !{!"int", !130, i64 0}
// CHECK:STDOUT: !132 = !{!131, !131, i64 0}
// CHECK:STDOUT: !134 = !{!"any pointer", !130, i64 0}
// CHECK:STDOUT: !135 = !{!"p1 _ZTSN6Carbon4Main6MetersE", !134, i64 0}
// CHECK:STDOUT: !136 = !{!135, !135, i64 0}
// CHECK:STDOUT: !137 = !{}
// CHECK:STDOUT: !138 = !{i64 4}
// CHECK:STDOUT: !140 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !141 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !142 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !143 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !144 = !{!"__libc_errno", !131, i64 0}
// CHECK:STDOUT: !145 = !{!144, !131, i64 0}
// CHECK:STDOUT:
