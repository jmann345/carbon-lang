// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions --no-debug-info
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/pass_by_value.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/pass_by_value.carbon

// --- string.h

#ifndef STRING_H
#define STRING_H

// An object that cannot be moved by copying its bytes.
struct String {
  String(const String& other);
  String(String&& other);
  ~String();
  String* self;
};

// To copy this, C++ has to look at a template.
struct Any {
  template <typename T>
  Any(const T& value);
  Any(const Any& other);
  int value;
};

#endif

// --- cpp_parameter.carbon

library "[[@TEST_NAME]]";

import Cpp library "string.h";

class Point { var x: i32; var y: i32; }
class Line { var from: Point; var to: Point; }
class Padded { var x: f64; var y: f32; }
class Named { var name: Cpp.String; }
class HasAny { var any: Cpp.Any; }
class Generic(T: type) { var t: T; }
class Destroyed {
  var n: i32;
  impl as Core.DestroyImpl { fn Op(ref self); }
}

inline Cpp '''
// In registers: all special members are trivial.
void TakeLine(Carbon::Line line);
void TakePadded(Carbon::Padded padded);
// By address: the callee cannot use a copy of the bytes.
void TakeNamed(Carbon::Named named);
void TakeAny(Carbon::HasAny any);
void TakeGeneric(Carbon::Generic<String> generic);
void TakeGenericAny(Carbon::Generic<Any> generic);
void TakeDestroyed(Carbon::Destroyed destroyed);
''';

fn MakeLine() -> Line;
fn MakePadded() -> Padded;
fn MakeNamed() -> Named;
fn MakeAny() -> HasAny;
fn MakeGeneric() -> Generic(Cpp.String);
fn MakeGenericAny() -> Generic(Cpp.Any);
fn MakeDestroyed() -> Destroyed;

fn Call() {
  Cpp.TakeLine(MakeLine());
  Cpp.TakePadded(MakePadded());
  Cpp.TakeNamed(MakeNamed());
  Cpp.TakeAny(MakeAny());
  Cpp.TakeGeneric(MakeGeneric());
  Cpp.TakeGenericAny(MakeGenericAny());
  Cpp.TakeDestroyed(MakeDestroyed());
}

// --- cpp_caller.carbon

library "[[@TEST_NAME]]";

import Cpp library "string.h";

class Point { var x: i32; var y: i32; }
class Named { var name: Cpp.String; }

fn GetX(point: Point) -> i32;
fn MakePoint() -> Point;
fn Use(named: Named);
fn MakeNamed() -> Named;

inline Cpp '''
// The caller of `Take` destroys the object that `Take` used, and not a copy of
// the bytes that it had before the call.
void Take(Carbon::Named named);
Carbon::Named Return() { return Carbon::MakeNamed(); }
void Call() {
  Take(Carbon::MakeNamed());
  Carbon::Use(Carbon::MakeNamed());
  Carbon::GetX(Carbon::MakePoint());
}
''';

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'cpp_parameter.carbon'
// CHECK:STDOUT: source_filename = "cpp_parameter.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %"class.Carbon::Main::Line" = type { %"class.Carbon::Main::Point.2", %"class.Carbon::Main::Point.2" }
// CHECK:STDOUT: %"class.Carbon::Main::Point.2" = type { i32, i32 }
// CHECK:STDOUT: %"class.Carbon::Main::Padded" = type { double, float, i32 }
// CHECK:STDOUT: %"class.Carbon::Main::Named.3" = type { %struct.String.4 }
// CHECK:STDOUT: %struct.String.4 = type { ptr }
// CHECK:STDOUT: %"class.Carbon::Main::HasAny" = type { %struct.Any }
// CHECK:STDOUT: %struct.Any = type { i32 }
// CHECK:STDOUT: %"class.Carbon::Main::Generic" = type { %struct.String.4 }
// CHECK:STDOUT: %"class.Carbon::Main::Generic.5" = type { %struct.Any }
// CHECK:STDOUT: %"class.Carbon::Main::Destroyed" = type { i32 }
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6Carbon4Main5NamedC2EOS1_ = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6Carbon4Main5NamedD2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6Carbon4Main6HasAnyC2EOS1_ = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6Carbon4Main6HasAnyD2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6Carbon4Main7GenericI6StringEC2EOS3_ = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6Carbon4Main7GenericI6StringED2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6Carbon4Main7GenericI3AnyEC2EOS3_ = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6Carbon4Main9DestroyedD2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.Destroyed.Main:DestroyImpl.Core"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakeLine.Main(ptr sret({ { i32, i32 }, { i32, i32 } }))
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakePadded.Main(ptr sret({ double, float }))
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakeNamed.Main(ptr sret({ [8 x i8] }))
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakeAny.Main(ptr sret({ [4 x i8] }))
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakeGeneric.Main(ptr sret({ [8 x i8] }))
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakeGenericAny.Main(ptr sret({ [4 x i8] }))
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakeDestroyed.Main(ptr sret({ i32 }))
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc38_25.1.temp = alloca { { i32, i32 }, { i32, i32 } }, align 4
// CHECK:STDOUT:   %.loc39_29.1.temp = alloca { double, float }, align 8
// CHECK:STDOUT:   %named.var = alloca { [8 x i8] }, align 8
// CHECK:STDOUT:   %any.var = alloca { [4 x i8] }, align 4
// CHECK:STDOUT:   %generic.var.1 = alloca { [8 x i8] }, align 8
// CHECK:STDOUT:   %generic.var.2 = alloca { [4 x i8] }, align 4
// CHECK:STDOUT:   %.loc44_35.1.temp = alloca { i32 }, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc38_25.1.temp)
// CHECK:STDOUT:   call void @_CMakeLine.Main(ptr %.loc38_25.1.temp)
// CHECK:STDOUT:   call void @_Z8TakeLineN6Carbon4Main4LineE.carbon_thunk._(ptr %.loc38_25.1.temp)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc39_29.1.temp)
// CHECK:STDOUT:   call void @_CMakePadded.Main(ptr %.loc39_29.1.temp)
// CHECK:STDOUT:   call void @_Z10TakePaddedN6Carbon4Main6PaddedE.carbon_thunk._(ptr %.loc39_29.1.temp)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %named.var)
// CHECK:STDOUT:   call void @_CMakeNamed.Main(ptr %named.var)
// CHECK:STDOUT:   call void @_Z9TakeNamedN6Carbon4Main5NamedE.carbon_thunk.v(ptr %named.var)
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b5d6044c0a4c086a(ptr %named.var)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %any.var)
// CHECK:STDOUT:   call void @_CMakeAny.Main(ptr %any.var)
// CHECK:STDOUT:   call void @_Z7TakeAnyN6Carbon4Main6HasAnyE.carbon_thunk.v(ptr %any.var)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %generic.var.1)
// CHECK:STDOUT:   call void @_CMakeGeneric.Main(ptr %generic.var.1)
// CHECK:STDOUT:   call void @_Z11TakeGenericN6Carbon4Main7GenericI6StringEE.carbon_thunk.v(ptr %generic.var.1)
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.63dc182505f541f2(ptr %generic.var.1)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %generic.var.2)
// CHECK:STDOUT:   call void @_CMakeGenericAny.Main(ptr %generic.var.2)
// CHECK:STDOUT:   call void @_Z14TakeGenericAnyN6Carbon4Main7GenericI3AnyEE.carbon_thunk.v(ptr %generic.var.2)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc44_35.1.temp)
// CHECK:STDOUT:   call void @_CMakeDestroyed.Main(ptr %.loc44_35.1.temp)
// CHECK:STDOUT:   call void @_Z13TakeDestroyedN6Carbon4Main9DestroyedE.carbon_thunk._(ptr %.loc44_35.1.temp)
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4f37088107fe6470(ptr %.loc44_35.1.temp)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z8TakeLineN6Carbon4Main4LineE.carbon_thunk._(ptr noundef %line) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %line.addr = alloca ptr, align 8
// CHECK:STDOUT:   %agg.tmp = alloca %"class.Carbon::Main::Line", align 4
// CHECK:STDOUT:   store ptr %line, ptr %line.addr, align 8, !tbaa !17
// CHECK:STDOUT:   %0 = load ptr, ptr %line.addr, align 8, !tbaa !17
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %agg.tmp, ptr align 4 %0, i64 16, i1 false), !tbaa.struct !20
// CHECK:STDOUT:   %1 = getelementptr inbounds nuw i8, ptr %agg.tmp, i64 0
// CHECK:STDOUT:   %2 = load i64, ptr %1, align 4
// CHECK:STDOUT:   %3 = getelementptr inbounds nuw i8, ptr %agg.tmp, i64 8
// CHECK:STDOUT:   %4 = load i64, ptr %3, align 4
// CHECK:STDOUT:   call void @_Z8TakeLineN6Carbon4Main4LineE(i64 %2, i64 %4)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z10TakePaddedN6Carbon4Main6PaddedE.carbon_thunk._(ptr noundef %padded) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %padded.addr = alloca ptr, align 8
// CHECK:STDOUT:   %agg.tmp = alloca %"class.Carbon::Main::Padded", align 8
// CHECK:STDOUT:   store ptr %padded, ptr %padded.addr, align 8, !tbaa !22
// CHECK:STDOUT:   %0 = load ptr, ptr %padded.addr, align 8, !tbaa !22
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %agg.tmp, ptr align 8 %0, i64 16, i1 false), !tbaa.struct !29
// CHECK:STDOUT:   %1 = getelementptr inbounds nuw i8, ptr %agg.tmp, i64 0
// CHECK:STDOUT:   %2 = load double, ptr %1, align 8
// CHECK:STDOUT:   %3 = getelementptr inbounds nuw i8, ptr %agg.tmp, i64 8
// CHECK:STDOUT:   %4 = load i64, ptr %3, align 8
// CHECK:STDOUT:   call void @_Z10TakePaddedN6Carbon4Main6PaddedE(double %2, i64 %4)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Named.Main"(ptr %self) #2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare void @_ZN6StringD1Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8)) unnamed_addr #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.333853f278b06aca:core.SubobjectDestroy.Core"(ptr %self) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_13.1.name = getelementptr inbounds nuw i8, ptr %self, i64 0
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ce4baaee7fd63b50(ptr %.loc9_13.1.name)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.c7f11f7ea46fa7a6:core.SubobjectDestroy.Core"(ptr %self) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_13.1.name = getelementptr inbounds nuw i8, ptr %self, i64 0
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ce4baaee7fd63b50(ptr %.loc9_13.1.name)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z9TakeNamedN6Carbon4Main5NamedE.carbon_thunk.v(ptr noundef %named) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %named.addr = alloca ptr, align 8
// CHECK:STDOUT:   %agg.tmp = alloca %"class.Carbon::Main::Named.3", align 8
// CHECK:STDOUT:   store ptr %named, ptr %named.addr, align 8, !tbaa !31
// CHECK:STDOUT:   %0 = load ptr, ptr %named.addr, align 8, !tbaa !31
// CHECK:STDOUT:   call void @_ZN6Carbon4Main5NamedC2EOS1_(ptr noundef nonnull align 8 dereferenceable(8) %agg.tmp, ptr noundef nonnull align 8 dereferenceable(8) %0)
// CHECK:STDOUT:   call void @_Z9TakeNamedN6Carbon4Main5NamedE(ptr nofreeobj noundef align 8 dereferenceable(8) %agg.tmp)
// CHECK:STDOUT:   call void @_ZN6Carbon4Main5NamedD2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %agg.tmp) #0
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.HasAny.Main"(ptr %self) #2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z7TakeAnyN6Carbon4Main6HasAnyE.carbon_thunk.v(ptr noundef %any) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %any.addr = alloca ptr, align 8
// CHECK:STDOUT:   %agg.tmp = alloca %"class.Carbon::Main::HasAny", align 4
// CHECK:STDOUT:   store ptr %any, ptr %any.addr, align 8, !tbaa !35
// CHECK:STDOUT:   %0 = load ptr, ptr %any.addr, align 8, !tbaa !35
// CHECK:STDOUT:   call void @_ZN6Carbon4Main6HasAnyC2EOS1_(ptr noundef nonnull align 4 dereferenceable(4) %agg.tmp, ptr noundef nonnull align 4 dereferenceable(4) %0)
// CHECK:STDOUT:   call void @_Z7TakeAnyN6Carbon4Main6HasAnyE(ptr nofreeobj noundef align 4 dereferenceable(4) %agg.tmp)
// CHECK:STDOUT:   call void @_ZN6Carbon4Main6HasAnyD2Ev(ptr noundef nonnull align 4 dead_on_return(4) dereferenceable(4) %agg.tmp) #0
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z11TakeGenericN6Carbon4Main7GenericI6StringEE.carbon_thunk.v(ptr noundef %generic) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %generic.addr = alloca ptr, align 8
// CHECK:STDOUT:   %agg.tmp = alloca %"class.Carbon::Main::Generic", align 8
// CHECK:STDOUT:   store ptr %generic, ptr %generic.addr, align 8, !tbaa !40
// CHECK:STDOUT:   %0 = load ptr, ptr %generic.addr, align 8, !tbaa !40
// CHECK:STDOUT:   call void @_ZN6Carbon4Main7GenericI6StringEC2EOS3_(ptr noundef nonnull align 8 dereferenceable(8) %agg.tmp, ptr noundef nonnull align 8 dereferenceable(8) %0)
// CHECK:STDOUT:   call void @_Z11TakeGenericN6Carbon4Main7GenericI6StringEE(ptr nofreeobj noundef align 8 dereferenceable(8) %agg.tmp)
// CHECK:STDOUT:   call void @_ZN6Carbon4Main7GenericI6StringED2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %agg.tmp) #0
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.3c53708b8b98f225:core.SubobjectDestroy.Core"(ptr %self) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.t = getelementptr inbounds nuw i8, ptr %self, i64 0
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ce4baaee7fd63b50(ptr %.1.t)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f3f9a0d858065cbc:core.SubobjectDestroy.Core"(ptr %self) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.t = getelementptr inbounds nuw i8, ptr %self, i64 0
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ce4baaee7fd63b50(ptr %.1.t)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z14TakeGenericAnyN6Carbon4Main7GenericI3AnyEE.carbon_thunk.v(ptr noundef %generic) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %generic.addr = alloca ptr, align 8
// CHECK:STDOUT:   %agg.tmp = alloca %"class.Carbon::Main::Generic.5", align 4
// CHECK:STDOUT:   store ptr %generic, ptr %generic.addr, align 8, !tbaa !43
// CHECK:STDOUT:   %0 = load ptr, ptr %generic.addr, align 8, !tbaa !43
// CHECK:STDOUT:   call void @_ZN6Carbon4Main7GenericI3AnyEC2EOS3_(ptr noundef nonnull align 4 dereferenceable(4) %agg.tmp, ptr noundef nonnull align 4 dereferenceable(4) %0)
// CHECK:STDOUT:   call void @_Z14TakeGenericAnyN6Carbon4Main7GenericI3AnyEE(ptr nofreeobj noundef align 4 dead_on_return dereferenceable(4) %agg.tmp)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Destroyed.Main"(ptr %self) #2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.Destroyed.Main:DestroyImpl.Core"(ptr %self)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z13TakeDestroyedN6Carbon4Main9DestroyedE.carbon_thunk._(ptr noundef %destroyed) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %destroyed.addr = alloca ptr, align 8
// CHECK:STDOUT:   %agg.tmp = alloca %"class.Carbon::Main::Destroyed", align 4
// CHECK:STDOUT:   store ptr %destroyed, ptr %destroyed.addr, align 8, !tbaa !46
// CHECK:STDOUT:   %0 = load ptr, ptr %destroyed.addr, align 8, !tbaa !46
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %agg.tmp, ptr align 4 %0, i64 4, i1 false), !tbaa.struct !48
// CHECK:STDOUT:   call void @_Z13TakeDestroyedN6Carbon4Main9DestroyedE(ptr nofreeobj noundef align 4 dereferenceable(4) %agg.tmp)
// CHECK:STDOUT:   call void @_ZN6Carbon4Main9DestroyedD2Ev(ptr noundef nonnull align 4 dead_on_return(4) dereferenceable(4) %agg.tmp) #0
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.b5d6044c0a4c086a(ptr %t) #0 {
// CHECK:STDOUT:   call void @"_COp.c7f11f7ea46fa7a6:core.SubobjectDestroy.Core"(ptr %t)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.63dc182505f541f2(ptr %t) #0 {
// CHECK:STDOUT:   call void @"_COp.f3f9a0d858065cbc:core.SubobjectDestroy.Core"(ptr %t)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4f37088107fe6470(ptr %t) #0 {
// CHECK:STDOUT:   call void @"_COp.Destroyed.Main:DestroyImpl.Core"(ptr %t)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ce4baaee7fd63b50(ptr %t) #0 {
// CHECK:STDOUT:   call void @_ZN6StringD1Ev(ptr %t)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_Z8TakeLineN6Carbon4Main4LineE(i64, i64) #5
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #4
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_Z10TakePaddedN6Carbon4Main6PaddedE(double, i64) #5
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_Z9TakeNamedN6Carbon4Main5NamedE(ptr nofreeobj noundef align 8 dereferenceable(8)) #5
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN6Carbon4Main5NamedC2EOS1_(ptr noundef nonnull align 8 dereferenceable(8) %this, ptr noundef nonnull align 8 dereferenceable(8) %0) unnamed_addr #6 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !31
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !31
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %name = getelementptr inbounds nuw i8, ptr %this1, i64 0
// CHECK:STDOUT:   %1 = load ptr, ptr %.addr, align 8, !tbaa !31, !nonnull !32, !align !33
// CHECK:STDOUT:   %name2 = getelementptr inbounds nuw i8, ptr %1, i64 0
// CHECK:STDOUT:   call void @_ZN6StringC1EOS_(ptr noundef nonnull align 8 dereferenceable(8) %name, ptr noundef nonnull align 8 dereferenceable(8) %name2)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN6Carbon4Main5NamedD2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %this) unnamed_addr #6 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !31
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_C__destroy_thunk:thunk.Named.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   %name = getelementptr inbounds nuw i8, ptr %this1, i64 0
// CHECK:STDOUT:   call void @_ZN6StringD1Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %name) #0
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZN6StringC1EOS_(ptr noundef nonnull align 8 dereferenceable(8), ptr noundef nonnull align 8 dereferenceable(8)) unnamed_addr #5
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_Z7TakeAnyN6Carbon4Main6HasAnyE(ptr nofreeobj noundef align 4 dereferenceable(4)) #5
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN6Carbon4Main6HasAnyC2EOS1_(ptr noundef nonnull align 4 dereferenceable(4) %this, ptr noundef nonnull align 4 dereferenceable(4) %0) unnamed_addr #6 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !35
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !35
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %any = getelementptr inbounds nuw i8, ptr %this1, i64 0
// CHECK:STDOUT:   %1 = load ptr, ptr %.addr, align 8, !tbaa !35, !nonnull !32, !align !38
// CHECK:STDOUT:   %any2 = getelementptr inbounds nuw i8, ptr %1, i64 0
// CHECK:STDOUT:   call void @_ZN3AnyC1ERKS_(ptr noundef nonnull align 4 dereferenceable(4) %any, ptr noundef nonnull align 4 dereferenceable(4) %any2)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN6Carbon4Main6HasAnyD2Ev(ptr noundef nonnull align 4 dead_on_return(4) dereferenceable(4) %this) unnamed_addr #6 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !35
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_C__destroy_thunk:thunk.HasAny.Main"(ptr noundef nonnull align 4 dereferenceable(4) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZN3AnyC1ERKS_(ptr noundef nonnull align 4 dereferenceable(4), ptr noundef nonnull align 4 dereferenceable(4)) unnamed_addr #5
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_Z11TakeGenericN6Carbon4Main7GenericI6StringEE(ptr nofreeobj noundef align 8 dereferenceable(8)) #5
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN6Carbon4Main7GenericI6StringEC2EOS3_(ptr noundef nonnull align 8 dereferenceable(8) %this, ptr noundef nonnull align 8 dereferenceable(8) %0) unnamed_addr #6 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !40
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !40
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %t = getelementptr inbounds nuw i8, ptr %this1, i64 0
// CHECK:STDOUT:   %1 = load ptr, ptr %.addr, align 8, !tbaa !40, !nonnull !32, !align !33
// CHECK:STDOUT:   %t2 = getelementptr inbounds nuw i8, ptr %1, i64 0
// CHECK:STDOUT:   call void @_ZN6StringC1EOS_(ptr noundef nonnull align 8 dereferenceable(8) %t, ptr noundef nonnull align 8 dereferenceable(8) %t2)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN6Carbon4Main7GenericI6StringED2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %this) unnamed_addr #6 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !40
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %t = getelementptr inbounds nuw i8, ptr %this1, i64 0
// CHECK:STDOUT:   call void @_ZN6StringD1Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %t) #0
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_Z14TakeGenericAnyN6Carbon4Main7GenericI3AnyEE(ptr nofreeobj noundef align 4 dead_on_return dereferenceable(4)) #5
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN6Carbon4Main7GenericI3AnyEC2EOS3_(ptr noundef nonnull align 4 dereferenceable(4) %this, ptr noundef nonnull align 4 dereferenceable(4) %0) unnamed_addr #6 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !43
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !43
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %t = getelementptr inbounds nuw i8, ptr %this1, i64 0
// CHECK:STDOUT:   %1 = load ptr, ptr %.addr, align 8, !tbaa !43, !nonnull !32, !align !38
// CHECK:STDOUT:   %t2 = getelementptr inbounds nuw i8, ptr %1, i64 0
// CHECK:STDOUT:   call void @_ZN3AnyC1ERKS_(ptr noundef nonnull align 4 dereferenceable(4) %t, ptr noundef nonnull align 4 dereferenceable(4) %t2)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_Z13TakeDestroyedN6Carbon4Main9DestroyedE(ptr nofreeobj noundef align 4 dereferenceable(4)) #5
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN6Carbon4Main9DestroyedD2Ev(ptr noundef nonnull align 4 dead_on_return(4) dereferenceable(4) %this) unnamed_addr #6 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !46
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_C__destroy_thunk:thunk.Destroyed.Main"(ptr noundef nonnull align 4 dereferenceable(4) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.ce4baaee7fd63b50, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #5 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { inlinehint mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.module.flags = !{!49, !50, !51, !52}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!54}
// CHECK:STDOUT:
// CHECK:STDOUT: !0 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !1 = !{!"omnipotent char", !0, i64 0}
// CHECK:STDOUT: !2 = !{!"any pointer", !1, i64 0}
// CHECK:STDOUT: !6 = !{!"int", !1, i64 0}
// CHECK:STDOUT: !16 = !{!"p1 _ZTSN6Carbon4Main4LineE", !2, i64 0}
// CHECK:STDOUT: !17 = !{!16, !16, i64 0}
// CHECK:STDOUT: !19 = !{!6, !6, i64 0}
// CHECK:STDOUT: !20 = !{i64 0, i64 4, !19, i64 4, i64 4, !19, i64 8, i64 4, !19, i64 12, i64 4, !19}
// CHECK:STDOUT: !21 = !{!"p1 _ZTSN6Carbon4Main6PaddedE", !2, i64 0}
// CHECK:STDOUT: !22 = !{!21, !21, i64 0}
// CHECK:STDOUT: !23 = !{!"double", !1, i64 0}
// CHECK:STDOUT: !24 = !{!"float", !1, i64 0}
// CHECK:STDOUT: !26 = !{!23, !23, i64 0}
// CHECK:STDOUT: !27 = !{!24, !24, i64 0}
// CHECK:STDOUT: !28 = !{!1, !1, i64 0}
// CHECK:STDOUT: !29 = !{i64 0, i64 8, !26, i64 8, i64 4, !27, i64 12, i64 4, !28}
// CHECK:STDOUT: !30 = !{!"p1 _ZTSN6Carbon4Main5NamedE", !2, i64 0}
// CHECK:STDOUT: !31 = !{!30, !30, i64 0}
// CHECK:STDOUT: !32 = !{}
// CHECK:STDOUT: !33 = !{i64 8}
// CHECK:STDOUT: !34 = !{!"p1 _ZTSN6Carbon4Main6HasAnyE", !2, i64 0}
// CHECK:STDOUT: !35 = !{!34, !34, i64 0}
// CHECK:STDOUT: !38 = !{i64 4}
// CHECK:STDOUT: !39 = !{!"p1 _ZTSN6Carbon4Main7GenericI6StringEE", !2, i64 0}
// CHECK:STDOUT: !40 = !{!39, !39, i64 0}
// CHECK:STDOUT: !42 = !{!"p1 _ZTSN6Carbon4Main7GenericI3AnyEE", !2, i64 0}
// CHECK:STDOUT: !43 = !{!42, !42, i64 0}
// CHECK:STDOUT: !45 = !{!"p1 _ZTSN6Carbon4Main9DestroyedE", !2, i64 0}
// CHECK:STDOUT: !46 = !{!45, !45, i64 0}
// CHECK:STDOUT: !48 = !{i64 0, i64 4, !19}
// CHECK:STDOUT: !49 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !50 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !51 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !52 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !53 = !{!"__libc_errno", !6, i64 0}
// CHECK:STDOUT: !54 = !{!53, !6, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'cpp_caller.carbon'
// CHECK:STDOUT: source_filename = "cpp_caller.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %"class.Carbon::Main::Named" = type { %struct.String }
// CHECK:STDOUT: %struct.String = type { ptr }
// CHECK:STDOUT: %"class.Carbon::Main::Point" = type { i32, i32 }
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6Carbon4Main5NamedD2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define dso_local void @_Z6Returnv(ptr dead_on_unwind noalias writable sret(%"class.Carbon::Main::Named") align 8 %agg.result) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %result.ptr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %agg.result, ptr %result.ptr, align 8
// CHECK:STDOUT:   call void @_ZN6Carbon4MainL9MakeNamedEv(ptr dead_on_unwind writable sret(%"class.Carbon::Main::Named") align 8 %agg.result)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4MainL9MakeNamedEv(ptr dead_on_unwind noalias writable sret(%"class.Carbon::Main::Named") align 8 %agg.result) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %result.ptr = alloca ptr, align 8
// CHECK:STDOUT:   %nrvo = alloca i1, align 1
// CHECK:STDOUT:   store ptr %agg.result, ptr %result.ptr, align 8
// CHECK:STDOUT:   store i1 false, ptr %nrvo, align 1
// CHECK:STDOUT:   call void @"_CMakeNamed:cpp_thunk.Main"(ptr noundef nonnull align 8 dereferenceable(8) %agg.result)
// CHECK:STDOUT:   store i1 true, ptr %nrvo, align 1
// CHECK:STDOUT:   %nrvo.val = load i1, ptr %nrvo, align 1
// CHECK:STDOUT:   br i1 %nrvo.val, label %nrvo.skipdtor, label %nrvo.unused
// CHECK:STDOUT:
// CHECK:STDOUT: nrvo.unused:                                      ; preds = %entry
// CHECK:STDOUT:   call void @_ZN6Carbon4Main5NamedD2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %agg.result) #6
// CHECK:STDOUT:   br label %nrvo.skipdtor
// CHECK:STDOUT:
// CHECK:STDOUT: nrvo.skipdtor:                                    ; preds = %nrvo.unused, %entry
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define dso_local void @_Z4Callv() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %agg.tmp = alloca %"class.Carbon::Main::Named", align 8
// CHECK:STDOUT:   %agg.tmp1 = alloca %"class.Carbon::Main::Named", align 8
// CHECK:STDOUT:   %agg.tmp2 = alloca %"class.Carbon::Main::Point", align 4
// CHECK:STDOUT:   call void @_ZN6Carbon4MainL9MakeNamedEv(ptr dead_on_unwind writable sret(%"class.Carbon::Main::Named") align 8 %agg.tmp)
// CHECK:STDOUT:   call void @_Z4TakeN6Carbon4Main5NamedE(ptr nofreeobj noundef align 8 dereferenceable(8) %agg.tmp)
// CHECK:STDOUT:   call void @_ZN6Carbon4Main5NamedD2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %agg.tmp) #6
// CHECK:STDOUT:   call void @_ZN6Carbon4MainL9MakeNamedEv(ptr dead_on_unwind writable sret(%"class.Carbon::Main::Named") align 8 %agg.tmp1)
// CHECK:STDOUT:   call void @_ZN6Carbon4MainL3UseENS0_5NamedE(ptr nofreeobj noundef align 8 dereferenceable(8) %agg.tmp1)
// CHECK:STDOUT:   call void @_ZN6Carbon4Main5NamedD2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %agg.tmp1) #6
// CHECK:STDOUT:   %call = call i64 @_ZN6Carbon4MainL9MakePointEv()
// CHECK:STDOUT:   store i64 %call, ptr %agg.tmp2, align 4
// CHECK:STDOUT:   %0 = load i64, ptr %agg.tmp2, align 4
// CHECK:STDOUT:   %call3 = call noundef i32 @_ZN6Carbon4MainL4GetXENS0_5PointE(i64 %0)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_Z4TakeN6Carbon4Main5NamedE(ptr nofreeobj noundef align 8 dereferenceable(8)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN6Carbon4Main5NamedD2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %this) unnamed_addr #3 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !31
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_C__destroy_thunk:thunk.Named.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   %name = getelementptr inbounds nuw i8, ptr %this1, i64 0
// CHECK:STDOUT:   call void @_ZN6StringD1Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %name) #6
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4MainL3UseENS0_5NamedE(ptr nofreeobj noundef align 8 dereferenceable(8) %0) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.indirect_addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %0, ptr %.indirect_addr, align 8, !tbaa !31
// CHECK:STDOUT:   call void @"_CUse:cpp_thunk.Main"(ptr noundef nonnull align 8 dereferenceable(8) %0)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZN6Carbon4MainL4GetXENS0_5PointE(i64 %.coerce) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %0 = alloca %"class.Carbon::Main::Point", align 4
// CHECK:STDOUT:   store i64 %.coerce, ptr %0, align 4
// CHECK:STDOUT:   call void @"_CGetX:cpp_thunk.Main"(ptr noundef nonnull align 4 dereferenceable(8) %0, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %1 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal i64 @_ZN6Carbon4MainL9MakePointEv() #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %"class.Carbon::Main::Point", align 4
// CHECK:STDOUT:   call void @"_CMakePoint:cpp_thunk.Main"(ptr noundef nonnull align 4 dereferenceable(8) %retval)
// CHECK:STDOUT:   %0 = load i64, ptr %retval, align 4
// CHECK:STDOUT:   ret i64 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CGetX.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakePoint.Main(ptr sret({ i32, i32 }))
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CUse.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakeNamed.Main(ptr sret({ [8 x i8] }))
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Named.Main"(ptr %self) #4 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare void @_ZN6StringD1Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8)) unnamed_addr #5
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.333853f278b06aca:core.SubobjectDestroy.Core"(ptr %self) #6 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_13.1.name = getelementptr inbounds nuw i8, ptr %self, i64 0
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ce4baaee7fd63b50(ptr %.loc7_13.1.name)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.c7f11f7ea46fa7a6:core.SubobjectDestroy.Core"(ptr %self) #6 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_13.1.name = getelementptr inbounds nuw i8, ptr %self, i64 0
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ce4baaee7fd63b50(ptr %.loc7_13.1.name)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CMakeNamed:cpp_thunk.Main"(ptr noundef nonnull align 8 dereferenceable(8) %_) #5 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMakeNamed.Main(ptr %_)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CUse:cpp_thunk.Main"(ptr noundef nonnull align 8 dereferenceable(8) %_) #5 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CUse.Main(ptr %_)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CGetX:cpp_thunk.Main"(ptr noundef nonnull align 4 dereferenceable(8) %_, ptr noundef nonnull align 4 dereferenceable(4) %_1) #5 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %GetX.call = call i32 @_CGetX.Main(ptr %_)
// CHECK:STDOUT:   store i32 %GetX.call, ptr %_1, align 4
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CMakePoint:cpp_thunk.Main"(ptr noundef nonnull align 4 dereferenceable(8) %_) #5 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMakePoint.Main(ptr %_)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ce4baaee7fd63b50(ptr %t) #6 {
// CHECK:STDOUT:   call void @_ZN6StringD1Ev(ptr %t)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZN6Carbon4Main5NamedD2Ev, { 2, 0, 1 }
// CHECK:STDOUT: uselistorder ptr @_ZN6StringD1Ev, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.ce4baaee7fd63b50, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { inlinehint mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #5 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.module.flags = !{!49, !50, !51, !52}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!54}
// CHECK:STDOUT:
// CHECK:STDOUT: !0 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !1 = !{!"omnipotent char", !0, i64 0}
// CHECK:STDOUT: !2 = !{!"any pointer", !1, i64 0}
// CHECK:STDOUT: !6 = !{!"int", !1, i64 0}
// CHECK:STDOUT: !30 = !{!"p1 _ZTSN6Carbon4Main5NamedE", !2, i64 0}
// CHECK:STDOUT: !31 = !{!30, !30, i64 0}
// CHECK:STDOUT: !49 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !50 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !51 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !52 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !53 = !{!"__libc_errno", !6, i64 0}
// CHECK:STDOUT: !54 = !{!53, !6, i64 0}
// CHECK:STDOUT:
