// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/virtual_fn_destructor_slots.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/virtual_fn_destructor_slots.carbon

// --- bases.h
struct OnlyDtor {
  virtual ~OnlyDtor() {}
};

struct DtorAfter {
  virtual auto f() -> int { return 1; }
  virtual ~DtorAfter() {}
};

// --- slots.carbon
library "[[@TEST_NAME]]";

import Cpp library "bases.h";

base class A {
  extend base: Cpp.OnlyDtor;
  virtual fn Get(unused self) -> i32 { return 3; }
}

base class B {
  extend base: Cpp.DtorAfter;
  override fn f(unused ref self) -> i32 { return 5; }
  virtual fn Get(unused self) -> i32 { return 6; }
}

fn GetA(a: A*) -> i32 {
  return a->Get();
}

fn GetB(b: B*) -> i32 {
  return b->Get();
}

fn MakeA() -> i32 {
  var a: A = {.base = Cpp.OnlyDtor.OnlyDtor()};
  return GetA(&a);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'slots.carbon'
// CHECK:STDOUT: source_filename = "slots.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN8OnlyDtorD2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN9DtorAfter1fEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN9DtorAfterD2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN8OnlyDtorD0Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6Carbon4Main1AD2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6Carbon4Main1AD0Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN9DtorAfterD0Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6Carbon4Main1BD2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6Carbon4Main1BD0Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN8OnlyDtorC2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV8OnlyDtor = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTVN6Carbon4Main1AE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV9DtorAfter = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTVN6Carbon4Main1BE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI8OnlyDtor = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS8OnlyDtor = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTIN6Carbon4Main1AE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTSN6Carbon4Main1AE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI9DtorAfter = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS9DtorAfter = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTIN6Carbon4Main1BE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTSN6Carbon4Main1BE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV8OnlyDtor = linkonce_odr dso_local constant { [4 x ptr] } { [4 x ptr] [ptr null, ptr @_ZTI8OnlyDtor, ptr @_ZN8OnlyDtorD2Ev, ptr @_ZN8OnlyDtorD0Ev] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main1AE = linkonce_odr dso_local constant { [6 x ptr] } { [6 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main1AE, ptr @_ZN6Carbon4Main1AD2Ev, ptr @_ZN6Carbon4Main1AD0Ev, ptr @_ZNK6Carbon4Main1A3GetEv, ptr @"_CGet.A.Main:carbon_entry"] }, comdat, align 8
// CHECK:STDOUT: @_ZTV9DtorAfter = linkonce_odr dso_local constant { [5 x ptr] } { [5 x ptr] [ptr null, ptr @_ZTI9DtorAfter, ptr @_ZN9DtorAfter1fEv, ptr @_ZN9DtorAfterD2Ev, ptr @_ZN9DtorAfterD0Ev] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main1BE = linkonce_odr dso_local constant { [7 x ptr] } { [7 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main1BE, ptr @_ZN6Carbon4Main1B1fEv, ptr @_ZN6Carbon4Main1BD2Ev, ptr @_ZN6Carbon4Main1BD0Ev, ptr @_ZNK6Carbon4Main1B3GetEv, ptr @"_CGet.B.Main:carbon_entry"] }, comdat, align 8
// CHECK:STDOUT: @_ZTI8OnlyDtor = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS8OnlyDtor }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv117__class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS8OnlyDtor = linkonce_odr dso_local constant [10 x i8] c"8OnlyDtor\00", comdat, align 1
// CHECK:STDOUT: @_ZTIN6Carbon4Main1AE = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTSN6Carbon4Main1AE, ptr @_ZTI8OnlyDtor }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv120__si_class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTSN6Carbon4Main1AE = linkonce_odr dso_local constant [17 x i8] c"N6Carbon4Main1AE\00", comdat, align 1
// CHECK:STDOUT: @_ZTI9DtorAfter = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS9DtorAfter }, comdat, align 8
// CHECK:STDOUT: @_ZTS9DtorAfter = linkonce_odr dso_local constant [11 x i8] c"9DtorAfter\00", comdat, align 1
// CHECK:STDOUT: @_ZTIN6Carbon4Main1BE = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTSN6Carbon4Main1BE, ptr @_ZTI9DtorAfter }, comdat, align 8
// CHECK:STDOUT: @_ZTSN6Carbon4Main1BE = linkonce_odr dso_local constant [17 x i8] c"N6Carbon4Main1BE\00", comdat, align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGet.A.Main(ptr %self) #0 !dbg !32 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 3, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.A.Main"(ptr %self) #1 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !41
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN8OnlyDtorD2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %this) unnamed_addr #2 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !159
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.068e37976258c9d1:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !43 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_14.1.base = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !45
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c505962405882750(ptr %.loc5_14.1.base), !dbg !45
// CHECK:STDOUT:   ret void, !dbg !45
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.5a23cc09585c55d2:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !47 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_14.1.base = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !49
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c505962405882750(ptr %.loc5_14.1.base), !dbg !49
// CHECK:STDOUT:   ret void, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CGet:cpp_thunk.A.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !51 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %A.Get.call = call i32 @_CGet.A.Main(ptr %self), !dbg !54
// CHECK:STDOUT:   store i32 %A.Get.call, ptr %_, align 4, !dbg !54
// CHECK:STDOUT:   ret void, !dbg !54
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main1A3GetEv.carbon_thunk.r(ptr noundef nonnull align 8 dereferenceable(8) %this) #4 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !161
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !161, !nonnull !164, !align !165
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !167
// CHECK:STDOUT:   %vfn = getelementptr inbounds i8, ptr %vtable, i64 16
// CHECK:STDOUT:   %1 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   %call = call noundef i32 %1(ptr noundef nonnull align 8 dereferenceable(8) %0)
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CGet.A.Main:carbon_entry"(ptr %self) #0 !dbg !56 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Get__carbon_thunk.call = call i32 @_ZNK6Carbon4Main1A3GetEv.carbon_thunk.r(ptr %self), !dbg !58
// CHECK:STDOUT:   ret i32 %Get__carbon_thunk.call, !dbg !58
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN9DtorAfter1fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #2 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !169
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_Cf.B.Main(ptr %self) #0 !dbg !61 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 5, !dbg !66
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGet.B.Main(ptr %self) #0 !dbg !68 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 6, !dbg !73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr i32 @"_Cf:thunk:DtorAfter.Cpp:B.Main"(ptr %self) #1 !dbg !75 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %B.f.call = call i32 @_Cf.B.Main(ptr %self), !dbg !78
// CHECK:STDOUT:   ret i32 %B.f.call, !dbg !78
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.B.Main"(ptr %self) #1 !dbg !80 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN9DtorAfterD2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %this) unnamed_addr #2 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !169
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.41c342bb8e58209c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !84 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_14.1.base = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !86
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.dba9213510715471(ptr %.loc10_14.1.base), !dbg !86
// CHECK:STDOUT:   ret void, !dbg !86
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.8c4b83ecd900f1ea:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !88 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_14.1.base = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !90
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.dba9213510715471(ptr %.loc10_14.1.base), !dbg !90
// CHECK:STDOUT:   ret void, !dbg !90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_Cf:cpp_thunk.B.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !92 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %B.f.call = call i32 @_Cf.B.Main(ptr %self), !dbg !95
// CHECK:STDOUT:   store i32 %B.f.call, ptr %_, align 4, !dbg !95
// CHECK:STDOUT:   ret void, !dbg !95
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CGet:cpp_thunk.B.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !97 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %B.Get.call = call i32 @_CGet.B.Main(ptr %self), !dbg !100
// CHECK:STDOUT:   store i32 %B.Get.call, ptr %_, align 4, !dbg !100
// CHECK:STDOUT:   ret void, !dbg !100
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main1B3GetEv.carbon_thunk.r(ptr noundef nonnull align 8 dereferenceable(8) %this) #4 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !171
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !171, !nonnull !164, !align !165
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !167
// CHECK:STDOUT:   %vfn = getelementptr inbounds i8, ptr %vtable, i64 24
// CHECK:STDOUT:   %1 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   %call = call noundef i32 %1(ptr noundef nonnull align 8 dereferenceable(8) %0)
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CGet.B.Main:carbon_entry"(ptr %self) #0 !dbg !102 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Get__carbon_thunk.call = call i32 @_ZNK6Carbon4Main1B3GetEv.carbon_thunk.r(ptr %self), !dbg !104
// CHECK:STDOUT:   ret i32 %Get__carbon_thunk.call, !dbg !104
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGetA.Main(ptr %a) #0 !dbg !107 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %A.Get.call.vtable = load ptr, ptr %a, align 8, !dbg !112
// CHECK:STDOUT:   %A.Get.call = getelementptr i8, ptr %A.Get.call.vtable, i64 24, !dbg !112
// CHECK:STDOUT:   %A.Get.call.memptr.virtualfn = load ptr, ptr %A.Get.call, align 8, !dbg !112
// CHECK:STDOUT:   %A.Get.call1 = call i32 %A.Get.call.memptr.virtualfn(ptr %a), !dbg !112
// CHECK:STDOUT:   ret i32 %A.Get.call1, !dbg !113
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGetB.Main(ptr %b) #0 !dbg !115 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %B.Get.call.vtable = load ptr, ptr %b, align 8, !dbg !120
// CHECK:STDOUT:   %B.Get.call = getelementptr i8, ptr %B.Get.call.vtable, i64 32, !dbg !120
// CHECK:STDOUT:   %B.Get.call.memptr.virtualfn = load ptr, ptr %B.Get.call, align 8, !dbg !120
// CHECK:STDOUT:   %B.Get.call1 = call i32 %B.Get.call.memptr.virtualfn(ptr %b), !dbg !120
// CHECK:STDOUT:   ret i32 %B.Get.call1, !dbg !121
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CMakeA.Main() #0 !dbg !123 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.var = alloca { [8 x i8] }, align 8, !dbg !126
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %a.var), !dbg !126
// CHECK:STDOUT:   %.loc25_46.1.base = getelementptr inbounds nuw i8, ptr %a.var, i64 0, !dbg !127
// CHECK:STDOUT:   call void @_ZN8OnlyDtorC1Ev.carbon_thunk.(ptr %.loc25_46.1.base), !dbg !128
// CHECK:STDOUT:   %.loc25_46.7.base = getelementptr inbounds nuw i8, ptr %a.var, i64 0, !dbg !127
// CHECK:STDOUT:   %.loc25_46.8.vptr = getelementptr inbounds nuw i8, ptr %.loc25_46.7.base, i64 0, !dbg !127
// CHECK:STDOUT:   store ptr getelementptr inbounds inrange(-16, 32) (i8, ptr @_ZTVN6Carbon4Main1AE, i64 16), ptr %.loc25_46.8.vptr, align 8, !dbg !127
// CHECK:STDOUT:   %GetA.call = call i32 @_CGetA.Main(ptr %a.var), !dbg !132
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9218c500e3ff186a(ptr %a.var), !dbg !126
// CHECK:STDOUT:   ret i32 %GetA.call, !dbg !133
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN8OnlyDtorC1Ev.carbon_thunk.(ptr noundef %return) #4 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !159
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !159
// CHECK:STDOUT:   call void @_ZN8OnlyDtorC2Ev(ptr noundef nonnull align 8 dereferenceable(8) %0) #0
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.c505962405882750(ptr %t) #0 !dbg !134 {
// CHECK:STDOUT:   call void @_ZN8OnlyDtorD2Ev(ptr %t), !dbg !138
// CHECK:STDOUT:   ret void, !dbg !139
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.dba9213510715471(ptr %t) #0 !dbg !141 {
// CHECK:STDOUT:   call void @_ZN9DtorAfterD2Ev(ptr %t), !dbg !145
// CHECK:STDOUT:   ret void, !dbg !146
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #5
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.9218c500e3ff186a(ptr %t) #0 !dbg !148 {
// CHECK:STDOUT:   call void @"_COp.5a23cc09585c55d2:core.SubobjectDestroy.Core"(ptr %t), !dbg !152
// CHECK:STDOUT:   ret void, !dbg !153
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN8OnlyDtorD0Ev(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #2 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !159
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_ZN8OnlyDtorD2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %this1) #0
// CHECK:STDOUT:   call void @_ZdlPvm(ptr allocptr noundef %this1, i64 noundef 8) #8
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN6Carbon4Main1AD2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %this) unnamed_addr #6 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !161
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   store ptr getelementptr inbounds inrange(-16, 32) (i8, ptr @_ZTVN6Carbon4Main1AE, i64 16), ptr %this1, align 8, !tbaa !167
// CHECK:STDOUT:   call void @"_C__destroy_thunk:thunk.A.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   call void @_ZN8OnlyDtorD2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %this1) #0
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN6Carbon4Main1AD0Ev(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #6 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !161
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_ZN6Carbon4Main1AD2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %this1) #0
// CHECK:STDOUT:   call void @_ZdlPvm(ptr allocptr noundef %this1, i64 noundef 8) #8
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main1A3GetEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !161
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CGet:cpp_thunk.A.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN9DtorAfterD0Ev(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #2 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !169
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_ZN9DtorAfterD2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %this1) #0
// CHECK:STDOUT:   call void @_ZdlPvm(ptr allocptr noundef %this1, i64 noundef 8) #8
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZN6Carbon4Main1B1fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !171
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_Cf:cpp_thunk.B.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN6Carbon4Main1BD2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %this) unnamed_addr #6 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !171
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   store ptr getelementptr inbounds inrange(-16, 40) (i8, ptr @_ZTVN6Carbon4Main1BE, i64 16), ptr %this1, align 8, !tbaa !167
// CHECK:STDOUT:   call void @"_C__destroy_thunk:thunk.B.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   call void @_ZN9DtorAfterD2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %this1) #0
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN6Carbon4Main1BD0Ev(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #6 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !171
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_ZN6Carbon4Main1BD2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %this1) #0
// CHECK:STDOUT:   call void @_ZdlPvm(ptr allocptr noundef %this1, i64 noundef 8) #8
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main1B3GetEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !171
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CGet:cpp_thunk.B.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN8OnlyDtorC2Ev(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #6 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !159
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   store ptr getelementptr inbounds inrange(-16, 16) (i8, ptr @_ZTV8OnlyDtor, i64 16), ptr %this1, align 8, !tbaa !167
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nobuiltin nounwind
// CHECK:STDOUT: declare void @_ZdlPvm(ptr allocptr noundef, i64 noundef) #7
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZN8OnlyDtorD2Ev, { 3, 2, 0, 1 }
// CHECK:STDOUT: uselistorder ptr @_ZN9DtorAfterD2Ev, { 3, 2, 0, 1 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.c505962405882750, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.dba9213510715471, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZN6Carbon4Main1AD2Ev, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZN6Carbon4Main1BD2Ev, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZdlPvm, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #6 = { inlinehint mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #7 = { nobuiltin nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #8 = { builtin nounwind allockind("free") "alloc-family"="_Znwm" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!175, !176, !177, !178, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!180}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !12 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !20 = !DIFile(filename: "slots.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !24 = !{!22, !23}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !26 = !{null, !23}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = !{null, !23, !22}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !30 = !{!22}
// CHECK:STDOUT: !31 = !DISubroutineType(types: !30)
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.A.Main", scope: null, file: !20, line: 7, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !38)
// CHECK:STDOUT: !33 = !DILocalVariable(arg: 1, scope: !32, type: !23)
// CHECK:STDOUT: !37 = !DILocation(line: 7, column: 40, scope: !32)
// CHECK:STDOUT: !38 = !{!33}
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.A.Main", scope: null, file: !20, line: 5, type: !27, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !42)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !23)
// CHECK:STDOUT: !41 = !DILocation(line: 5, column: 1, scope: !39)
// CHECK:STDOUT: !42 = !{!40}
// CHECK:STDOUT: !43 = distinct !DISubprogram(name: "Op", linkageName: "_COp.068e37976258c9d1:core.SubobjectDestroy.Core", scope: null, file: !20, line: 5, type: !27, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !46)
// CHECK:STDOUT: !44 = !DILocalVariable(arg: 1, scope: !43, type: !23)
// CHECK:STDOUT: !45 = !DILocation(line: 5, column: 1, scope: !43)
// CHECK:STDOUT: !46 = !{!44}
// CHECK:STDOUT: !47 = distinct !DISubprogram(name: "Op", linkageName: "_COp.5a23cc09585c55d2:core.SubobjectDestroy.Core", scope: null, file: !20, line: 5, type: !27, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !50)
// CHECK:STDOUT: !48 = !DILocalVariable(arg: 1, scope: !47, type: !23)
// CHECK:STDOUT: !49 = !DILocation(line: 5, column: 1, scope: !47)
// CHECK:STDOUT: !50 = !{!48}
// CHECK:STDOUT: !51 = distinct !DISubprogram(name: "Get", linkageName: "_CGet:cpp_thunk.A.Main", scope: null, file: !20, line: 7, type: !29, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !55)
// CHECK:STDOUT: !52 = !DILocalVariable(arg: 1, scope: !51, type: !23)
// CHECK:STDOUT: !53 = !DILocalVariable(arg: 2, scope: !51, type: !22)
// CHECK:STDOUT: !54 = !DILocation(line: 7, column: 3, scope: !51)
// CHECK:STDOUT: !55 = !{!52, !53}
// CHECK:STDOUT: !56 = distinct !DISubprogram(name: "Get", scope: null, file: !20, line: 7, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !60)
// CHECK:STDOUT: !57 = !DILocalVariable(arg: 1, scope: !56, type: !23)
// CHECK:STDOUT: !58 = !DILocation(line: 7, column: 3, scope: !56)
// CHECK:STDOUT: !60 = !{!57}
// CHECK:STDOUT: !61 = distinct !DISubprogram(name: "f", linkageName: "_Cf.B.Main", scope: null, file: !20, line: 12, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !67)
// CHECK:STDOUT: !62 = !DILocalVariable(arg: 1, scope: !61, type: !23)
// CHECK:STDOUT: !66 = !DILocation(line: 12, column: 43, scope: !61)
// CHECK:STDOUT: !67 = !{!62}
// CHECK:STDOUT: !68 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.B.Main", scope: null, file: !20, line: 13, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !74)
// CHECK:STDOUT: !69 = !DILocalVariable(arg: 1, scope: !68, type: !23)
// CHECK:STDOUT: !73 = !DILocation(line: 13, column: 40, scope: !68)
// CHECK:STDOUT: !74 = !{!69}
// CHECK:STDOUT: !75 = distinct !DISubprogram(name: "f", linkageName: "_Cf:thunk:DtorAfter.Cpp:B.Main", scope: null, file: !20, line: 12, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !79)
// CHECK:STDOUT: !76 = !DILocalVariable(arg: 1, scope: !75, type: !23)
// CHECK:STDOUT: !78 = !DILocation(line: 12, column: 3, scope: !75)
// CHECK:STDOUT: !79 = !{!76}
// CHECK:STDOUT: !80 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.B.Main", scope: null, file: !20, line: 10, type: !27, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !83)
// CHECK:STDOUT: !81 = !DILocalVariable(arg: 1, scope: !80, type: !23)
// CHECK:STDOUT: !82 = !DILocation(line: 10, column: 1, scope: !80)
// CHECK:STDOUT: !83 = !{!81}
// CHECK:STDOUT: !84 = distinct !DISubprogram(name: "Op", linkageName: "_COp.41c342bb8e58209c:core.SubobjectDestroy.Core", scope: null, file: !20, line: 10, type: !27, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !87)
// CHECK:STDOUT: !85 = !DILocalVariable(arg: 1, scope: !84, type: !23)
// CHECK:STDOUT: !86 = !DILocation(line: 10, column: 1, scope: !84)
// CHECK:STDOUT: !87 = !{!85}
// CHECK:STDOUT: !88 = distinct !DISubprogram(name: "Op", linkageName: "_COp.8c4b83ecd900f1ea:core.SubobjectDestroy.Core", scope: null, file: !20, line: 10, type: !27, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !91)
// CHECK:STDOUT: !89 = !DILocalVariable(arg: 1, scope: !88, type: !23)
// CHECK:STDOUT: !90 = !DILocation(line: 10, column: 1, scope: !88)
// CHECK:STDOUT: !91 = !{!89}
// CHECK:STDOUT: !92 = distinct !DISubprogram(name: "f", linkageName: "_Cf:cpp_thunk.B.Main", scope: null, file: !20, line: 12, type: !29, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !96)
// CHECK:STDOUT: !93 = !DILocalVariable(arg: 1, scope: !92, type: !23)
// CHECK:STDOUT: !94 = !DILocalVariable(arg: 2, scope: !92, type: !22)
// CHECK:STDOUT: !95 = !DILocation(line: 12, column: 3, scope: !92)
// CHECK:STDOUT: !96 = !{!93, !94}
// CHECK:STDOUT: !97 = distinct !DISubprogram(name: "Get", linkageName: "_CGet:cpp_thunk.B.Main", scope: null, file: !20, line: 13, type: !29, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !101)
// CHECK:STDOUT: !98 = !DILocalVariable(arg: 1, scope: !97, type: !23)
// CHECK:STDOUT: !99 = !DILocalVariable(arg: 2, scope: !97, type: !22)
// CHECK:STDOUT: !100 = !DILocation(line: 13, column: 3, scope: !97)
// CHECK:STDOUT: !101 = !{!98, !99}
// CHECK:STDOUT: !102 = distinct !DISubprogram(name: "Get", scope: null, file: !20, line: 13, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !106)
// CHECK:STDOUT: !103 = !DILocalVariable(arg: 1, scope: !102, type: !23)
// CHECK:STDOUT: !104 = !DILocation(line: 13, column: 3, scope: !102)
// CHECK:STDOUT: !106 = !{!103}
// CHECK:STDOUT: !107 = distinct !DISubprogram(name: "GetA", linkageName: "_CGetA.Main", scope: null, file: !20, line: 16, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !114)
// CHECK:STDOUT: !108 = !DILocalVariable(arg: 1, scope: !107, type: !23)
// CHECK:STDOUT: !112 = !DILocation(line: 17, column: 10, scope: !107)
// CHECK:STDOUT: !113 = !DILocation(line: 17, column: 3, scope: !107)
// CHECK:STDOUT: !114 = !{!108}
// CHECK:STDOUT: !115 = distinct !DISubprogram(name: "GetB", linkageName: "_CGetB.Main", scope: null, file: !20, line: 20, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !122)
// CHECK:STDOUT: !116 = !DILocalVariable(arg: 1, scope: !115, type: !23)
// CHECK:STDOUT: !120 = !DILocation(line: 21, column: 10, scope: !115)
// CHECK:STDOUT: !121 = !DILocation(line: 21, column: 3, scope: !115)
// CHECK:STDOUT: !122 = !{!116}
// CHECK:STDOUT: !123 = distinct !DISubprogram(name: "MakeA", linkageName: "_CMakeA.Main", scope: null, file: !20, line: 24, type: !31, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !126 = !DILocation(line: 25, column: 3, scope: !123)
// CHECK:STDOUT: !127 = !DILocation(line: 25, column: 14, scope: !123)
// CHECK:STDOUT: !128 = !DILocation(line: 25, column: 23, scope: !123)
// CHECK:STDOUT: !132 = !DILocation(line: 26, column: 10, scope: !123)
// CHECK:STDOUT: !133 = !DILocation(line: 26, column: 3, scope: !123)
// CHECK:STDOUT: !134 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.c505962405882750", scope: null, file: !12, line: 28, type: !27, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !140)
// CHECK:STDOUT: !135 = !DILocalVariable(arg: 1, scope: !134, type: !23)
// CHECK:STDOUT: !138 = !DILocation(line: 30, column: 5, scope: !134)
// CHECK:STDOUT: !139 = !DILocation(line: 28, column: 1, scope: !134)
// CHECK:STDOUT: !140 = !{!135}
// CHECK:STDOUT: !141 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.dba9213510715471", scope: null, file: !12, line: 28, type: !27, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !147)
// CHECK:STDOUT: !142 = !DILocalVariable(arg: 1, scope: !141, type: !23)
// CHECK:STDOUT: !145 = !DILocation(line: 30, column: 5, scope: !141)
// CHECK:STDOUT: !146 = !DILocation(line: 28, column: 1, scope: !141)
// CHECK:STDOUT: !147 = !{!142}
// CHECK:STDOUT: !148 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.9218c500e3ff186a", scope: null, file: !12, line: 28, type: !27, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !154)
// CHECK:STDOUT: !149 = !DILocalVariable(arg: 1, scope: !148, type: !23)
// CHECK:STDOUT: !152 = !DILocation(line: 30, column: 5, scope: !148)
// CHECK:STDOUT: !153 = !DILocation(line: 28, column: 1, scope: !148)
// CHECK:STDOUT: !154 = !{!149}
// CHECK:STDOUT: !155 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !156 = !{!"omnipotent char", !155, i64 0}
// CHECK:STDOUT: !157 = !{!"any pointer", !156, i64 0}
// CHECK:STDOUT: !158 = !{!"p1 _ZTS8OnlyDtor", !157, i64 0}
// CHECK:STDOUT: !159 = !{!158, !158, i64 0}
// CHECK:STDOUT: !160 = !{!"p1 _ZTSN6Carbon4Main1AE", !157, i64 0}
// CHECK:STDOUT: !161 = !{!160, !160, i64 0}
// CHECK:STDOUT: !164 = !{}
// CHECK:STDOUT: !165 = !{i64 8}
// CHECK:STDOUT: !166 = !{!"vtable pointer", !155, i64 0}
// CHECK:STDOUT: !167 = !{!166, !166, i64 0}
// CHECK:STDOUT: !168 = !{!"p1 _ZTS9DtorAfter", !157, i64 0}
// CHECK:STDOUT: !169 = !{!168, !168, i64 0}
// CHECK:STDOUT: !170 = !{!"p1 _ZTSN6Carbon4Main1BE", !157, i64 0}
// CHECK:STDOUT: !171 = !{!170, !170, i64 0}
// CHECK:STDOUT: !174 = !{!"int", !156, i64 0}
// CHECK:STDOUT: !175 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !176 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !177 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !178 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !179 = !{!"__libc_errno", !174, i64 0}
// CHECK:STDOUT: !180 = !{!179, !174, i64 0}
// CHECK:STDOUT:
