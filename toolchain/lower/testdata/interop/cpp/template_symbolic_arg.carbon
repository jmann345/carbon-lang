// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/template_symbolic_arg.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/template_symbolic_arg.carbon

// C++ templates used with symbolic Carbon arguments, lowered for each
// specific: two specifics form two specializations, a narrow scalar returned
// through a template-dependent `return` has no return slot, and a class
// returned that way keeps its in-place storage.

// --- templates.h

inline int destroyed = 0;
template<typename T> struct Loud {
  T value;
  ~Loud() { ++destroyed; }
};
template<typename T> struct Box {
  T value;
};
template<typename T> Box<T> MakeBox(T v) { Box<T> b; b.value = v; return b; }
template<typename T> T Twice(T x) { return x + x; }
template<typename T> T Id(T x) { return x; }
template<typename T> int Plain = sizeof(T) + 1;

// --- two_specifics.carbon

library "[[@TEST_NAME]]";

import Cpp library "templates.h";

class Point {
  var x: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.x = self.x}; }
  }
}

fn Keep[T: type](v: T) -> T {
  var l: Cpp.Loud(T);
  l.value = v;
  return l.value;
}

fn Use() -> i32 {
  let p: Point = Keep({.x = 2} as Point);
  return Keep(5 as i32) + p.x;
}

// --- narrow_return_template.carbon

library "[[@TEST_NAME]]";

import Cpp library "templates.h";

fn Template[template T: type](v: T) -> T {
  return Cpp.Twice(v);
}

fn Use() -> i16 {
  return Template(8 as i16);
}

// --- narrow_return_checked.carbon

library "[[@TEST_NAME]]";

import Cpp library "templates.h";

fn Checked[T: type](v: T) -> T {
  return Cpp.Twice(v);
}

fn Use() -> i16 {
  return Checked(7 as i16);
}

// --- class_return.carbon

library "[[@TEST_NAME]]";

import Cpp library "templates.h";

fn Make[T: type](v: T) -> Cpp.Box(T) {
  return Cpp.MakeBox(v);
}

fn Use() -> i32 {
  return Make(11 as i32).value;
}

// --- alias_of_member_type.carbon

library "[[@TEST_NAME]]";

class X {
  alias Inner = i32;
}

// A class template's alias of a type its parameter names, used in a member
// function's body and signature, is formed for each specific of the class.
class C(template T: type) {
  alias B = T.Inner;
  fn Make(v: B) -> B {
    var b: B;
    b = v;
    return b;
  }
}

fn Use() -> i32 {
  return C(X).Make(5);
}

// --- generic_class_field.carbon

library "[[@TEST_NAME]]";

import Cpp library "templates.h";

class Holder(T: type) {
  var b: Cpp.Box(T);
}

fn Get[T: type](h: Holder(T)) -> T {
  return h.b.value;
}

fn Use() -> i32 {
  var h: Holder(i32) = {.b = Cpp.MakeBox(60 as i32)};
  return Get(h);
}

// --- var_template.carbon

library "[[@TEST_NAME]]";

import Cpp library "templates.h";

fn PlainOf[T: type](unused v: T) -> i32 {
  return Cpp.Plain(T);
}

fn Use() -> i32 {
  return Cpp.Plain(i32) + PlainOf(1 as i64);
}

// --- exported_class_argument.carbon

library "[[@TEST_NAME]]";

import Cpp library "templates.h";

class Point {
  var x: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.x = self.x}; }
  }
}

fn Use() -> i32 {
  return Cpp.Id({.x = 6} as Point).x;
}

// --- loud.h

inline int destroyed = 0;
template<typename T> struct Loud {
  T value;
  ~Loud() { ++destroyed; }
};
template<typename T> Loud<T> MakeLoud(T v) { return {v}; }

// --- todo_discarded_temporary_not_destroyed.carbon

library "[[@TEST_NAME]]";

import Cpp library "loud.h";

// TODO: a temporary that a C++ call deferred to the specific returns is not
// destroyed when discarded, `let`-bound, read for a member or passed by value:
// the specific of `DiscardDeferred` calls no destructor of `Loud<int>`.
fn DiscardDeferred[T: type](v: T) {
  Cpp.MakeLoud(v);
}

fn DiscardConcrete(v: i32) {
  Cpp.MakeLoud(v);
}

fn Use() {
  DiscardDeferred(1 as i32);
  DiscardConcrete(2);
}

// --- store_generic_call_result.carbon

library "[[@TEST_NAME]]";

import Cpp library "templates.h";

fn Mk[T: Core.Copy](x: T) -> T { return x; }

interface Container {
  let Elem: type;
  fn First(self) -> Elem;
}

class IntBox {
  var x: i32;
  impl as Container where .Elem = i32 {
    fn First(self) -> i32 { return self.x; }
  }
}

// A Carbon call's result of a symbolic type stored into a member of a
// specialization, for a checked `T` and for an associated type: the call's
// storage has the specific's type.
fn StoreT[T: Core.Copy](x: T) -> T {
  var b: Cpp.Box(T);
  b.value = Mk(x);
  return b.value;
}

fn StoreElem[C: Container](c: C) -> C.Elem {
  var b: Cpp.Box(C.Elem);
  b.value = c.First();
  return b.value;
}

fn Use() -> i32 {
  return StoreT(9 as i32) + StoreElem({.x = 4} as IntBox);
}

// --- nested_alias_through_specific.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''
template<typename T> struct Traits { static constexpr int size = sizeof(T); };
''';

class Inner(T: type) {
  alias Size = Cpp.Traits(T).size;
}

class InnerTemplate(template T: type) {
  alias Size = Cpp.Traits(T).size;
}

// An alias of another class's alias of a template-dependent C++ constant,
// named through a concrete specific from a function that is not generic, is
// lowered as the outer specific's constant: the constants 8 and 2 of
// `Traits<long>::size` and `Traits<short>::size`.
class Outer(T: type) {
  alias Size = Inner(T).Size;
}

class OuterOfTemplate(T: type) {
  alias Size = InnerTemplate(T).Size;
}

fn Take(n: i32) -> i32 { return n; }

fn Use() -> i32 {
  let a: i32 = Outer(i64).Size;
  return Take(OuterOfTemplate(i16).Size) + a;
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'two_specifics.carbon'
// CHECK:STDOUT: source_filename = "two_specifics.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN4LoudIN6Carbon4Main5PointEED2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN4LoudIiED2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $destroyed = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @Point.val = internal constant { i32 } { i32 2 }
// CHECK:STDOUT: @Point.val.loc20_32.3 = internal constant { i32 } { i32 2 }
// CHECK:STDOUT: @destroyed = linkonce_odr dso_local global i32 0, comdat, align 4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Point.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !16 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_44.1.x = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !21
// CHECK:STDOUT:   %.loc9_44.2 = load i32, ptr %.loc9_44.1.x, align 4, !dbg !21
// CHECK:STDOUT:   %.loc9_46.2.x = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !22
// CHECK:STDOUT:   store i32 %.loc9_44.2, ptr %.loc9_46.2.x, align 4, !dbg !22
// CHECK:STDOUT:   ret void, !dbg !23
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_30.3.temp = alloca { i32 }, align 4, !dbg !28
// CHECK:STDOUT:   %.loc20_40.1.temp = alloca { i32 }, align 4, !dbg !29
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_30.3.temp), !dbg !28
// CHECK:STDOUT:   %.loc20_30.4.x = getelementptr inbounds nuw { i32 }, ptr %.loc20_30.3.temp, i32 0, i32 0, !dbg !28
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_40.1.temp), !dbg !29
// CHECK:STDOUT:   call void @_CKeep.Main.78700dd46f19f8ff(ptr %.loc20_40.1.temp, ptr @Point.val.loc20_32.3), !dbg !29
// CHECK:STDOUT:   %Keep.call.loc21 = call i32 @_CKeep.Main.55456748a8a2eb70(i32 5), !dbg !32
// CHECK:STDOUT:   %.loc21_28.1.x = getelementptr inbounds nuw { i32 }, ptr %.loc20_40.1.temp, i32 0, i32 0, !dbg !35
// CHECK:STDOUT:   %.loc21_28.2 = load i32, ptr %.loc21_28.1.x, align 4, !dbg !35
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %Keep.call.loc21, %.loc21_28.2, !dbg !32
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.671cb291fa05cc6a(ptr %.loc20_40.1.temp), !dbg !29
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.671cb291fa05cc6a(ptr @Point.val), !dbg !28
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !36
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.991ec6fea7332ad5:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !37 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_40.1.x = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !39
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc20_40.1.x), !dbg !39
// CHECK:STDOUT:   ret void, !dbg !39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.187891c9c3c64ff5:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !43 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_40.1.x = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !45
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc20_40.1.x), !dbg !45
// CHECK:STDOUT:   ret void, !dbg !45
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN4LoudIN6Carbon4Main5PointEEC1Ev.carbon_thunk.(ptr noundef %return) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !120
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !120
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_COp:thunk:Default.21e4fb3bcdac9887.Core:Loud.Cpp"(ptr sret([4 x i8]) %return) #2 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_ZN4LoudIN6Carbon4Main5PointEEC1Ev.carbon_thunk.(ptr %return), !dbg !49
// CHECK:STDOUT:   ret void, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN4LoudIN6Carbon4Main5PointEED2Ev(ptr noundef nonnull align 4 dead_on_return(4) dereferenceable(4) %this) unnamed_addr #3 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !120
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %0 = load i32, ptr @destroyed, align 4, !tbaa !122
// CHECK:STDOUT:   %inc = add nsw i32 %0, 1
// CHECK:STDOUT:   store i32 %inc, ptr @destroyed, align 4, !tbaa !122
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN4LoudIiEC1Ev.carbon_thunk.(ptr noundef %return) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !124
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !124
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_COp:thunk:Default.872e68d4e0df05b3.Core:Loud.Cpp"(ptr sret([4 x i8]) %return) #2 !dbg !50 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_ZN4LoudIiEC1Ev.carbon_thunk.(ptr %return), !dbg !51
// CHECK:STDOUT:   ret void, !dbg !51
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN4LoudIiED2Ev(ptr noundef nonnull align 4 dead_on_return(4) dereferenceable(4) %this) unnamed_addr #3 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !124
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %0 = load i32, ptr @destroyed, align 4, !tbaa !122
// CHECK:STDOUT:   %inc = add nsw i32 %0, 1
// CHECK:STDOUT:   store i32 %inc, ptr @destroyed, align 4, !tbaa !122
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CKeep.Main.78700dd46f19f8ff(ptr sret({ i32 }) %return, ptr %v) #0 !dbg !52 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %l.var = alloca [4 x i8], align 4, !dbg !57
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %l.var), !dbg !57
// CHECK:STDOUT:   call void @"_COp.51f3fb62cb986374:DefaultOrUnformed.Core.33ad874abc653742"(ptr %l.var), !dbg !57
// CHECK:STDOUT:   %.78a7b9.2.value = getelementptr inbounds nuw [4 x i8], ptr %l.var, i32 0, i32 0, !dbg !59
// CHECK:STDOUT:   call void @"_COp.Point.Main:Copy.Core"(ptr %.78a7b9.2.value, ptr %v), !dbg !60
// CHECK:STDOUT:   %.78a7b9.1.value = getelementptr inbounds nuw [4 x i8], ptr %l.var, i32 0, i32 0, !dbg !61
// CHECK:STDOUT:   call void @"_COp.Point.Main:Copy.Core"(ptr %return, ptr %.78a7b9.1.value), !dbg !61
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.29f13354e6443c6c(ptr %l.var), !dbg !57
// CHECK:STDOUT:   ret void, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CKeep.Main.55456748a8a2eb70(i32 %v) #0 !dbg !64 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %l.var = alloca [4 x i8], align 4, !dbg !69
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %l.var), !dbg !69
// CHECK:STDOUT:   call void @"_COp.51f3fb62cb986374:DefaultOrUnformed.Core.818ed79d5054e1d5"(ptr %l.var), !dbg !69
// CHECK:STDOUT:   %.dd8fe5.2.value = getelementptr inbounds nuw [4 x i8], ptr %l.var, i32 0, i32 0, !dbg !71
// CHECK:STDOUT:   store i32 %v, ptr %.dd8fe5.2.value, align 4, !dbg !71
// CHECK:STDOUT:   %.dd8fe5.1.value = getelementptr inbounds nuw [4 x i8], ptr %l.var, i32 0, i32 0, !dbg !73
// CHECK:STDOUT:   %.34a = load i32, ptr %.dd8fe5.1.value, align 4, !dbg !73
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.94b212921dcc0353(ptr %l.var), !dbg !69
// CHECK:STDOUT:   ret i32 %.34a, !dbg !74
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.671cb291fa05cc6a(ptr %t) #0 !dbg !77 {
// CHECK:STDOUT:   call void @"_COp.187891c9c3c64ff5:core.SubobjectDestroy.Core"(ptr %t), !dbg !81
// CHECK:STDOUT:   ret void, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !84 {
// CHECK:STDOUT:   ret void, !dbg !89
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.51f3fb62cb986374:DefaultOrUnformed.Core.33ad874abc653742"(ptr sret([4 x i8]) %return) #0 !dbg !92 {
// CHECK:STDOUT:   call void @"_COp:thunk:Default.21e4fb3bcdac9887.Core:Loud.Cpp"(ptr %return), !dbg !95
// CHECK:STDOUT:   ret void, !dbg !96
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.29f13354e6443c6c(ptr %t) #0 !dbg !97 {
// CHECK:STDOUT:   call void @_ZN4LoudIN6Carbon4Main5PointEED2Ev(ptr %t), !dbg !101
// CHECK:STDOUT:   ret void, !dbg !102
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.51f3fb62cb986374:DefaultOrUnformed.Core.818ed79d5054e1d5"(ptr sret([4 x i8]) %return) #0 !dbg !104 {
// CHECK:STDOUT:   call void @"_COp:thunk:Default.872e68d4e0df05b3.Core:Loud.Cpp"(ptr %return), !dbg !107
// CHECK:STDOUT:   ret void, !dbg !108
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.94b212921dcc0353(ptr %t) #0 !dbg !109 {
// CHECK:STDOUT:   call void @_ZN4LoudIiED2Ev(ptr %t), !dbg !113
// CHECK:STDOUT:   ret void, !dbg !114
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.671cb291fa05cc6a, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!125, !126, !127, !128, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!130}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "two_specifics.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !{!7}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !16 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Point.Main:Copy.Core", scope: null, file: !4, line: 9, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !24)
// CHECK:STDOUT: !17 = !DILocalVariable(arg: 1, scope: !16, type: !7)
// CHECK:STDOUT: !21 = !DILocation(line: 9, column: 40, scope: !16)
// CHECK:STDOUT: !22 = !DILocation(line: 9, column: 34, scope: !16)
// CHECK:STDOUT: !23 = !DILocation(line: 9, column: 27, scope: !16)
// CHECK:STDOUT: !24 = !{!17}
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !4, line: 19, type: !11, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !28 = !DILocation(line: 20, column: 23, scope: !25)
// CHECK:STDOUT: !29 = !DILocation(line: 20, column: 18, scope: !25)
// CHECK:STDOUT: !32 = !DILocation(line: 21, column: 10, scope: !25)
// CHECK:STDOUT: !33 = !{!6, !6}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !35 = !DILocation(line: 21, column: 27, scope: !25)
// CHECK:STDOUT: !36 = !DILocation(line: 21, column: 3, scope: !25)
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "Op", linkageName: "_COp.991ec6fea7332ad5:core.SubobjectDestroy.Core", scope: null, file: !4, line: 20, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !42)
// CHECK:STDOUT: !38 = !DILocalVariable(arg: 1, scope: !37, type: !7)
// CHECK:STDOUT: !39 = !DILocation(line: 20, column: 18, scope: !37)
// CHECK:STDOUT: !40 = !{null, !6}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !42 = !{!38}
// CHECK:STDOUT: !43 = distinct !DISubprogram(name: "Op", linkageName: "_COp.187891c9c3c64ff5:core.SubobjectDestroy.Core", scope: null, file: !4, line: 20, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !46)
// CHECK:STDOUT: !44 = !DILocalVariable(arg: 1, scope: !43, type: !7)
// CHECK:STDOUT: !45 = !DILocation(line: 20, column: 18, scope: !43)
// CHECK:STDOUT: !46 = !{!44}
// CHECK:STDOUT: !47 = !DIFile(filename: "./templates.h", directory: "")
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:Default.21e4fb3bcdac9887.Core:Loud.Cpp", scope: null, file: !47, line: 3, type: !15, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !49 = !DILocation(line: 3, column: 29, scope: !48)
// CHECK:STDOUT: !50 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:Default.872e68d4e0df05b3.Core:Loud.Cpp", scope: null, file: !47, line: 3, type: !15, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !51 = !DILocation(line: 3, column: 29, scope: !50)
// CHECK:STDOUT: !52 = distinct !DISubprogram(name: "Keep", linkageName: "_CKeep.Main.78700dd46f19f8ff", scope: null, file: !4, line: 13, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !63)
// CHECK:STDOUT: !53 = !DILocalVariable(arg: 1, scope: !52, type: !7)
// CHECK:STDOUT: !57 = !DILocation(line: 14, column: 3, scope: !52)
// CHECK:STDOUT: !59 = !DILocation(line: 15, column: 3, scope: !52)
// CHECK:STDOUT: !60 = !DILocation(line: 15, column: 13, scope: !52)
// CHECK:STDOUT: !61 = !DILocation(line: 16, column: 10, scope: !52)
// CHECK:STDOUT: !62 = !DILocation(line: 16, column: 3, scope: !52)
// CHECK:STDOUT: !63 = !{!53}
// CHECK:STDOUT: !64 = distinct !DISubprogram(name: "Keep", linkageName: "_CKeep.Main.55456748a8a2eb70", scope: null, file: !4, line: 13, type: !34, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !75)
// CHECK:STDOUT: !65 = !DILocalVariable(arg: 1, scope: !64, type: !6)
// CHECK:STDOUT: !69 = !DILocation(line: 14, column: 3, scope: !64)
// CHECK:STDOUT: !71 = !DILocation(line: 15, column: 3, scope: !64)
// CHECK:STDOUT: !73 = !DILocation(line: 16, column: 10, scope: !64)
// CHECK:STDOUT: !74 = !DILocation(line: 16, column: 3, scope: !64)
// CHECK:STDOUT: !75 = !{!65}
// CHECK:STDOUT: !76 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !77 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.671cb291fa05cc6a", scope: null, file: !76, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !83)
// CHECK:STDOUT: !78 = !DILocalVariable(arg: 1, scope: !77, type: !7)
// CHECK:STDOUT: !81 = !DILocation(line: 38, column: 5, scope: !77)
// CHECK:STDOUT: !82 = !DILocation(line: 36, column: 1, scope: !77)
// CHECK:STDOUT: !83 = !{!78}
// CHECK:STDOUT: !84 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !76, line: 36, type: !41, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !90)
// CHECK:STDOUT: !85 = !DILocalVariable(arg: 1, scope: !84, type: !6)
// CHECK:STDOUT: !89 = !DILocation(line: 36, column: 1, scope: !84)
// CHECK:STDOUT: !90 = !{!85}
// CHECK:STDOUT: !91 = !DIFile(filename: "{{.*}}/prelude/default.carbon", directory: "")
// CHECK:STDOUT: !92 = distinct !DISubprogram(name: "Op", linkageName: "_COp.51f3fb62cb986374:DefaultOrUnformed.Core.33ad874abc653742", scope: null, file: !91, line: 45, type: !15, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !95 = !DILocation(line: 46, column: 12, scope: !92)
// CHECK:STDOUT: !96 = !DILocation(line: 46, column: 5, scope: !92)
// CHECK:STDOUT: !97 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.29f13354e6443c6c", scope: null, file: !76, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !103)
// CHECK:STDOUT: !98 = !DILocalVariable(arg: 1, scope: !97, type: !7)
// CHECK:STDOUT: !101 = !DILocation(line: 38, column: 5, scope: !97)
// CHECK:STDOUT: !102 = !DILocation(line: 36, column: 1, scope: !97)
// CHECK:STDOUT: !103 = !{!98}
// CHECK:STDOUT: !104 = distinct !DISubprogram(name: "Op", linkageName: "_COp.51f3fb62cb986374:DefaultOrUnformed.Core.818ed79d5054e1d5", scope: null, file: !91, line: 45, type: !15, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !107 = !DILocation(line: 46, column: 12, scope: !104)
// CHECK:STDOUT: !108 = !DILocation(line: 46, column: 5, scope: !104)
// CHECK:STDOUT: !109 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.94b212921dcc0353", scope: null, file: !76, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !115)
// CHECK:STDOUT: !110 = !DILocalVariable(arg: 1, scope: !109, type: !7)
// CHECK:STDOUT: !113 = !DILocation(line: 38, column: 5, scope: !109)
// CHECK:STDOUT: !114 = !DILocation(line: 36, column: 1, scope: !109)
// CHECK:STDOUT: !115 = !{!110}
// CHECK:STDOUT: !116 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !117 = !{!"omnipotent char", !116, i64 0}
// CHECK:STDOUT: !118 = !{!"any pointer", !117, i64 0}
// CHECK:STDOUT: !119 = !{!"p1 _ZTS4LoudIN6Carbon4Main5PointEE", !118, i64 0}
// CHECK:STDOUT: !120 = !{!119, !119, i64 0}
// CHECK:STDOUT: !121 = !{!"int", !117, i64 0}
// CHECK:STDOUT: !122 = !{!121, !121, i64 0}
// CHECK:STDOUT: !123 = !{!"p1 _ZTS4LoudIiE", !118, i64 0}
// CHECK:STDOUT: !124 = !{!123, !123, i64 0}
// CHECK:STDOUT: !125 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !126 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !127 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !128 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !129 = !{!"__libc_errno", !121, i64 0}
// CHECK:STDOUT: !130 = !{!129, !121, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'narrow_return_template.carbon'
// CHECK:STDOUT: source_filename = "narrow_return_template.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z5TwiceIsET_S0_ = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [72 x i8] c"carbon: C++ exception escaped into Carbon through `Twice`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i16 @_CUse.Main() #0 !dbg !138 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Template.call = call i16 @_CTemplate.Main.d70393661d37e6ab(i16 8), !dbg !141
// CHECK:STDOUT:   ret i16 %Template.call, !dbg !144
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z5TwiceIsET_S0_.carbon_thunk._(ptr noundef %x, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %x.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %x, ptr %x.addr, align 8, !tbaa !156
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !156
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !156
// CHECK:STDOUT:   %1 = load ptr, ptr %x.addr, align 8, !tbaa !156
// CHECK:STDOUT:   %2 = load i16, ptr %1, align 2, !tbaa !157
// CHECK:STDOUT:   %call = invoke noundef i16 @_Z5TwiceIsET_S0_(i16 noundef signext %2)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   store i16 %call, ptr %0, align 2, !tbaa !157
// CHECK:STDOUT:   br label %try.cont
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %3 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %4 = extractvalue { ptr, i32 } %3, 0
// CHECK:STDOUT:   store ptr %4, ptr %exn.slot, align 8
// CHECK:STDOUT:   %5 = extractvalue { ptr, i32 } %3, 1
// CHECK:STDOUT:   store i32 %5, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %6 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 71) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %7 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %8 = extractvalue { ptr, i32 } %7, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %8) #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i16 @_CTemplate.Main.d70393661d37e6ab(i16 %v) #0 !dbg !145 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.22e884.1.temp = alloca i16, align 2, !dbg !150
// CHECK:STDOUT:   %.22e884.2.temp = alloca i16, align 2, !dbg !151
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.22e884.1.temp), !dbg !150
// CHECK:STDOUT:   store i16 %v, ptr %.22e884.1.temp, align 2, !dbg !150
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.22e884.2.temp), !dbg !151
// CHECK:STDOUT:   call void @_Z5TwiceIsET_S0_.carbon_thunk._(ptr %.22e884.1.temp, ptr %.22e884.2.temp), !dbg !151
// CHECK:STDOUT:   %0 = load i16, ptr %.22e884.2.temp, align 2, !dbg !152
// CHECK:STDOUT:   ret i16 %0, !dbg !152
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i16 @_Z5TwiceIsET_S0_(i16 noundef signext %x) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %x.addr = alloca i16, align 2
// CHECK:STDOUT:   store i16 %x, ptr %x.addr, align 2, !tbaa !157
// CHECK:STDOUT:   %0 = load i16, ptr %x.addr, align 2, !tbaa !157
// CHECK:STDOUT:   %conv = sext i16 %0 to i32
// CHECK:STDOUT:   %1 = load i16, ptr %x.addr, align 2, !tbaa !157
// CHECK:STDOUT:   %conv1 = sext i16 %1 to i32
// CHECK:STDOUT:   %add = add nsw i32 %conv, %conv1
// CHECK:STDOUT:   %conv2 = trunc i32 %add to i16
// CHECK:STDOUT:   ret i16 %conv2
// CHECK:STDOUT: }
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
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #3 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { noreturn }
// CHECK:STDOUT: attributes #7 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!132}
// CHECK:STDOUT: !llvm.module.flags = !{!125, !126, !127, !128, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!130}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !116 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !117 = !{!"omnipotent char", !116, i64 0}
// CHECK:STDOUT: !118 = !{!"any pointer", !117, i64 0}
// CHECK:STDOUT: !121 = !{!"int", !117, i64 0}
// CHECK:STDOUT: !125 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !126 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !127 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !128 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !129 = !{!"__libc_errno", !121, i64 0}
// CHECK:STDOUT: !130 = !{!129, !121, i64 0}
// CHECK:STDOUT: !131 = !DIFile(filename: "narrow_return_template.carbon", directory: "")
// CHECK:STDOUT: !132 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !131, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !133 = !DIBasicType(name: "int", size: 16, encoding: DW_ATE_signed)
// CHECK:STDOUT: !134 = !{!133}
// CHECK:STDOUT: !135 = !DISubroutineType(types: !134)
// CHECK:STDOUT: !138 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !131, line: 10, type: !135, spFlags: DISPFlagDefinition, unit: !132)
// CHECK:STDOUT: !141 = !DILocation(line: 11, column: 10, scope: !138)
// CHECK:STDOUT: !142 = !{!133, !133}
// CHECK:STDOUT: !143 = !DISubroutineType(types: !142)
// CHECK:STDOUT: !144 = !DILocation(line: 11, column: 3, scope: !138)
// CHECK:STDOUT: !145 = distinct !DISubprogram(name: "Template", linkageName: "_CTemplate.Main.d70393661d37e6ab", scope: null, file: !131, line: 6, type: !143, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !153)
// CHECK:STDOUT: !146 = !DILocalVariable(arg: 1, scope: !145, type: !133)
// CHECK:STDOUT: !150 = !DILocation(line: 7, column: 20, scope: !145)
// CHECK:STDOUT: !151 = !DILocation(line: 7, column: 10, scope: !145)
// CHECK:STDOUT: !152 = !DILocation(line: 7, column: 3, scope: !145)
// CHECK:STDOUT: !153 = !{!146}
// CHECK:STDOUT: !154 = !{!"short", !117, i64 0}
// CHECK:STDOUT: !155 = !{!"p1 short", !118, i64 0}
// CHECK:STDOUT: !156 = !{!155, !155, i64 0}
// CHECK:STDOUT: !157 = !{!154, !154, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'narrow_return_checked.carbon'
// CHECK:STDOUT: source_filename = "narrow_return_checked.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z5TwiceIsET_S0_ = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [72 x i8] c"carbon: C++ exception escaped into Carbon through `Twice`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i16 @_CUse.Main() #0 !dbg !160 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Checked.call = call i16 @_CChecked.Main.d70393661d37e6ab(i16 7), !dbg !163
// CHECK:STDOUT:   ret i16 %Checked.call, !dbg !164
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z5TwiceIsET_S0_.carbon_thunk._(ptr noundef %x, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %x.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %x, ptr %x.addr, align 8, !tbaa !156
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !156
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !156
// CHECK:STDOUT:   %1 = load ptr, ptr %x.addr, align 8, !tbaa !156
// CHECK:STDOUT:   %2 = load i16, ptr %1, align 2, !tbaa !157
// CHECK:STDOUT:   %call = invoke noundef i16 @_Z5TwiceIsET_S0_(i16 noundef signext %2)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   store i16 %call, ptr %0, align 2, !tbaa !157
// CHECK:STDOUT:   br label %try.cont
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %3 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %4 = extractvalue { ptr, i32 } %3, 0
// CHECK:STDOUT:   store ptr %4, ptr %exn.slot, align 8
// CHECK:STDOUT:   %5 = extractvalue { ptr, i32 } %3, 1
// CHECK:STDOUT:   store i32 %5, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %6 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 71) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %7 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %8 = extractvalue { ptr, i32 } %7, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %8) #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i16 @_CChecked.Main.d70393661d37e6ab(i16 %v) #0 !dbg !165 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.22e884.1.temp = alloca i16, align 2, !dbg !170
// CHECK:STDOUT:   %.22e884.2.temp = alloca i16, align 2, !dbg !171
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.22e884.1.temp), !dbg !170
// CHECK:STDOUT:   store i16 %v, ptr %.22e884.1.temp, align 2, !dbg !170
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.22e884.2.temp), !dbg !171
// CHECK:STDOUT:   call void @_Z5TwiceIsET_S0_.carbon_thunk._(ptr %.22e884.1.temp, ptr %.22e884.2.temp), !dbg !171
// CHECK:STDOUT:   %0 = load i16, ptr %.22e884.2.temp, align 2, !dbg !172
// CHECK:STDOUT:   ret i16 %0, !dbg !172
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i16 @_Z5TwiceIsET_S0_(i16 noundef signext %x) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %x.addr = alloca i16, align 2
// CHECK:STDOUT:   store i16 %x, ptr %x.addr, align 2, !tbaa !157
// CHECK:STDOUT:   %0 = load i16, ptr %x.addr, align 2, !tbaa !157
// CHECK:STDOUT:   %conv = sext i16 %0 to i32
// CHECK:STDOUT:   %1 = load i16, ptr %x.addr, align 2, !tbaa !157
// CHECK:STDOUT:   %conv1 = sext i16 %1 to i32
// CHECK:STDOUT:   %add = add nsw i32 %conv, %conv1
// CHECK:STDOUT:   %conv2 = trunc i32 %add to i16
// CHECK:STDOUT:   ret i16 %conv2
// CHECK:STDOUT: }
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
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #3 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { noreturn }
// CHECK:STDOUT: attributes #7 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!159}
// CHECK:STDOUT: !llvm.module.flags = !{!125, !126, !127, !128, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!130}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !116 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !117 = !{!"omnipotent char", !116, i64 0}
// CHECK:STDOUT: !118 = !{!"any pointer", !117, i64 0}
// CHECK:STDOUT: !121 = !{!"int", !117, i64 0}
// CHECK:STDOUT: !125 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !126 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !127 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !128 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !129 = !{!"__libc_errno", !121, i64 0}
// CHECK:STDOUT: !130 = !{!129, !121, i64 0}
// CHECK:STDOUT: !133 = !DIBasicType(name: "int", size: 16, encoding: DW_ATE_signed)
// CHECK:STDOUT: !134 = !{!133}
// CHECK:STDOUT: !135 = !DISubroutineType(types: !134)
// CHECK:STDOUT: !142 = !{!133, !133}
// CHECK:STDOUT: !143 = !DISubroutineType(types: !142)
// CHECK:STDOUT: !154 = !{!"short", !117, i64 0}
// CHECK:STDOUT: !155 = !{!"p1 short", !118, i64 0}
// CHECK:STDOUT: !156 = !{!155, !155, i64 0}
// CHECK:STDOUT: !157 = !{!154, !154, i64 0}
// CHECK:STDOUT: !158 = !DIFile(filename: "narrow_return_checked.carbon", directory: "")
// CHECK:STDOUT: !159 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !158, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !160 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !158, line: 10, type: !135, spFlags: DISPFlagDefinition, unit: !159)
// CHECK:STDOUT: !163 = !DILocation(line: 11, column: 10, scope: !160)
// CHECK:STDOUT: !164 = !DILocation(line: 11, column: 3, scope: !160)
// CHECK:STDOUT: !165 = distinct !DISubprogram(name: "Checked", linkageName: "_CChecked.Main.d70393661d37e6ab", scope: null, file: !158, line: 6, type: !143, spFlags: DISPFlagDefinition, unit: !159, retainedNodes: !173)
// CHECK:STDOUT: !166 = !DILocalVariable(arg: 1, scope: !165, type: !133)
// CHECK:STDOUT: !170 = !DILocation(line: 7, column: 20, scope: !165)
// CHECK:STDOUT: !171 = !DILocation(line: 7, column: 10, scope: !165)
// CHECK:STDOUT: !172 = !DILocation(line: 7, column: 3, scope: !165)
// CHECK:STDOUT: !173 = !{!166}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'class_return.carbon'
// CHECK:STDOUT: source_filename = "class_return.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.Box = type { i32 }
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z7MakeBoxIiE3BoxIT_ES1_ = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [74 x i8] c"carbon: C++ exception escaped into Carbon through `MakeBox`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !178 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_24.1.temp = alloca [4 x i8], align 4, !dbg !181
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc11_24.1.temp), !dbg !181
// CHECK:STDOUT:   call void @_CMake.Main.55456748a8a2eb70(ptr %.loc11_24.1.temp, i32 11), !dbg !181
// CHECK:STDOUT:   %.loc11_25.1.value = getelementptr inbounds nuw [4 x i8], ptr %.loc11_24.1.temp, i32 0, i32 0, !dbg !181
// CHECK:STDOUT:   %.loc11_25.2 = load i32, ptr %.loc11_25.1.value, align 4, !dbg !181
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.15d956aec86e9620(ptr %.loc11_24.1.temp), !dbg !181
// CHECK:STDOUT:   ret i32 %.loc11_25.2, !dbg !184
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z7MakeBoxIiE3BoxIT_ES1_.carbon_thunk._(i32 noundef %v, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.addr = alloca i32, align 4
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store i32 %v, ptr %v.addr, align 4, !tbaa !122
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !202
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !202
// CHECK:STDOUT:   %1 = load i32, ptr %v.addr, align 4, !tbaa !122
// CHECK:STDOUT:   %call = invoke i32 @_Z7MakeBoxIiE3BoxIT_ES1_(i32 noundef %1)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw %struct.Box, ptr %0, i32 0, i32 0
// CHECK:STDOUT:   store i32 %call, ptr %coerce.dive, align 4
// CHECK:STDOUT:   br label %try.cont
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
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 73) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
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
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake.Main.55456748a8a2eb70(ptr sret([4 x i8]) %return, i32 %v) #0 !dbg !185 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Z7MakeBoxIiE3BoxIT_ES1_.carbon_thunk._(i32 %v, ptr %return), !dbg !191
// CHECK:STDOUT:   ret void, !dbg !192
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.15d956aec86e9620(ptr %t) #0 !dbg !194 {
// CHECK:STDOUT:   ret void, !dbg !199
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local i32 @_Z7MakeBoxIiE3BoxIT_ES1_(i32 noundef %v) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %struct.Box, align 4
// CHECK:STDOUT:   %v.addr = alloca i32, align 4
// CHECK:STDOUT:   store i32 %v, ptr %v.addr, align 4, !tbaa !122
// CHECK:STDOUT:   %0 = load i32, ptr %v.addr, align 4, !tbaa !122
// CHECK:STDOUT:   %value = getelementptr inbounds nuw %struct.Box, ptr %retval, i32 0, i32 0
// CHECK:STDOUT:   store i32 %0, ptr %value, align 4, !tbaa !204
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw %struct.Box, ptr %retval, i32 0, i32 0
// CHECK:STDOUT:   %1 = load i32, ptr %coerce.dive, align 4
// CHECK:STDOUT:   ret i32 %1
// CHECK:STDOUT: }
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
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #3 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { noreturn }
// CHECK:STDOUT: attributes #7 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!175}
// CHECK:STDOUT: !llvm.module.flags = !{!125, !126, !127, !128, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!130}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !76 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !116 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !117 = !{!"omnipotent char", !116, i64 0}
// CHECK:STDOUT: !118 = !{!"any pointer", !117, i64 0}
// CHECK:STDOUT: !121 = !{!"int", !117, i64 0}
// CHECK:STDOUT: !122 = !{!121, !121, i64 0}
// CHECK:STDOUT: !125 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !126 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !127 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !128 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !129 = !{!"__libc_errno", !121, i64 0}
// CHECK:STDOUT: !130 = !{!129, !121, i64 0}
// CHECK:STDOUT: !174 = !DIFile(filename: "class_return.carbon", directory: "")
// CHECK:STDOUT: !175 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !174, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !178 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !174, line: 10, type: !11, spFlags: DISPFlagDefinition, unit: !175)
// CHECK:STDOUT: !181 = !DILocation(line: 11, column: 10, scope: !178)
// CHECK:STDOUT: !182 = !{!7, !6}
// CHECK:STDOUT: !183 = !DISubroutineType(types: !182)
// CHECK:STDOUT: !184 = !DILocation(line: 11, column: 3, scope: !178)
// CHECK:STDOUT: !185 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main.55456748a8a2eb70", scope: null, file: !174, line: 6, type: !183, spFlags: DISPFlagDefinition, unit: !175, retainedNodes: !193)
// CHECK:STDOUT: !186 = !DILocalVariable(arg: 1, scope: !185, type: !6)
// CHECK:STDOUT: !191 = !DILocation(line: 7, column: 10, scope: !185)
// CHECK:STDOUT: !192 = !DILocation(line: 7, column: 3, scope: !185)
// CHECK:STDOUT: !193 = !{!186}
// CHECK:STDOUT: !194 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.15d956aec86e9620", scope: null, file: !76, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !175, retainedNodes: !200)
// CHECK:STDOUT: !195 = !DILocalVariable(arg: 1, scope: !194, type: !7)
// CHECK:STDOUT: !199 = !DILocation(line: 36, column: 1, scope: !194)
// CHECK:STDOUT: !200 = !{!195}
// CHECK:STDOUT: !201 = !{!"p1 _ZTS3BoxIiE", !118, i64 0}
// CHECK:STDOUT: !202 = !{!201, !201, i64 0}
// CHECK:STDOUT: !203 = !{!"_ZTS3BoxIiE", !121, i64 0}
// CHECK:STDOUT: !204 = !{!203, !121, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'alias_of_member_type.carbon'
// CHECK:STDOUT: source_filename = "alias_of_member_type.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !207 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %C.Make.call = call i32 @_CMake.C.Main.9eb1010069919743(i32 5), !dbg !210
// CHECK:STDOUT:   ret i32 %C.Make.call, !dbg !211
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CMake.C.Main.9eb1010069919743(i32 %v) #0 !dbg !212 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca i32, align 4, !dbg !217
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !217
// CHECK:STDOUT:   store i32 poison, ptr %b.var, align 4, !dbg !217
// CHECK:STDOUT:   store i32 %v, ptr %b.var, align 4, !dbg !219
// CHECK:STDOUT:   %.f12 = load i32, ptr %b.var, align 4, !dbg !221
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %b.var), !dbg !217
// CHECK:STDOUT:   ret i32 %.f12, !dbg !222
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !224 {
// CHECK:STDOUT:   ret void, !dbg !229
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!206}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !33 = !{!6, !6}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !40 = !{null, !6}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !76 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !205 = !DIFile(filename: "alias_of_member_type.carbon", directory: "")
// CHECK:STDOUT: !206 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !205, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !207 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !205, line: 19, type: !11, spFlags: DISPFlagDefinition, unit: !206)
// CHECK:STDOUT: !210 = !DILocation(line: 20, column: 10, scope: !207)
// CHECK:STDOUT: !211 = !DILocation(line: 20, column: 3, scope: !207)
// CHECK:STDOUT: !212 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.C.Main.9eb1010069919743", scope: null, file: !205, line: 12, type: !34, spFlags: DISPFlagDefinition, unit: !206, retainedNodes: !223)
// CHECK:STDOUT: !213 = !DILocalVariable(arg: 1, scope: !212, type: !6)
// CHECK:STDOUT: !217 = !DILocation(line: 13, column: 5, scope: !212)
// CHECK:STDOUT: !219 = !DILocation(line: 14, column: 5, scope: !212)
// CHECK:STDOUT: !221 = !DILocation(line: 15, column: 12, scope: !212)
// CHECK:STDOUT: !222 = !DILocation(line: 15, column: 5, scope: !212)
// CHECK:STDOUT: !223 = !{!213}
// CHECK:STDOUT: !224 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !76, line: 36, type: !41, spFlags: DISPFlagDefinition, unit: !206, retainedNodes: !230)
// CHECK:STDOUT: !225 = !DILocalVariable(arg: 1, scope: !224, type: !6)
// CHECK:STDOUT: !229 = !DILocation(line: 36, column: 1, scope: !224)
// CHECK:STDOUT: !230 = !{!225}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'generic_class_field.carbon'
// CHECK:STDOUT: source_filename = "generic_class_field.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.Box.13 = type { i32 }
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z7MakeBoxIiE3BoxIT_ES1_ = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [74 x i8] c"carbon: C++ exception escaped into Carbon through `MakeBox`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !233 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %h.var = alloca { [4 x i8] }, align 4, !dbg !236
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %h.var), !dbg !236
// CHECK:STDOUT:   %.loc15_52.1.b = getelementptr inbounds nuw { [4 x i8] }, ptr %h.var, i32 0, i32 0, !dbg !237
// CHECK:STDOUT:   call void @_Z7MakeBoxIiE3BoxIT_ES1_.carbon_thunk._(i32 60, ptr %.loc15_52.1.b), !dbg !238
// CHECK:STDOUT:   %Get.call = call i32 @_CGet.Main.55456748a8a2eb70(ptr %h.var), !dbg !241
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2c1e3b46f96f14f9(ptr %h.var), !dbg !236
// CHECK:STDOUT:   ret i32 %Get.call, !dbg !244
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z7MakeBoxIiE3BoxIT_ES1_.carbon_thunk._(i32 noundef %v, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.addr = alloca i32, align 4
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store i32 %v, ptr %v.addr, align 4, !tbaa !122
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !202
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !202
// CHECK:STDOUT:   %1 = load i32, ptr %v.addr, align 4, !tbaa !122
// CHECK:STDOUT:   %call = invoke i32 @_Z7MakeBoxIiE3BoxIT_ES1_(i32 noundef %1)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw %struct.Box.13, ptr %0, i32 0, i32 0
// CHECK:STDOUT:   store i32 %call, ptr %coerce.dive, align 4
// CHECK:STDOUT:   br label %try.cont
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
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 73) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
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
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.21f7819eefb2b4ab:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !245 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc15_3.1.b = getelementptr inbounds nuw { [4 x i8] }, ptr %self, i32 0, i32 0, !dbg !247
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.15d956aec86e9620(ptr %.loc15_3.1.b), !dbg !247
// CHECK:STDOUT:   ret void, !dbg !247
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.514f8a23f78574e6:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !249 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc15_3.1.b = getelementptr inbounds nuw { [4 x i8] }, ptr %self, i32 0, i32 0, !dbg !251
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.15d956aec86e9620(ptr %.loc15_3.1.b), !dbg !251
// CHECK:STDOUT:   ret void, !dbg !251
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Main.55456748a8a2eb70(ptr %h) #0 !dbg !253 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_11.1.b = getelementptr inbounds nuw { [4 x i8] }, ptr %h, i32 0, i32 0, !dbg !258
// CHECK:STDOUT:   %.832.value = getelementptr inbounds nuw [4 x i8], ptr %.loc11_11.1.b, i32 0, i32 0, !dbg !258
// CHECK:STDOUT:   %.2cc = load i32, ptr %.832.value, align 4, !dbg !258
// CHECK:STDOUT:   ret i32 %.2cc, !dbg !259
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.2c1e3b46f96f14f9(ptr %t) #0 !dbg !261 {
// CHECK:STDOUT:   call void @"_COp.514f8a23f78574e6:core.SubobjectDestroy.Core"(ptr %t), !dbg !265
// CHECK:STDOUT:   ret void, !dbg !266
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.15d956aec86e9620(ptr %t) #0 !dbg !268 {
// CHECK:STDOUT:   ret void, !dbg !273
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local i32 @_Z7MakeBoxIiE3BoxIT_ES1_(i32 noundef %v) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %struct.Box.13, align 4
// CHECK:STDOUT:   %v.addr = alloca i32, align 4
// CHECK:STDOUT:   store i32 %v, ptr %v.addr, align 4, !tbaa !122
// CHECK:STDOUT:   %0 = load i32, ptr %v.addr, align 4, !tbaa !122
// CHECK:STDOUT:   %value = getelementptr inbounds nuw %struct.Box.13, ptr %retval, i32 0, i32 0
// CHECK:STDOUT:   store i32 %0, ptr %value, align 4, !tbaa !204
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw %struct.Box.13, ptr %retval, i32 0, i32 0
// CHECK:STDOUT:   %1 = load i32, ptr %coerce.dive, align 4
// CHECK:STDOUT:   ret i32 %1
// CHECK:STDOUT: }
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
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.15d956aec86e9620, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #3 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { noreturn }
// CHECK:STDOUT: attributes #7 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!232}
// CHECK:STDOUT: !llvm.module.flags = !{!125, !126, !127, !128, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!130}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !76 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !116 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !117 = !{!"omnipotent char", !116, i64 0}
// CHECK:STDOUT: !118 = !{!"any pointer", !117, i64 0}
// CHECK:STDOUT: !121 = !{!"int", !117, i64 0}
// CHECK:STDOUT: !122 = !{!121, !121, i64 0}
// CHECK:STDOUT: !125 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !126 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !127 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !128 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !129 = !{!"__libc_errno", !121, i64 0}
// CHECK:STDOUT: !130 = !{!129, !121, i64 0}
// CHECK:STDOUT: !201 = !{!"p1 _ZTS3BoxIiE", !118, i64 0}
// CHECK:STDOUT: !202 = !{!201, !201, i64 0}
// CHECK:STDOUT: !203 = !{!"_ZTS3BoxIiE", !121, i64 0}
// CHECK:STDOUT: !204 = !{!203, !121, i64 0}
// CHECK:STDOUT: !231 = !DIFile(filename: "generic_class_field.carbon", directory: "")
// CHECK:STDOUT: !232 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !231, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !233 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !231, line: 14, type: !11, spFlags: DISPFlagDefinition, unit: !232)
// CHECK:STDOUT: !236 = !DILocation(line: 15, column: 3, scope: !233)
// CHECK:STDOUT: !237 = !DILocation(line: 15, column: 24, scope: !233)
// CHECK:STDOUT: !238 = !DILocation(line: 15, column: 30, scope: !233)
// CHECK:STDOUT: !241 = !DILocation(line: 16, column: 10, scope: !233)
// CHECK:STDOUT: !242 = !{!6, !7}
// CHECK:STDOUT: !243 = !DISubroutineType(types: !242)
// CHECK:STDOUT: !244 = !DILocation(line: 16, column: 3, scope: !233)
// CHECK:STDOUT: !245 = distinct !DISubprogram(name: "Op", linkageName: "_COp.21f7819eefb2b4ab:core.SubobjectDestroy.Core", scope: null, file: !231, line: 15, type: !13, spFlags: DISPFlagDefinition, unit: !232, retainedNodes: !248)
// CHECK:STDOUT: !246 = !DILocalVariable(arg: 1, scope: !245, type: !7)
// CHECK:STDOUT: !247 = !DILocation(line: 15, column: 3, scope: !245)
// CHECK:STDOUT: !248 = !{!246}
// CHECK:STDOUT: !249 = distinct !DISubprogram(name: "Op", linkageName: "_COp.514f8a23f78574e6:core.SubobjectDestroy.Core", scope: null, file: !231, line: 15, type: !13, spFlags: DISPFlagDefinition, unit: !232, retainedNodes: !252)
// CHECK:STDOUT: !250 = !DILocalVariable(arg: 1, scope: !249, type: !7)
// CHECK:STDOUT: !251 = !DILocation(line: 15, column: 3, scope: !249)
// CHECK:STDOUT: !252 = !{!250}
// CHECK:STDOUT: !253 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Main.55456748a8a2eb70", scope: null, file: !231, line: 10, type: !243, spFlags: DISPFlagDefinition, unit: !232, retainedNodes: !260)
// CHECK:STDOUT: !254 = !DILocalVariable(arg: 1, scope: !253, type: !7)
// CHECK:STDOUT: !258 = !DILocation(line: 11, column: 10, scope: !253)
// CHECK:STDOUT: !259 = !DILocation(line: 11, column: 3, scope: !253)
// CHECK:STDOUT: !260 = !{!254}
// CHECK:STDOUT: !261 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.2c1e3b46f96f14f9", scope: null, file: !76, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !232, retainedNodes: !267)
// CHECK:STDOUT: !262 = !DILocalVariable(arg: 1, scope: !261, type: !7)
// CHECK:STDOUT: !265 = !DILocation(line: 38, column: 5, scope: !261)
// CHECK:STDOUT: !266 = !DILocation(line: 36, column: 1, scope: !261)
// CHECK:STDOUT: !267 = !{!262}
// CHECK:STDOUT: !268 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.15d956aec86e9620", scope: null, file: !76, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !232, retainedNodes: !274)
// CHECK:STDOUT: !269 = !DILocalVariable(arg: 1, scope: !268, type: !7)
// CHECK:STDOUT: !273 = !DILocation(line: 36, column: 1, scope: !268)
// CHECK:STDOUT: !274 = !{!269}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_template.carbon'
// CHECK:STDOUT: source_filename = "var_template.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z5PlainIiE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z5PlainIlE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_Z5PlainIiE = linkonce_odr dso_local global i32 5, comdat, align 4
// CHECK:STDOUT: @_Z5PlainIlE = linkonce_odr dso_local global i32 9, comdat, align 4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !278 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %PlainOf.call = call i32 @_CPlainOf.Main.91c23f20d9f8e694(i64 1), !dbg !281
// CHECK:STDOUT:   %.loc11_23 = load i32, ptr @_Z5PlainIiE, align 4, !dbg !284
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc11_23, %PlainOf.call, !dbg !284
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !285
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CPlainOf.Main.91c23f20d9f8e694(i64 %v) #0 !dbg !286 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.76f = load i32, ptr @_Z5PlainIlE, align 4, !dbg !292
// CHECK:STDOUT:   ret i32 %.76f, !dbg !291
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!276}
// CHECK:STDOUT: !llvm.module.flags = !{!125, !126, !127, !128, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!130}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !116 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !117 = !{!"omnipotent char", !116, i64 0}
// CHECK:STDOUT: !121 = !{!"int", !117, i64 0}
// CHECK:STDOUT: !125 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !126 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !127 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !128 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !129 = !{!"__libc_errno", !121, i64 0}
// CHECK:STDOUT: !130 = !{!129, !121, i64 0}
// CHECK:STDOUT: !275 = !DIFile(filename: "var_template.carbon", directory: "")
// CHECK:STDOUT: !276 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !275, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !277 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !278 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !275, line: 10, type: !11, spFlags: DISPFlagDefinition, unit: !276)
// CHECK:STDOUT: !281 = !DILocation(line: 11, column: 27, scope: !278)
// CHECK:STDOUT: !282 = !{!6, !277}
// CHECK:STDOUT: !283 = !DISubroutineType(types: !282)
// CHECK:STDOUT: !284 = !DILocation(line: 11, column: 10, scope: !278)
// CHECK:STDOUT: !285 = !DILocation(line: 11, column: 3, scope: !278)
// CHECK:STDOUT: !286 = distinct !DISubprogram(name: "PlainOf", linkageName: "_CPlainOf.Main.91c23f20d9f8e694", scope: null, file: !275, line: 6, type: !283, spFlags: DISPFlagDefinition, unit: !276, retainedNodes: !293)
// CHECK:STDOUT: !287 = !DILocalVariable(arg: 1, scope: !286, type: !277)
// CHECK:STDOUT: !291 = !DILocation(line: 7, column: 3, scope: !286)
// CHECK:STDOUT: !292 = !DILocation(line: 7, column: 10, scope: !286)
// CHECK:STDOUT: !293 = !{!287}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'exported_class_argument.carbon'
// CHECK:STDOUT: source_filename = "exported_class_argument.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %"class.Carbon::Main::Point.18" = type { i32 }
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z2IdIN6Carbon4Main5PointEET_S3_ = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @Point.val = internal constant { i32 } { i32 6 }
// CHECK:STDOUT: @Point.val.loc14_26.3 = internal constant { i32 } { i32 6 }
// CHECK:STDOUT: @.str = private unnamed_addr constant [69 x i8] c"carbon: C++ exception escaped into Carbon through `Id`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Point.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !296 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_44.1.x = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !301
// CHECK:STDOUT:   %.loc9_44.2 = load i32, ptr %.loc9_44.1.x, align 4, !dbg !301
// CHECK:STDOUT:   %.loc9_46.2.x = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !302
// CHECK:STDOUT:   store i32 %.loc9_44.2, ptr %.loc9_46.2.x, align 4, !dbg !302
// CHECK:STDOUT:   ret void, !dbg !303
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !305 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_24.3.temp = alloca { i32 }, align 4, !dbg !308
// CHECK:STDOUT:   %.loc14_34.1.temp = alloca { i32 }, align 4, !dbg !309
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc14_24.3.temp), !dbg !308
// CHECK:STDOUT:   %.loc14_24.4.x = getelementptr inbounds nuw { i32 }, ptr %.loc14_24.3.temp, i32 0, i32 0, !dbg !308
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc14_34.1.temp), !dbg !309
// CHECK:STDOUT:   call void @_Z2IdIN6Carbon4Main5PointEET_S3_.carbon_thunk._(ptr @Point.val.loc14_26.3, ptr %.loc14_34.1.temp), !dbg !309
// CHECK:STDOUT:   %.loc14_35.1.x = getelementptr inbounds nuw { i32 }, ptr %.loc14_34.1.temp, i32 0, i32 0, !dbg !309
// CHECK:STDOUT:   %.loc14_35.2 = load i32, ptr %.loc14_35.1.x, align 4, !dbg !309
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.671cb291fa05cc6a(ptr %.loc14_34.1.temp), !dbg !309
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.671cb291fa05cc6a(ptr @Point.val), !dbg !308
// CHECK:STDOUT:   ret i32 %.loc14_35.2, !dbg !310
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z2IdIN6Carbon4Main5PointEET_S3_.carbon_thunk._(ptr noundef %x, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %x.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %agg.tmp = alloca %"class.Carbon::Main::Point.18", align 4
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %x, ptr %x.addr, align 8, !tbaa !334
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !334
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !334
// CHECK:STDOUT:   %1 = load ptr, ptr %x.addr, align 8, !tbaa !334
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %agg.tmp, ptr align 4 %1, i64 4, i1 false), !tbaa.struct !336
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw %"class.Carbon::Main::Point.18", ptr %agg.tmp, i32 0, i32 0
// CHECK:STDOUT:   %2 = load i32, ptr %coerce.dive, align 4
// CHECK:STDOUT:   %call = invoke i32 @_Z2IdIN6Carbon4Main5PointEET_S3_(i32 %2)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   %coerce.dive1 = getelementptr inbounds nuw %"class.Carbon::Main::Point.18", ptr %0, i32 0, i32 0
// CHECK:STDOUT:   store i32 %call, ptr %coerce.dive1, align 4
// CHECK:STDOUT:   br label %try.cont
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %3 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %4 = extractvalue { ptr, i32 } %3, 0
// CHECK:STDOUT:   store ptr %4, ptr %exn.slot, align 8
// CHECK:STDOUT:   %5 = extractvalue { ptr, i32 } %3, 1
// CHECK:STDOUT:   store i32 %5, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %6 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call2 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 68) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %7 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %8 = extractvalue { ptr, i32 } %7, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %8) #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.991ec6fea7332ad5:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !311 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_34.1.x = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !313
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc14_34.1.x), !dbg !313
// CHECK:STDOUT:   ret void, !dbg !313
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.187891c9c3c64ff5:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !315 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_34.1.x = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !317
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc14_34.1.x), !dbg !317
// CHECK:STDOUT:   ret void, !dbg !317
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.671cb291fa05cc6a(ptr %t) #0 !dbg !319 {
// CHECK:STDOUT:   call void @"_COp.187891c9c3c64ff5:core.SubobjectDestroy.Core"(ptr %t), !dbg !323
// CHECK:STDOUT:   ret void, !dbg !324
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !326 {
// CHECK:STDOUT:   ret void, !dbg !331
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local i32 @_Z2IdIN6Carbon4Main5PointEET_S3_(i32 %x.coerce) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %"class.Carbon::Main::Point.18", align 4
// CHECK:STDOUT:   %x = alloca %"class.Carbon::Main::Point.18", align 4
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw %"class.Carbon::Main::Point.18", ptr %x, i32 0, i32 0
// CHECK:STDOUT:   store i32 %x.coerce, ptr %coerce.dive, align 4
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %retval, ptr align 4 %x, i64 4, i1 false), !tbaa.struct !336
// CHECK:STDOUT:   %coerce.dive1 = getelementptr inbounds nuw %"class.Carbon::Main::Point.18", ptr %retval, i32 0, i32 0
// CHECK:STDOUT:   %0 = load i32, ptr %coerce.dive1, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2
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
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.671cb291fa05cc6a, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #3 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { noreturn }
// CHECK:STDOUT: attributes #7 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!295}
// CHECK:STDOUT: !llvm.module.flags = !{!125, !126, !127, !128, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!130}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !40 = !{null, !6}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !76 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !116 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !117 = !{!"omnipotent char", !116, i64 0}
// CHECK:STDOUT: !118 = !{!"any pointer", !117, i64 0}
// CHECK:STDOUT: !121 = !{!"int", !117, i64 0}
// CHECK:STDOUT: !122 = !{!121, !121, i64 0}
// CHECK:STDOUT: !125 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !126 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !127 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !128 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !129 = !{!"__libc_errno", !121, i64 0}
// CHECK:STDOUT: !130 = !{!129, !121, i64 0}
// CHECK:STDOUT: !294 = !DIFile(filename: "exported_class_argument.carbon", directory: "")
// CHECK:STDOUT: !295 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !294, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !296 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Point.Main:Copy.Core", scope: null, file: !294, line: 9, type: !9, spFlags: DISPFlagDefinition, unit: !295, retainedNodes: !304)
// CHECK:STDOUT: !297 = !DILocalVariable(arg: 1, scope: !296, type: !7)
// CHECK:STDOUT: !301 = !DILocation(line: 9, column: 40, scope: !296)
// CHECK:STDOUT: !302 = !DILocation(line: 9, column: 34, scope: !296)
// CHECK:STDOUT: !303 = !DILocation(line: 9, column: 27, scope: !296)
// CHECK:STDOUT: !304 = !{!297}
// CHECK:STDOUT: !305 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !294, line: 13, type: !11, spFlags: DISPFlagDefinition, unit: !295)
// CHECK:STDOUT: !308 = !DILocation(line: 14, column: 17, scope: !305)
// CHECK:STDOUT: !309 = !DILocation(line: 14, column: 10, scope: !305)
// CHECK:STDOUT: !310 = !DILocation(line: 14, column: 3, scope: !305)
// CHECK:STDOUT: !311 = distinct !DISubprogram(name: "Op", linkageName: "_COp.991ec6fea7332ad5:core.SubobjectDestroy.Core", scope: null, file: !294, line: 14, type: !13, spFlags: DISPFlagDefinition, unit: !295, retainedNodes: !314)
// CHECK:STDOUT: !312 = !DILocalVariable(arg: 1, scope: !311, type: !7)
// CHECK:STDOUT: !313 = !DILocation(line: 14, column: 10, scope: !311)
// CHECK:STDOUT: !314 = !{!312}
// CHECK:STDOUT: !315 = distinct !DISubprogram(name: "Op", linkageName: "_COp.187891c9c3c64ff5:core.SubobjectDestroy.Core", scope: null, file: !294, line: 14, type: !13, spFlags: DISPFlagDefinition, unit: !295, retainedNodes: !318)
// CHECK:STDOUT: !316 = !DILocalVariable(arg: 1, scope: !315, type: !7)
// CHECK:STDOUT: !317 = !DILocation(line: 14, column: 10, scope: !315)
// CHECK:STDOUT: !318 = !{!316}
// CHECK:STDOUT: !319 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.671cb291fa05cc6a", scope: null, file: !76, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !295, retainedNodes: !325)
// CHECK:STDOUT: !320 = !DILocalVariable(arg: 1, scope: !319, type: !7)
// CHECK:STDOUT: !323 = !DILocation(line: 38, column: 5, scope: !319)
// CHECK:STDOUT: !324 = !DILocation(line: 36, column: 1, scope: !319)
// CHECK:STDOUT: !325 = !{!320}
// CHECK:STDOUT: !326 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !76, line: 36, type: !41, spFlags: DISPFlagDefinition, unit: !295, retainedNodes: !332)
// CHECK:STDOUT: !327 = !DILocalVariable(arg: 1, scope: !326, type: !6)
// CHECK:STDOUT: !331 = !DILocation(line: 36, column: 1, scope: !326)
// CHECK:STDOUT: !332 = !{!327}
// CHECK:STDOUT: !333 = !{!"p1 _ZTSN6Carbon4Main5PointE", !118, i64 0}
// CHECK:STDOUT: !334 = !{!333, !333, i64 0}
// CHECK:STDOUT: !336 = !{i64 0, i64 4, !122}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'todo_discarded_temporary_not_destroyed.carbon'
// CHECK:STDOUT: source_filename = "todo_discarded_temporary_not_destroyed.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.Loud.21 = type { i32 }
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN4LoudIiED2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z8MakeLoudIiE4LoudIT_ES1_ = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $destroyed = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [75 x i8] c"carbon: C++ exception escaped into Carbon through `MakeLoud`; terminating\0A\00", align 1
// CHECK:STDOUT: @destroyed = linkonce_odr dso_local global i32 0, comdat, align 4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CDiscardConcrete.Main(i32 %v) #0 !dbg !341 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_17.1.temp = alloca [4 x i8], align 4, !dbg !345
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc14_17.1.temp), !dbg !345
// CHECK:STDOUT:   call void @_Z8MakeLoudIiE4LoudIT_ES1_.carbon_thunk._(i32 %v, ptr %.loc14_17.1.temp), !dbg !345
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.94b212921dcc0353(ptr %.loc14_17.1.temp), !dbg !345
// CHECK:STDOUT:   ret void, !dbg !346
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z8MakeLoudIiE4LoudIT_ES1_.carbon_thunk._(i32 noundef %v, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.addr = alloca i32, align 4
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store i32 %v, ptr %v.addr, align 4, !tbaa !122
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !124
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !124
// CHECK:STDOUT:   %1 = load i32, ptr %v.addr, align 4, !tbaa !122
// CHECK:STDOUT:   invoke void @_Z8MakeLoudIiE4LoudIT_ES1_(ptr dead_on_unwind writable sret(%struct.Loud.21) align 4 %0, i32 noundef %1)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   br label %try.cont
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
// CHECK:STDOUT:   %call = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 74) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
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
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN4LoudIiED2Ev(ptr noundef nonnull align 4 dead_on_return(4) dereferenceable(4) %this) unnamed_addr #2 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !124
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %0 = load i32, ptr @destroyed, align 4, !tbaa !122
// CHECK:STDOUT:   %inc = add nsw i32 %0, 1
// CHECK:STDOUT:   store i32 %inc, ptr @destroyed, align 4, !tbaa !122
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main() #0 !dbg !348 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDiscardDeferred.Main.55456748a8a2eb70(i32 1), !dbg !349
// CHECK:STDOUT:   call void @_CDiscardConcrete.Main(i32 2), !dbg !350
// CHECK:STDOUT:   ret void, !dbg !351
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.94b212921dcc0353(ptr %t) #0 !dbg !352 {
// CHECK:STDOUT:   call void @_ZN4LoudIiED2Ev(ptr %t), !dbg !356
// CHECK:STDOUT:   ret void, !dbg !357
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDiscardDeferred.Main.55456748a8a2eb70(i32 %v) #0 !dbg !359 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.bc2.temp = alloca [4 x i8], align 4, !dbg !363
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.bc2.temp), !dbg !363
// CHECK:STDOUT:   call void @_Z8MakeLoudIiE4LoudIT_ES1_.carbon_thunk._(i32 %v, ptr %.bc2.temp), !dbg !363
// CHECK:STDOUT:   ret void, !dbg !364
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_Z8MakeLoudIiE4LoudIT_ES1_(ptr dead_on_unwind noalias writable sret(%struct.Loud.21) align 4 %agg.result, i32 noundef %v) #2 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %result.ptr = alloca ptr, align 8
// CHECK:STDOUT:   %v.addr = alloca i32, align 4
// CHECK:STDOUT:   store ptr %agg.result, ptr %result.ptr, align 8
// CHECK:STDOUT:   store i32 %v, ptr %v.addr, align 4, !tbaa !122
// CHECK:STDOUT:   %value = getelementptr inbounds nuw %struct.Loud.21, ptr %agg.result, i32 0, i32 0
// CHECK:STDOUT:   %0 = load i32, ptr %v.addr, align 4, !tbaa !122
// CHECK:STDOUT:   store i32 %0, ptr %value, align 4, !tbaa !367
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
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
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { noreturn }
// CHECK:STDOUT: attributes #7 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!338}
// CHECK:STDOUT: !llvm.module.flags = !{!125, !126, !127, !128, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!130}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !12 = !{null, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !40 = !{null, !6}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !76 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !116 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !117 = !{!"omnipotent char", !116, i64 0}
// CHECK:STDOUT: !118 = !{!"any pointer", !117, i64 0}
// CHECK:STDOUT: !121 = !{!"int", !117, i64 0}
// CHECK:STDOUT: !122 = !{!121, !121, i64 0}
// CHECK:STDOUT: !123 = !{!"p1 _ZTS4LoudIiE", !118, i64 0}
// CHECK:STDOUT: !124 = !{!123, !123, i64 0}
// CHECK:STDOUT: !125 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !126 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !127 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !128 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !129 = !{!"__libc_errno", !121, i64 0}
// CHECK:STDOUT: !130 = !{!129, !121, i64 0}
// CHECK:STDOUT: !337 = !DIFile(filename: "todo_discarded_temporary_not_destroyed.carbon", directory: "")
// CHECK:STDOUT: !338 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !337, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !339 = !{null}
// CHECK:STDOUT: !340 = !DISubroutineType(types: !339)
// CHECK:STDOUT: !341 = distinct !DISubprogram(name: "DiscardConcrete", linkageName: "_CDiscardConcrete.Main", scope: null, file: !337, line: 13, type: !41, spFlags: DISPFlagDefinition, unit: !338, retainedNodes: !347)
// CHECK:STDOUT: !342 = !DILocalVariable(arg: 1, scope: !341, type: !6)
// CHECK:STDOUT: !345 = !DILocation(line: 14, column: 3, scope: !341)
// CHECK:STDOUT: !346 = !DILocation(line: 13, column: 1, scope: !341)
// CHECK:STDOUT: !347 = !{!342}
// CHECK:STDOUT: !348 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !337, line: 17, type: !340, spFlags: DISPFlagDefinition, unit: !338)
// CHECK:STDOUT: !349 = !DILocation(line: 18, column: 3, scope: !348)
// CHECK:STDOUT: !350 = !DILocation(line: 19, column: 3, scope: !348)
// CHECK:STDOUT: !351 = !DILocation(line: 17, column: 1, scope: !348)
// CHECK:STDOUT: !352 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.94b212921dcc0353", scope: null, file: !76, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !338, retainedNodes: !358)
// CHECK:STDOUT: !353 = !DILocalVariable(arg: 1, scope: !352, type: !7)
// CHECK:STDOUT: !356 = !DILocation(line: 38, column: 5, scope: !352)
// CHECK:STDOUT: !357 = !DILocation(line: 36, column: 1, scope: !352)
// CHECK:STDOUT: !358 = !{!353}
// CHECK:STDOUT: !359 = distinct !DISubprogram(name: "DiscardDeferred", linkageName: "_CDiscardDeferred.Main.55456748a8a2eb70", scope: null, file: !337, line: 9, type: !41, spFlags: DISPFlagDefinition, unit: !338, retainedNodes: !365)
// CHECK:STDOUT: !360 = !DILocalVariable(arg: 1, scope: !359, type: !6)
// CHECK:STDOUT: !363 = !DILocation(line: 10, column: 3, scope: !359)
// CHECK:STDOUT: !364 = !DILocation(line: 9, column: 1, scope: !359)
// CHECK:STDOUT: !365 = !{!360}
// CHECK:STDOUT: !366 = !{!"_ZTS4LoudIiE", !121, i64 0}
// CHECK:STDOUT: !367 = !{!366, !121, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'store_generic_call_result.carbon'
// CHECK:STDOUT: source_filename = "store_generic_call_result.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @IntBox.val = internal constant { i32 } { i32 4 }
// CHECK:STDOUT: @IntBox.val.loc36_48.3 = internal constant { i32 } { i32 4 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CFirst.IntBox.Main:Container.Main"(ptr %self) #0 !dbg !370 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_40.1.x = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !375
// CHECK:STDOUT:   %.loc16_40.2 = load i32, ptr %.loc16_40.1.x, align 4, !dbg !375
// CHECK:STDOUT:   ret i32 %.loc16_40.2, !dbg !376
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !378 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc36_46.3.temp = alloca { i32 }, align 4, !dbg !382
// CHECK:STDOUT:   %StoreT.call = call i32 @_CStoreT.Main.2fad9574e050607e(i32 9), !dbg !381
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc36_46.3.temp), !dbg !382
// CHECK:STDOUT:   %.loc36_46.4.x = getelementptr inbounds nuw { i32 }, ptr %.loc36_46.3.temp, i32 0, i32 0, !dbg !382
// CHECK:STDOUT:   %StoreElem.call = call i32 @_CStoreElem.Main.876e6c5c61dc84e2(ptr @IntBox.val.loc36_48.3), !dbg !383
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %StoreT.call, %StoreElem.call, !dbg !381
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.feab910a05cb94bd(ptr @IntBox.val), !dbg !382
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !384
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.991ec6fea7332ad5:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !385 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc36_48.1.x = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !387
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc36_48.1.x), !dbg !387
// CHECK:STDOUT:   ret void, !dbg !387
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.050fc244b7b40945:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !389 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc36_48.1.x = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !391
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc36_48.1.x), !dbg !391
// CHECK:STDOUT:   ret void, !dbg !391
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN3BoxIiEC1Ev.carbon_thunk.(ptr noundef %return) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !202
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !202
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_COp:thunk:Default.9d4aa446d9154817.Core:Box.Cpp"(ptr sret([4 x i8]) %return) #2 !dbg !393 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_ZN3BoxIiEC1Ev.carbon_thunk.(ptr %return), !dbg !394
// CHECK:STDOUT:   ret void, !dbg !394
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CStoreT.Main.2fad9574e050607e(i32 %x) #0 !dbg !395 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca [4 x i8], align 4, !dbg !400
// CHECK:STDOUT:   %.loc25_17.3.temp = alloca i32, align 4, !dbg !404
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !400
// CHECK:STDOUT:   call void @"_COp.51f3fb62cb986374:DefaultOrUnformed.Core.0e44c8e509b492f6"(ptr %b.var), !dbg !400
// CHECK:STDOUT:   %.2b0e9b.2.value = getelementptr inbounds nuw [4 x i8], ptr %b.var, i32 0, i32 0, !dbg !402
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc25_17.3.temp), !dbg !404
// CHECK:STDOUT:   %Mk.call = call i32 @_CMk.Main.2fad9574e050607e(i32 %x), !dbg !404
// CHECK:STDOUT:   store i32 %Mk.call, ptr %.2b0e9b.2.value, align 4, !dbg !402
// CHECK:STDOUT:   %.2b0e9b.1.value = getelementptr inbounds nuw [4 x i8], ptr %b.var, i32 0, i32 0, !dbg !405
// CHECK:STDOUT:   %.490 = load i32, ptr %.2b0e9b.1.value, align 4, !dbg !405
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.15d956aec86e9620(ptr %b.var), !dbg !400
// CHECK:STDOUT:   ret i32 %.490, !dbg !406
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CStoreElem.Main.876e6c5c61dc84e2(ptr %c) #0 !dbg !408 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca [4 x i8], align 4, !dbg !413
// CHECK:STDOUT:   %.loc31_21.3.temp = alloca i32, align 4, !dbg !416
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !413
// CHECK:STDOUT:   call void @"_COp.51f3fb62cb986374:DefaultOrUnformed.Core.0e44c8e509b492f6"(ptr %b.var), !dbg !413
// CHECK:STDOUT:   %.e9fee9.2.value = getelementptr inbounds nuw [4 x i8], ptr %b.var, i32 0, i32 0, !dbg !415
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc31_21.3.temp), !dbg !416
// CHECK:STDOUT:   %Container.WithSelf.First.call = call i32 @"_CFirst.IntBox.Main:Container.Main"(ptr %c), !dbg !416
// CHECK:STDOUT:   store i32 %Container.WithSelf.First.call, ptr %.e9fee9.2.value, align 4, !dbg !415
// CHECK:STDOUT:   %.e9fee9.1.value = getelementptr inbounds nuw [4 x i8], ptr %b.var, i32 0, i32 0, !dbg !417
// CHECK:STDOUT:   %.351 = load i32, ptr %.e9fee9.1.value, align 4, !dbg !417
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.15d956aec86e9620(ptr %b.var), !dbg !413
// CHECK:STDOUT:   ret i32 %.351, !dbg !418
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.feab910a05cb94bd(ptr %t) #0 !dbg !420 {
// CHECK:STDOUT:   call void @"_COp.050fc244b7b40945:core.SubobjectDestroy.Core"(ptr %t), !dbg !424
// CHECK:STDOUT:   ret void, !dbg !425
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !427 {
// CHECK:STDOUT:   ret void, !dbg !432
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.51f3fb62cb986374:DefaultOrUnformed.Core.0e44c8e509b492f6"(ptr sret([4 x i8]) %return) #0 !dbg !434 {
// CHECK:STDOUT:   call void @"_COp:thunk:Default.9d4aa446d9154817.Core:Box.Cpp"(ptr %return), !dbg !437
// CHECK:STDOUT:   ret void, !dbg !438
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CMk.Main.2fad9574e050607e(i32 %x) #0 !dbg !439 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 %x, !dbg !445
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.15d956aec86e9620(ptr %t) #0 !dbg !447 {
// CHECK:STDOUT:   ret void, !dbg !452
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 4, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_COp.51f3fb62cb986374:DefaultOrUnformed.Core.0e44c8e509b492f6", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.15d956aec86e9620, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!369}
// CHECK:STDOUT: !llvm.module.flags = !{!125, !126, !127, !128, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!130}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !{!7}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !33 = !{!6, !6}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !40 = !{null, !6}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !47 = !DIFile(filename: "./templates.h", directory: "")
// CHECK:STDOUT: !76 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !91 = !DIFile(filename: "{{.*}}/prelude/default.carbon", directory: "")
// CHECK:STDOUT: !116 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !117 = !{!"omnipotent char", !116, i64 0}
// CHECK:STDOUT: !118 = !{!"any pointer", !117, i64 0}
// CHECK:STDOUT: !121 = !{!"int", !117, i64 0}
// CHECK:STDOUT: !125 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !126 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !127 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !128 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !129 = !{!"__libc_errno", !121, i64 0}
// CHECK:STDOUT: !130 = !{!129, !121, i64 0}
// CHECK:STDOUT: !201 = !{!"p1 _ZTS3BoxIiE", !118, i64 0}
// CHECK:STDOUT: !202 = !{!201, !201, i64 0}
// CHECK:STDOUT: !242 = !{!6, !7}
// CHECK:STDOUT: !243 = !DISubroutineType(types: !242)
// CHECK:STDOUT: !368 = !DIFile(filename: "store_generic_call_result.carbon", directory: "")
// CHECK:STDOUT: !369 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !368, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !370 = distinct !DISubprogram(name: "First", linkageName: "_CFirst.IntBox.Main:Container.Main", scope: null, file: !368, line: 16, type: !243, spFlags: DISPFlagDefinition, unit: !369, retainedNodes: !377)
// CHECK:STDOUT: !371 = !DILocalVariable(arg: 1, scope: !370, type: !7)
// CHECK:STDOUT: !375 = !DILocation(line: 16, column: 36, scope: !370)
// CHECK:STDOUT: !376 = !DILocation(line: 16, column: 29, scope: !370)
// CHECK:STDOUT: !377 = !{!371}
// CHECK:STDOUT: !378 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !368, line: 35, type: !11, spFlags: DISPFlagDefinition, unit: !369)
// CHECK:STDOUT: !381 = !DILocation(line: 36, column: 10, scope: !378)
// CHECK:STDOUT: !382 = !DILocation(line: 36, column: 39, scope: !378)
// CHECK:STDOUT: !383 = !DILocation(line: 36, column: 29, scope: !378)
// CHECK:STDOUT: !384 = !DILocation(line: 36, column: 3, scope: !378)
// CHECK:STDOUT: !385 = distinct !DISubprogram(name: "Op", linkageName: "_COp.991ec6fea7332ad5:core.SubobjectDestroy.Core", scope: null, file: !368, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !369, retainedNodes: !388)
// CHECK:STDOUT: !386 = !DILocalVariable(arg: 1, scope: !385, type: !7)
// CHECK:STDOUT: !387 = !DILocation(line: 36, column: 39, scope: !385)
// CHECK:STDOUT: !388 = !{!386}
// CHECK:STDOUT: !389 = distinct !DISubprogram(name: "Op", linkageName: "_COp.050fc244b7b40945:core.SubobjectDestroy.Core", scope: null, file: !368, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !369, retainedNodes: !392)
// CHECK:STDOUT: !390 = !DILocalVariable(arg: 1, scope: !389, type: !7)
// CHECK:STDOUT: !391 = !DILocation(line: 36, column: 39, scope: !389)
// CHECK:STDOUT: !392 = !{!390}
// CHECK:STDOUT: !393 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:Default.9d4aa446d9154817.Core:Box.Cpp", scope: null, file: !47, line: 7, type: !15, spFlags: DISPFlagDefinition, unit: !369)
// CHECK:STDOUT: !394 = !DILocation(line: 7, column: 29, scope: !393)
// CHECK:STDOUT: !395 = distinct !DISubprogram(name: "StoreT", linkageName: "_CStoreT.Main.2fad9574e050607e", scope: null, file: !368, line: 23, type: !34, spFlags: DISPFlagDefinition, unit: !369, retainedNodes: !407)
// CHECK:STDOUT: !396 = !DILocalVariable(arg: 1, scope: !395, type: !6)
// CHECK:STDOUT: !400 = !DILocation(line: 24, column: 3, scope: !395)
// CHECK:STDOUT: !402 = !DILocation(line: 25, column: 3, scope: !395)
// CHECK:STDOUT: !404 = !DILocation(line: 25, column: 13, scope: !395)
// CHECK:STDOUT: !405 = !DILocation(line: 26, column: 10, scope: !395)
// CHECK:STDOUT: !406 = !DILocation(line: 26, column: 3, scope: !395)
// CHECK:STDOUT: !407 = !{!396}
// CHECK:STDOUT: !408 = distinct !DISubprogram(name: "StoreElem", linkageName: "_CStoreElem.Main.876e6c5c61dc84e2", scope: null, file: !368, line: 29, type: !243, spFlags: DISPFlagDefinition, unit: !369, retainedNodes: !419)
// CHECK:STDOUT: !409 = !DILocalVariable(arg: 1, scope: !408, type: !7)
// CHECK:STDOUT: !413 = !DILocation(line: 30, column: 3, scope: !408)
// CHECK:STDOUT: !415 = !DILocation(line: 31, column: 3, scope: !408)
// CHECK:STDOUT: !416 = !DILocation(line: 31, column: 13, scope: !408)
// CHECK:STDOUT: !417 = !DILocation(line: 32, column: 10, scope: !408)
// CHECK:STDOUT: !418 = !DILocation(line: 32, column: 3, scope: !408)
// CHECK:STDOUT: !419 = !{!409}
// CHECK:STDOUT: !420 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.feab910a05cb94bd", scope: null, file: !76, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !369, retainedNodes: !426)
// CHECK:STDOUT: !421 = !DILocalVariable(arg: 1, scope: !420, type: !7)
// CHECK:STDOUT: !424 = !DILocation(line: 38, column: 5, scope: !420)
// CHECK:STDOUT: !425 = !DILocation(line: 36, column: 1, scope: !420)
// CHECK:STDOUT: !426 = !{!421}
// CHECK:STDOUT: !427 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !76, line: 36, type: !41, spFlags: DISPFlagDefinition, unit: !369, retainedNodes: !433)
// CHECK:STDOUT: !428 = !DILocalVariable(arg: 1, scope: !427, type: !6)
// CHECK:STDOUT: !432 = !DILocation(line: 36, column: 1, scope: !427)
// CHECK:STDOUT: !433 = !{!428}
// CHECK:STDOUT: !434 = distinct !DISubprogram(name: "Op", linkageName: "_COp.51f3fb62cb986374:DefaultOrUnformed.Core.0e44c8e509b492f6", scope: null, file: !91, line: 45, type: !15, spFlags: DISPFlagDefinition, unit: !369)
// CHECK:STDOUT: !437 = !DILocation(line: 46, column: 12, scope: !434)
// CHECK:STDOUT: !438 = !DILocation(line: 46, column: 5, scope: !434)
// CHECK:STDOUT: !439 = distinct !DISubprogram(name: "Mk", linkageName: "_CMk.Main.2fad9574e050607e", scope: null, file: !368, line: 6, type: !34, spFlags: DISPFlagDefinition, unit: !369, retainedNodes: !446)
// CHECK:STDOUT: !440 = !DILocalVariable(arg: 1, scope: !439, type: !6)
// CHECK:STDOUT: !445 = !DILocation(line: 6, column: 34, scope: !439)
// CHECK:STDOUT: !446 = !{!440}
// CHECK:STDOUT: !447 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.15d956aec86e9620", scope: null, file: !76, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !369, retainedNodes: !453)
// CHECK:STDOUT: !448 = !DILocalVariable(arg: 1, scope: !447, type: !7)
// CHECK:STDOUT: !452 = !DILocation(line: 36, column: 1, scope: !447)
// CHECK:STDOUT: !453 = !{!448}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'nested_alias_through_specific.carbon'
// CHECK:STDOUT: source_filename = "nested_alias_through_specific.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6TraitsIlE4sizeE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6TraitsIsE4sizeE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZN6TraitsIlE4sizeE = linkonce_odr dso_local constant i32 8, comdat, align 4
// CHECK:STDOUT: @_ZN6TraitsIsE4sizeE = linkonce_odr dso_local constant i32 2, comdat, align 4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CTake.Main(i32 %n) #0 !dbg !456 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 %n, !dbg !462
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !464 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Take.call = call i32 @_CTake.Main(i32 2), !dbg !469
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %Take.call, 8, !dbg !469
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !471
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!455}
// CHECK:STDOUT: !llvm.module.flags = !{!125, !126, !127, !128, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!130}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !33 = !{!6, !6}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !116 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !117 = !{!"omnipotent char", !116, i64 0}
// CHECK:STDOUT: !121 = !{!"int", !117, i64 0}
// CHECK:STDOUT: !125 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !126 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !127 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !128 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !129 = !{!"__libc_errno", !121, i64 0}
// CHECK:STDOUT: !130 = !{!129, !121, i64 0}
// CHECK:STDOUT: !454 = !DIFile(filename: "nested_alias_through_specific.carbon", directory: "")
// CHECK:STDOUT: !455 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !454, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !456 = distinct !DISubprogram(name: "Take", linkageName: "_CTake.Main", scope: null, file: !454, line: 28, type: !34, spFlags: DISPFlagDefinition, unit: !455, retainedNodes: !463)
// CHECK:STDOUT: !457 = !DILocalVariable(arg: 1, scope: !456, type: !6)
// CHECK:STDOUT: !462 = !DILocation(line: 28, column: 26, scope: !456)
// CHECK:STDOUT: !463 = !{!457}
// CHECK:STDOUT: !464 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !454, line: 30, type: !11, spFlags: DISPFlagDefinition, unit: !455)
// CHECK:STDOUT: !469 = !DILocation(line: 32, column: 10, scope: !464)
// CHECK:STDOUT: !471 = !DILocation(line: 32, column: 3, scope: !464)
// CHECK:STDOUT:
