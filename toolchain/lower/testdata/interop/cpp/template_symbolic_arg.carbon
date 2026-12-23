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
// CHECK:STDOUT: @Point.val.loc20_32.1 = internal constant { i32 } { i32 2 }
// CHECK:STDOUT: @destroyed = linkonce_odr dso_local global i32 0, comdat, align 4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Point.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !16 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_44.1.x = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !21
// CHECK:STDOUT:   %.loc9_44.2 = load i32, ptr %.loc9_44.1.x, align 4, !dbg !21
// CHECK:STDOUT:   %.loc9_46.2.x = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !22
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
// CHECK:STDOUT:   %.loc20_30.4.x = getelementptr inbounds nuw i8, ptr %.loc20_30.3.temp, i64 0, !dbg !28
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_40.1.temp), !dbg !29
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc20_30.3.temp, ptr align 4 @Point.val.loc20_32.1, i64 4, i1 false), !dbg !28
// CHECK:STDOUT:   call void @_CKeep.Main.78700dd46f19f8ff(ptr %.loc20_40.1.temp, ptr @Point.val.loc20_32.1), !dbg !29
// CHECK:STDOUT:   %Keep.call.loc21 = call i32 @_CKeep.Main.55456748a8a2eb70(i32 5), !dbg !32
// CHECK:STDOUT:   %.loc21_28.1.x = getelementptr inbounds nuw i8, ptr %.loc20_40.1.temp, i64 0, !dbg !35
// CHECK:STDOUT:   %.loc21_28.2 = load i32, ptr %.loc21_28.1.x, align 4, !dbg !35
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %Keep.call.loc21, %.loc21_28.2, !dbg !32
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !36
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN4LoudIN6Carbon4Main5PointEEC1Ev.carbon_thunk.(ptr noundef %return) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !96
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !96
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_COp:thunk:Default.900bba457855c1e2.Core:Loud.Cpp"(ptr sret([4 x i8]) %return) #2 !dbg !38 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_ZN4LoudIN6Carbon4Main5PointEEC1Ev.carbon_thunk.(ptr %return), !dbg !39
// CHECK:STDOUT:   ret void, !dbg !39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN4LoudIN6Carbon4Main5PointEED2Ev(ptr noundef nonnull align 4 dead_on_return(4) dereferenceable(4) %this) unnamed_addr #3 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !96
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %0 = load i32, ptr @destroyed, align 4, !tbaa !98
// CHECK:STDOUT:   %inc = add nsw i32 %0, 1
// CHECK:STDOUT:   store i32 %inc, ptr @destroyed, align 4, !tbaa !98
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN4LoudIiEC1Ev.carbon_thunk.(ptr noundef %return) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !100
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !100
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_COp:thunk:Default.6ed557f0701350d6.Core:Loud.Cpp"(ptr sret([4 x i8]) %return) #2 !dbg !40 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_ZN4LoudIiEC1Ev.carbon_thunk.(ptr %return), !dbg !41
// CHECK:STDOUT:   ret void, !dbg !41
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN4LoudIiED2Ev(ptr noundef nonnull align 4 dead_on_return(4) dereferenceable(4) %this) unnamed_addr #3 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !100
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %0 = load i32, ptr @destroyed, align 4, !tbaa !98
// CHECK:STDOUT:   %inc = add nsw i32 %0, 1
// CHECK:STDOUT:   store i32 %inc, ptr @destroyed, align 4, !tbaa !98
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CKeep.Main.78700dd46f19f8ff(ptr sret({ i32 }) %return, ptr %v) #0 !dbg !42 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %l.var = alloca [4 x i8], align 4, !dbg !47
// CHECK:STDOUT:   %.0e2.assign.temp = alloca { i32 }, align 4, !dbg !49
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %l.var), !dbg !47
// CHECK:STDOUT:   call void @"_COp.0d029b32d1a7990d:DefaultOrUnformed.Core.240834077b840f2a"(ptr %l.var), !dbg !47
// CHECK:STDOUT:   %.7ad892.2.value = getelementptr inbounds nuw i8, ptr %l.var, i64 0, !dbg !49
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.0e2.assign.temp), !dbg !49
// CHECK:STDOUT:   call void @"_COp.Point.Main:Copy.Core"(ptr %.0e2.assign.temp, ptr %v), !dbg !50
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.7ad892.2.value, ptr align 4 %.0e2.assign.temp, i64 4, i1 false), !dbg !49
// CHECK:STDOUT:   %.7ad892.1.value = getelementptr inbounds nuw i8, ptr %l.var, i64 0, !dbg !51
// CHECK:STDOUT:   call void @"_COp.Point.Main:Copy.Core"(ptr %return, ptr %.7ad892.1.value), !dbg !51
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ec2db3205b66c543(ptr %l.var), !dbg !47
// CHECK:STDOUT:   ret void, !dbg !52
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CKeep.Main.55456748a8a2eb70(i32 %v) #0 !dbg !54 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %l.var = alloca [4 x i8], align 4, !dbg !59
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %l.var), !dbg !59
// CHECK:STDOUT:   call void @"_COp.0d029b32d1a7990d:DefaultOrUnformed.Core.65155c6e2eecc7aa"(ptr %l.var), !dbg !59
// CHECK:STDOUT:   %.fa268d.2.value = getelementptr inbounds nuw i8, ptr %l.var, i64 0, !dbg !61
// CHECK:STDOUT:   store i32 %v, ptr %.fa268d.2.value, align 4, !dbg !61
// CHECK:STDOUT:   %.fa268d.1.value = getelementptr inbounds nuw i8, ptr %l.var, i64 0, !dbg !63
// CHECK:STDOUT:   %.e73 = load i32, ptr %.fa268d.1.value, align 4, !dbg !63
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0982885ed35fd8ae(ptr %l.var), !dbg !59
// CHECK:STDOUT:   ret i32 %.e73, !dbg !64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.0d029b32d1a7990d:DefaultOrUnformed.Core.240834077b840f2a"(ptr sret([4 x i8]) %return) #0 !dbg !67 {
// CHECK:STDOUT:   call void @"_COp:thunk:Default.900bba457855c1e2.Core:Loud.Cpp"(ptr %return), !dbg !70
// CHECK:STDOUT:   ret void, !dbg !71
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ec2db3205b66c543(ptr %t) #0 !dbg !73 {
// CHECK:STDOUT:   call void @_ZN4LoudIN6Carbon4Main5PointEED2Ev(ptr %t), !dbg !77
// CHECK:STDOUT:   ret void, !dbg !78
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.0d029b32d1a7990d:DefaultOrUnformed.Core.65155c6e2eecc7aa"(ptr sret([4 x i8]) %return) #0 !dbg !80 {
// CHECK:STDOUT:   call void @"_COp:thunk:Default.6ed557f0701350d6.Core:Loud.Cpp"(ptr %return), !dbg !83
// CHECK:STDOUT:   ret void, !dbg !84
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.0982885ed35fd8ae(ptr %t) #0 !dbg !85 {
// CHECK:STDOUT:   call void @_ZN4LoudIiED2Ev(ptr %t), !dbg !89
// CHECK:STDOUT:   ret void, !dbg !90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 2, 4, 3 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!101, !102, !103, !104, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!106}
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
// CHECK:STDOUT: !37 = !DIFile(filename: "./templates.h", directory: "")
// CHECK:STDOUT: !38 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:Default.900bba457855c1e2.Core:Loud.Cpp", scope: null, file: !37, line: 3, type: !15, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !39 = !DILocation(line: 3, column: 29, scope: !38)
// CHECK:STDOUT: !40 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:Default.6ed557f0701350d6.Core:Loud.Cpp", scope: null, file: !37, line: 3, type: !15, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !41 = !DILocation(line: 3, column: 29, scope: !40)
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "Keep", linkageName: "_CKeep.Main.78700dd46f19f8ff", scope: null, file: !4, line: 13, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !53)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 1, scope: !42, type: !7)
// CHECK:STDOUT: !47 = !DILocation(line: 14, column: 3, scope: !42)
// CHECK:STDOUT: !49 = !DILocation(line: 15, column: 3, scope: !42)
// CHECK:STDOUT: !50 = !DILocation(line: 15, column: 13, scope: !42)
// CHECK:STDOUT: !51 = !DILocation(line: 16, column: 10, scope: !42)
// CHECK:STDOUT: !52 = !DILocation(line: 16, column: 3, scope: !42)
// CHECK:STDOUT: !53 = !{!43}
// CHECK:STDOUT: !54 = distinct !DISubprogram(name: "Keep", linkageName: "_CKeep.Main.55456748a8a2eb70", scope: null, file: !4, line: 13, type: !34, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !65)
// CHECK:STDOUT: !55 = !DILocalVariable(arg: 1, scope: !54, type: !6)
// CHECK:STDOUT: !59 = !DILocation(line: 14, column: 3, scope: !54)
// CHECK:STDOUT: !61 = !DILocation(line: 15, column: 3, scope: !54)
// CHECK:STDOUT: !63 = !DILocation(line: 16, column: 10, scope: !54)
// CHECK:STDOUT: !64 = !DILocation(line: 16, column: 3, scope: !54)
// CHECK:STDOUT: !65 = !{!55}
// CHECK:STDOUT: !66 = !DIFile(filename: "{{.*}}/prelude/default.carbon", directory: "")
// CHECK:STDOUT: !67 = distinct !DISubprogram(name: "Op", linkageName: "_COp.0d029b32d1a7990d:DefaultOrUnformed.Core.240834077b840f2a", scope: null, file: !66, line: 45, type: !15, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !70 = !DILocation(line: 46, column: 12, scope: !67)
// CHECK:STDOUT: !71 = !DILocation(line: 46, column: 5, scope: !67)
// CHECK:STDOUT: !72 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !73 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ec2db3205b66c543", scope: null, file: !72, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !79)
// CHECK:STDOUT: !74 = !DILocalVariable(arg: 1, scope: !73, type: !7)
// CHECK:STDOUT: !77 = !DILocation(line: 34, column: 5, scope: !73)
// CHECK:STDOUT: !78 = !DILocation(line: 32, column: 1, scope: !73)
// CHECK:STDOUT: !79 = !{!74}
// CHECK:STDOUT: !80 = distinct !DISubprogram(name: "Op", linkageName: "_COp.0d029b32d1a7990d:DefaultOrUnformed.Core.65155c6e2eecc7aa", scope: null, file: !66, line: 45, type: !15, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !83 = !DILocation(line: 46, column: 12, scope: !80)
// CHECK:STDOUT: !84 = !DILocation(line: 46, column: 5, scope: !80)
// CHECK:STDOUT: !85 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.0982885ed35fd8ae", scope: null, file: !72, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !91)
// CHECK:STDOUT: !86 = !DILocalVariable(arg: 1, scope: !85, type: !7)
// CHECK:STDOUT: !89 = !DILocation(line: 34, column: 5, scope: !85)
// CHECK:STDOUT: !90 = !DILocation(line: 32, column: 1, scope: !85)
// CHECK:STDOUT: !91 = !{!86}
// CHECK:STDOUT: !92 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !93 = !{!"omnipotent char", !92, i64 0}
// CHECK:STDOUT: !94 = !{!"any pointer", !93, i64 0}
// CHECK:STDOUT: !95 = !{!"p1 _ZTS4LoudIN6Carbon4Main5PointEE", !94, i64 0}
// CHECK:STDOUT: !96 = !{!95, !95, i64 0}
// CHECK:STDOUT: !97 = !{!"int", !93, i64 0}
// CHECK:STDOUT: !98 = !{!97, !97, i64 0}
// CHECK:STDOUT: !99 = !{!"p1 _ZTS4LoudIiE", !94, i64 0}
// CHECK:STDOUT: !100 = !{!99, !99, i64 0}
// CHECK:STDOUT: !101 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !102 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !103 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !104 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !105 = !{!"__libc_errno", !97, i64 0}
// CHECK:STDOUT: !106 = !{!105, !97, i64 0}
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
// CHECK:STDOUT: define i16 @_CUse.Main() #0 !dbg !114 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Template.call = call i16 @_CTemplate.Main.d70393661d37e6ab(i16 8), !dbg !117
// CHECK:STDOUT:   ret i16 %Template.call, !dbg !120
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z5TwiceIsET_S0_.carbon_thunk._(ptr noundef %x, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %x.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %x, ptr %x.addr, align 8, !tbaa !132
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !132
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !132
// CHECK:STDOUT:   %1 = load ptr, ptr %x.addr, align 8, !tbaa !132
// CHECK:STDOUT:   %2 = load i16, ptr %1, align 2, !tbaa !133
// CHECK:STDOUT:   %call = invoke noundef i16 @_Z5TwiceIsET_S0_(i16 noundef signext %2)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   store i16 %call, ptr %0, align 2, !tbaa !133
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
// CHECK:STDOUT: define linkonce_odr i16 @_CTemplate.Main.d70393661d37e6ab(i16 %v) #0 !dbg !121 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.22e884.1.temp = alloca i16, align 2, !dbg !126
// CHECK:STDOUT:   %.22e884.2.temp = alloca i16, align 2, !dbg !127
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.22e884.1.temp), !dbg !126
// CHECK:STDOUT:   store i16 %v, ptr %.22e884.1.temp, align 2, !dbg !126
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.22e884.2.temp), !dbg !127
// CHECK:STDOUT:   call void @_Z5TwiceIsET_S0_.carbon_thunk._(ptr %.22e884.1.temp, ptr %.22e884.2.temp), !dbg !127
// CHECK:STDOUT:   %0 = load i16, ptr %.22e884.2.temp, align 2, !dbg !128
// CHECK:STDOUT:   ret i16 %0, !dbg !128
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i16 @_Z5TwiceIsET_S0_(i16 noundef %x) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %x.addr = alloca i16, align 2
// CHECK:STDOUT:   store i16 %x, ptr %x.addr, align 2, !tbaa !133
// CHECK:STDOUT:   %0 = load i16, ptr %x.addr, align 2, !tbaa !133
// CHECK:STDOUT:   %conv = sext i16 %0 to i32
// CHECK:STDOUT:   %1 = load i16, ptr %x.addr, align 2, !tbaa !133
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!108}
// CHECK:STDOUT: !llvm.module.flags = !{!101, !102, !103, !104, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!106}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !92 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !93 = !{!"omnipotent char", !92, i64 0}
// CHECK:STDOUT: !94 = !{!"any pointer", !93, i64 0}
// CHECK:STDOUT: !97 = !{!"int", !93, i64 0}
// CHECK:STDOUT: !101 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !102 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !103 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !104 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !105 = !{!"__libc_errno", !97, i64 0}
// CHECK:STDOUT: !106 = !{!105, !97, i64 0}
// CHECK:STDOUT: !107 = !DIFile(filename: "narrow_return_template.carbon", directory: "")
// CHECK:STDOUT: !108 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !107, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !109 = !DIBasicType(name: "int", size: 16, encoding: DW_ATE_signed)
// CHECK:STDOUT: !110 = !{!109}
// CHECK:STDOUT: !111 = !DISubroutineType(types: !110)
// CHECK:STDOUT: !114 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !107, line: 10, type: !111, spFlags: DISPFlagDefinition, unit: !108)
// CHECK:STDOUT: !117 = !DILocation(line: 11, column: 10, scope: !114)
// CHECK:STDOUT: !118 = !{!109, !109}
// CHECK:STDOUT: !119 = !DISubroutineType(types: !118)
// CHECK:STDOUT: !120 = !DILocation(line: 11, column: 3, scope: !114)
// CHECK:STDOUT: !121 = distinct !DISubprogram(name: "Template", linkageName: "_CTemplate.Main.d70393661d37e6ab", scope: null, file: !107, line: 6, type: !119, spFlags: DISPFlagDefinition, unit: !108, retainedNodes: !129)
// CHECK:STDOUT: !122 = !DILocalVariable(arg: 1, scope: !121, type: !109)
// CHECK:STDOUT: !126 = !DILocation(line: 7, column: 20, scope: !121)
// CHECK:STDOUT: !127 = !DILocation(line: 7, column: 10, scope: !121)
// CHECK:STDOUT: !128 = !DILocation(line: 7, column: 3, scope: !121)
// CHECK:STDOUT: !129 = !{!122}
// CHECK:STDOUT: !130 = !{!"short", !93, i64 0}
// CHECK:STDOUT: !131 = !{!"p1 short", !94, i64 0}
// CHECK:STDOUT: !132 = !{!131, !131, i64 0}
// CHECK:STDOUT: !133 = !{!130, !130, i64 0}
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
// CHECK:STDOUT: define i16 @_CUse.Main() #0 !dbg !136 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Checked.call = call i16 @_CChecked.Main.d70393661d37e6ab(i16 7), !dbg !139
// CHECK:STDOUT:   ret i16 %Checked.call, !dbg !140
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z5TwiceIsET_S0_.carbon_thunk._(ptr noundef %x, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %x.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %x, ptr %x.addr, align 8, !tbaa !132
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !132
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !132
// CHECK:STDOUT:   %1 = load ptr, ptr %x.addr, align 8, !tbaa !132
// CHECK:STDOUT:   %2 = load i16, ptr %1, align 2, !tbaa !133
// CHECK:STDOUT:   %call = invoke noundef i16 @_Z5TwiceIsET_S0_(i16 noundef signext %2)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   store i16 %call, ptr %0, align 2, !tbaa !133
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
// CHECK:STDOUT: define linkonce_odr i16 @_CChecked.Main.d70393661d37e6ab(i16 %v) #0 !dbg !141 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.22e884.1.temp = alloca i16, align 2, !dbg !146
// CHECK:STDOUT:   %.22e884.2.temp = alloca i16, align 2, !dbg !147
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.22e884.1.temp), !dbg !146
// CHECK:STDOUT:   store i16 %v, ptr %.22e884.1.temp, align 2, !dbg !146
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.22e884.2.temp), !dbg !147
// CHECK:STDOUT:   call void @_Z5TwiceIsET_S0_.carbon_thunk._(ptr %.22e884.1.temp, ptr %.22e884.2.temp), !dbg !147
// CHECK:STDOUT:   %0 = load i16, ptr %.22e884.2.temp, align 2, !dbg !148
// CHECK:STDOUT:   ret i16 %0, !dbg !148
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i16 @_Z5TwiceIsET_S0_(i16 noundef %x) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %x.addr = alloca i16, align 2
// CHECK:STDOUT:   store i16 %x, ptr %x.addr, align 2, !tbaa !133
// CHECK:STDOUT:   %0 = load i16, ptr %x.addr, align 2, !tbaa !133
// CHECK:STDOUT:   %conv = sext i16 %0 to i32
// CHECK:STDOUT:   %1 = load i16, ptr %x.addr, align 2, !tbaa !133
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!135}
// CHECK:STDOUT: !llvm.module.flags = !{!101, !102, !103, !104, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!106}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !92 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !93 = !{!"omnipotent char", !92, i64 0}
// CHECK:STDOUT: !94 = !{!"any pointer", !93, i64 0}
// CHECK:STDOUT: !97 = !{!"int", !93, i64 0}
// CHECK:STDOUT: !101 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !102 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !103 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !104 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !105 = !{!"__libc_errno", !97, i64 0}
// CHECK:STDOUT: !106 = !{!105, !97, i64 0}
// CHECK:STDOUT: !109 = !DIBasicType(name: "int", size: 16, encoding: DW_ATE_signed)
// CHECK:STDOUT: !110 = !{!109}
// CHECK:STDOUT: !111 = !DISubroutineType(types: !110)
// CHECK:STDOUT: !118 = !{!109, !109}
// CHECK:STDOUT: !119 = !DISubroutineType(types: !118)
// CHECK:STDOUT: !130 = !{!"short", !93, i64 0}
// CHECK:STDOUT: !131 = !{!"p1 short", !94, i64 0}
// CHECK:STDOUT: !132 = !{!131, !131, i64 0}
// CHECK:STDOUT: !133 = !{!130, !130, i64 0}
// CHECK:STDOUT: !134 = !DIFile(filename: "narrow_return_checked.carbon", directory: "")
// CHECK:STDOUT: !135 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !134, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !136 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !134, line: 10, type: !111, spFlags: DISPFlagDefinition, unit: !135)
// CHECK:STDOUT: !139 = !DILocation(line: 11, column: 10, scope: !136)
// CHECK:STDOUT: !140 = !DILocation(line: 11, column: 3, scope: !136)
// CHECK:STDOUT: !141 = distinct !DISubprogram(name: "Checked", linkageName: "_CChecked.Main.d70393661d37e6ab", scope: null, file: !134, line: 6, type: !119, spFlags: DISPFlagDefinition, unit: !135, retainedNodes: !149)
// CHECK:STDOUT: !142 = !DILocalVariable(arg: 1, scope: !141, type: !109)
// CHECK:STDOUT: !146 = !DILocation(line: 7, column: 20, scope: !141)
// CHECK:STDOUT: !147 = !DILocation(line: 7, column: 10, scope: !141)
// CHECK:STDOUT: !148 = !DILocation(line: 7, column: 3, scope: !141)
// CHECK:STDOUT: !149 = !{!142}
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
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !154 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_24.1.temp = alloca [4 x i8], align 4, !dbg !157
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc11_24.1.temp), !dbg !157
// CHECK:STDOUT:   call void @_CMake.Main.55456748a8a2eb70(ptr %.loc11_24.1.temp, i32 11), !dbg !157
// CHECK:STDOUT:   %.loc11_25.1.value = getelementptr inbounds nuw i8, ptr %.loc11_24.1.temp, i64 0, !dbg !157
// CHECK:STDOUT:   %.loc11_25.2 = load i32, ptr %.loc11_25.1.value, align 4, !dbg !157
// CHECK:STDOUT:   ret i32 %.loc11_25.2, !dbg !160
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z7MakeBoxIiE3BoxIT_ES1_.carbon_thunk._(i32 noundef %v, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.addr = alloca i32, align 4
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store i32 %v, ptr %v.addr, align 4, !tbaa !98
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !171
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !171
// CHECK:STDOUT:   %1 = load i32, ptr %v.addr, align 4, !tbaa !98
// CHECK:STDOUT:   %call = invoke i32 @_Z7MakeBoxIiE3BoxIT_ES1_(i32 noundef %1)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %0, i64 0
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
// CHECK:STDOUT: define linkonce_odr void @_CMake.Main.55456748a8a2eb70(ptr sret([4 x i8]) %return, i32 %v) #0 !dbg !161 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Z7MakeBoxIiE3BoxIT_ES1_.carbon_thunk._(i32 %v, ptr %return), !dbg !167
// CHECK:STDOUT:   ret void, !dbg !168
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local i32 @_Z7MakeBoxIiE3BoxIT_ES1_(i32 noundef %v) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %struct.Box, align 4
// CHECK:STDOUT:   %v.addr = alloca i32, align 4
// CHECK:STDOUT:   store i32 %v, ptr %v.addr, align 4, !tbaa !98
// CHECK:STDOUT:   %0 = load i32, ptr %v.addr, align 4, !tbaa !98
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %retval, i64 0
// CHECK:STDOUT:   store i32 %0, ptr %value, align 4, !tbaa !173
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %retval, i64 0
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!151}
// CHECK:STDOUT: !llvm.module.flags = !{!101, !102, !103, !104, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!106}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !92 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !93 = !{!"omnipotent char", !92, i64 0}
// CHECK:STDOUT: !94 = !{!"any pointer", !93, i64 0}
// CHECK:STDOUT: !97 = !{!"int", !93, i64 0}
// CHECK:STDOUT: !98 = !{!97, !97, i64 0}
// CHECK:STDOUT: !101 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !102 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !103 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !104 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !105 = !{!"__libc_errno", !97, i64 0}
// CHECK:STDOUT: !106 = !{!105, !97, i64 0}
// CHECK:STDOUT: !150 = !DIFile(filename: "class_return.carbon", directory: "")
// CHECK:STDOUT: !151 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !150, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !154 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !150, line: 10, type: !11, spFlags: DISPFlagDefinition, unit: !151)
// CHECK:STDOUT: !157 = !DILocation(line: 11, column: 10, scope: !154)
// CHECK:STDOUT: !158 = !{!7, !6}
// CHECK:STDOUT: !159 = !DISubroutineType(types: !158)
// CHECK:STDOUT: !160 = !DILocation(line: 11, column: 3, scope: !154)
// CHECK:STDOUT: !161 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main.55456748a8a2eb70", scope: null, file: !150, line: 6, type: !159, spFlags: DISPFlagDefinition, unit: !151, retainedNodes: !169)
// CHECK:STDOUT: !162 = !DILocalVariable(arg: 1, scope: !161, type: !6)
// CHECK:STDOUT: !167 = !DILocation(line: 7, column: 10, scope: !161)
// CHECK:STDOUT: !168 = !DILocation(line: 7, column: 3, scope: !161)
// CHECK:STDOUT: !169 = !{!162}
// CHECK:STDOUT: !170 = !{!"p1 _ZTS3BoxIiE", !94, i64 0}
// CHECK:STDOUT: !171 = !{!170, !170, i64 0}
// CHECK:STDOUT: !172 = !{!"_ZTS3BoxIiE", !97, i64 0}
// CHECK:STDOUT: !173 = !{!172, !97, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'alias_of_member_type.carbon'
// CHECK:STDOUT: source_filename = "alias_of_member_type.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !176 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %C.Make.call = call i32 @_CMake.C.Main.9eb1010069919743(i32 5), !dbg !179
// CHECK:STDOUT:   ret i32 %C.Make.call, !dbg !180
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CMake.C.Main.9eb1010069919743(i32 %v) #0 !dbg !181 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca i32, align 4, !dbg !186
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !186
// CHECK:STDOUT:   store i32 poison, ptr %b.var, align 4, !dbg !186
// CHECK:STDOUT:   store i32 %v, ptr %b.var, align 4, !dbg !188
// CHECK:STDOUT:   %.501 = load i32, ptr %b.var, align 4, !dbg !190
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5ed3a285c2bdf56f(ptr %b.var), !dbg !186
// CHECK:STDOUT:   ret i32 %.501, !dbg !191
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.5ed3a285c2bdf56f(ptr %t) #0 !dbg !195 {
// CHECK:STDOUT:   ret void, !dbg !200
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!175}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !33 = !{!6, !6}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !72 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !174 = !DIFile(filename: "alias_of_member_type.carbon", directory: "")
// CHECK:STDOUT: !175 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !174, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !176 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !174, line: 19, type: !11, spFlags: DISPFlagDefinition, unit: !175)
// CHECK:STDOUT: !179 = !DILocation(line: 20, column: 10, scope: !176)
// CHECK:STDOUT: !180 = !DILocation(line: 20, column: 3, scope: !176)
// CHECK:STDOUT: !181 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.C.Main.9eb1010069919743", scope: null, file: !174, line: 12, type: !34, spFlags: DISPFlagDefinition, unit: !175, retainedNodes: !194)
// CHECK:STDOUT: !182 = !DILocalVariable(arg: 1, scope: !181, type: !6)
// CHECK:STDOUT: !186 = !DILocation(line: 13, column: 5, scope: !181)
// CHECK:STDOUT: !188 = !DILocation(line: 14, column: 5, scope: !181)
// CHECK:STDOUT: !190 = !DILocation(line: 15, column: 12, scope: !181)
// CHECK:STDOUT: !191 = !DILocation(line: 15, column: 5, scope: !181)
// CHECK:STDOUT: !192 = !{null, !6}
// CHECK:STDOUT: !193 = !DISubroutineType(types: !192)
// CHECK:STDOUT: !194 = !{!182}
// CHECK:STDOUT: !195 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.5ed3a285c2bdf56f", scope: null, file: !72, line: 32, type: !193, spFlags: DISPFlagDefinition, unit: !175, retainedNodes: !201)
// CHECK:STDOUT: !196 = !DILocalVariable(arg: 1, scope: !195, type: !6)
// CHECK:STDOUT: !200 = !DILocation(line: 32, column: 1, scope: !195)
// CHECK:STDOUT: !201 = !{!196}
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
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !204 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %h.var = alloca { [4 x i8] }, align 4, !dbg !207
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %h.var), !dbg !207
// CHECK:STDOUT:   %.loc15_52.1.b = getelementptr inbounds nuw i8, ptr %h.var, i64 0, !dbg !208
// CHECK:STDOUT:   call void @_Z7MakeBoxIiE3BoxIT_ES1_.carbon_thunk._(i32 60, ptr %.loc15_52.1.b), !dbg !209
// CHECK:STDOUT:   %Get.call = call i32 @_CGet.Main.55456748a8a2eb70(ptr %h.var), !dbg !212
// CHECK:STDOUT:   ret i32 %Get.call, !dbg !215
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z7MakeBoxIiE3BoxIT_ES1_.carbon_thunk._(i32 noundef %v, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.addr = alloca i32, align 4
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store i32 %v, ptr %v.addr, align 4, !tbaa !98
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !171
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !171
// CHECK:STDOUT:   %1 = load i32, ptr %v.addr, align 4, !tbaa !98
// CHECK:STDOUT:   %call = invoke i32 @_Z7MakeBoxIiE3BoxIT_ES1_(i32 noundef %1)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %0, i64 0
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
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Main.55456748a8a2eb70(ptr %h) #0 !dbg !216 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_11.1.b = getelementptr inbounds nuw i8, ptr %h, i64 0, !dbg !221
// CHECK:STDOUT:   %.6dc.value = getelementptr inbounds nuw i8, ptr %.loc11_11.1.b, i64 0, !dbg !221
// CHECK:STDOUT:   %.af1 = load i32, ptr %.6dc.value, align 4, !dbg !221
// CHECK:STDOUT:   ret i32 %.af1, !dbg !222
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local i32 @_Z7MakeBoxIiE3BoxIT_ES1_(i32 noundef %v) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %struct.Box.13, align 4
// CHECK:STDOUT:   %v.addr = alloca i32, align 4
// CHECK:STDOUT:   store i32 %v, ptr %v.addr, align 4, !tbaa !98
// CHECK:STDOUT:   %0 = load i32, ptr %v.addr, align 4, !tbaa !98
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %retval, i64 0
// CHECK:STDOUT:   store i32 %0, ptr %value, align 4, !tbaa !173
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %retval, i64 0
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!203}
// CHECK:STDOUT: !llvm.module.flags = !{!101, !102, !103, !104, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!106}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !92 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !93 = !{!"omnipotent char", !92, i64 0}
// CHECK:STDOUT: !94 = !{!"any pointer", !93, i64 0}
// CHECK:STDOUT: !97 = !{!"int", !93, i64 0}
// CHECK:STDOUT: !98 = !{!97, !97, i64 0}
// CHECK:STDOUT: !101 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !102 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !103 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !104 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !105 = !{!"__libc_errno", !97, i64 0}
// CHECK:STDOUT: !106 = !{!105, !97, i64 0}
// CHECK:STDOUT: !170 = !{!"p1 _ZTS3BoxIiE", !94, i64 0}
// CHECK:STDOUT: !171 = !{!170, !170, i64 0}
// CHECK:STDOUT: !172 = !{!"_ZTS3BoxIiE", !97, i64 0}
// CHECK:STDOUT: !173 = !{!172, !97, i64 0}
// CHECK:STDOUT: !202 = !DIFile(filename: "generic_class_field.carbon", directory: "")
// CHECK:STDOUT: !203 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !202, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !204 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !202, line: 14, type: !11, spFlags: DISPFlagDefinition, unit: !203)
// CHECK:STDOUT: !207 = !DILocation(line: 15, column: 3, scope: !204)
// CHECK:STDOUT: !208 = !DILocation(line: 15, column: 24, scope: !204)
// CHECK:STDOUT: !209 = !DILocation(line: 15, column: 30, scope: !204)
// CHECK:STDOUT: !212 = !DILocation(line: 16, column: 10, scope: !204)
// CHECK:STDOUT: !213 = !{!6, !7}
// CHECK:STDOUT: !214 = !DISubroutineType(types: !213)
// CHECK:STDOUT: !215 = !DILocation(line: 16, column: 3, scope: !204)
// CHECK:STDOUT: !216 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Main.55456748a8a2eb70", scope: null, file: !202, line: 10, type: !214, spFlags: DISPFlagDefinition, unit: !203, retainedNodes: !223)
// CHECK:STDOUT: !217 = !DILocalVariable(arg: 1, scope: !216, type: !7)
// CHECK:STDOUT: !221 = !DILocation(line: 11, column: 10, scope: !216)
// CHECK:STDOUT: !222 = !DILocation(line: 11, column: 3, scope: !216)
// CHECK:STDOUT: !223 = !{!217}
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
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !227 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %PlainOf.call = call i32 @_CPlainOf.Main.91c23f20d9f8e694(i64 1), !dbg !230
// CHECK:STDOUT:   %.loc11_23 = load i32, ptr @_Z5PlainIiE, align 4, !dbg !233
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc11_23, %PlainOf.call, !dbg !233
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !234
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CPlainOf.Main.91c23f20d9f8e694(i64 %v) #0 !dbg !235 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.76f = load i32, ptr @_Z5PlainIlE, align 4, !dbg !241
// CHECK:STDOUT:   ret i32 %.76f, !dbg !240
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!225}
// CHECK:STDOUT: !llvm.module.flags = !{!101, !102, !103, !104, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!106}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !92 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !93 = !{!"omnipotent char", !92, i64 0}
// CHECK:STDOUT: !97 = !{!"int", !93, i64 0}
// CHECK:STDOUT: !101 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !102 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !103 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !104 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !105 = !{!"__libc_errno", !97, i64 0}
// CHECK:STDOUT: !106 = !{!105, !97, i64 0}
// CHECK:STDOUT: !224 = !DIFile(filename: "var_template.carbon", directory: "")
// CHECK:STDOUT: !225 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !224, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !226 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !227 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !224, line: 10, type: !11, spFlags: DISPFlagDefinition, unit: !225)
// CHECK:STDOUT: !230 = !DILocation(line: 11, column: 27, scope: !227)
// CHECK:STDOUT: !231 = !{!6, !226}
// CHECK:STDOUT: !232 = !DISubroutineType(types: !231)
// CHECK:STDOUT: !233 = !DILocation(line: 11, column: 10, scope: !227)
// CHECK:STDOUT: !234 = !DILocation(line: 11, column: 3, scope: !227)
// CHECK:STDOUT: !235 = distinct !DISubprogram(name: "PlainOf", linkageName: "_CPlainOf.Main.91c23f20d9f8e694", scope: null, file: !224, line: 6, type: !232, spFlags: DISPFlagDefinition, unit: !225, retainedNodes: !242)
// CHECK:STDOUT: !236 = !DILocalVariable(arg: 1, scope: !235, type: !226)
// CHECK:STDOUT: !240 = !DILocation(line: 7, column: 3, scope: !235)
// CHECK:STDOUT: !241 = !DILocation(line: 7, column: 10, scope: !235)
// CHECK:STDOUT: !242 = !{!236}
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
// CHECK:STDOUT: @Point.val.loc14_26.1 = internal constant { i32 } { i32 6 }
// CHECK:STDOUT: @.str = private unnamed_addr constant [69 x i8] c"carbon: C++ exception escaped into Carbon through `Id`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Point.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !245 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_44.1.x = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !250
// CHECK:STDOUT:   %.loc9_44.2 = load i32, ptr %.loc9_44.1.x, align 4, !dbg !250
// CHECK:STDOUT:   %.loc9_46.2.x = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !251
// CHECK:STDOUT:   store i32 %.loc9_44.2, ptr %.loc9_46.2.x, align 4, !dbg !251
// CHECK:STDOUT:   ret void, !dbg !252
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !254 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_24.3.temp = alloca { i32 }, align 4, !dbg !257
// CHECK:STDOUT:   %.loc14_34.1.temp = alloca { i32 }, align 4, !dbg !258
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc14_24.3.temp), !dbg !257
// CHECK:STDOUT:   %.loc14_24.4.x = getelementptr inbounds nuw i8, ptr %.loc14_24.3.temp, i64 0, !dbg !257
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc14_34.1.temp), !dbg !258
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc14_24.3.temp, ptr align 4 @Point.val.loc14_26.1, i64 4, i1 false), !dbg !257
// CHECK:STDOUT:   call void @_Z2IdIN6Carbon4Main5PointEET_S3_.carbon_thunk._(ptr @Point.val.loc14_26.1, ptr %.loc14_34.1.temp), !dbg !258
// CHECK:STDOUT:   %.loc14_35.1.x = getelementptr inbounds nuw i8, ptr %.loc14_34.1.temp, i64 0, !dbg !258
// CHECK:STDOUT:   %.loc14_35.2 = load i32, ptr %.loc14_35.1.x, align 4, !dbg !258
// CHECK:STDOUT:   ret i32 %.loc14_35.2, !dbg !259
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
// CHECK:STDOUT:   store ptr %x, ptr %x.addr, align 8, !tbaa !261
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !261
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !261
// CHECK:STDOUT:   %1 = load ptr, ptr %x.addr, align 8, !tbaa !261
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %agg.tmp, ptr align 4 %1, i64 4, i1 false), !tbaa.struct !263
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %agg.tmp, i64 0
// CHECK:STDOUT:   %2 = load i32, ptr %coerce.dive, align 4
// CHECK:STDOUT:   %call = invoke i32 @_Z2IdIN6Carbon4Main5PointEET_S3_(i32 %2)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   %coerce.dive1 = getelementptr inbounds nuw i8, ptr %0, i64 0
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
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local i32 @_Z2IdIN6Carbon4Main5PointEET_S3_(i32 %x.coerce) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %"class.Carbon::Main::Point.18", align 4
// CHECK:STDOUT:   %x = alloca %"class.Carbon::Main::Point.18", align 4
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %x, i64 0
// CHECK:STDOUT:   store i32 %x.coerce, ptr %coerce.dive, align 4
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %retval, ptr align 4 %x, i64 4, i1 false), !tbaa.struct !263
// CHECK:STDOUT:   %coerce.dive1 = getelementptr inbounds nuw i8, ptr %retval, i64 0
// CHECK:STDOUT:   %0 = load i32, ptr %coerce.dive1, align 4
// CHECK:STDOUT:   ret i32 %0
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
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 0, 2, 1 }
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!244}
// CHECK:STDOUT: !llvm.module.flags = !{!101, !102, !103, !104, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!106}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !92 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !93 = !{!"omnipotent char", !92, i64 0}
// CHECK:STDOUT: !94 = !{!"any pointer", !93, i64 0}
// CHECK:STDOUT: !97 = !{!"int", !93, i64 0}
// CHECK:STDOUT: !98 = !{!97, !97, i64 0}
// CHECK:STDOUT: !101 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !102 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !103 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !104 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !105 = !{!"__libc_errno", !97, i64 0}
// CHECK:STDOUT: !106 = !{!105, !97, i64 0}
// CHECK:STDOUT: !243 = !DIFile(filename: "exported_class_argument.carbon", directory: "")
// CHECK:STDOUT: !244 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !243, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !245 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Point.Main:Copy.Core", scope: null, file: !243, line: 9, type: !9, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !253)
// CHECK:STDOUT: !246 = !DILocalVariable(arg: 1, scope: !245, type: !7)
// CHECK:STDOUT: !250 = !DILocation(line: 9, column: 40, scope: !245)
// CHECK:STDOUT: !251 = !DILocation(line: 9, column: 34, scope: !245)
// CHECK:STDOUT: !252 = !DILocation(line: 9, column: 27, scope: !245)
// CHECK:STDOUT: !253 = !{!246}
// CHECK:STDOUT: !254 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !243, line: 13, type: !11, spFlags: DISPFlagDefinition, unit: !244)
// CHECK:STDOUT: !257 = !DILocation(line: 14, column: 17, scope: !254)
// CHECK:STDOUT: !258 = !DILocation(line: 14, column: 10, scope: !254)
// CHECK:STDOUT: !259 = !DILocation(line: 14, column: 3, scope: !254)
// CHECK:STDOUT: !260 = !{!"p1 _ZTSN6Carbon4Main5PointE", !94, i64 0}
// CHECK:STDOUT: !261 = !{!260, !260, i64 0}
// CHECK:STDOUT: !263 = !{i64 0, i64 4, !98}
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
// CHECK:STDOUT: define void @_CDiscardConcrete.Main(i32 %v) #0 !dbg !268 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_17.1.temp = alloca [4 x i8], align 4, !dbg !272
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc14_17.1.temp), !dbg !272
// CHECK:STDOUT:   call void @_Z8MakeLoudIiE4LoudIT_ES1_.carbon_thunk._(i32 %v, ptr %.loc14_17.1.temp), !dbg !272
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.437b6fc96f8f86a9(ptr %.loc14_17.1.temp), !dbg !272
// CHECK:STDOUT:   ret void, !dbg !273
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z8MakeLoudIiE4LoudIT_ES1_.carbon_thunk._(i32 noundef %v, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.addr = alloca i32, align 4
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store i32 %v, ptr %v.addr, align 4, !tbaa !98
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !100
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !100
// CHECK:STDOUT:   %1 = load i32, ptr %v.addr, align 4, !tbaa !98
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !100
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %0 = load i32, ptr @destroyed, align 4, !tbaa !98
// CHECK:STDOUT:   %inc = add nsw i32 %0, 1
// CHECK:STDOUT:   store i32 %inc, ptr @destroyed, align 4, !tbaa !98
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main() #0 !dbg !275 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDiscardDeferred.Main.55456748a8a2eb70(i32 1), !dbg !276
// CHECK:STDOUT:   call void @_CDiscardConcrete.Main(i32 2), !dbg !277
// CHECK:STDOUT:   ret void, !dbg !278
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.437b6fc96f8f86a9(ptr %t) #0 !dbg !279 {
// CHECK:STDOUT:   call void @_ZN4LoudIiED2Ev(ptr %t), !dbg !283
// CHECK:STDOUT:   ret void, !dbg !284
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDiscardDeferred.Main.55456748a8a2eb70(i32 %v) #0 !dbg !286 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.bc2.temp = alloca [4 x i8], align 4, !dbg !290
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.bc2.temp), !dbg !290
// CHECK:STDOUT:   call void @_Z8MakeLoudIiE4LoudIT_ES1_.carbon_thunk._(i32 %v, ptr %.bc2.temp), !dbg !290
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.437b6fc96f8f86a9(ptr %.bc2.temp), !dbg !290
// CHECK:STDOUT:   ret void, !dbg !291
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_Z8MakeLoudIiE4LoudIT_ES1_(ptr dead_on_unwind noalias writable sret(%struct.Loud.21) align 4 %agg.result, i32 noundef %v) #2 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %result.ptr = alloca ptr, align 8
// CHECK:STDOUT:   %v.addr = alloca i32, align 4
// CHECK:STDOUT:   store ptr %agg.result, ptr %result.ptr, align 8
// CHECK:STDOUT:   store i32 %v, ptr %v.addr, align 4, !tbaa !98
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %agg.result, i64 0
// CHECK:STDOUT:   %0 = load i32, ptr %v.addr, align 4, !tbaa !98
// CHECK:STDOUT:   store i32 %0, ptr %value, align 4, !tbaa !294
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!265}
// CHECK:STDOUT: !llvm.module.flags = !{!101, !102, !103, !104, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!106}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !12 = !{null, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !72 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !92 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !93 = !{!"omnipotent char", !92, i64 0}
// CHECK:STDOUT: !94 = !{!"any pointer", !93, i64 0}
// CHECK:STDOUT: !97 = !{!"int", !93, i64 0}
// CHECK:STDOUT: !98 = !{!97, !97, i64 0}
// CHECK:STDOUT: !99 = !{!"p1 _ZTS4LoudIiE", !94, i64 0}
// CHECK:STDOUT: !100 = !{!99, !99, i64 0}
// CHECK:STDOUT: !101 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !102 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !103 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !104 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !105 = !{!"__libc_errno", !97, i64 0}
// CHECK:STDOUT: !106 = !{!105, !97, i64 0}
// CHECK:STDOUT: !192 = !{null, !6}
// CHECK:STDOUT: !193 = !DISubroutineType(types: !192)
// CHECK:STDOUT: !264 = !DIFile(filename: "todo_discarded_temporary_not_destroyed.carbon", directory: "")
// CHECK:STDOUT: !265 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !264, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !266 = !{null}
// CHECK:STDOUT: !267 = !DISubroutineType(types: !266)
// CHECK:STDOUT: !268 = distinct !DISubprogram(name: "DiscardConcrete", linkageName: "_CDiscardConcrete.Main", scope: null, file: !264, line: 13, type: !193, spFlags: DISPFlagDefinition, unit: !265, retainedNodes: !274)
// CHECK:STDOUT: !269 = !DILocalVariable(arg: 1, scope: !268, type: !6)
// CHECK:STDOUT: !272 = !DILocation(line: 14, column: 3, scope: !268)
// CHECK:STDOUT: !273 = !DILocation(line: 13, column: 1, scope: !268)
// CHECK:STDOUT: !274 = !{!269}
// CHECK:STDOUT: !275 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !264, line: 17, type: !267, spFlags: DISPFlagDefinition, unit: !265)
// CHECK:STDOUT: !276 = !DILocation(line: 18, column: 3, scope: !275)
// CHECK:STDOUT: !277 = !DILocation(line: 19, column: 3, scope: !275)
// CHECK:STDOUT: !278 = !DILocation(line: 17, column: 1, scope: !275)
// CHECK:STDOUT: !279 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.437b6fc96f8f86a9", scope: null, file: !72, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !265, retainedNodes: !285)
// CHECK:STDOUT: !280 = !DILocalVariable(arg: 1, scope: !279, type: !7)
// CHECK:STDOUT: !283 = !DILocation(line: 34, column: 5, scope: !279)
// CHECK:STDOUT: !284 = !DILocation(line: 32, column: 1, scope: !279)
// CHECK:STDOUT: !285 = !{!280}
// CHECK:STDOUT: !286 = distinct !DISubprogram(name: "DiscardDeferred", linkageName: "_CDiscardDeferred.Main.55456748a8a2eb70", scope: null, file: !264, line: 9, type: !193, spFlags: DISPFlagDefinition, unit: !265, retainedNodes: !292)
// CHECK:STDOUT: !287 = !DILocalVariable(arg: 1, scope: !286, type: !6)
// CHECK:STDOUT: !290 = !DILocation(line: 10, column: 3, scope: !286)
// CHECK:STDOUT: !291 = !DILocation(line: 9, column: 1, scope: !286)
// CHECK:STDOUT: !292 = !{!287}
// CHECK:STDOUT: !293 = !{!"_ZTS4LoudIiE", !97, i64 0}
// CHECK:STDOUT: !294 = !{!293, !97, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'store_generic_call_result.carbon'
// CHECK:STDOUT: source_filename = "store_generic_call_result.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @IntBox.val = internal constant { i32 } { i32 4 }
// CHECK:STDOUT: @IntBox.val.loc36_48.1 = internal constant { i32 } { i32 4 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CFirst.IntBox.Main:Container.Main"(ptr %self) #0 !dbg !297 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_40.1.x = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !302
// CHECK:STDOUT:   %.loc16_40.2 = load i32, ptr %.loc16_40.1.x, align 4, !dbg !302
// CHECK:STDOUT:   ret i32 %.loc16_40.2, !dbg !303
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !305 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc36_46.3.temp = alloca { i32 }, align 4, !dbg !309
// CHECK:STDOUT:   %StoreT.call = call i32 @_CStoreT.Main.c1e78edb0fdb70ce(i32 9), !dbg !308
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc36_46.3.temp), !dbg !309
// CHECK:STDOUT:   %.loc36_46.4.x = getelementptr inbounds nuw i8, ptr %.loc36_46.3.temp, i64 0, !dbg !309
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc36_46.3.temp, ptr align 4 @IntBox.val.loc36_48.1, i64 4, i1 false), !dbg !309
// CHECK:STDOUT:   %StoreElem.call = call i32 @_CStoreElem.Main.6ad2f210934fe209(ptr @IntBox.val.loc36_48.1), !dbg !310
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %StoreT.call, %StoreElem.call, !dbg !308
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !311
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN3BoxIiEC1Ev.carbon_thunk.(ptr noundef %return) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !171
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !171
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_COp:thunk:Default.652492629afea138.Core:Box.Cpp"(ptr sret([4 x i8]) %return) #2 !dbg !312 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_ZN3BoxIiEC1Ev.carbon_thunk.(ptr %return), !dbg !313
// CHECK:STDOUT:   ret void, !dbg !313
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CStoreT.Main.c1e78edb0fdb70ce(i32 %x) #0 !dbg !314 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca [4 x i8], align 4, !dbg !319
// CHECK:STDOUT:   %.00c6d7.1.temp = alloca i32, align 4, !dbg !323
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !319
// CHECK:STDOUT:   call void @"_COp.0d029b32d1a7990d:DefaultOrUnformed.Core.c2e716885c86304d"(ptr %b.var), !dbg !319
// CHECK:STDOUT:   %.6ac3fe.2.value = getelementptr inbounds nuw i8, ptr %b.var, i64 0, !dbg !321
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.00c6d7.1.temp), !dbg !323
// CHECK:STDOUT:   %Mk.call = call i32 @_CMk.Main.c1e78edb0fdb70ce(i32 %x), !dbg !323
// CHECK:STDOUT:   store i32 %Mk.call, ptr %.6ac3fe.2.value, align 4, !dbg !321
// CHECK:STDOUT:   %.6ac3fe.1.value = getelementptr inbounds nuw i8, ptr %b.var, i64 0, !dbg !324
// CHECK:STDOUT:   %.3a9 = load i32, ptr %.6ac3fe.1.value, align 4, !dbg !324
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e9ffcef5bbc4f7ff(ptr %b.var), !dbg !319
// CHECK:STDOUT:   ret i32 %.3a9, !dbg !325
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CStoreElem.Main.6ad2f210934fe209(ptr %c) #0 !dbg !327 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca [4 x i8], align 4, !dbg !332
// CHECK:STDOUT:   %.00c6d7.2.temp = alloca i32, align 4, !dbg !335
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !332
// CHECK:STDOUT:   call void @"_COp.0d029b32d1a7990d:DefaultOrUnformed.Core.c2e716885c86304d"(ptr %b.var), !dbg !332
// CHECK:STDOUT:   %.39430b.2.value = getelementptr inbounds nuw i8, ptr %b.var, i64 0, !dbg !334
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.00c6d7.2.temp), !dbg !335
// CHECK:STDOUT:   %Container.WithSelf.First.call = call i32 @"_CFirst.IntBox.Main:Container.Main"(ptr %c), !dbg !335
// CHECK:STDOUT:   store i32 %Container.WithSelf.First.call, ptr %.39430b.2.value, align 4, !dbg !334
// CHECK:STDOUT:   %.39430b.1.value = getelementptr inbounds nuw i8, ptr %b.var, i64 0, !dbg !336
// CHECK:STDOUT:   %.27f = load i32, ptr %.39430b.1.value, align 4, !dbg !336
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e9ffcef5bbc4f7ff(ptr %b.var), !dbg !332
// CHECK:STDOUT:   ret i32 %.27f, !dbg !337
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.0d029b32d1a7990d:DefaultOrUnformed.Core.c2e716885c86304d"(ptr sret([4 x i8]) %return) #0 !dbg !339 {
// CHECK:STDOUT:   call void @"_COp:thunk:Default.652492629afea138.Core:Box.Cpp"(ptr %return), !dbg !342
// CHECK:STDOUT:   ret void, !dbg !343
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CMk.Main.c1e78edb0fdb70ce(i32 %x) #0 !dbg !344 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 %x, !dbg !350
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.e9ffcef5bbc4f7ff(ptr %t) #0 !dbg !352 {
// CHECK:STDOUT:   ret void, !dbg !357
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 4, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @"_COp.0d029b32d1a7990d:DefaultOrUnformed.Core.c2e716885c86304d", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.e9ffcef5bbc4f7ff, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!296}
// CHECK:STDOUT: !llvm.module.flags = !{!101, !102, !103, !104, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!106}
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
// CHECK:STDOUT: !37 = !DIFile(filename: "./templates.h", directory: "")
// CHECK:STDOUT: !66 = !DIFile(filename: "{{.*}}/prelude/default.carbon", directory: "")
// CHECK:STDOUT: !72 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !92 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !93 = !{!"omnipotent char", !92, i64 0}
// CHECK:STDOUT: !94 = !{!"any pointer", !93, i64 0}
// CHECK:STDOUT: !97 = !{!"int", !93, i64 0}
// CHECK:STDOUT: !101 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !102 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !103 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !104 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !105 = !{!"__libc_errno", !97, i64 0}
// CHECK:STDOUT: !106 = !{!105, !97, i64 0}
// CHECK:STDOUT: !170 = !{!"p1 _ZTS3BoxIiE", !94, i64 0}
// CHECK:STDOUT: !171 = !{!170, !170, i64 0}
// CHECK:STDOUT: !213 = !{!6, !7}
// CHECK:STDOUT: !214 = !DISubroutineType(types: !213)
// CHECK:STDOUT: !295 = !DIFile(filename: "store_generic_call_result.carbon", directory: "")
// CHECK:STDOUT: !296 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !295, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !297 = distinct !DISubprogram(name: "First", linkageName: "_CFirst.IntBox.Main:Container.Main", scope: null, file: !295, line: 16, type: !214, spFlags: DISPFlagDefinition, unit: !296, retainedNodes: !304)
// CHECK:STDOUT: !298 = !DILocalVariable(arg: 1, scope: !297, type: !7)
// CHECK:STDOUT: !302 = !DILocation(line: 16, column: 36, scope: !297)
// CHECK:STDOUT: !303 = !DILocation(line: 16, column: 29, scope: !297)
// CHECK:STDOUT: !304 = !{!298}
// CHECK:STDOUT: !305 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !295, line: 35, type: !11, spFlags: DISPFlagDefinition, unit: !296)
// CHECK:STDOUT: !308 = !DILocation(line: 36, column: 10, scope: !305)
// CHECK:STDOUT: !309 = !DILocation(line: 36, column: 39, scope: !305)
// CHECK:STDOUT: !310 = !DILocation(line: 36, column: 29, scope: !305)
// CHECK:STDOUT: !311 = !DILocation(line: 36, column: 3, scope: !305)
// CHECK:STDOUT: !312 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:Default.652492629afea138.Core:Box.Cpp", scope: null, file: !37, line: 7, type: !15, spFlags: DISPFlagDefinition, unit: !296)
// CHECK:STDOUT: !313 = !DILocation(line: 7, column: 29, scope: !312)
// CHECK:STDOUT: !314 = distinct !DISubprogram(name: "StoreT", linkageName: "_CStoreT.Main.c1e78edb0fdb70ce", scope: null, file: !295, line: 23, type: !34, spFlags: DISPFlagDefinition, unit: !296, retainedNodes: !326)
// CHECK:STDOUT: !315 = !DILocalVariable(arg: 1, scope: !314, type: !6)
// CHECK:STDOUT: !319 = !DILocation(line: 24, column: 3, scope: !314)
// CHECK:STDOUT: !321 = !DILocation(line: 25, column: 3, scope: !314)
// CHECK:STDOUT: !323 = !DILocation(line: 25, column: 13, scope: !314)
// CHECK:STDOUT: !324 = !DILocation(line: 26, column: 10, scope: !314)
// CHECK:STDOUT: !325 = !DILocation(line: 26, column: 3, scope: !314)
// CHECK:STDOUT: !326 = !{!315}
// CHECK:STDOUT: !327 = distinct !DISubprogram(name: "StoreElem", linkageName: "_CStoreElem.Main.6ad2f210934fe209", scope: null, file: !295, line: 29, type: !214, spFlags: DISPFlagDefinition, unit: !296, retainedNodes: !338)
// CHECK:STDOUT: !328 = !DILocalVariable(arg: 1, scope: !327, type: !7)
// CHECK:STDOUT: !332 = !DILocation(line: 30, column: 3, scope: !327)
// CHECK:STDOUT: !334 = !DILocation(line: 31, column: 3, scope: !327)
// CHECK:STDOUT: !335 = !DILocation(line: 31, column: 13, scope: !327)
// CHECK:STDOUT: !336 = !DILocation(line: 32, column: 10, scope: !327)
// CHECK:STDOUT: !337 = !DILocation(line: 32, column: 3, scope: !327)
// CHECK:STDOUT: !338 = !{!328}
// CHECK:STDOUT: !339 = distinct !DISubprogram(name: "Op", linkageName: "_COp.0d029b32d1a7990d:DefaultOrUnformed.Core.c2e716885c86304d", scope: null, file: !66, line: 45, type: !15, spFlags: DISPFlagDefinition, unit: !296)
// CHECK:STDOUT: !342 = !DILocation(line: 46, column: 12, scope: !339)
// CHECK:STDOUT: !343 = !DILocation(line: 46, column: 5, scope: !339)
// CHECK:STDOUT: !344 = distinct !DISubprogram(name: "Mk", linkageName: "_CMk.Main.c1e78edb0fdb70ce", scope: null, file: !295, line: 6, type: !34, spFlags: DISPFlagDefinition, unit: !296, retainedNodes: !351)
// CHECK:STDOUT: !345 = !DILocalVariable(arg: 1, scope: !344, type: !6)
// CHECK:STDOUT: !350 = !DILocation(line: 6, column: 34, scope: !344)
// CHECK:STDOUT: !351 = !{!345}
// CHECK:STDOUT: !352 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.e9ffcef5bbc4f7ff", scope: null, file: !72, line: 32, type: !13, spFlags: DISPFlagDefinition, unit: !296, retainedNodes: !358)
// CHECK:STDOUT: !353 = !DILocalVariable(arg: 1, scope: !352, type: !7)
// CHECK:STDOUT: !357 = !DILocation(line: 32, column: 1, scope: !352)
// CHECK:STDOUT: !358 = !{!353}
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
// CHECK:STDOUT: define i32 @_CTake.Main(i32 %n) #0 !dbg !361 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 %n, !dbg !367
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !369 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Take.call = call i32 @_CTake.Main(i32 2), !dbg !374
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %Take.call, 8, !dbg !374
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !376
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!360}
// CHECK:STDOUT: !llvm.module.flags = !{!101, !102, !103, !104, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!106}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !10 = !{!6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !33 = !{!6, !6}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !92 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !93 = !{!"omnipotent char", !92, i64 0}
// CHECK:STDOUT: !97 = !{!"int", !93, i64 0}
// CHECK:STDOUT: !101 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !102 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !103 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !104 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !105 = !{!"__libc_errno", !97, i64 0}
// CHECK:STDOUT: !106 = !{!105, !97, i64 0}
// CHECK:STDOUT: !359 = !DIFile(filename: "nested_alias_through_specific.carbon", directory: "")
// CHECK:STDOUT: !360 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !359, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !361 = distinct !DISubprogram(name: "Take", linkageName: "_CTake.Main", scope: null, file: !359, line: 28, type: !34, spFlags: DISPFlagDefinition, unit: !360, retainedNodes: !368)
// CHECK:STDOUT: !362 = !DILocalVariable(arg: 1, scope: !361, type: !6)
// CHECK:STDOUT: !367 = !DILocation(line: 28, column: 26, scope: !361)
// CHECK:STDOUT: !368 = !{!362}
// CHECK:STDOUT: !369 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !359, line: 30, type: !11, spFlags: DISPFlagDefinition, unit: !360)
// CHECK:STDOUT: !374 = !DILocation(line: 32, column: 10, scope: !369)
// CHECK:STDOUT: !376 = !DILocation(line: 32, column: 3, scope: !369)
// CHECK:STDOUT:
