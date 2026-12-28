// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/imported_library.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/imported_library.carbon

// A file that uses a generic function of a library declares none of the C++
// functions and vtables that only the library uses. Clang has them in another
// C++ AST, and a file without C++ has no Clang code generator. A file with C++
// declares the variable `count`, but nothing in the file uses it.

// --- library.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Shape {
  virtual int Sides() const { return 4; }
  virtual ~Shape() {}
};
inline int count = 0;
''';

fn SidesOf(shape: Cpp.Shape*) -> i32 { return shape->Sides(); }

fn SidesOfLocal() -> i32 {
  var shape: Cpp.Shape = Cpp.Shape.Shape();
  return SidesOf(&shape);
}

// Only Clang can declare the vtable of this class.
class Tile {
  extend base: Cpp.Shape;
  var color: i32;
}

fn SidesOfTile() -> i32 {
  var tile: Tile = {.base = Cpp.Shape.Shape(), .color = 1};
  return tile.Sides();
}

fn Count() { Cpp.count = 1; }

class Holder {
  var p: i32*;
  fn Get(ref self) -> i32 { return *self.p; }
}

// The object is a constant that has the address of a C++ variable.
fn CountOfHolder() -> i32 { return ({.p = &Cpp.count} as Holder).Get(); }

fn Same[T: Core.Copy](t: T) -> T { return t; }

// --- use_with_cpp.carbon
library "[[@TEST_NAME]]";

import Cpp;
import library "library";

fn Use(n: i32) -> i32 { return Same(n); }

// --- use_without_cpp.carbon
library "[[@TEST_NAME]]";

import library "library";

fn Use(n: i32) -> i32 { return Same(n); }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'library.carbon'
// CHECK:STDOUT: source_filename = "library.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN5ShapeD2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZNK5Shape5SidesEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN5ShapeD0Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6Carbon4Main4TileD2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6Carbon4Main4TileD0Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN5ShapeC2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV5Shape = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTVN6Carbon4Main4TileE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $count = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI5Shape = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS5Shape = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTIN6Carbon4Main4TileE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTSN6Carbon4Main4TileE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV5Shape = linkonce_odr dso_local constant { [5 x ptr] } { [5 x ptr] [ptr null, ptr @_ZTI5Shape, ptr @_ZNK5Shape5SidesEv, ptr @_ZN5ShapeD2Ev, ptr @_ZN5ShapeD0Ev] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main4TileE = linkonce_odr dso_local constant { [5 x ptr] } { [5 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main4TileE, ptr @_ZNK5Shape5SidesEv, ptr @_ZN6Carbon4Main4TileD2Ev, ptr @_ZN6Carbon4Main4TileD0Ev] }, comdat, align 8
// CHECK:STDOUT: @count = linkonce_odr dso_local global i32 0, comdat, align 4
// CHECK:STDOUT: @Holder.val = internal constant { ptr } { ptr @count }
// CHECK:STDOUT: @Holder.val.loc37_55.1 = internal constant { ptr } { ptr @count }
// CHECK:STDOUT: @_ZTI5Shape = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS5Shape }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv117__class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS5Shape = linkonce_odr dso_local constant [7 x i8] c"5Shape\00", comdat, align 1
// CHECK:STDOUT: @_ZTIN6Carbon4Main4TileE = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTSN6Carbon4Main4TileE, ptr @_ZTI5Shape }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv120__si_class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTSN6Carbon4Main4TileE = linkonce_odr dso_local constant [20 x i8] c"N6Carbon4Main4TileE\00", comdat, align 1
// CHECK:STDOUT: @.str = private unnamed_addr constant [79 x i8] c"carbon: C++ exception escaped into Carbon through `Shape::Sides`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CSidesOf.Main(ptr %shape) #0 !dbg !32 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Sides__carbon_thunk.call = call i32 @_ZNK5Shape5SidesEv.carbon_thunk._(ptr %shape), !dbg !37
// CHECK:STDOUT:   ret i32 %Sides__carbon_thunk.call, !dbg !38
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK5Shape5SidesEv.carbon_thunk._(ptr noundef nonnull align 8 dereferenceable(8) %this) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !107
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !107, !nonnull !109, !align !110
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !112
// CHECK:STDOUT:   %vfn = getelementptr inbounds i8, ptr %vtable, i64 0
// CHECK:STDOUT:   %1 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   %call = invoke noundef i32 %1(ptr noundef nonnull align 8 dereferenceable(8) %0)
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
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #9
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %6 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %7 = extractvalue { ptr, i32 } %6, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %7) #10
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CSidesOfLocal.Main() #0 !dbg !40 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %shape.var = alloca [8 x i8], align 8, !dbg !43
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %shape.var), !dbg !43
// CHECK:STDOUT:   call void @_ZN5ShapeC1Ev.carbon_thunk.(ptr %shape.var), !dbg !44
// CHECK:STDOUT:   %SidesOf.call = call i32 @_CSidesOf.Main(ptr %shape.var), !dbg !48
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.07b65a1eef6275a3(ptr %shape.var), !dbg !43
// CHECK:STDOUT:   ret i32 %SidesOf.call, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN5ShapeC1Ev.carbon_thunk.(ptr noundef %return) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !107
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !107
// CHECK:STDOUT:   call void @_ZN5ShapeC2Ev(ptr noundef nonnull align 8 dereferenceable(8) %0) #0
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN5ShapeD2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %this) unnamed_addr #2 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !107
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Tile.Main"(ptr %self) #3 !dbg !50 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !52
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.845a76629a443ae0:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !54 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_12.1.color = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !56
// CHECK:STDOUT:   %.loc19_12.2.base = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !56
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.07b65a1eef6275a3(ptr %.loc19_12.2.base), !dbg !56
// CHECK:STDOUT:   ret void, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.79d5d974ffe5e358:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !58 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_12.1.color = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !60
// CHECK:STDOUT:   %.loc19_12.2.base = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !60
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.07b65a1eef6275a3(ptr %.loc19_12.2.base), !dbg !60
// CHECK:STDOUT:   ret void, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CSidesOfTile.Main() #0 !dbg !62 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tile.var = alloca <{ [8 x i8], i32, [4 x i8] }>, align 8, !dbg !65
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tile.var), !dbg !65
// CHECK:STDOUT:   %.loc25_58.1.base = getelementptr inbounds nuw i8, ptr %tile.var, i64 0, !dbg !66
// CHECK:STDOUT:   call void @_ZN5ShapeC1Ev.carbon_thunk.(ptr %.loc25_58.1.base), !dbg !67
// CHECK:STDOUT:   %.loc25_58.7.color = getelementptr inbounds nuw i8, ptr %tile.var, i64 8, !dbg !66
// CHECK:STDOUT:   store i32 1, ptr %.loc25_58.7.color, align 4, !dbg !66
// CHECK:STDOUT:   %.loc25_58.10.base = getelementptr inbounds nuw i8, ptr %tile.var, i64 0, !dbg !66
// CHECK:STDOUT:   %.loc25_58.11.vptr = getelementptr inbounds nuw i8, ptr %.loc25_58.10.base, i64 0, !dbg !66
// CHECK:STDOUT:   store ptr getelementptr inbounds inrange(-16, 24) (i8, ptr @_ZTVN6Carbon4Main4TileE, i64 16), ptr %.loc25_58.11.vptr, align 8, !dbg !66
// CHECK:STDOUT:   %.loc26_10.1.base = getelementptr inbounds nuw i8, ptr %tile.var, i64 0, !dbg !69
// CHECK:STDOUT:   %Sides__carbon_thunk.call = call i32 @_ZNK5Shape5SidesEv.carbon_thunk._(ptr %.loc26_10.1.base), !dbg !69
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.200b22bce53969f0(ptr %tile.var), !dbg !65
// CHECK:STDOUT:   ret i32 %Sides__carbon_thunk.call, !dbg !70
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCount.Main() #0 !dbg !71 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store i32 1, ptr @count, align 4, !dbg !72
// CHECK:STDOUT:   ret void, !dbg !73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGet.Holder.Main(ptr %self) #0 !dbg !74 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc33_41.1.p = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !79
// CHECK:STDOUT:   %.loc33_41.2 = load ptr, ptr %.loc33_41.1.p, align 8, !dbg !79
// CHECK:STDOUT:   %.loc33_36.2 = load i32, ptr %.loc33_41.2, align 4, !dbg !80
// CHECK:STDOUT:   ret i32 %.loc33_36.2, !dbg !81
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCountOfHolder.Main() #0 !dbg !83 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc37_53.2.temp = alloca { ptr }, align 8, !dbg !86
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc37_53.2.temp), !dbg !86
// CHECK:STDOUT:   %.loc37_53.3.p = getelementptr inbounds nuw i8, ptr %.loc37_53.2.temp, i64 0, !dbg !86
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %.loc37_53.2.temp, ptr align 8 @Holder.val.loc37_55.1, i64 8, i1 false), !dbg !86
// CHECK:STDOUT:   %Holder.Get.call = call i32 @_CGet.Holder.Main(ptr %.loc37_53.2.temp), !dbg !87
// CHECK:STDOUT:   ret i32 %Holder.Get.call, !dbg !88
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.07b65a1eef6275a3(ptr %t) #0 !dbg !89 {
// CHECK:STDOUT:   call void @_ZN5ShapeD2Ev(ptr %t), !dbg !93
// CHECK:STDOUT:   ret void, !dbg !94
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.200b22bce53969f0(ptr %t) #0 !dbg !96 {
// CHECK:STDOUT:   call void @"_COp.79d5d974ffe5e358:core.SubobjectDestroy.Core"(ptr %t), !dbg !100
// CHECK:STDOUT:   ret void, !dbg !101
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZNK5Shape5SidesEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #2 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !107
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 4
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN5ShapeD0Ev(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #2 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !107
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_ZN5ShapeD2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %this1) #0
// CHECK:STDOUT:   call void @_ZdlPvm(ptr allocptr noundef %this1, i64 noundef 8) #11
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN6Carbon4Main4TileD2Ev(ptr noundef nonnull align 8 dead_on_return(16) dereferenceable(16) %this) unnamed_addr #5 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !114
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_C__destroy_thunk:thunk.Tile.Main"(ptr noundef nonnull align 8 dereferenceable(16) %this1)
// CHECK:STDOUT:   call void @_ZN5ShapeD2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %this1) #0
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN6Carbon4Main4TileD0Ev(ptr noundef nonnull align 8 dereferenceable(16) %this) unnamed_addr #5 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !114
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_ZN6Carbon4Main4TileD2Ev(ptr noundef nonnull align 8 dead_on_return(16) dereferenceable(16) %this1) #0
// CHECK:STDOUT:   call void @_ZdlPvm(ptr allocptr noundef %this1, i64 noundef 16) #11
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @__gxx_personality_v0(...)
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @__cxa_begin_catch(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare noundef i64 @write(i32 noundef, ptr noundef, i64 noundef) #6
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @__cxa_rethrow()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noinline noreturn nounwind uwtable
// CHECK:STDOUT: define linkonce_odr hidden void @__clang_call_terminate(ptr noundef %0) #7 comdat {
// CHECK:STDOUT:   %2 = call ptr @__cxa_begin_catch(ptr %0) #0
// CHECK:STDOUT:   call void @_ZSt9terminatev() #10
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZSt9terminatev()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN5ShapeC2Ev(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #5 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !107
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   store ptr getelementptr inbounds inrange(-16, 24) (i8, ptr @_ZTV5Shape, i64 16), ptr %this1, align 8, !tbaa !112
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nobuiltin nounwind
// CHECK:STDOUT: declare void @_ZdlPvm(ptr allocptr noundef, i64 noundef) #8
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZN5ShapeD2Ev, { 3, 2, 0, 1 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.07b65a1eef6275a3, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZNK5Shape5SidesEv, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZN6Carbon4Main4TileD2Ev, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZdlPvm, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #4 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #5 = { inlinehint mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #7 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #8 = { nobuiltin nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #9 = { noreturn }
// CHECK:STDOUT: attributes #10 = { noreturn nounwind }
// CHECK:STDOUT: attributes #11 = { builtin nounwind allockind("free") "alloc-family"="_Znwm" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!117, !118, !119, !120, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!122}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !12 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !20 = !DIFile(filename: "library.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !24 = !{!22, !23}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !26 = !{!22}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = !{null, !23}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !30 = !{null}
// CHECK:STDOUT: !31 = !DISubroutineType(types: !30)
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "SidesOf", linkageName: "_CSidesOf.Main", scope: null, file: !20, line: 11, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !39)
// CHECK:STDOUT: !33 = !DILocalVariable(arg: 1, scope: !32, type: !23)
// CHECK:STDOUT: !37 = !DILocation(line: 11, column: 47, scope: !32)
// CHECK:STDOUT: !38 = !DILocation(line: 11, column: 40, scope: !32)
// CHECK:STDOUT: !39 = !{!33}
// CHECK:STDOUT: !40 = distinct !DISubprogram(name: "SidesOfLocal", linkageName: "_CSidesOfLocal.Main", scope: null, file: !20, line: 13, type: !27, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !43 = !DILocation(line: 14, column: 3, scope: !40)
// CHECK:STDOUT: !44 = !DILocation(line: 14, column: 26, scope: !40)
// CHECK:STDOUT: !48 = !DILocation(line: 15, column: 10, scope: !40)
// CHECK:STDOUT: !49 = !DILocation(line: 15, column: 3, scope: !40)
// CHECK:STDOUT: !50 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.Tile.Main", scope: null, file: !20, line: 19, type: !29, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !53)
// CHECK:STDOUT: !51 = !DILocalVariable(arg: 1, scope: !50, type: !23)
// CHECK:STDOUT: !52 = !DILocation(line: 19, column: 1, scope: !50)
// CHECK:STDOUT: !53 = !{!51}
// CHECK:STDOUT: !54 = distinct !DISubprogram(name: "Op", linkageName: "_COp.845a76629a443ae0:core.SubobjectDestroy.Core", scope: null, file: !20, line: 19, type: !29, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !57)
// CHECK:STDOUT: !55 = !DILocalVariable(arg: 1, scope: !54, type: !23)
// CHECK:STDOUT: !56 = !DILocation(line: 19, column: 1, scope: !54)
// CHECK:STDOUT: !57 = !{!55}
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "Op", linkageName: "_COp.79d5d974ffe5e358:core.SubobjectDestroy.Core", scope: null, file: !20, line: 19, type: !29, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !61)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 1, scope: !58, type: !23)
// CHECK:STDOUT: !60 = !DILocation(line: 19, column: 1, scope: !58)
// CHECK:STDOUT: !61 = !{!59}
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "SidesOfTile", linkageName: "_CSidesOfTile.Main", scope: null, file: !20, line: 24, type: !27, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !65 = !DILocation(line: 25, column: 3, scope: !62)
// CHECK:STDOUT: !66 = !DILocation(line: 25, column: 20, scope: !62)
// CHECK:STDOUT: !67 = !DILocation(line: 25, column: 29, scope: !62)
// CHECK:STDOUT: !69 = !DILocation(line: 26, column: 10, scope: !62)
// CHECK:STDOUT: !70 = !DILocation(line: 26, column: 3, scope: !62)
// CHECK:STDOUT: !71 = distinct !DISubprogram(name: "Count", linkageName: "_CCount.Main", scope: null, file: !20, line: 29, type: !31, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !72 = !DILocation(line: 29, column: 14, scope: !71)
// CHECK:STDOUT: !73 = !DILocation(line: 29, column: 1, scope: !71)
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Holder.Main", scope: null, file: !20, line: 33, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !82)
// CHECK:STDOUT: !75 = !DILocalVariable(arg: 1, scope: !74, type: !23)
// CHECK:STDOUT: !79 = !DILocation(line: 33, column: 37, scope: !74)
// CHECK:STDOUT: !80 = !DILocation(line: 33, column: 36, scope: !74)
// CHECK:STDOUT: !81 = !DILocation(line: 33, column: 29, scope: !74)
// CHECK:STDOUT: !82 = !{!75}
// CHECK:STDOUT: !83 = distinct !DISubprogram(name: "CountOfHolder", linkageName: "_CCountOfHolder.Main", scope: null, file: !20, line: 37, type: !27, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !86 = !DILocation(line: 37, column: 37, scope: !83)
// CHECK:STDOUT: !87 = !DILocation(line: 37, column: 36, scope: !83)
// CHECK:STDOUT: !88 = !DILocation(line: 37, column: 29, scope: !83)
// CHECK:STDOUT: !89 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.07b65a1eef6275a3", scope: null, file: !12, line: 28, type: !29, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !95)
// CHECK:STDOUT: !90 = !DILocalVariable(arg: 1, scope: !89, type: !23)
// CHECK:STDOUT: !93 = !DILocation(line: 30, column: 5, scope: !89)
// CHECK:STDOUT: !94 = !DILocation(line: 28, column: 1, scope: !89)
// CHECK:STDOUT: !95 = !{!90}
// CHECK:STDOUT: !96 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.200b22bce53969f0", scope: null, file: !12, line: 28, type: !29, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !102)
// CHECK:STDOUT: !97 = !DILocalVariable(arg: 1, scope: !96, type: !23)
// CHECK:STDOUT: !100 = !DILocation(line: 30, column: 5, scope: !96)
// CHECK:STDOUT: !101 = !DILocation(line: 28, column: 1, scope: !96)
// CHECK:STDOUT: !102 = !{!97}
// CHECK:STDOUT: !103 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !104 = !{!"omnipotent char", !103, i64 0}
// CHECK:STDOUT: !105 = !{!"any pointer", !104, i64 0}
// CHECK:STDOUT: !106 = !{!"p1 _ZTS5Shape", !105, i64 0}
// CHECK:STDOUT: !107 = !{!106, !106, i64 0}
// CHECK:STDOUT: !109 = !{}
// CHECK:STDOUT: !110 = !{i64 8}
// CHECK:STDOUT: !111 = !{!"vtable pointer", !103, i64 0}
// CHECK:STDOUT: !112 = !{!111, !111, i64 0}
// CHECK:STDOUT: !113 = !{!"p1 _ZTSN6Carbon4Main4TileE", !105, i64 0}
// CHECK:STDOUT: !114 = !{!113, !113, i64 0}
// CHECK:STDOUT: !115 = !{!"int", !104, i64 0}
// CHECK:STDOUT: !117 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !118 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !119 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !120 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !121 = !{!"__libc_errno", !115, i64 0}
// CHECK:STDOUT: !122 = !{!121, !115, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use_with_cpp.carbon'
// CHECK:STDOUT: source_filename = "use_with_cpp.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @count = external global i32, align 4
// CHECK:STDOUT: @const = internal constant { ptr } { ptr @count }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(i32 %n) #0 !dbg !127 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Same.call = call i32 @_CSame.Main.c1e78edb0fdb70ce(i32 %n), !dbg !133
// CHECK:STDOUT:   ret i32 %Same.call, !dbg !134
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CSame.Main.c1e78edb0fdb70ce(i32 %t) #0 !dbg !136 {
// CHECK:STDOUT:   ret i32 %t, !dbg !142
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CSidesOf.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CSidesOfLocal.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_C__destroy_thunk:thunk.Tile.Main"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.845a76629a443ae0:core.SubobjectDestroy.Core"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.79d5d974ffe5e358:core.SubobjectDestroy.Core"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CSidesOfTile.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CCount.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CGet.Holder.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CCountOfHolder.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!124}
// CHECK:STDOUT: !llvm.module.flags = !{!117, !118, !119, !120, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!122}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "library.carbon", directory: "")
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !103 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !104 = !{!"omnipotent char", !103, i64 0}
// CHECK:STDOUT: !115 = !{!"int", !104, i64 0}
// CHECK:STDOUT: !117 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !118 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !119 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !120 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !121 = !{!"__libc_errno", !115, i64 0}
// CHECK:STDOUT: !122 = !{!121, !115, i64 0}
// CHECK:STDOUT: !123 = !DIFile(filename: "use_with_cpp.carbon", directory: "")
// CHECK:STDOUT: !124 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !123, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !125 = !{!22, !22}
// CHECK:STDOUT: !126 = !DISubroutineType(types: !125)
// CHECK:STDOUT: !127 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !123, line: 6, type: !126, spFlags: DISPFlagDefinition, unit: !124, retainedNodes: !135)
// CHECK:STDOUT: !128 = !DILocalVariable(arg: 1, scope: !127, type: !22)
// CHECK:STDOUT: !133 = !DILocation(line: 6, column: 32, scope: !127)
// CHECK:STDOUT: !134 = !DILocation(line: 6, column: 25, scope: !127)
// CHECK:STDOUT: !135 = !{!128}
// CHECK:STDOUT: !136 = distinct !DISubprogram(name: "Same", linkageName: "_CSame.Main.c1e78edb0fdb70ce", scope: null, file: !20, line: 39, type: !126, spFlags: DISPFlagDefinition, unit: !124, retainedNodes: !143)
// CHECK:STDOUT: !137 = !DILocalVariable(arg: 1, scope: !136, type: !22)
// CHECK:STDOUT: !142 = !DILocation(line: 39, column: 36, scope: !136)
// CHECK:STDOUT: !143 = !{!137}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use_without_cpp.carbon'
// CHECK:STDOUT: source_filename = "use_without_cpp.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(i32 %n) #0 !dbg !146 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Same.call = call i32 @_CSame.Main.c1e78edb0fdb70ce(i32 %n), !dbg !152
// CHECK:STDOUT:   ret i32 %Same.call, !dbg !153
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CSame.Main.c1e78edb0fdb70ce(i32 %t) #0 !dbg !155 {
// CHECK:STDOUT:   ret i32 %t, !dbg !161
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CSidesOf.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CSidesOfLocal.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_C__destroy_thunk:thunk.Tile.Main"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.845a76629a443ae0:core.SubobjectDestroy.Core"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.79d5d974ffe5e358:core.SubobjectDestroy.Core"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CSidesOfTile.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CCount.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CGet.Holder.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CCountOfHolder.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!145}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "library.carbon", directory: "")
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !125 = !{!22, !22}
// CHECK:STDOUT: !126 = !DISubroutineType(types: !125)
// CHECK:STDOUT: !144 = !DIFile(filename: "use_without_cpp.carbon", directory: "")
// CHECK:STDOUT: !145 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !144, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !146 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !144, line: 5, type: !126, spFlags: DISPFlagDefinition, unit: !145, retainedNodes: !154)
// CHECK:STDOUT: !147 = !DILocalVariable(arg: 1, scope: !146, type: !22)
// CHECK:STDOUT: !152 = !DILocation(line: 5, column: 32, scope: !146)
// CHECK:STDOUT: !153 = !DILocation(line: 5, column: 25, scope: !146)
// CHECK:STDOUT: !154 = !{!147}
// CHECK:STDOUT: !155 = distinct !DISubprogram(name: "Same", linkageName: "_CSame.Main.c1e78edb0fdb70ce", scope: null, file: !20, line: 39, type: !126, spFlags: DISPFlagDefinition, unit: !145, retainedNodes: !162)
// CHECK:STDOUT: !156 = !DILocalVariable(arg: 1, scope: !155, type: !22)
// CHECK:STDOUT: !161 = !DILocation(line: 39, column: 36, scope: !155)
// CHECK:STDOUT: !162 = !{!156}
// CHECK:STDOUT:
