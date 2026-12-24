// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/assign.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/assign.carbon

// --- non_dependent_initializer_two_specifics.carbon
library "[[@TEST_NAME]]";

class Copyable {
  var n: i32;
  fn Make() -> Self { return {.n = 7}; }
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n}; }
  }
}

class HolderA { var c: Copyable; var pad: i32; }
class HolderB { var pad: i32; var c: Copyable; }

fn SetC[template T: type](ref t: T) {
  t.c = Copyable.Make();
}

fn Use(ref a: HolderA, ref b: HolderB) {
  SetC(ref a);
  SetC(ref b);
}

// --- member_of_class_template.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  C(C&&);
  auto operator=(const C&) -> C&;
  auto operator=(C&&) -> C&;
  ~C();
  static auto Make() -> C;
};
''';

class Copyable {
  var n: i32;
  fn Make() -> Self { return {.n = 1}; }
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n}; }
  }
}

class Box(template T: type) {
  var x: T;
  fn SetFrom(ref self, v: T) { self.x = v; }
  fn SetMade(ref self) { self.x = T.Make(); }
}

fn UseTemplate(ref bc: Box(Cpp.C), c: Cpp.C,
               ref bk: Box(Copyable), k: Copyable) {
  bc.SetFrom(c);
  bc.SetMade();
  bk.SetFrom(k);
  bk.SetMade();
}

fn UseConcrete(ref bc: Box(Cpp.C), c: Cpp.C,
               ref bk: Box(Copyable), k: Copyable) {
  bc.x = c;
  bc.x = Cpp.C.Make();
  bk.x = k;
  bk.x = Copyable.Make();
}

// --- nested_template.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  auto operator=(const C&) -> C&;
  ~C();
};
''';

fn Inner[template U: type](ref d: U, s: U) { d = s; }

fn Outer[template T: type](ref d: T, s: T) { Inner(ref d, s); }

fn Use(ref a: Cpp.C, b: Cpp.C) { Outer(ref a, b); }

// --- by_value_operator_converted_temporary.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Part {
  int n;
  static auto Make() -> Part;
};
struct V {
  V(Part);
  V(const V&);
  V(V&&);
  auto operator=(V) -> V&;
  ~V();
};
''';

class HolderA { var v: Cpp.V; var pad: i32; }
class HolderB { var pad: i32; var v: Cpp.V; }

fn SetV[template T: type](ref t: T) {
  t.v = Cpp.Part.Make();
}

fn UseTemplate(ref a: HolderA, ref b: HolderB) {
  SetV(ref a);
  SetV(ref b);
}

fn UseConcrete(ref a: HolderA) {
  a.v = Cpp.Part.Make();
}

// --- struct_literal_to_var_parameter.carbon
library "[[@TEST_NAME]]";

class K {
  var n: i32;
  fn Make(n: i32) -> Self { return {.n = n}; }
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n}; }
  }
}

class W {
  var n: i32;
  impl as Core.AssignWith({.a: K, .b: K}) {
    fn Op(ref self, var other: {.a: K, .b: K}) { self.n = other.b.n; }
  }
}

class HolderA { var w: W; var k: K; }
class HolderB { var k: K; var w: W; }

fn SetW[template T: type](ref t: T) {
  t.w = {.a = K.Make(1), .b = K.Make(2)};
}

fn SetWDependent[template T: type](ref t: T) {
  t.w = {.a = K.Make(3), .b = t.k};
}

fn UseTemplate(ref a: HolderA, ref b: HolderB) {
  SetW(ref a);
  SetW(ref b);
  SetWDependent(ref a);
}

fn UseConcrete(ref a: HolderA) {
  a.w = {.a = K.Make(1), .b = K.Make(2)};
  a.w = {.a = K.Make(3), .b = a.k};
}


// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'non_dependent_initializer_two_specifics.carbon'
// CHECK:STDOUT: source_filename = "non_dependent_initializer_two_specifics.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Copyable.val.loc5_38 = internal constant { i32 } { i32 7 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Copyable.Main(ptr sret({ i32 }) %return) #0 !dbg !14 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_37.3.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !17
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Copyable.val.loc5_38, i64 4, i1 false), !dbg !18
// CHECK:STDOUT:   ret void, !dbg !18
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Copyable.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !19 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_44.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !24
// CHECK:STDOUT:   %.loc7_44.2 = load i32, ptr %.loc7_44.1.n, align 4, !dbg !24
// CHECK:STDOUT:   %.loc7_46.2.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !25
// CHECK:STDOUT:   store i32 %.loc7_44.2, ptr %.loc7_46.2.n, align 4, !dbg !25
// CHECK:STDOUT:   ret void, !dbg !26
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr %a, ptr %b) #0 !dbg !28 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSetC.Main.6f0b895dd1f20200(ptr %a), !dbg !35
// CHECK:STDOUT:   call void @_CSetC.Main.cf2752d6293d1864(ptr %b), !dbg !40
// CHECK:STDOUT:   ret void, !dbg !41
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSetC.Main.6f0b895dd1f20200(ptr %t) #0 !dbg !43 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.052.assign.temp = alloca { i32 }, align 4, !dbg !46
// CHECK:STDOUT:   %.f7d8.c = getelementptr inbounds nuw i8, ptr %t, i64 0, !dbg !46
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.052.assign.temp), !dbg !46
// CHECK:STDOUT:   call void @_CMake.Copyable.Main(ptr %.052.assign.temp), !dbg !47
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.f7d8.c, ptr align 4 %.052.assign.temp, i64 4, i1 false), !dbg !46
// CHECK:STDOUT:   ret void, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSetC.Main.cf2752d6293d1864(ptr %t) #0 !dbg !50 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.a86.assign.temp = alloca { i32 }, align 4, !dbg !53
// CHECK:STDOUT:   %.40b.c = getelementptr inbounds nuw i8, ptr %t, i64 4, !dbg !53
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.a86.assign.temp), !dbg !53
// CHECK:STDOUT:   call void @_CMake.Copyable.Main(ptr %.a86.assign.temp), !dbg !54
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.40b.c, ptr align 4 %.a86.assign.temp, i64 4, i1 false), !dbg !53
// CHECK:STDOUT:   ret void, !dbg !55
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "non_dependent_initializer_two_specifics.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!7, !7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !7, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Copyable.Main", scope: null, file: !4, line: 5, type: !9, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !17 = !DILocation(line: 5, column: 30, scope: !14)
// CHECK:STDOUT: !18 = !DILocation(line: 5, column: 23, scope: !14)
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Copyable.Main:Copy.Core", scope: null, file: !4, line: 7, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !27)
// CHECK:STDOUT: !20 = !DILocalVariable(arg: 1, scope: !19, type: !7)
// CHECK:STDOUT: !24 = !DILocation(line: 7, column: 40, scope: !19)
// CHECK:STDOUT: !25 = !DILocation(line: 7, column: 34, scope: !19)
// CHECK:STDOUT: !26 = !DILocation(line: 7, column: 27, scope: !19)
// CHECK:STDOUT: !27 = !{!20}
// CHECK:STDOUT: !28 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !4, line: 18, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !42)
// CHECK:STDOUT: !29 = !DILocalVariable(arg: 1, scope: !28, type: !7)
// CHECK:STDOUT: !30 = !DILocalVariable(arg: 2, scope: !28, type: !7)
// CHECK:STDOUT: !35 = !DILocation(line: 19, column: 3, scope: !28)
// CHECK:STDOUT: !36 = !{null, !7}
// CHECK:STDOUT: !37 = !DISubroutineType(types: !36)
// CHECK:STDOUT: !40 = !DILocation(line: 20, column: 3, scope: !28)
// CHECK:STDOUT: !41 = !DILocation(line: 18, column: 1, scope: !28)
// CHECK:STDOUT: !42 = !{!29, !30}
// CHECK:STDOUT: !43 = distinct !DISubprogram(name: "SetC", linkageName: "_CSetC.Main.6f0b895dd1f20200", scope: null, file: !4, line: 14, type: !37, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !49)
// CHECK:STDOUT: !44 = !DILocalVariable(arg: 1, scope: !43, type: !7)
// CHECK:STDOUT: !46 = !DILocation(line: 15, column: 3, scope: !43)
// CHECK:STDOUT: !47 = !DILocation(line: 15, column: 9, scope: !43)
// CHECK:STDOUT: !48 = !DILocation(line: 14, column: 1, scope: !43)
// CHECK:STDOUT: !49 = !{!44}
// CHECK:STDOUT: !50 = distinct !DISubprogram(name: "SetC", linkageName: "_CSetC.Main.cf2752d6293d1864", scope: null, file: !4, line: 14, type: !37, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !56)
// CHECK:STDOUT: !51 = !DILocalVariable(arg: 1, scope: !50, type: !7)
// CHECK:STDOUT: !53 = !DILocation(line: 15, column: 3, scope: !50)
// CHECK:STDOUT: !54 = !DILocation(line: 15, column: 9, scope: !50)
// CHECK:STDOUT: !55 = !DILocation(line: 14, column: 1, scope: !50)
// CHECK:STDOUT: !56 = !{!51}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'member_of_class_template.carbon'
// CHECK:STDOUT: source_filename = "member_of_class_template.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.C = type { i8 }
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @Copyable.val.loc16_38 = internal constant { i32 } { i32 1 }
// CHECK:STDOUT: @.str = private unnamed_addr constant [79 x i8] c"carbon: C++ exception escaped into Carbon through `C::operator=`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.1 = private unnamed_addr constant [74 x i8] c"carbon: C++ exception escaped into Carbon through `C::Make`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Copyable.Main(ptr sret({ i32 }) %return) #0 !dbg !63 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_37.3.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !66
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Copyable.val.loc16_38, i64 4, i1 false), !dbg !67
// CHECK:STDOUT:   ret void, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Copyable.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !68 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc18_44.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !73
// CHECK:STDOUT:   %.loc18_44.2 = load i32, ptr %.loc18_44.1.n, align 4, !dbg !73
// CHECK:STDOUT:   %.loc18_46.2.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !74
// CHECK:STDOUT:   store i32 %.loc18_44.2, ptr %.loc18_46.2.n, align 4, !dbg !74
// CHECK:STDOUT:   ret void, !dbg !75
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUseTemplate.Main(ptr %bc, ptr %c, ptr %bk, ptr %k) #0 !dbg !77 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSetFrom.Box.Main.fc8b3e0dc71c345e(ptr %bc, ptr %c), !dbg !86
// CHECK:STDOUT:   call void @_CSetMade.Box.Main.fc8b3e0dc71c345e(ptr %bc), !dbg !88
// CHECK:STDOUT:   call void @_CSetFrom.Box.Main.26f756392bb63f25(ptr %bk, ptr %k), !dbg !89
// CHECK:STDOUT:   call void @_CSetMade.Box.Main.26f756392bb63f25(ptr %bk), !dbg !91
// CHECK:STDOUT:   ret void, !dbg !92
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUseConcrete.Main(ptr %bc, ptr %c, ptr %bk, ptr %k) #0 !dbg !94 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %_.var = alloca [1 x i8], align 1, !dbg !106
// CHECK:STDOUT:   %.loc40_8.assign.temp = alloca { i32 }, align 4, !dbg !108
// CHECK:STDOUT:   %.loc41_8.assign.temp = alloca { i32 }, align 4, !dbg !110
// CHECK:STDOUT:   %.loc38_5.x = getelementptr inbounds nuw i8, ptr %bc, i64 0, !dbg !103
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call.loc38 = call ptr @_ZN1CaSERKS_.carbon_thunk.r_(ptr %.loc38_5.x, ptr %c), !dbg !103
// CHECK:STDOUT:   %.loc39_5.x = getelementptr inbounds nuw i8, ptr %bc, i64 0, !dbg !105
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var), !dbg !106
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %_.var), !dbg !107
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call.loc39 = call ptr @_ZN1CaSEOS_.carbon_thunk.rv(ptr %.loc39_5.x, ptr %_.var), !dbg !105
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bce8a5c8b034fb0b(ptr %_.var), !dbg !106
// CHECK:STDOUT:   %.loc40_5.x = getelementptr inbounds nuw i8, ptr %bk, i64 0, !dbg !108
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc40_8.assign.temp), !dbg !108
// CHECK:STDOUT:   call void @"_COp.Copyable.Main:Copy.Core"(ptr %.loc40_8.assign.temp, ptr %k), !dbg !109
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc40_5.x, ptr align 4 %.loc40_8.assign.temp, i64 4, i1 false), !dbg !108
// CHECK:STDOUT:   %.loc41_5.x = getelementptr inbounds nuw i8, ptr %bk, i64 0, !dbg !110
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc41_8.assign.temp), !dbg !110
// CHECK:STDOUT:   call void @_CMake.Copyable.Main(ptr %.loc41_8.assign.temp), !dbg !111
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc41_5.x, ptr align 4 %.loc41_8.assign.temp, i64 4, i1 false), !dbg !110
// CHECK:STDOUT:   ret void, !dbg !112
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef nonnull align 1 dereferenceable(1) ptr @_ZN1CaSERKS_.carbon_thunk.r_(ptr noundef nonnull align 1 dereferenceable(1) %this, ptr noundef %0) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !159
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !159
// CHECK:STDOUT:   %1 = load ptr, ptr %this.addr, align 8, !tbaa !159, !nonnull !161
// CHECK:STDOUT:   %2 = load ptr, ptr %.addr, align 8, !tbaa !159
// CHECK:STDOUT:   %call = invoke noundef nonnull align 1 dereferenceable(1) ptr @_ZN1CaSERKS_(ptr noundef nonnull align 1 dereferenceable(1) %1, ptr noundef nonnull align 1 dereferenceable(1) %2)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   ret ptr %call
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
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 78) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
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
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN1C4MakeEv.carbon_thunk.(ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !159
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !159
// CHECK:STDOUT:   invoke void @_ZN1C4MakeEv(ptr dead_on_unwind writable sret(%struct.C) align 1 %0)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   br label %try.cont
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %1 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %2 = extractvalue { ptr, i32 } %1, 0
// CHECK:STDOUT:   store ptr %2, ptr %exn.slot, align 8
// CHECK:STDOUT:   %3 = extractvalue { ptr, i32 } %1, 1
// CHECK:STDOUT:   store i32 %3, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %4 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.1, i64 noundef 73) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %5 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %6 = extractvalue { ptr, i32 } %5, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %6) #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef nonnull align 1 dereferenceable(1) ptr @_ZN1CaSEOS_.carbon_thunk.rv(ptr noundef nonnull align 1 dereferenceable(1) %this, ptr noundef %0) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !159
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !159
// CHECK:STDOUT:   %1 = load ptr, ptr %this.addr, align 8, !tbaa !159, !nonnull !161
// CHECK:STDOUT:   %2 = load ptr, ptr %.addr, align 8, !tbaa !159
// CHECK:STDOUT:   %call = invoke noundef nonnull align 1 dereferenceable(1) ptr @_ZN1CaSEOS_(ptr noundef nonnull align 1 dereferenceable(1) %1, ptr noundef nonnull align 1 dereferenceable(1) %2)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   ret ptr %call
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
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 78) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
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
// CHECK:STDOUT: declare void @_ZN1CD1Ev(ptr noundef nonnull align 1 dereferenceable(1)) unnamed_addr #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSetFrom.Box.Main.fc8b3e0dc71c345e(ptr %self, ptr %v) #0 !dbg !114 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.500.x = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !119
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call.60b = call ptr @_ZN1CaSERKS_.carbon_thunk.r_(ptr %.500.x, ptr %v), !dbg !119
// CHECK:STDOUT:   ret void, !dbg !121
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSetMade.Box.Main.fc8b3e0dc71c345e(ptr %self) #0 !dbg !123 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %_.var = alloca [1 x i8], align 1, !dbg !128
// CHECK:STDOUT:   %.216.x = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !126
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var), !dbg !128
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %_.var), !dbg !127
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call.99a = call ptr @_ZN1CaSEOS_.carbon_thunk.rv(ptr %.216.x, ptr %_.var), !dbg !126
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bce8a5c8b034fb0b(ptr %_.var), !dbg !128
// CHECK:STDOUT:   ret void, !dbg !129
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSetFrom.Box.Main.26f756392bb63f25(ptr %self, ptr %v) #0 !dbg !131 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.946.assign.temp = alloca { i32 }, align 4, !dbg !136
// CHECK:STDOUT:   %.acb.x = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !136
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.946.assign.temp), !dbg !136
// CHECK:STDOUT:   call void @"_COp.Copyable.Main:Copy.Core"(ptr %.946.assign.temp, ptr %v), !dbg !137
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.acb.x, ptr align 4 %.946.assign.temp, i64 4, i1 false), !dbg !136
// CHECK:STDOUT:   ret void, !dbg !138
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSetMade.Box.Main.26f756392bb63f25(ptr %self) #0 !dbg !140 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.dc6.assign.temp = alloca { i32 }, align 4, !dbg !143
// CHECK:STDOUT:   %.4de.x = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !143
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.dc6.assign.temp), !dbg !143
// CHECK:STDOUT:   call void @_CMake.Copyable.Main(ptr %.dc6.assign.temp), !dbg !144
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.4de.x, ptr align 4 %.dc6.assign.temp, i64 4, i1 false), !dbg !143
// CHECK:STDOUT:   ret void, !dbg !145
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.bce8a5c8b034fb0b(ptr %t) #0 !dbg !148 {
// CHECK:STDOUT:   call void @_ZN1CD1Ev(ptr %t), !dbg !152
// CHECK:STDOUT:   ret void, !dbg !153
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare noundef nonnull align 1 dereferenceable(1) ptr @_ZN1CaSERKS_(ptr noundef nonnull align 1 dereferenceable(1), ptr noundef nonnull align 1 dereferenceable(1)) #4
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
// CHECK:STDOUT: declare void @_ZN1C4MakeEv(ptr dead_on_unwind writable sret(%struct.C) align 1) #4
// CHECK:STDOUT:
// CHECK:STDOUT: declare noundef nonnull align 1 dereferenceable(1) ptr @_ZN1CaSEOS_(ptr noundef nonnull align 1 dereferenceable(1), ptr noundef nonnull align 1 dereferenceable(1)) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 0, 1, 4, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.bce8a5c8b034fb0b, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__gxx_personality_v0, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_begin_catch, { 2, 3, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @write, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_rethrow, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__clang_call_terminate, { 2, 1, 0 }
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!58}
// CHECK:STDOUT: !llvm.module.flags = !{!162, !163, !164, !165, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!168}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!7, !7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !7, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !36 = !{null, !7}
// CHECK:STDOUT: !37 = !DISubroutineType(types: !36)
// CHECK:STDOUT: !57 = !DIFile(filename: "member_of_class_template.carbon", directory: "")
// CHECK:STDOUT: !58 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !57, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !59 = !{null, !7, !7, !7, !7}
// CHECK:STDOUT: !60 = !DISubroutineType(types: !59)
// CHECK:STDOUT: !63 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Copyable.Main", scope: null, file: !57, line: 16, type: !9, spFlags: DISPFlagDefinition, unit: !58)
// CHECK:STDOUT: !66 = !DILocation(line: 16, column: 30, scope: !63)
// CHECK:STDOUT: !67 = !DILocation(line: 16, column: 23, scope: !63)
// CHECK:STDOUT: !68 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Copyable.Main:Copy.Core", scope: null, file: !57, line: 18, type: !11, spFlags: DISPFlagDefinition, unit: !58, retainedNodes: !76)
// CHECK:STDOUT: !69 = !DILocalVariable(arg: 1, scope: !68, type: !7)
// CHECK:STDOUT: !73 = !DILocation(line: 18, column: 40, scope: !68)
// CHECK:STDOUT: !74 = !DILocation(line: 18, column: 34, scope: !68)
// CHECK:STDOUT: !75 = !DILocation(line: 18, column: 27, scope: !68)
// CHECK:STDOUT: !76 = !{!69}
// CHECK:STDOUT: !77 = distinct !DISubprogram(name: "UseTemplate", linkageName: "_CUseTemplate.Main", scope: null, file: !57, line: 28, type: !60, spFlags: DISPFlagDefinition, unit: !58, retainedNodes: !93)
// CHECK:STDOUT: !78 = !DILocalVariable(arg: 1, scope: !77, type: !7)
// CHECK:STDOUT: !79 = !DILocalVariable(arg: 2, scope: !77, type: !7)
// CHECK:STDOUT: !80 = !DILocalVariable(arg: 3, scope: !77, type: !7)
// CHECK:STDOUT: !81 = !DILocalVariable(arg: 4, scope: !77, type: !7)
// CHECK:STDOUT: !86 = !DILocation(line: 30, column: 3, scope: !77)
// CHECK:STDOUT: !88 = !DILocation(line: 31, column: 3, scope: !77)
// CHECK:STDOUT: !89 = !DILocation(line: 32, column: 3, scope: !77)
// CHECK:STDOUT: !91 = !DILocation(line: 33, column: 3, scope: !77)
// CHECK:STDOUT: !92 = !DILocation(line: 28, column: 1, scope: !77)
// CHECK:STDOUT: !93 = !{!78, !79, !80, !81}
// CHECK:STDOUT: !94 = distinct !DISubprogram(name: "UseConcrete", linkageName: "_CUseConcrete.Main", scope: null, file: !57, line: 36, type: !60, spFlags: DISPFlagDefinition, unit: !58, retainedNodes: !113)
// CHECK:STDOUT: !95 = !DILocalVariable(arg: 1, scope: !94, type: !7)
// CHECK:STDOUT: !96 = !DILocalVariable(arg: 2, scope: !94, type: !7)
// CHECK:STDOUT: !97 = !DILocalVariable(arg: 3, scope: !94, type: !7)
// CHECK:STDOUT: !98 = !DILocalVariable(arg: 4, scope: !94, type: !7)
// CHECK:STDOUT: !103 = !DILocation(line: 38, column: 3, scope: !94)
// CHECK:STDOUT: !105 = !DILocation(line: 39, column: 3, scope: !94)
// CHECK:STDOUT: !106 = !DILocation(line: 8, column: 21, scope: !94)
// CHECK:STDOUT: !107 = !DILocation(line: 39, column: 10, scope: !94)
// CHECK:STDOUT: !108 = !DILocation(line: 40, column: 3, scope: !94)
// CHECK:STDOUT: !109 = !DILocation(line: 40, column: 10, scope: !94)
// CHECK:STDOUT: !110 = !DILocation(line: 41, column: 3, scope: !94)
// CHECK:STDOUT: !111 = !DILocation(line: 41, column: 10, scope: !94)
// CHECK:STDOUT: !112 = !DILocation(line: 36, column: 1, scope: !94)
// CHECK:STDOUT: !113 = !{!95, !96, !97, !98}
// CHECK:STDOUT: !114 = distinct !DISubprogram(name: "SetFrom", linkageName: "_CSetFrom.Box.Main.fc8b3e0dc71c345e", scope: null, file: !57, line: 24, type: !13, spFlags: DISPFlagDefinition, unit: !58, retainedNodes: !122)
// CHECK:STDOUT: !115 = !DILocalVariable(arg: 1, scope: !114, type: !7)
// CHECK:STDOUT: !116 = !DILocalVariable(arg: 2, scope: !114, type: !7)
// CHECK:STDOUT: !119 = !DILocation(line: 24, column: 32, scope: !114)
// CHECK:STDOUT: !121 = !DILocation(line: 24, column: 3, scope: !114)
// CHECK:STDOUT: !122 = !{!115, !116}
// CHECK:STDOUT: !123 = distinct !DISubprogram(name: "SetMade", linkageName: "_CSetMade.Box.Main.fc8b3e0dc71c345e", scope: null, file: !57, line: 25, type: !37, spFlags: DISPFlagDefinition, unit: !58, retainedNodes: !130)
// CHECK:STDOUT: !124 = !DILocalVariable(arg: 1, scope: !123, type: !7)
// CHECK:STDOUT: !126 = !DILocation(line: 25, column: 26, scope: !123)
// CHECK:STDOUT: !127 = !DILocation(line: 25, column: 35, scope: !123)
// CHECK:STDOUT: !128 = !DILocation(line: 8, column: 21, scope: !123)
// CHECK:STDOUT: !129 = !DILocation(line: 25, column: 3, scope: !123)
// CHECK:STDOUT: !130 = !{!124}
// CHECK:STDOUT: !131 = distinct !DISubprogram(name: "SetFrom", linkageName: "_CSetFrom.Box.Main.26f756392bb63f25", scope: null, file: !57, line: 24, type: !13, spFlags: DISPFlagDefinition, unit: !58, retainedNodes: !139)
// CHECK:STDOUT: !132 = !DILocalVariable(arg: 1, scope: !131, type: !7)
// CHECK:STDOUT: !133 = !DILocalVariable(arg: 2, scope: !131, type: !7)
// CHECK:STDOUT: !136 = !DILocation(line: 24, column: 32, scope: !131)
// CHECK:STDOUT: !137 = !DILocation(line: 24, column: 41, scope: !131)
// CHECK:STDOUT: !138 = !DILocation(line: 24, column: 3, scope: !131)
// CHECK:STDOUT: !139 = !{!132, !133}
// CHECK:STDOUT: !140 = distinct !DISubprogram(name: "SetMade", linkageName: "_CSetMade.Box.Main.26f756392bb63f25", scope: null, file: !57, line: 25, type: !37, spFlags: DISPFlagDefinition, unit: !58, retainedNodes: !146)
// CHECK:STDOUT: !141 = !DILocalVariable(arg: 1, scope: !140, type: !7)
// CHECK:STDOUT: !143 = !DILocation(line: 25, column: 26, scope: !140)
// CHECK:STDOUT: !144 = !DILocation(line: 25, column: 35, scope: !140)
// CHECK:STDOUT: !145 = !DILocation(line: 25, column: 3, scope: !140)
// CHECK:STDOUT: !146 = !{!141}
// CHECK:STDOUT: !147 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !148 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.bce8a5c8b034fb0b", scope: null, file: !147, line: 32, type: !37, spFlags: DISPFlagDefinition, unit: !58, retainedNodes: !154)
// CHECK:STDOUT: !149 = !DILocalVariable(arg: 1, scope: !148, type: !7)
// CHECK:STDOUT: !152 = !DILocation(line: 34, column: 5, scope: !148)
// CHECK:STDOUT: !153 = !DILocation(line: 32, column: 1, scope: !148)
// CHECK:STDOUT: !154 = !{!149}
// CHECK:STDOUT: !155 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !156 = !{!"omnipotent char", !155, i64 0}
// CHECK:STDOUT: !157 = !{!"any pointer", !156, i64 0}
// CHECK:STDOUT: !158 = !{!"p1 _ZTS1C", !157, i64 0}
// CHECK:STDOUT: !159 = !{!158, !158, i64 0}
// CHECK:STDOUT: !161 = !{}
// CHECK:STDOUT: !162 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !163 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !164 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !165 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !166 = !{!"int", !156, i64 0}
// CHECK:STDOUT: !167 = !{!"__libc_errno", !166, i64 0}
// CHECK:STDOUT: !168 = !{!167, !166, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'nested_template.carbon'
// CHECK:STDOUT: source_filename = "nested_template.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [79 x i8] c"carbon: C++ exception escaped into Carbon through `C::operator=`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr %a, ptr %b) #0 !dbg !171 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_COuter.Main.fc8b3e0dc71c345e(ptr %a, ptr %b), !dbg !179
// CHECK:STDOUT:   ret void, !dbg !180
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef nonnull align 1 dereferenceable(1) ptr @_ZN1CaSERKS_.carbon_thunk.r_(ptr noundef nonnull align 1 dereferenceable(1) %this, ptr noundef %0) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !159
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !159
// CHECK:STDOUT:   %1 = load ptr, ptr %this.addr, align 8, !tbaa !159, !nonnull !161
// CHECK:STDOUT:   %2 = load ptr, ptr %.addr, align 8, !tbaa !159
// CHECK:STDOUT:   %call = invoke noundef nonnull align 1 dereferenceable(1) ptr @_ZN1CaSERKS_(ptr noundef nonnull align 1 dereferenceable(1) %1, ptr noundef nonnull align 1 dereferenceable(1) %2)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   ret ptr %call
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
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 78) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #5
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %7 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %8 = extractvalue { ptr, i32 } %7, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %8) #6
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_COuter.Main.fc8b3e0dc71c345e(ptr %d, ptr %s) #0 !dbg !182 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CInner.Main.fc8b3e0dc71c345e(ptr %d, ptr %s), !dbg !190
// CHECK:STDOUT:   ret void, !dbg !191
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CInner.Main.fc8b3e0dc71c345e(ptr %d, ptr %s) #0 !dbg !193 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call = call ptr @_ZN1CaSERKS_.carbon_thunk.r_(ptr %d, ptr %s), !dbg !198
// CHECK:STDOUT:   ret void, !dbg !200
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare noundef nonnull align 1 dereferenceable(1) ptr @_ZN1CaSERKS_(ptr noundef nonnull align 1 dereferenceable(1), ptr noundef nonnull align 1 dereferenceable(1)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @__gxx_personality_v0(...)
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @__cxa_begin_catch(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare noundef i64 @write(i32 noundef, ptr noundef, i64 noundef) #3
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @__cxa_rethrow()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noinline noreturn nounwind uwtable
// CHECK:STDOUT: define linkonce_odr hidden void @__clang_call_terminate(ptr noundef %0) #4 comdat {
// CHECK:STDOUT:   %2 = call ptr @__cxa_begin_catch(ptr %0) #0
// CHECK:STDOUT:   call void @_ZSt9terminatev() #6
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZSt9terminatev()
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { noreturn }
// CHECK:STDOUT: attributes #6 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!170}
// CHECK:STDOUT: !llvm.module.flags = !{!162, !163, !164, !165, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!168}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !12 = !{null, !7, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !155 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !156 = !{!"omnipotent char", !155, i64 0}
// CHECK:STDOUT: !157 = !{!"any pointer", !156, i64 0}
// CHECK:STDOUT: !158 = !{!"p1 _ZTS1C", !157, i64 0}
// CHECK:STDOUT: !159 = !{!158, !158, i64 0}
// CHECK:STDOUT: !161 = !{}
// CHECK:STDOUT: !162 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !163 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !164 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !165 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !166 = !{!"int", !156, i64 0}
// CHECK:STDOUT: !167 = !{!"__libc_errno", !166, i64 0}
// CHECK:STDOUT: !168 = !{!167, !166, i64 0}
// CHECK:STDOUT: !169 = !DIFile(filename: "nested_template.carbon", directory: "")
// CHECK:STDOUT: !170 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !169, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !171 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !169, line: 15, type: !13, spFlags: DISPFlagDefinition, unit: !170, retainedNodes: !181)
// CHECK:STDOUT: !172 = !DILocalVariable(arg: 1, scope: !171, type: !7)
// CHECK:STDOUT: !173 = !DILocalVariable(arg: 2, scope: !171, type: !7)
// CHECK:STDOUT: !179 = !DILocation(line: 15, column: 34, scope: !171)
// CHECK:STDOUT: !180 = !DILocation(line: 15, column: 1, scope: !171)
// CHECK:STDOUT: !181 = !{!172, !173}
// CHECK:STDOUT: !182 = distinct !DISubprogram(name: "Outer", linkageName: "_COuter.Main.fc8b3e0dc71c345e", scope: null, file: !169, line: 13, type: !13, spFlags: DISPFlagDefinition, unit: !170, retainedNodes: !192)
// CHECK:STDOUT: !183 = !DILocalVariable(arg: 1, scope: !182, type: !7)
// CHECK:STDOUT: !184 = !DILocalVariable(arg: 2, scope: !182, type: !7)
// CHECK:STDOUT: !190 = !DILocation(line: 13, column: 46, scope: !182)
// CHECK:STDOUT: !191 = !DILocation(line: 13, column: 1, scope: !182)
// CHECK:STDOUT: !192 = !{!183, !184}
// CHECK:STDOUT: !193 = distinct !DISubprogram(name: "Inner", linkageName: "_CInner.Main.fc8b3e0dc71c345e", scope: null, file: !169, line: 11, type: !13, spFlags: DISPFlagDefinition, unit: !170, retainedNodes: !201)
// CHECK:STDOUT: !194 = !DILocalVariable(arg: 1, scope: !193, type: !7)
// CHECK:STDOUT: !195 = !DILocalVariable(arg: 2, scope: !193, type: !7)
// CHECK:STDOUT: !198 = !DILocation(line: 11, column: 46, scope: !193)
// CHECK:STDOUT: !200 = !DILocation(line: 11, column: 1, scope: !193)
// CHECK:STDOUT: !201 = !{!194, !195}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'by_value_operator_converted_temporary.carbon'
// CHECK:STDOUT: source_filename = "by_value_operator_converted_temporary.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.V = type { i8 }
// CHECK:STDOUT: %struct.Part = type { i32 }
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [77 x i8] c"carbon: C++ exception escaped into Carbon through `Part::Make`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.1 = private unnamed_addr constant [79 x i8] c"carbon: C++ exception escaped into Carbon through `V::operator=`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.2 = private unnamed_addr constant [71 x i8] c"carbon: C++ exception escaped into Carbon through `V::V`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN4Part4MakeEv.carbon_thunk.(ptr noundef %return) #0 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !249
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !249
// CHECK:STDOUT:   %call = invoke i32 @_ZN4Part4MakeEv()
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %0, i64 0
// CHECK:STDOUT:   store i32 %call, ptr %coerce.dive, align 4
// CHECK:STDOUT:   br label %try.cont
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %1 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %2 = extractvalue { ptr, i32 } %1, 0
// CHECK:STDOUT:   store ptr %2, ptr %exn.slot, align 8
// CHECK:STDOUT:   %3 = extractvalue { ptr, i32 } %1, 1
// CHECK:STDOUT:   store i32 %3, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %4 = call ptr @__cxa_begin_catch(ptr %exn) #1
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 76) #1
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %5 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %6 = extractvalue { ptr, i32 } %5, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %6) #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUseTemplate.Main(ptr %a, ptr %b) #1 !dbg !204 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSetV.Main.6f0b895dd1f20200(ptr %a), !dbg !211
// CHECK:STDOUT:   call void @_CSetV.Main.cf2752d6293d1864(ptr %b), !dbg !214
// CHECK:STDOUT:   ret void, !dbg !215
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUseConcrete.Main(ptr %a) #1 !dbg !217 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc30_23.1.temp = alloca [4 x i8], align 4, !dbg !221
// CHECK:STDOUT:   %_.var = alloca [1 x i8], align 1, !dbg !222
// CHECK:STDOUT:   %.loc30_4.v = getelementptr inbounds nuw i8, ptr %a, i64 0, !dbg !220
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc30_23.1.temp), !dbg !221
// CHECK:STDOUT:   call void @_ZN4Part4MakeEv.carbon_thunk.(ptr %.loc30_23.1.temp), !dbg !221
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var), !dbg !222
// CHECK:STDOUT:   call void @_ZN1VC1E4Part.carbon_thunk._(ptr %.loc30_23.1.temp, ptr %_.var), !dbg !222
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call = call ptr @_ZN1VaSES_.carbon_thunk.rv(ptr %.loc30_4.v, ptr %_.var), !dbg !220
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.99fa26b7ec8cec90(ptr %_.var), !dbg !222
// CHECK:STDOUT:   ret void, !dbg !223
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef nonnull align 1 dereferenceable(1) ptr @_ZN1VaSES_.carbon_thunk.rv(ptr noundef nonnull align 1 dereferenceable(1) %this, ptr noundef %0) #0 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   %agg.tmp = alloca %struct.V, align 1
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !252
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !252
// CHECK:STDOUT:   %1 = load ptr, ptr %this.addr, align 8, !tbaa !252, !nonnull !161
// CHECK:STDOUT:   %2 = load ptr, ptr %.addr, align 8, !tbaa !252
// CHECK:STDOUT:   invoke void @_ZN1VC1EOS_(ptr noundef nonnull align 1 dereferenceable(1) %agg.tmp, ptr noundef nonnull align 1 dereferenceable(1) %2)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   %call = invoke noundef nonnull align 1 dereferenceable(1) ptr @_ZN1VaSES_(ptr noundef nonnull align 1 dereferenceable(1) %1, ptr nofreeobj noundef align 1 dereferenceable(1) %agg.tmp)
// CHECK:STDOUT:           to label %invoke.cont2 unwind label %lpad1
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont2:                                     ; preds = %invoke.cont
// CHECK:STDOUT:   call void @_ZN1VD1Ev(ptr noundef nonnull align 1 dereferenceable(1) %agg.tmp) #1
// CHECK:STDOUT:   ret ptr %call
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
// CHECK:STDOUT: lpad1:                                            ; preds = %invoke.cont
// CHECK:STDOUT:   %6 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %7 = extractvalue { ptr, i32 } %6, 0
// CHECK:STDOUT:   store ptr %7, ptr %exn.slot, align 8
// CHECK:STDOUT:   %8 = extractvalue { ptr, i32 } %6, 1
// CHECK:STDOUT:   store i32 %8, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   call void @_ZN1VD1Ev(ptr noundef nonnull align 1 dereferenceable(1) %agg.tmp) #1
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad1, %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %9 = call ptr @__cxa_begin_catch(ptr %exn) #1
// CHECK:STDOUT:   %call3 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.1, i64 noundef 78) #1
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %10 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %11 = extractvalue { ptr, i32 } %10, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %11) #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN1VC1E4Part.carbon_thunk._(ptr noundef %0, ptr noundef %return) #0 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %agg.tmp = alloca %struct.Part, align 4
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !249
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !252
// CHECK:STDOUT:   %1 = load ptr, ptr %return.addr, align 8, !tbaa !252
// CHECK:STDOUT:   %2 = load ptr, ptr %.addr, align 8, !tbaa !249
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %agg.tmp, ptr align 4 %2, i64 4, i1 false), !tbaa.struct !255
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %agg.tmp, i64 0
// CHECK:STDOUT:   %3 = load i32, ptr %coerce.dive, align 4
// CHECK:STDOUT:   invoke void @_ZN1VC1E4Part(ptr noundef nonnull align 1 dereferenceable(1) %1, i32 %3)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   br label %try.cont
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %4 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %5 = extractvalue { ptr, i32 } %4, 0
// CHECK:STDOUT:   store ptr %5, ptr %exn.slot, align 8
// CHECK:STDOUT:   %6 = extractvalue { ptr, i32 } %4, 1
// CHECK:STDOUT:   store i32 %6, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %7 = call ptr @__cxa_begin_catch(ptr %exn) #1
// CHECK:STDOUT:   %call = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.2, i64 noundef 70) #1
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %8 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %9 = extractvalue { ptr, i32 } %8, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %9) #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare void @_ZN1VD1Ev(ptr noundef nonnull align 1 dereferenceable(1)) unnamed_addr #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSetV.Main.6f0b895dd1f20200(ptr %t) #1 !dbg !225 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.17a769.1.temp = alloca [4 x i8], align 4, !dbg !229
// CHECK:STDOUT:   %_.var.6e239d.2 = alloca [1 x i8], align 1, !dbg !230
// CHECK:STDOUT:   %.d77.v = getelementptr inbounds nuw i8, ptr %t, i64 0, !dbg !228
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.17a769.1.temp), !dbg !229
// CHECK:STDOUT:   call void @_ZN4Part4MakeEv.carbon_thunk.(ptr %.17a769.1.temp), !dbg !229
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var.6e239d.2), !dbg !230
// CHECK:STDOUT:   call void @_ZN1VC1E4Part.carbon_thunk._(ptr %.17a769.1.temp, ptr %_.var.6e239d.2), !dbg !230
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call.b58 = call ptr @_ZN1VaSES_.carbon_thunk.rv(ptr %.d77.v, ptr %_.var.6e239d.2), !dbg !228
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.99fa26b7ec8cec90(ptr %_.var.6e239d.2), !dbg !230
// CHECK:STDOUT:   ret void, !dbg !231
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSetV.Main.cf2752d6293d1864(ptr %t) #1 !dbg !233 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.17a769.2.temp = alloca [4 x i8], align 4, !dbg !237
// CHECK:STDOUT:   %_.var.6e239d.1 = alloca [1 x i8], align 1, !dbg !238
// CHECK:STDOUT:   %.17d.v = getelementptr inbounds nuw i8, ptr %t, i64 4, !dbg !236
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.17a769.2.temp), !dbg !237
// CHECK:STDOUT:   call void @_ZN4Part4MakeEv.carbon_thunk.(ptr %.17a769.2.temp), !dbg !237
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var.6e239d.1), !dbg !238
// CHECK:STDOUT:   call void @_ZN1VC1E4Part.carbon_thunk._(ptr %.17a769.2.temp, ptr %_.var.6e239d.1), !dbg !238
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call.bbd = call ptr @_ZN1VaSES_.carbon_thunk.rv(ptr %.17d.v, ptr %_.var.6e239d.1), !dbg !236
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.99fa26b7ec8cec90(ptr %_.var.6e239d.1), !dbg !238
// CHECK:STDOUT:   ret void, !dbg !239
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.99fa26b7ec8cec90(ptr %t) #1 !dbg !241 {
// CHECK:STDOUT:   call void @_ZN1VD1Ev(ptr %t), !dbg !245
// CHECK:STDOUT:   ret void, !dbg !246
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_ZN4Part4MakeEv() #4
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
// CHECK:STDOUT:   %2 = call ptr @__cxa_begin_catch(ptr %0) #1
// CHECK:STDOUT:   call void @_ZSt9terminatev() #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZSt9terminatev()
// CHECK:STDOUT:
// CHECK:STDOUT: declare noundef nonnull align 1 dereferenceable(1) ptr @_ZN1VaSES_(ptr noundef nonnull align 1 dereferenceable(1), ptr nofreeobj noundef align 1 dereferenceable(1)) #4
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZN1VC1EOS_(ptr noundef nonnull align 1 dereferenceable(1), ptr noundef nonnull align 1 dereferenceable(1)) unnamed_addr #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #3
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZN1VC1E4Part(ptr noundef nonnull align 1 dereferenceable(1), i32) unnamed_addr #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZN1VD1Ev, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.99fa26b7ec8cec90, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__gxx_personality_v0, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_begin_catch, { 2, 3, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @write, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_rethrow, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__clang_call_terminate, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nounwind }
// CHECK:STDOUT: attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #4 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { noreturn }
// CHECK:STDOUT: attributes #7 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!203}
// CHECK:STDOUT: !llvm.module.flags = !{!162, !163, !164, !165, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!168}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !12 = !{null, !7, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !36 = !{null, !7}
// CHECK:STDOUT: !37 = !DISubroutineType(types: !36)
// CHECK:STDOUT: !147 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !155 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !156 = !{!"omnipotent char", !155, i64 0}
// CHECK:STDOUT: !157 = !{!"any pointer", !156, i64 0}
// CHECK:STDOUT: !161 = !{}
// CHECK:STDOUT: !162 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !163 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !164 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !165 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !166 = !{!"int", !156, i64 0}
// CHECK:STDOUT: !167 = !{!"__libc_errno", !166, i64 0}
// CHECK:STDOUT: !168 = !{!167, !166, i64 0}
// CHECK:STDOUT: !202 = !DIFile(filename: "by_value_operator_converted_temporary.carbon", directory: "")
// CHECK:STDOUT: !203 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !202, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !204 = distinct !DISubprogram(name: "UseTemplate", linkageName: "_CUseTemplate.Main", scope: null, file: !202, line: 24, type: !13, spFlags: DISPFlagDefinition, unit: !203, retainedNodes: !216)
// CHECK:STDOUT: !205 = !DILocalVariable(arg: 1, scope: !204, type: !7)
// CHECK:STDOUT: !206 = !DILocalVariable(arg: 2, scope: !204, type: !7)
// CHECK:STDOUT: !211 = !DILocation(line: 25, column: 3, scope: !204)
// CHECK:STDOUT: !214 = !DILocation(line: 26, column: 3, scope: !204)
// CHECK:STDOUT: !215 = !DILocation(line: 24, column: 1, scope: !204)
// CHECK:STDOUT: !216 = !{!205, !206}
// CHECK:STDOUT: !217 = distinct !DISubprogram(name: "UseConcrete", linkageName: "_CUseConcrete.Main", scope: null, file: !202, line: 29, type: !37, spFlags: DISPFlagDefinition, unit: !203, retainedNodes: !224)
// CHECK:STDOUT: !218 = !DILocalVariable(arg: 1, scope: !217, type: !7)
// CHECK:STDOUT: !220 = !DILocation(line: 30, column: 3, scope: !217)
// CHECK:STDOUT: !221 = !DILocation(line: 30, column: 9, scope: !217)
// CHECK:STDOUT: !222 = !DILocation(line: 12, column: 19, scope: !217)
// CHECK:STDOUT: !223 = !DILocation(line: 29, column: 1, scope: !217)
// CHECK:STDOUT: !224 = !{!218}
// CHECK:STDOUT: !225 = distinct !DISubprogram(name: "SetV", linkageName: "_CSetV.Main.6f0b895dd1f20200", scope: null, file: !202, line: 20, type: !37, spFlags: DISPFlagDefinition, unit: !203, retainedNodes: !232)
// CHECK:STDOUT: !226 = !DILocalVariable(arg: 1, scope: !225, type: !7)
// CHECK:STDOUT: !228 = !DILocation(line: 21, column: 3, scope: !225)
// CHECK:STDOUT: !229 = !DILocation(line: 21, column: 9, scope: !225)
// CHECK:STDOUT: !230 = !DILocation(line: 12, column: 19, scope: !225)
// CHECK:STDOUT: !231 = !DILocation(line: 20, column: 1, scope: !225)
// CHECK:STDOUT: !232 = !{!226}
// CHECK:STDOUT: !233 = distinct !DISubprogram(name: "SetV", linkageName: "_CSetV.Main.cf2752d6293d1864", scope: null, file: !202, line: 20, type: !37, spFlags: DISPFlagDefinition, unit: !203, retainedNodes: !240)
// CHECK:STDOUT: !234 = !DILocalVariable(arg: 1, scope: !233, type: !7)
// CHECK:STDOUT: !236 = !DILocation(line: 21, column: 3, scope: !233)
// CHECK:STDOUT: !237 = !DILocation(line: 21, column: 9, scope: !233)
// CHECK:STDOUT: !238 = !DILocation(line: 12, column: 19, scope: !233)
// CHECK:STDOUT: !239 = !DILocation(line: 20, column: 1, scope: !233)
// CHECK:STDOUT: !240 = !{!234}
// CHECK:STDOUT: !241 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.99fa26b7ec8cec90", scope: null, file: !147, line: 32, type: !37, spFlags: DISPFlagDefinition, unit: !203, retainedNodes: !247)
// CHECK:STDOUT: !242 = !DILocalVariable(arg: 1, scope: !241, type: !7)
// CHECK:STDOUT: !245 = !DILocation(line: 34, column: 5, scope: !241)
// CHECK:STDOUT: !246 = !DILocation(line: 32, column: 1, scope: !241)
// CHECK:STDOUT: !247 = !{!242}
// CHECK:STDOUT: !248 = !{!"p1 _ZTS4Part", !157, i64 0}
// CHECK:STDOUT: !249 = !{!248, !248, i64 0}
// CHECK:STDOUT: !251 = !{!"p1 _ZTS1V", !157, i64 0}
// CHECK:STDOUT: !252 = !{!251, !251, i64 0}
// CHECK:STDOUT: !254 = !{!166, !166, i64 0}
// CHECK:STDOUT: !255 = !{i64 0, i64 4, !254}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'struct_literal_to_var_parameter.carbon'
// CHECK:STDOUT: source_filename = "struct_literal_to_var_parameter.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.K.Main(ptr sret({ i32 }) %return, i32 %n) #0 !dbg !260 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_43.2.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !266
// CHECK:STDOUT:   store i32 %n, ptr %.loc5_43.2.n, align 4, !dbg !266
// CHECK:STDOUT:   ret void, !dbg !267
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.K.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !269 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_44.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !274
// CHECK:STDOUT:   %.loc7_44.2 = load i32, ptr %.loc7_44.1.n, align 4, !dbg !274
// CHECK:STDOUT:   %.loc7_46.2.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !275
// CHECK:STDOUT:   store i32 %.loc7_44.2, ptr %.loc7_46.2.n, align 4, !dbg !275
// CHECK:STDOUT:   ret void, !dbg !276
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.W.Main:AssignWith.da4ea692b9e8bf98.Core"(ptr %self, ptr %other) #0 !dbg !278 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_54.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !284
// CHECK:STDOUT:   %.loc14_64.b = getelementptr inbounds nuw i8, ptr %other, i64 4, !dbg !285
// CHECK:STDOUT:   %.loc14_66.1.n = getelementptr inbounds nuw i8, ptr %.loc14_64.b, i64 0, !dbg !285
// CHECK:STDOUT:   %.loc14_66.2 = load i32, ptr %.loc14_66.1.n, align 4, !dbg !285
// CHECK:STDOUT:   store i32 %.loc14_66.2, ptr %.loc14_54.n, align 4, !dbg !284
// CHECK:STDOUT:   ret void, !dbg !286
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_COp:thunk:AssignWith.94b3f32af0737ace.Core:W.Main:AssignWith.da4ea692b9e8bf98.Core"(ptr %self, ptr %other) #1 !dbg !288 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %other.var = alloca { { i32 }, { i32 } }, align 4, !dbg !293
// CHECK:STDOUT:   %.loc14_21.1.a = getelementptr inbounds nuw i8, ptr %other, i64 0, !dbg !293
// CHECK:STDOUT:   %.loc14_21.1.a.load = load ptr, ptr %.loc14_21.1.a, align 8, !dbg !293
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %other.var), !dbg !293
// CHECK:STDOUT:   %.loc14_21.7.a = getelementptr inbounds nuw i8, ptr %other.var, i64 0, !dbg !293
// CHECK:STDOUT:   call void @"_COp.K.Main:Copy.Core"(ptr %.loc14_21.7.a, ptr %.loc14_21.1.a.load), !dbg !293
// CHECK:STDOUT:   %.loc14_21.3.b = getelementptr inbounds nuw i8, ptr %other, i64 8, !dbg !293
// CHECK:STDOUT:   %.loc14_21.3.b.load = load ptr, ptr %.loc14_21.3.b, align 8, !dbg !293
// CHECK:STDOUT:   %.loc14_21.4.b = getelementptr inbounds nuw i8, ptr %other.var, i64 4, !dbg !293
// CHECK:STDOUT:   call void @"_COp.K.Main:Copy.Core"(ptr %.loc14_21.4.b, ptr %.loc14_21.3.b.load), !dbg !293
// CHECK:STDOUT:   call void @"_COp.W.Main:AssignWith.da4ea692b9e8bf98.Core"(ptr %self, ptr %other.var), !dbg !292
// CHECK:STDOUT:   ret void, !dbg !292
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUseTemplate.Main(ptr %a, ptr %b) #0 !dbg !295 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSetW.Main.6f0b895dd1f20200(ptr %a), !dbg !302
// CHECK:STDOUT:   call void @_CSetW.Main.cf2752d6293d1864(ptr %b), !dbg !305
// CHECK:STDOUT:   call void @_CSetWDependent.Main.6f0b895dd1f20200(ptr %a), !dbg !308
// CHECK:STDOUT:   ret void, !dbg !309
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUseConcrete.Main(ptr %a) #0 !dbg !311 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc36_23.1.temp = alloca { i32 }, align 4, !dbg !315
// CHECK:STDOUT:   %.loc36_39.1.temp = alloca { i32 }, align 4, !dbg !316
// CHECK:STDOUT:   %struct.loc36 = alloca { ptr, ptr }, align 8, !dbg !317
// CHECK:STDOUT:   %other.var.loc14_21.2 = alloca { { i32 }, { i32 } }, align 4, !dbg !318
// CHECK:STDOUT:   %.loc37_23.1.temp = alloca { i32 }, align 4, !dbg !320
// CHECK:STDOUT:   %struct.loc37 = alloca { ptr, ptr }, align 8, !dbg !322
// CHECK:STDOUT:   %other.var.loc14_21.1 = alloca { { i32 }, { i32 } }, align 4, !dbg !318
// CHECK:STDOUT:   %.loc36_4.w = getelementptr inbounds nuw i8, ptr %a, i64 0, !dbg !314
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc36_23.1.temp), !dbg !315
// CHECK:STDOUT:   call void @_CMake.K.Main(ptr %.loc36_23.1.temp, i32 1), !dbg !315
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc36_39.1.temp), !dbg !316
// CHECK:STDOUT:   call void @_CMake.K.Main(ptr %.loc36_39.1.temp, i32 2), !dbg !316
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %struct.loc36), !dbg !317
// CHECK:STDOUT:   %struct.loc361 = getelementptr inbounds nuw i8, ptr %struct.loc36, i64 0, !dbg !317
// CHECK:STDOUT:   store ptr %.loc36_23.1.temp, ptr %struct.loc361, align 8, !dbg !317
// CHECK:STDOUT:   %struct.loc362 = getelementptr inbounds nuw i8, ptr %struct.loc36, i64 8, !dbg !317
// CHECK:STDOUT:   store ptr %.loc36_39.1.temp, ptr %struct.loc362, align 8, !dbg !317
// CHECK:STDOUT:   %.loc36_40.3.a = getelementptr inbounds nuw i8, ptr %struct.loc36, i64 0, !dbg !317
// CHECK:STDOUT:   %.loc36_40.3.a.load = load ptr, ptr %.loc36_40.3.a, align 8, !dbg !317
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %other.var.loc14_21.2), !dbg !318
// CHECK:STDOUT:   %.loc36_40.8.a = getelementptr inbounds nuw i8, ptr %other.var.loc14_21.2, i64 0, !dbg !317
// CHECK:STDOUT:   call void @"_COp.K.Main:Copy.Core"(ptr %.loc36_40.8.a, ptr %.loc36_40.3.a.load), !dbg !317
// CHECK:STDOUT:   %.loc36_40.5.b = getelementptr inbounds nuw i8, ptr %struct.loc36, i64 8, !dbg !317
// CHECK:STDOUT:   %.loc36_40.5.b.load = load ptr, ptr %.loc36_40.5.b, align 8, !dbg !317
// CHECK:STDOUT:   %.loc36_40.6.b = getelementptr inbounds nuw i8, ptr %other.var.loc14_21.2, i64 4, !dbg !317
// CHECK:STDOUT:   call void @"_COp.K.Main:Copy.Core"(ptr %.loc36_40.6.b, ptr %.loc36_40.5.b.load), !dbg !317
// CHECK:STDOUT:   call void @"_COp.W.Main:AssignWith.da4ea692b9e8bf98.Core"(ptr %.loc36_4.w, ptr %other.var.loc14_21.2), !dbg !314
// CHECK:STDOUT:   %.loc37_4.w = getelementptr inbounds nuw i8, ptr %a, i64 0, !dbg !319
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc37_23.1.temp), !dbg !320
// CHECK:STDOUT:   call void @_CMake.K.Main(ptr %.loc37_23.1.temp, i32 3), !dbg !320
// CHECK:STDOUT:   %.loc37_32.1.k = getelementptr inbounds nuw i8, ptr %a, i64 4, !dbg !321
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %struct.loc37), !dbg !322
// CHECK:STDOUT:   %struct.loc373 = getelementptr inbounds nuw i8, ptr %struct.loc37, i64 0, !dbg !322
// CHECK:STDOUT:   store ptr %.loc37_23.1.temp, ptr %struct.loc373, align 8, !dbg !322
// CHECK:STDOUT:   %struct.loc374 = getelementptr inbounds nuw i8, ptr %struct.loc37, i64 8, !dbg !322
// CHECK:STDOUT:   store ptr %.loc37_32.1.k, ptr %struct.loc374, align 8, !dbg !322
// CHECK:STDOUT:   %.loc37_34.3.a = getelementptr inbounds nuw i8, ptr %struct.loc37, i64 0, !dbg !322
// CHECK:STDOUT:   %.loc37_34.3.a.load = load ptr, ptr %.loc37_34.3.a, align 8, !dbg !322
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %other.var.loc14_21.1), !dbg !318
// CHECK:STDOUT:   %.loc37_34.8.a = getelementptr inbounds nuw i8, ptr %other.var.loc14_21.1, i64 0, !dbg !322
// CHECK:STDOUT:   call void @"_COp.K.Main:Copy.Core"(ptr %.loc37_34.8.a, ptr %.loc37_34.3.a.load), !dbg !322
// CHECK:STDOUT:   %.loc37_34.5.b = getelementptr inbounds nuw i8, ptr %struct.loc37, i64 8, !dbg !322
// CHECK:STDOUT:   %.loc37_34.5.b.load = load ptr, ptr %.loc37_34.5.b, align 8, !dbg !322
// CHECK:STDOUT:   %.loc37_34.6.b = getelementptr inbounds nuw i8, ptr %other.var.loc14_21.1, i64 4, !dbg !322
// CHECK:STDOUT:   call void @"_COp.K.Main:Copy.Core"(ptr %.loc37_34.6.b, ptr %.loc37_34.5.b.load), !dbg !322
// CHECK:STDOUT:   call void @"_COp.W.Main:AssignWith.da4ea692b9e8bf98.Core"(ptr %.loc37_4.w, ptr %other.var.loc14_21.1), !dbg !319
// CHECK:STDOUT:   ret void, !dbg !323
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSetW.Main.6f0b895dd1f20200(ptr %t) #0 !dbg !325 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.978a33.1.temp = alloca { i32 }, align 4, !dbg !329
// CHECK:STDOUT:   %.978a33.2.temp = alloca { i32 }, align 4, !dbg !330
// CHECK:STDOUT:   %struct.184cc3.2 = alloca { ptr, ptr }, align 8, !dbg !331
// CHECK:STDOUT:   %other.var.7c5546.3 = alloca { { i32 }, { i32 } }, align 4, !dbg !332
// CHECK:STDOUT:   %.065.w = getelementptr inbounds nuw i8, ptr %t, i64 0, !dbg !328
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.978a33.1.temp), !dbg !329
// CHECK:STDOUT:   call void @_CMake.K.Main(ptr %.978a33.1.temp, i32 1), !dbg !329
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.978a33.2.temp), !dbg !330
// CHECK:STDOUT:   call void @_CMake.K.Main(ptr %.978a33.2.temp, i32 2), !dbg !330
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %struct.184cc3.2), !dbg !331
// CHECK:STDOUT:   %struct.184cc3.21 = getelementptr inbounds nuw i8, ptr %struct.184cc3.2, i64 0, !dbg !331
// CHECK:STDOUT:   store ptr %.978a33.1.temp, ptr %struct.184cc3.21, align 8, !dbg !331
// CHECK:STDOUT:   %struct.184cc3.22 = getelementptr inbounds nuw i8, ptr %struct.184cc3.2, i64 8, !dbg !331
// CHECK:STDOUT:   store ptr %.978a33.2.temp, ptr %struct.184cc3.22, align 8, !dbg !331
// CHECK:STDOUT:   %.0777ca.2.a = getelementptr inbounds nuw i8, ptr %struct.184cc3.2, i64 0, !dbg !331
// CHECK:STDOUT:   %.0777ca.2.a.load = load ptr, ptr %.0777ca.2.a, align 8, !dbg !331
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %other.var.7c5546.3), !dbg !332
// CHECK:STDOUT:   %.16aa64.3.a = getelementptr inbounds nuw i8, ptr %other.var.7c5546.3, i64 0, !dbg !331
// CHECK:STDOUT:   call void @"_COp.K.Main:Copy.Core"(ptr %.16aa64.3.a, ptr %.0777ca.2.a.load), !dbg !331
// CHECK:STDOUT:   %.70ec3b.2.b = getelementptr inbounds nuw i8, ptr %struct.184cc3.2, i64 8, !dbg !331
// CHECK:STDOUT:   %.70ec3b.2.b.load = load ptr, ptr %.70ec3b.2.b, align 8, !dbg !331
// CHECK:STDOUT:   %.06617c.3.b = getelementptr inbounds nuw i8, ptr %other.var.7c5546.3, i64 4, !dbg !331
// CHECK:STDOUT:   call void @"_COp.K.Main:Copy.Core"(ptr %.06617c.3.b, ptr %.70ec3b.2.b.load), !dbg !331
// CHECK:STDOUT:   call void @"_COp.W.Main:AssignWith.da4ea692b9e8bf98.Core"(ptr %.065.w, ptr %other.var.7c5546.3), !dbg !328
// CHECK:STDOUT:   ret void, !dbg !333
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSetW.Main.cf2752d6293d1864(ptr %t) #0 !dbg !335 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.978a33.3.temp = alloca { i32 }, align 4, !dbg !339
// CHECK:STDOUT:   %.978a33.4.temp = alloca { i32 }, align 4, !dbg !340
// CHECK:STDOUT:   %struct.184cc3.1 = alloca { ptr, ptr }, align 8, !dbg !341
// CHECK:STDOUT:   %other.var.7c5546.2 = alloca { { i32 }, { i32 } }, align 4, !dbg !342
// CHECK:STDOUT:   %.7e0.w = getelementptr inbounds nuw i8, ptr %t, i64 4, !dbg !338
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.978a33.3.temp), !dbg !339
// CHECK:STDOUT:   call void @_CMake.K.Main(ptr %.978a33.3.temp, i32 1), !dbg !339
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.978a33.4.temp), !dbg !340
// CHECK:STDOUT:   call void @_CMake.K.Main(ptr %.978a33.4.temp, i32 2), !dbg !340
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %struct.184cc3.1), !dbg !341
// CHECK:STDOUT:   %struct.184cc3.11 = getelementptr inbounds nuw i8, ptr %struct.184cc3.1, i64 0, !dbg !341
// CHECK:STDOUT:   store ptr %.978a33.3.temp, ptr %struct.184cc3.11, align 8, !dbg !341
// CHECK:STDOUT:   %struct.184cc3.12 = getelementptr inbounds nuw i8, ptr %struct.184cc3.1, i64 8, !dbg !341
// CHECK:STDOUT:   store ptr %.978a33.4.temp, ptr %struct.184cc3.12, align 8, !dbg !341
// CHECK:STDOUT:   %.0777ca.1.a = getelementptr inbounds nuw i8, ptr %struct.184cc3.1, i64 0, !dbg !341
// CHECK:STDOUT:   %.0777ca.1.a.load = load ptr, ptr %.0777ca.1.a, align 8, !dbg !341
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %other.var.7c5546.2), !dbg !342
// CHECK:STDOUT:   %.16aa64.2.a = getelementptr inbounds nuw i8, ptr %other.var.7c5546.2, i64 0, !dbg !341
// CHECK:STDOUT:   call void @"_COp.K.Main:Copy.Core"(ptr %.16aa64.2.a, ptr %.0777ca.1.a.load), !dbg !341
// CHECK:STDOUT:   %.70ec3b.1.b = getelementptr inbounds nuw i8, ptr %struct.184cc3.1, i64 8, !dbg !341
// CHECK:STDOUT:   %.70ec3b.1.b.load = load ptr, ptr %.70ec3b.1.b, align 8, !dbg !341
// CHECK:STDOUT:   %.06617c.2.b = getelementptr inbounds nuw i8, ptr %other.var.7c5546.2, i64 4, !dbg !341
// CHECK:STDOUT:   call void @"_COp.K.Main:Copy.Core"(ptr %.06617c.2.b, ptr %.70ec3b.1.b.load), !dbg !341
// CHECK:STDOUT:   call void @"_COp.W.Main:AssignWith.da4ea692b9e8bf98.Core"(ptr %.7e0.w, ptr %other.var.7c5546.2), !dbg !338
// CHECK:STDOUT:   ret void, !dbg !343
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSetWDependent.Main.6f0b895dd1f20200(ptr %t) #0 !dbg !345 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.978a33.5.temp = alloca { i32 }, align 4, !dbg !349
// CHECK:STDOUT:   %struct.9b5 = alloca { ptr, ptr }, align 8, !dbg !351
// CHECK:STDOUT:   %other.var.7c5546.1 = alloca { { i32 }, { i32 } }, align 4, !dbg !352
// CHECK:STDOUT:   %.f9f.w = getelementptr inbounds nuw i8, ptr %t, i64 0, !dbg !348
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.978a33.5.temp), !dbg !349
// CHECK:STDOUT:   call void @_CMake.K.Main(ptr %.978a33.5.temp, i32 3), !dbg !349
// CHECK:STDOUT:   %.bbe.k = getelementptr inbounds nuw i8, ptr %t, i64 4, !dbg !350
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %struct.9b5), !dbg !351
// CHECK:STDOUT:   %struct.9b51 = getelementptr inbounds nuw i8, ptr %struct.9b5, i64 0, !dbg !351
// CHECK:STDOUT:   store ptr %.978a33.5.temp, ptr %struct.9b51, align 8, !dbg !351
// CHECK:STDOUT:   %struct.9b52 = getelementptr inbounds nuw i8, ptr %struct.9b5, i64 8, !dbg !351
// CHECK:STDOUT:   store ptr %.bbe.k, ptr %struct.9b52, align 8, !dbg !351
// CHECK:STDOUT:   %.ca0.a = getelementptr inbounds nuw i8, ptr %struct.9b5, i64 0, !dbg !351
// CHECK:STDOUT:   %.ca0.a.load = load ptr, ptr %.ca0.a, align 8, !dbg !351
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %other.var.7c5546.1), !dbg !352
// CHECK:STDOUT:   %.16aa64.1.a = getelementptr inbounds nuw i8, ptr %other.var.7c5546.1, i64 0, !dbg !351
// CHECK:STDOUT:   call void @"_COp.K.Main:Copy.Core"(ptr %.16aa64.1.a, ptr %.ca0.a.load), !dbg !351
// CHECK:STDOUT:   %.6ef.b = getelementptr inbounds nuw i8, ptr %struct.9b5, i64 8, !dbg !351
// CHECK:STDOUT:   %.6ef.b.load = load ptr, ptr %.6ef.b, align 8, !dbg !351
// CHECK:STDOUT:   %.06617c.1.b = getelementptr inbounds nuw i8, ptr %other.var.7c5546.1, i64 4, !dbg !351
// CHECK:STDOUT:   call void @"_COp.K.Main:Copy.Core"(ptr %.06617c.1.b, ptr %.6ef.b.load), !dbg !351
// CHECK:STDOUT:   call void @"_COp.W.Main:AssignWith.da4ea692b9e8bf98.Core"(ptr %.f9f.w, ptr %other.var.7c5546.1), !dbg !348
// CHECK:STDOUT:   ret void, !dbg !353
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 18, 17, 16, 15, 14, 13, 12, 11 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!257}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!7, !7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !7, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !36 = !{null, !7}
// CHECK:STDOUT: !37 = !DISubroutineType(types: !36)
// CHECK:STDOUT: !256 = !DIFile(filename: "struct_literal_to_var_parameter.carbon", directory: "")
// CHECK:STDOUT: !257 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !256, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !258 = !{!7, !6}
// CHECK:STDOUT: !259 = !DISubroutineType(types: !258)
// CHECK:STDOUT: !260 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.K.Main", scope: null, file: !256, line: 5, type: !259, spFlags: DISPFlagDefinition, unit: !257, retainedNodes: !268)
// CHECK:STDOUT: !261 = !DILocalVariable(arg: 1, scope: !260, type: !6)
// CHECK:STDOUT: !266 = !DILocation(line: 5, column: 36, scope: !260)
// CHECK:STDOUT: !267 = !DILocation(line: 5, column: 29, scope: !260)
// CHECK:STDOUT: !268 = !{!261}
// CHECK:STDOUT: !269 = distinct !DISubprogram(name: "Op", linkageName: "_COp.K.Main:Copy.Core", scope: null, file: !256, line: 7, type: !11, spFlags: DISPFlagDefinition, unit: !257, retainedNodes: !277)
// CHECK:STDOUT: !270 = !DILocalVariable(arg: 1, scope: !269, type: !7)
// CHECK:STDOUT: !274 = !DILocation(line: 7, column: 40, scope: !269)
// CHECK:STDOUT: !275 = !DILocation(line: 7, column: 34, scope: !269)
// CHECK:STDOUT: !276 = !DILocation(line: 7, column: 27, scope: !269)
// CHECK:STDOUT: !277 = !{!270}
// CHECK:STDOUT: !278 = distinct !DISubprogram(name: "Op", linkageName: "_COp.W.Main:AssignWith.da4ea692b9e8bf98.Core", scope: null, file: !256, line: 14, type: !13, spFlags: DISPFlagDefinition, unit: !257, retainedNodes: !287)
// CHECK:STDOUT: !279 = !DILocalVariable(arg: 1, scope: !278, type: !7)
// CHECK:STDOUT: !280 = !DILocalVariable(arg: 2, scope: !278, type: !7)
// CHECK:STDOUT: !284 = !DILocation(line: 14, column: 50, scope: !278)
// CHECK:STDOUT: !285 = !DILocation(line: 14, column: 59, scope: !278)
// CHECK:STDOUT: !286 = !DILocation(line: 14, column: 5, scope: !278)
// CHECK:STDOUT: !287 = !{!279, !280}
// CHECK:STDOUT: !288 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:AssignWith.94b3f32af0737ace.Core:W.Main:AssignWith.da4ea692b9e8bf98.Core", scope: null, file: !256, line: 14, type: !13, spFlags: DISPFlagDefinition, unit: !257, retainedNodes: !294)
// CHECK:STDOUT: !289 = !DILocalVariable(arg: 1, scope: !288, type: !7)
// CHECK:STDOUT: !290 = !DILocalVariable(arg: 2, scope: !288, type: !7)
// CHECK:STDOUT: !292 = !DILocation(line: 14, column: 5, scope: !288)
// CHECK:STDOUT: !293 = !DILocation(line: 14, column: 21, scope: !288)
// CHECK:STDOUT: !294 = !{!289, !290}
// CHECK:STDOUT: !295 = distinct !DISubprogram(name: "UseTemplate", linkageName: "_CUseTemplate.Main", scope: null, file: !256, line: 29, type: !13, spFlags: DISPFlagDefinition, unit: !257, retainedNodes: !310)
// CHECK:STDOUT: !296 = !DILocalVariable(arg: 1, scope: !295, type: !7)
// CHECK:STDOUT: !297 = !DILocalVariable(arg: 2, scope: !295, type: !7)
// CHECK:STDOUT: !302 = !DILocation(line: 30, column: 3, scope: !295)
// CHECK:STDOUT: !305 = !DILocation(line: 31, column: 3, scope: !295)
// CHECK:STDOUT: !308 = !DILocation(line: 32, column: 3, scope: !295)
// CHECK:STDOUT: !309 = !DILocation(line: 29, column: 1, scope: !295)
// CHECK:STDOUT: !310 = !{!296, !297}
// CHECK:STDOUT: !311 = distinct !DISubprogram(name: "UseConcrete", linkageName: "_CUseConcrete.Main", scope: null, file: !256, line: 35, type: !37, spFlags: DISPFlagDefinition, unit: !257, retainedNodes: !324)
// CHECK:STDOUT: !312 = !DILocalVariable(arg: 1, scope: !311, type: !7)
// CHECK:STDOUT: !314 = !DILocation(line: 36, column: 3, scope: !311)
// CHECK:STDOUT: !315 = !DILocation(line: 36, column: 15, scope: !311)
// CHECK:STDOUT: !316 = !DILocation(line: 36, column: 31, scope: !311)
// CHECK:STDOUT: !317 = !DILocation(line: 36, column: 9, scope: !311)
// CHECK:STDOUT: !318 = !DILocation(line: 14, column: 21, scope: !311)
// CHECK:STDOUT: !319 = !DILocation(line: 37, column: 3, scope: !311)
// CHECK:STDOUT: !320 = !DILocation(line: 37, column: 15, scope: !311)
// CHECK:STDOUT: !321 = !DILocation(line: 37, column: 31, scope: !311)
// CHECK:STDOUT: !322 = !DILocation(line: 37, column: 9, scope: !311)
// CHECK:STDOUT: !323 = !DILocation(line: 35, column: 1, scope: !311)
// CHECK:STDOUT: !324 = !{!312}
// CHECK:STDOUT: !325 = distinct !DISubprogram(name: "SetW", linkageName: "_CSetW.Main.6f0b895dd1f20200", scope: null, file: !256, line: 21, type: !37, spFlags: DISPFlagDefinition, unit: !257, retainedNodes: !334)
// CHECK:STDOUT: !326 = !DILocalVariable(arg: 1, scope: !325, type: !7)
// CHECK:STDOUT: !328 = !DILocation(line: 22, column: 3, scope: !325)
// CHECK:STDOUT: !329 = !DILocation(line: 22, column: 15, scope: !325)
// CHECK:STDOUT: !330 = !DILocation(line: 22, column: 31, scope: !325)
// CHECK:STDOUT: !331 = !DILocation(line: 22, column: 9, scope: !325)
// CHECK:STDOUT: !332 = !DILocation(line: 14, column: 21, scope: !325)
// CHECK:STDOUT: !333 = !DILocation(line: 21, column: 1, scope: !325)
// CHECK:STDOUT: !334 = !{!326}
// CHECK:STDOUT: !335 = distinct !DISubprogram(name: "SetW", linkageName: "_CSetW.Main.cf2752d6293d1864", scope: null, file: !256, line: 21, type: !37, spFlags: DISPFlagDefinition, unit: !257, retainedNodes: !344)
// CHECK:STDOUT: !336 = !DILocalVariable(arg: 1, scope: !335, type: !7)
// CHECK:STDOUT: !338 = !DILocation(line: 22, column: 3, scope: !335)
// CHECK:STDOUT: !339 = !DILocation(line: 22, column: 15, scope: !335)
// CHECK:STDOUT: !340 = !DILocation(line: 22, column: 31, scope: !335)
// CHECK:STDOUT: !341 = !DILocation(line: 22, column: 9, scope: !335)
// CHECK:STDOUT: !342 = !DILocation(line: 14, column: 21, scope: !335)
// CHECK:STDOUT: !343 = !DILocation(line: 21, column: 1, scope: !335)
// CHECK:STDOUT: !344 = !{!336}
// CHECK:STDOUT: !345 = distinct !DISubprogram(name: "SetWDependent", linkageName: "_CSetWDependent.Main.6f0b895dd1f20200", scope: null, file: !256, line: 25, type: !37, spFlags: DISPFlagDefinition, unit: !257, retainedNodes: !354)
// CHECK:STDOUT: !346 = !DILocalVariable(arg: 1, scope: !345, type: !7)
// CHECK:STDOUT: !348 = !DILocation(line: 26, column: 3, scope: !345)
// CHECK:STDOUT: !349 = !DILocation(line: 26, column: 15, scope: !345)
// CHECK:STDOUT: !350 = !DILocation(line: 26, column: 31, scope: !345)
// CHECK:STDOUT: !351 = !DILocation(line: 26, column: 9, scope: !345)
// CHECK:STDOUT: !352 = !DILocation(line: 14, column: 21, scope: !345)
// CHECK:STDOUT: !353 = !DILocation(line: 25, column: 1, scope: !345)
// CHECK:STDOUT: !354 = !{!346}
// CHECK:STDOUT:
