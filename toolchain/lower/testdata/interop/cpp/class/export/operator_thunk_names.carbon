// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/operator_thunk_names.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/operator_thunk_names.carbon

// --- meters.carbon
library "meters";

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

// --- feet.carbon
library "feet";

import library "meters";
import Cpp;

class Feet {
  var value: i32;
  fn Make(n: i32) -> Feet { return {.value = n}; }
}

// The first impl in this library, as `Yards`' impl is in its library.
impl Meters as Core.AddWith(Feet) where .Result = Meters {
  fn Op(self, other: Feet) -> Meters {
    return Meters.Make(self.value + other.value);
  }
}

inline Cpp '''
inline int AddFeet() {
  return (Carbon::Meters::Make(1) + Carbon::Feet::Make(2)).value;
}
''';

fn RunFeet() -> i32 { return Cpp.AddFeet(); }

// --- yards.carbon
library "yards";

import library "meters";
import Cpp;

class Yards {
  var value: i32;
  fn Make(n: i32) -> Yards { return {.value = n}; }
}

impl Meters as Core.AddWith(Yards) where .Result = Meters {
  fn Op(self, other: Yards) -> Meters {
    return Meters.Make(self.value + other.value);
  }
}

inline Cpp '''
inline int AddYards() {
  return (Carbon::Meters::Make(1) + Carbon::Yards::Make(2)).value;
}
''';

fn RunYards() -> i32 { return Cpp.AddYards(); }

// --- carbon_calls_export.carbon
library "carbon_calls_export";

import Cpp;

inline Cpp '''
struct Other { int v; };
struct Num {
  int v;
  Num(int v) : v(v) {}
  Num(Other o) : v(o.v) {}
};
inline Other MakeOther(int v) { return {v}; }
''';

class Inches {
  var value: i32;
  fn Make(n: i32) -> Inches { return {.value = n}; }
}

impl Inches as Core.AddWith(Cpp.Num) where .Result = Inches {
  fn Op(self, n: Cpp.Num) -> Inches { return Inches.Make(self.value + n.v); }
}

// Carbon reaches the impl through `Num`'s converting constructor: a C++ thunk
// calls the exported member, whose thunk calls `Op`.
fn Run() -> i32 {
  let a: Inches = Inches.Make(3);
  return (a + Cpp.MakeOther(2)).value;
}


// --- operator_and_named_member.carbon
library "operator_and_named_member";

import Cpp;

// C++ has the same function as `operator-` and as `Op`.
class Num {
  var value: i32;
  extend impl as Core.Negate where .Result = i32 {
    fn Op(self) -> i32 { return -self.value; }
  }
}

inline Cpp '''
inline int NegateTwice(const Carbon::Num& n) { return -n + n.Op(); }
''';

fn RunNum(n: Num) -> i32 { return Cpp.NegateTwice(n); }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'meters.carbon'
// CHECK:STDOUT: source_filename = "meters.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Meters.Main(ptr sret({ i32 }) %return, i32 %n) #0 !dbg !10 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_49.2.value = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !16
// CHECK:STDOUT:   store i32 %n, ptr %.loc5_49.2.value, align 4, !dbg !16
// CHECK:STDOUT:   ret void, !dbg !17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "meters.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Meters.Main", scope: null, file: !4, line: 5, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !18)
// CHECK:STDOUT: !11 = !DILocalVariable(arg: 1, scope: !10, type: !6)
// CHECK:STDOUT: !16 = !DILocation(line: 5, column: 38, scope: !10)
// CHECK:STDOUT: !17 = !DILocation(line: 5, column: 31, scope: !10)
// CHECK:STDOUT: !18 = !{!11}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'feet.carbon'
// CHECK:STDOUT: source_filename = "feet.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %"class.Carbon::Main::Meters" = type { i32 }
// CHECK:STDOUT: %"class.Carbon::Main::Feet" = type { i32 }
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z7AddFeetv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [74 x i8] c"carbon: C++ exception escaped into Carbon through `AddFeet`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Feet.Main(ptr sret({ i32 }) %return, i32 %n) #0 !dbg !29 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_47.2.value = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !35
// CHECK:STDOUT:   store i32 %n, ptr %.loc8_47.2.value, align 4, !dbg !35
// CHECK:STDOUT:   ret void, !dbg !36
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Meters.Main:AddWith.d288aa3b7e8bad8d.Core"(ptr sret({ i32 }) %return, ptr %self, ptr %other) #0 !dbg !38 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_28.1.value = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !45
// CHECK:STDOUT:   %.loc14_28.2 = load i32, ptr %.loc14_28.1.value, align 4, !dbg !45
// CHECK:STDOUT:   %.loc14_42.1.value = getelementptr inbounds nuw i8, ptr %other, i64 0, !dbg !46
// CHECK:STDOUT:   %.loc14_42.2 = load i32, ptr %.loc14_42.1.value, align 4, !dbg !46
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc14_28.2, %.loc14_42.2, !dbg !45
// CHECK:STDOUT:   call void @_CMake.Meters.Main(ptr %return, i32 %Int.as.AddWith.impl.Op.call), !dbg !47
// CHECK:STDOUT:   ret void, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMake.Meters.Main(ptr sret({ i32 }), i32)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CMake:cpp_thunk.Meters.Main"(i32 noundef %_, ptr noundef nonnull align 4 dereferenceable(4) %_1) #1 !dbg !50 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMake.Meters.Main(ptr %_1, i32 %_), !dbg !53
// CHECK:STDOUT:   ret void, !dbg !53
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CMake:cpp_thunk.Feet.Main"(i32 noundef %_, ptr noundef nonnull align 4 dereferenceable(4) %_1) #1 !dbg !55 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMake.Feet.Main(ptr %_1, i32 %_), !dbg !58
// CHECK:STDOUT:   ret void, !dbg !58
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp:cpp_thunk.Meters.Main:AddWith.d288aa3b7e8bad8d.Core"(ptr noundef nonnull align 4 dereferenceable(4) %self, ptr noundef nonnull align 4 dereferenceable(4) %_, ptr noundef nonnull align 4 dereferenceable(4) %_1) #1 !dbg !60 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.Meters.Main:AddWith.d288aa3b7e8bad8d.Core"(ptr %_1, ptr %self, ptr %_), !dbg !65
// CHECK:STDOUT:   ret void, !dbg !65
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CRunFeet.Main() #0 !dbg !67 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %AddFeet__carbon_thunk.call = call i32 @_Z7AddFeetv.carbon_thunk.(), !dbg !70
// CHECK:STDOUT:   ret i32 %AddFeet__carbon_thunk.call, !dbg !71
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_Z7AddFeetv.carbon_thunk.() #2 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   %call = invoke noundef i32 @_Z7AddFeetv()
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %0 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %1 = extractvalue { ptr, i32 } %0, 0
// CHECK:STDOUT:   store ptr %1, ptr %exn.slot, align 8
// CHECK:STDOUT:   %2 = extractvalue { ptr, i32 } %0, 1
// CHECK:STDOUT:   store i32 %2, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %3 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 73) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %4 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %5 = extractvalue { ptr, i32 } %4, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %5) #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z7AddFeetv() #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %ref.tmp = alloca %"class.Carbon::Main::Meters", align 4
// CHECK:STDOUT:   %ref.tmp1 = alloca %"class.Carbon::Main::Meters", align 4
// CHECK:STDOUT:   %ref.tmp2 = alloca %"class.Carbon::Main::Feet", align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ref.tmp)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ref.tmp1)
// CHECK:STDOUT:   %call = call i32 @_ZN6Carbon4Main6Meters4MakeEi(i32 noundef 1)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %ref.tmp1, i64 0
// CHECK:STDOUT:   store i32 %call, ptr %coerce.dive, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ref.tmp2)
// CHECK:STDOUT:   %call3 = call i32 @_ZN6Carbon4Main4Feet4MakeEi(i32 noundef 2)
// CHECK:STDOUT:   %coerce.dive4 = getelementptr inbounds nuw i8, ptr %ref.tmp2, i64 0
// CHECK:STDOUT:   store i32 %call3, ptr %coerce.dive4, align 4
// CHECK:STDOUT:   %call5 = call i32 @_ZNK6Carbon4Main6MetersplERKNS0_4FeetE(ptr noundef nonnull align 4 dereferenceable(4) %ref.tmp1, ptr noundef nonnull align 4 dereferenceable(4) %ref.tmp2)
// CHECK:STDOUT:   %coerce.dive6 = getelementptr inbounds nuw i8, ptr %ref.tmp, i64 0
// CHECK:STDOUT:   store i32 %call5, ptr %coerce.dive6, align 4
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %ref.tmp, i64 0
// CHECK:STDOUT:   %0 = load i32, ptr %value, align 4, !tbaa !77
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %ref.tmp2)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %ref.tmp1)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %ref.tmp)
// CHECK:STDOUT:   ret i32 %0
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
// CHECK:STDOUT:   store i32 %0, ptr %.addr, align 4, !tbaa !78
// CHECK:STDOUT:   %1 = load i32, ptr %.addr, align 4, !tbaa !78
// CHECK:STDOUT:   call void @"_CMake:cpp_thunk.Meters.Main"(i32 noundef %1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %retval, i64 0
// CHECK:STDOUT:   %2 = load i32, ptr %coerce.dive, align 4
// CHECK:STDOUT:   ret i32 %2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal i32 @_ZNK6Carbon4Main6MetersplERKNS0_4FeetE(ptr noundef nonnull align 4 dereferenceable(4) %this, ptr noundef nonnull align 4 dereferenceable(4) %0) #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %"class.Carbon::Main::Meters", align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !81
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !83
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %1 = load ptr, ptr %.addr, align 8, !tbaa !83, !nonnull !84, !align !85
// CHECK:STDOUT:   call void @"_COp:cpp_thunk.Meters.Main:AddWith.d288aa3b7e8bad8d.Core"(ptr noundef nonnull align 4 dereferenceable(4) %this1, ptr noundef nonnull align 4 dereferenceable(4) %1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %retval, i64 0
// CHECK:STDOUT:   %2 = load i32, ptr %coerce.dive, align 4
// CHECK:STDOUT:   ret i32 %2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal i32 @_ZN6Carbon4Main4Feet4MakeEi(i32 noundef %0) #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %"class.Carbon::Main::Feet", align 4
// CHECK:STDOUT:   %.addr = alloca i32, align 4
// CHECK:STDOUT:   store i32 %0, ptr %.addr, align 4, !tbaa !78
// CHECK:STDOUT:   %1 = load i32, ptr %.addr, align 4, !tbaa !78
// CHECK:STDOUT:   call void @"_CMake:cpp_thunk.Feet.Main"(i32 noundef %1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %retval, i64 0
// CHECK:STDOUT:   %2 = load i32, ptr %coerce.dive, align 4
// CHECK:STDOUT:   ret i32 %2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.end.p0(ptr captures(none)) #5
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.end.p0, { 2, 1, 0 }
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!20}
// CHECK:STDOUT: !llvm.module.flags = !{!86, !87, !88, !89, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!91}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "meters.carbon", directory: "")
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !19 = !DIFile(filename: "feet.carbon", directory: "")
// CHECK:STDOUT: !20 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !19, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !21 = !{!7, !7, !7}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !23 = !{null, !6, !7}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !25 = !{null, !7, !7, !7}
// CHECK:STDOUT: !26 = !DISubroutineType(types: !25)
// CHECK:STDOUT: !27 = !{!6}
// CHECK:STDOUT: !28 = !DISubroutineType(types: !27)
// CHECK:STDOUT: !29 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Feet.Main", scope: null, file: !19, line: 8, type: !9, spFlags: DISPFlagDefinition, unit: !20, retainedNodes: !37)
// CHECK:STDOUT: !30 = !DILocalVariable(arg: 1, scope: !29, type: !6)
// CHECK:STDOUT: !35 = !DILocation(line: 8, column: 36, scope: !29)
// CHECK:STDOUT: !36 = !DILocation(line: 8, column: 29, scope: !29)
// CHECK:STDOUT: !37 = !{!30}
// CHECK:STDOUT: !38 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Meters.Main:AddWith.d288aa3b7e8bad8d.Core", scope: null, file: !19, line: 13, type: !22, spFlags: DISPFlagDefinition, unit: !20, retainedNodes: !49)
// CHECK:STDOUT: !39 = !DILocalVariable(arg: 1, scope: !38, type: !7)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 2, scope: !38, type: !7)
// CHECK:STDOUT: !45 = !DILocation(line: 14, column: 24, scope: !38)
// CHECK:STDOUT: !46 = !DILocation(line: 14, column: 37, scope: !38)
// CHECK:STDOUT: !47 = !DILocation(line: 14, column: 12, scope: !38)
// CHECK:STDOUT: !48 = !DILocation(line: 14, column: 5, scope: !38)
// CHECK:STDOUT: !49 = !{!39, !40}
// CHECK:STDOUT: !50 = distinct !DISubprogram(name: "Make", linkageName: "_CMake:cpp_thunk.Meters.Main", scope: null, file: !4, line: 5, type: !24, spFlags: DISPFlagDefinition, unit: !20, retainedNodes: !54)
// CHECK:STDOUT: !51 = !DILocalVariable(arg: 1, scope: !50, type: !6)
// CHECK:STDOUT: !52 = !DILocalVariable(arg: 2, scope: !50, type: !7)
// CHECK:STDOUT: !53 = !DILocation(line: 5, column: 3, scope: !50)
// CHECK:STDOUT: !54 = !{!51, !52}
// CHECK:STDOUT: !55 = distinct !DISubprogram(name: "Make", linkageName: "_CMake:cpp_thunk.Feet.Main", scope: null, file: !19, line: 8, type: !24, spFlags: DISPFlagDefinition, unit: !20, retainedNodes: !59)
// CHECK:STDOUT: !56 = !DILocalVariable(arg: 1, scope: !55, type: !6)
// CHECK:STDOUT: !57 = !DILocalVariable(arg: 2, scope: !55, type: !7)
// CHECK:STDOUT: !58 = !DILocation(line: 8, column: 3, scope: !55)
// CHECK:STDOUT: !59 = !{!56, !57}
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "Op", linkageName: "_COp:cpp_thunk.Meters.Main:AddWith.d288aa3b7e8bad8d.Core", scope: null, file: !19, line: 12, type: !26, spFlags: DISPFlagDefinition, unit: !20, retainedNodes: !66)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !7)
// CHECK:STDOUT: !62 = !DILocalVariable(arg: 2, scope: !60, type: !7)
// CHECK:STDOUT: !63 = !DILocalVariable(arg: 3, scope: !60, type: !7)
// CHECK:STDOUT: !65 = !DILocation(line: 13, column: 3, scope: !60)
// CHECK:STDOUT: !66 = !{!61, !62, !63}
// CHECK:STDOUT: !67 = distinct !DISubprogram(name: "RunFeet", linkageName: "_CRunFeet.Main", scope: null, file: !19, line: 24, type: !28, spFlags: DISPFlagDefinition, unit: !20)
// CHECK:STDOUT: !70 = !DILocation(line: 24, column: 30, scope: !67)
// CHECK:STDOUT: !71 = !DILocation(line: 24, column: 23, scope: !67)
// CHECK:STDOUT: !72 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !73 = !{!"omnipotent char", !72, i64 0}
// CHECK:STDOUT: !74 = !{!"int", !73, i64 0}
// CHECK:STDOUT: !75 = !{!"_ZTSN6Carbon4Main6MetersE", !74, i64 0}
// CHECK:STDOUT: !77 = !{!75, !74, i64 0}
// CHECK:STDOUT: !78 = !{!74, !74, i64 0}
// CHECK:STDOUT: !79 = !{!"any pointer", !73, i64 0}
// CHECK:STDOUT: !80 = !{!"p1 _ZTSN6Carbon4Main6MetersE", !79, i64 0}
// CHECK:STDOUT: !81 = !{!80, !80, i64 0}
// CHECK:STDOUT: !82 = !{!"p1 _ZTSN6Carbon4Main4FeetE", !79, i64 0}
// CHECK:STDOUT: !83 = !{!82, !82, i64 0}
// CHECK:STDOUT: !84 = !{}
// CHECK:STDOUT: !85 = !{i64 4}
// CHECK:STDOUT: !86 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !87 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !88 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !89 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !90 = !{!"__libc_errno", !74, i64 0}
// CHECK:STDOUT: !91 = !{!90, !74, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'yards.carbon'
// CHECK:STDOUT: source_filename = "yards.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %"class.Carbon::Main::Meters.6" = type { i32 }
// CHECK:STDOUT: %"class.Carbon::Main::Yards" = type { i32 }
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z8AddYardsv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [75 x i8] c"carbon: C++ exception escaped into Carbon through `AddYards`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Yards.Main(ptr sret({ i32 }) %return, i32 %n) #0 !dbg !94 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_48.2.value = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !100
// CHECK:STDOUT:   store i32 %n, ptr %.loc8_48.2.value, align 4, !dbg !100
// CHECK:STDOUT:   ret void, !dbg !101
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Meters.Main:AddWith.7a1eea552d30b374.Core"(ptr sret({ i32 }) %return, ptr %self, ptr %other) #0 !dbg !103 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_28.1.value = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !110
// CHECK:STDOUT:   %.loc13_28.2 = load i32, ptr %.loc13_28.1.value, align 4, !dbg !110
// CHECK:STDOUT:   %.loc13_42.1.value = getelementptr inbounds nuw i8, ptr %other, i64 0, !dbg !111
// CHECK:STDOUT:   %.loc13_42.2 = load i32, ptr %.loc13_42.1.value, align 4, !dbg !111
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc13_28.2, %.loc13_42.2, !dbg !110
// CHECK:STDOUT:   call void @_CMake.Meters.Main(ptr %return, i32 %Int.as.AddWith.impl.Op.call), !dbg !112
// CHECK:STDOUT:   ret void, !dbg !113
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMake.Meters.Main(ptr sret({ i32 }), i32)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CMake:cpp_thunk.Meters.Main"(i32 noundef %_, ptr noundef nonnull align 4 dereferenceable(4) %_1) #1 !dbg !115 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMake.Meters.Main(ptr %_1, i32 %_), !dbg !118
// CHECK:STDOUT:   ret void, !dbg !118
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CMake:cpp_thunk.Yards.Main"(i32 noundef %_, ptr noundef nonnull align 4 dereferenceable(4) %_1) #1 !dbg !120 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMake.Yards.Main(ptr %_1, i32 %_), !dbg !123
// CHECK:STDOUT:   ret void, !dbg !123
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp:cpp_thunk.Meters.Main:AddWith.7a1eea552d30b374.Core"(ptr noundef nonnull align 4 dereferenceable(4) %self, ptr noundef nonnull align 4 dereferenceable(4) %_, ptr noundef nonnull align 4 dereferenceable(4) %_1) #1 !dbg !125 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.Meters.Main:AddWith.7a1eea552d30b374.Core"(ptr %_1, ptr %self, ptr %_), !dbg !130
// CHECK:STDOUT:   ret void, !dbg !130
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CRunYards.Main() #0 !dbg !132 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %AddYards__carbon_thunk.call = call i32 @_Z8AddYardsv.carbon_thunk.(), !dbg !135
// CHECK:STDOUT:   ret i32 %AddYards__carbon_thunk.call, !dbg !136
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_Z8AddYardsv.carbon_thunk.() #2 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   %call = invoke noundef i32 @_Z8AddYardsv()
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %0 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %1 = extractvalue { ptr, i32 } %0, 0
// CHECK:STDOUT:   store ptr %1, ptr %exn.slot, align 8
// CHECK:STDOUT:   %2 = extractvalue { ptr, i32 } %0, 1
// CHECK:STDOUT:   store i32 %2, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %3 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 74) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %4 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %5 = extractvalue { ptr, i32 } %4, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %5) #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z8AddYardsv() #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %ref.tmp = alloca %"class.Carbon::Main::Meters.6", align 4
// CHECK:STDOUT:   %ref.tmp1 = alloca %"class.Carbon::Main::Meters.6", align 4
// CHECK:STDOUT:   %ref.tmp2 = alloca %"class.Carbon::Main::Yards", align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ref.tmp)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ref.tmp1)
// CHECK:STDOUT:   %call = call i32 @_ZN6Carbon4Main6Meters4MakeEi(i32 noundef 1)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %ref.tmp1, i64 0
// CHECK:STDOUT:   store i32 %call, ptr %coerce.dive, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ref.tmp2)
// CHECK:STDOUT:   %call3 = call i32 @_ZN6Carbon4Main5Yards4MakeEi(i32 noundef 2)
// CHECK:STDOUT:   %coerce.dive4 = getelementptr inbounds nuw i8, ptr %ref.tmp2, i64 0
// CHECK:STDOUT:   store i32 %call3, ptr %coerce.dive4, align 4
// CHECK:STDOUT:   %call5 = call i32 @_ZNK6Carbon4Main6MetersplERKNS0_5YardsE(ptr noundef nonnull align 4 dereferenceable(4) %ref.tmp1, ptr noundef nonnull align 4 dereferenceable(4) %ref.tmp2)
// CHECK:STDOUT:   %coerce.dive6 = getelementptr inbounds nuw i8, ptr %ref.tmp, i64 0
// CHECK:STDOUT:   store i32 %call5, ptr %coerce.dive6, align 4
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %ref.tmp, i64 0
// CHECK:STDOUT:   %0 = load i32, ptr %value, align 4, !tbaa !77
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %ref.tmp2)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %ref.tmp1)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %ref.tmp)
// CHECK:STDOUT:   ret i32 %0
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
// CHECK:STDOUT:   %retval = alloca %"class.Carbon::Main::Meters.6", align 4
// CHECK:STDOUT:   %.addr = alloca i32, align 4
// CHECK:STDOUT:   store i32 %0, ptr %.addr, align 4, !tbaa !78
// CHECK:STDOUT:   %1 = load i32, ptr %.addr, align 4, !tbaa !78
// CHECK:STDOUT:   call void @"_CMake:cpp_thunk.Meters.Main"(i32 noundef %1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %retval, i64 0
// CHECK:STDOUT:   %2 = load i32, ptr %coerce.dive, align 4
// CHECK:STDOUT:   ret i32 %2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal i32 @_ZNK6Carbon4Main6MetersplERKNS0_5YardsE(ptr noundef nonnull align 4 dereferenceable(4) %this, ptr noundef nonnull align 4 dereferenceable(4) %0) #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %"class.Carbon::Main::Meters.6", align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !81
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !139
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %1 = load ptr, ptr %.addr, align 8, !tbaa !139, !nonnull !84, !align !85
// CHECK:STDOUT:   call void @"_COp:cpp_thunk.Meters.Main:AddWith.7a1eea552d30b374.Core"(ptr noundef nonnull align 4 dereferenceable(4) %this1, ptr noundef nonnull align 4 dereferenceable(4) %1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %retval, i64 0
// CHECK:STDOUT:   %2 = load i32, ptr %coerce.dive, align 4
// CHECK:STDOUT:   ret i32 %2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal i32 @_ZN6Carbon4Main5Yards4MakeEi(i32 noundef %0) #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %"class.Carbon::Main::Yards", align 4
// CHECK:STDOUT:   %.addr = alloca i32, align 4
// CHECK:STDOUT:   store i32 %0, ptr %.addr, align 4, !tbaa !78
// CHECK:STDOUT:   %1 = load i32, ptr %.addr, align 4, !tbaa !78
// CHECK:STDOUT:   call void @"_CMake:cpp_thunk.Yards.Main"(i32 noundef %1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %retval, i64 0
// CHECK:STDOUT:   %2 = load i32, ptr %coerce.dive, align 4
// CHECK:STDOUT:   ret i32 %2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.end.p0(ptr captures(none)) #5
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.end.p0, { 2, 1, 0 }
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!93}
// CHECK:STDOUT: !llvm.module.flags = !{!86, !87, !88, !89, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!91}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "meters.carbon", directory: "")
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !21 = !{!7, !7, !7}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !23 = !{null, !6, !7}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !25 = !{null, !7, !7, !7}
// CHECK:STDOUT: !26 = !DISubroutineType(types: !25)
// CHECK:STDOUT: !27 = !{!6}
// CHECK:STDOUT: !28 = !DISubroutineType(types: !27)
// CHECK:STDOUT: !72 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !73 = !{!"omnipotent char", !72, i64 0}
// CHECK:STDOUT: !74 = !{!"int", !73, i64 0}
// CHECK:STDOUT: !75 = !{!"_ZTSN6Carbon4Main6MetersE", !74, i64 0}
// CHECK:STDOUT: !77 = !{!75, !74, i64 0}
// CHECK:STDOUT: !78 = !{!74, !74, i64 0}
// CHECK:STDOUT: !79 = !{!"any pointer", !73, i64 0}
// CHECK:STDOUT: !80 = !{!"p1 _ZTSN6Carbon4Main6MetersE", !79, i64 0}
// CHECK:STDOUT: !81 = !{!80, !80, i64 0}
// CHECK:STDOUT: !84 = !{}
// CHECK:STDOUT: !85 = !{i64 4}
// CHECK:STDOUT: !86 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !87 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !88 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !89 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !90 = !{!"__libc_errno", !74, i64 0}
// CHECK:STDOUT: !91 = !{!90, !74, i64 0}
// CHECK:STDOUT: !92 = !DIFile(filename: "yards.carbon", directory: "")
// CHECK:STDOUT: !93 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !92, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !94 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Yards.Main", scope: null, file: !92, line: 8, type: !9, spFlags: DISPFlagDefinition, unit: !93, retainedNodes: !102)
// CHECK:STDOUT: !95 = !DILocalVariable(arg: 1, scope: !94, type: !6)
// CHECK:STDOUT: !100 = !DILocation(line: 8, column: 37, scope: !94)
// CHECK:STDOUT: !101 = !DILocation(line: 8, column: 30, scope: !94)
// CHECK:STDOUT: !102 = !{!95}
// CHECK:STDOUT: !103 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Meters.Main:AddWith.7a1eea552d30b374.Core", scope: null, file: !92, line: 12, type: !22, spFlags: DISPFlagDefinition, unit: !93, retainedNodes: !114)
// CHECK:STDOUT: !104 = !DILocalVariable(arg: 1, scope: !103, type: !7)
// CHECK:STDOUT: !105 = !DILocalVariable(arg: 2, scope: !103, type: !7)
// CHECK:STDOUT: !110 = !DILocation(line: 13, column: 24, scope: !103)
// CHECK:STDOUT: !111 = !DILocation(line: 13, column: 37, scope: !103)
// CHECK:STDOUT: !112 = !DILocation(line: 13, column: 12, scope: !103)
// CHECK:STDOUT: !113 = !DILocation(line: 13, column: 5, scope: !103)
// CHECK:STDOUT: !114 = !{!104, !105}
// CHECK:STDOUT: !115 = distinct !DISubprogram(name: "Make", linkageName: "_CMake:cpp_thunk.Meters.Main", scope: null, file: !4, line: 5, type: !24, spFlags: DISPFlagDefinition, unit: !93, retainedNodes: !119)
// CHECK:STDOUT: !116 = !DILocalVariable(arg: 1, scope: !115, type: !6)
// CHECK:STDOUT: !117 = !DILocalVariable(arg: 2, scope: !115, type: !7)
// CHECK:STDOUT: !118 = !DILocation(line: 5, column: 3, scope: !115)
// CHECK:STDOUT: !119 = !{!116, !117}
// CHECK:STDOUT: !120 = distinct !DISubprogram(name: "Make", linkageName: "_CMake:cpp_thunk.Yards.Main", scope: null, file: !92, line: 8, type: !24, spFlags: DISPFlagDefinition, unit: !93, retainedNodes: !124)
// CHECK:STDOUT: !121 = !DILocalVariable(arg: 1, scope: !120, type: !6)
// CHECK:STDOUT: !122 = !DILocalVariable(arg: 2, scope: !120, type: !7)
// CHECK:STDOUT: !123 = !DILocation(line: 8, column: 3, scope: !120)
// CHECK:STDOUT: !124 = !{!121, !122}
// CHECK:STDOUT: !125 = distinct !DISubprogram(name: "Op", linkageName: "_COp:cpp_thunk.Meters.Main:AddWith.7a1eea552d30b374.Core", scope: null, file: !92, line: 11, type: !26, spFlags: DISPFlagDefinition, unit: !93, retainedNodes: !131)
// CHECK:STDOUT: !126 = !DILocalVariable(arg: 1, scope: !125, type: !7)
// CHECK:STDOUT: !127 = !DILocalVariable(arg: 2, scope: !125, type: !7)
// CHECK:STDOUT: !128 = !DILocalVariable(arg: 3, scope: !125, type: !7)
// CHECK:STDOUT: !130 = !DILocation(line: 12, column: 3, scope: !125)
// CHECK:STDOUT: !131 = !{!126, !127, !128}
// CHECK:STDOUT: !132 = distinct !DISubprogram(name: "RunYards", linkageName: "_CRunYards.Main", scope: null, file: !92, line: 23, type: !28, spFlags: DISPFlagDefinition, unit: !93)
// CHECK:STDOUT: !135 = !DILocation(line: 23, column: 31, scope: !132)
// CHECK:STDOUT: !136 = !DILocation(line: 23, column: 24, scope: !132)
// CHECK:STDOUT: !138 = !{!"p1 _ZTSN6Carbon4Main5YardsE", !79, i64 0}
// CHECK:STDOUT: !139 = !{!138, !138, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'carbon_calls_export.carbon'
// CHECK:STDOUT: source_filename = "carbon_calls_export.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.Other = type { i32 }
// CHECK:STDOUT: %"class.Carbon::Main::Inches" = type { i32 }
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z9MakeOtheri = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN3NumC2E5Other = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [76 x i8] c"carbon: C++ exception escaped into Carbon through `MakeOther`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.1 = private unnamed_addr constant [98 x i8] c"carbon: C++ exception escaped into Carbon through `Carbon::Main::Inches::operator+`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.2 = private unnamed_addr constant [75 x i8] c"carbon: C++ exception escaped into Carbon through `Num::Num`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Inches.Main(ptr sret({ i32 }) %return, i32 %n) #0 !dbg !144 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_49.2.value = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !150
// CHECK:STDOUT:   store i32 %n, ptr %.loc17_49.2.value, align 4, !dbg !150
// CHECK:STDOUT:   ret void, !dbg !151
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Inches.Main:AddWith.c4d0b4af48449641.Core"(ptr sret({ i32 }) %return, ptr %self, ptr %n) #0 !dbg !153 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_62.1.value = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !160
// CHECK:STDOUT:   %.loc21_62.2 = load i32, ptr %.loc21_62.1.value, align 4, !dbg !160
// CHECK:STDOUT:   %.loc21_72.1.v = getelementptr inbounds nuw i8, ptr %n, i64 0, !dbg !161
// CHECK:STDOUT:   %.loc21_72.2 = load i32, ptr %.loc21_72.1.v, align 4, !dbg !161
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc21_62.2, %.loc21_72.2, !dbg !160
// CHECK:STDOUT:   call void @_CMake.Inches.Main(ptr %return, i32 %Int.as.AddWith.impl.Op.call), !dbg !162
// CHECK:STDOUT:   ret void, !dbg !163
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !165 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc27_32.1.temp = alloca { i32 }, align 4, !dbg !168
// CHECK:STDOUT:   %.loc28_30.1.temp = alloca [4 x i8], align 4, !dbg !172
// CHECK:STDOUT:   %.loc28_13.1.temp = alloca { i32 }, align 4, !dbg !171
// CHECK:STDOUT:   %.loc28_30.3.temp = alloca [4 x i8], align 4, !dbg !172
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc27_32.1.temp), !dbg !168
// CHECK:STDOUT:   call void @_CMake.Inches.Main(ptr %.loc27_32.1.temp, i32 3), !dbg !168
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc28_30.1.temp), !dbg !172
// CHECK:STDOUT:   call void @_Z9MakeOtheri.carbon_thunk._(i32 2, ptr %.loc28_30.1.temp), !dbg !172
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc28_13.1.temp), !dbg !171
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc28_30.3.temp), !dbg !172
// CHECK:STDOUT:   call void @_ZN3NumC1E5Other.carbon_thunk._(ptr %.loc28_30.1.temp, ptr %.loc28_30.3.temp), !dbg !172
// CHECK:STDOUT:   call void @_ZNK6Carbon4Main6InchesplERK3Num.carbon_thunk.__(ptr %.loc27_32.1.temp, ptr %.loc28_30.3.temp, ptr %.loc28_13.1.temp), !dbg !171
// CHECK:STDOUT:   %.loc28_32.1.value = getelementptr inbounds nuw i8, ptr %.loc28_13.1.temp, i64 0, !dbg !173
// CHECK:STDOUT:   %.loc28_32.2 = load i32, ptr %.loc28_32.1.value, align 4, !dbg !173
// CHECK:STDOUT:   ret i32 %.loc28_32.2, !dbg !174
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z9MakeOtheri.carbon_thunk._(i32 noundef %v, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.addr = alloca i32, align 4
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store i32 %v, ptr %v.addr, align 4, !tbaa !78
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !183
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !183
// CHECK:STDOUT:   %1 = load i32, ptr %v.addr, align 4, !tbaa !78
// CHECK:STDOUT:   %call = invoke i32 @_Z9MakeOtheri(i32 noundef %1)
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
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 75) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #7
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %6 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %7 = extractvalue { ptr, i32 } %6, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %7) #8
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp:cpp_thunk.Inches.Main:AddWith.c4d0b4af48449641.Core"(ptr noundef nonnull align 4 dereferenceable(4) %self, ptr noundef nonnull align 4 dereferenceable(4) %_, ptr noundef nonnull align 4 dereferenceable(4) %_1) #2 !dbg !175 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.Inches.Main:AddWith.c4d0b4af48449641.Core"(ptr %_1, ptr %self, ptr %_), !dbg !180
// CHECK:STDOUT:   ret void, !dbg !180
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZNK6Carbon4Main6InchesplERK3Num.carbon_thunk.__(ptr noundef nonnull align 4 dereferenceable(4) %this, ptr noundef %0, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !187
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !189
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !187
// CHECK:STDOUT:   %1 = load ptr, ptr %return.addr, align 8, !tbaa !187
// CHECK:STDOUT:   %2 = load ptr, ptr %this.addr, align 8, !tbaa !187, !nonnull !84, !align !85
// CHECK:STDOUT:   %3 = load ptr, ptr %.addr, align 8, !tbaa !189
// CHECK:STDOUT:   %call = invoke i32 @_ZNK6Carbon4Main6InchesplERK3Num(ptr noundef nonnull align 4 dereferenceable(4) %2, ptr noundef nonnull align 4 dereferenceable(4) %3)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %1, i64 0
// CHECK:STDOUT:   store i32 %call, ptr %coerce.dive, align 4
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
// CHECK:STDOUT:   %7 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.1, i64 noundef 97) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #7
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %8 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %9 = extractvalue { ptr, i32 } %8, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %9) #8
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN3NumC1E5Other.carbon_thunk._(ptr noundef %o, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %agg.tmp = alloca %struct.Other, align 4
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %o, ptr %o.addr, align 8, !tbaa !183
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !189
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !189
// CHECK:STDOUT:   %1 = load ptr, ptr %o.addr, align 8, !tbaa !183
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %agg.tmp, ptr align 4 %1, i64 4, i1 false), !tbaa.struct !192
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %agg.tmp, i64 0
// CHECK:STDOUT:   %2 = load i32, ptr %coerce.dive, align 4
// CHECK:STDOUT:   invoke void @_ZN3NumC2E5Other(ptr noundef nonnull align 4 dereferenceable(4) %0, i32 %2)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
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
// CHECK:STDOUT:   %call = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.2, i64 noundef 74) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #7
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %7 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %8 = extractvalue { ptr, i32 } %7, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %8) #8
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local i32 @_Z9MakeOtheri(i32 noundef %v) #4 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %struct.Other, align 4
// CHECK:STDOUT:   %v.addr = alloca i32, align 4
// CHECK:STDOUT:   store i32 %v, ptr %v.addr, align 4, !tbaa !78
// CHECK:STDOUT:   %v1 = getelementptr inbounds nuw i8, ptr %retval, i64 0
// CHECK:STDOUT:   %0 = load i32, ptr %v.addr, align 4, !tbaa !78
// CHECK:STDOUT:   store i32 %0, ptr %v1, align 4, !tbaa !185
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
// CHECK:STDOUT: declare noundef i64 @write(i32 noundef, ptr noundef, i64 noundef) #2
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @__cxa_rethrow()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noinline noreturn nounwind uwtable
// CHECK:STDOUT: define linkonce_odr hidden void @__clang_call_terminate(ptr noundef %0) #5 comdat {
// CHECK:STDOUT:   %2 = call ptr @__cxa_begin_catch(ptr %0) #0
// CHECK:STDOUT:   call void @_ZSt9terminatev() #8
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZSt9terminatev()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal i32 @_ZNK6Carbon4Main6InchesplERK3Num(ptr noundef nonnull align 4 dereferenceable(4) %this, ptr noundef nonnull align 4 dereferenceable(4) %0) #1 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %"class.Carbon::Main::Inches", align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !187
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !189
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %1 = load ptr, ptr %.addr, align 8, !tbaa !189, !nonnull !84, !align !85
// CHECK:STDOUT:   call void @"_COp:cpp_thunk.Inches.Main:AddWith.c4d0b4af48449641.Core"(ptr noundef nonnull align 4 dereferenceable(4) %this1, ptr noundef nonnull align 4 dereferenceable(4) %1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %retval, i64 0
// CHECK:STDOUT:   %2 = load i32, ptr %coerce.dive, align 4
// CHECK:STDOUT:   ret i32 %2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN3NumC2E5Other(ptr noundef nonnull align 4 dereferenceable(4) %this, i32 %o.coerce) unnamed_addr #6 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o = alloca %struct.Other, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %o, i64 0
// CHECK:STDOUT:   store i32 %o.coerce, ptr %coerce.dive, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !189
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %v = getelementptr inbounds nuw i8, ptr %this1, i64 0
// CHECK:STDOUT:   %v2 = getelementptr inbounds nuw i8, ptr %o, i64 0
// CHECK:STDOUT:   %0 = load i32, ptr %v2, align 4, !tbaa !185
// CHECK:STDOUT:   store i32 %0, ptr %v, align 4, !tbaa !193
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 3, 2, 1, 0 }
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
// CHECK:STDOUT: attributes #4 = { inlinehint mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #7 = { noreturn }
// CHECK:STDOUT: attributes #8 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!141}
// CHECK:STDOUT: !llvm.module.flags = !{!86, !87, !88, !89, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!91}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !21 = !{!7, !7, !7}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !25 = !{null, !7, !7, !7}
// CHECK:STDOUT: !26 = !DISubroutineType(types: !25)
// CHECK:STDOUT: !27 = !{!6}
// CHECK:STDOUT: !28 = !DISubroutineType(types: !27)
// CHECK:STDOUT: !72 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !73 = !{!"omnipotent char", !72, i64 0}
// CHECK:STDOUT: !74 = !{!"int", !73, i64 0}
// CHECK:STDOUT: !78 = !{!74, !74, i64 0}
// CHECK:STDOUT: !79 = !{!"any pointer", !73, i64 0}
// CHECK:STDOUT: !84 = !{}
// CHECK:STDOUT: !85 = !{i64 4}
// CHECK:STDOUT: !86 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !87 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !88 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !89 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !90 = !{!"__libc_errno", !74, i64 0}
// CHECK:STDOUT: !91 = !{!90, !74, i64 0}
// CHECK:STDOUT: !140 = !DIFile(filename: "carbon_calls_export.carbon", directory: "")
// CHECK:STDOUT: !141 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !140, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !144 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Inches.Main", scope: null, file: !140, line: 17, type: !9, spFlags: DISPFlagDefinition, unit: !141, retainedNodes: !152)
// CHECK:STDOUT: !145 = !DILocalVariable(arg: 1, scope: !144, type: !6)
// CHECK:STDOUT: !150 = !DILocation(line: 17, column: 38, scope: !144)
// CHECK:STDOUT: !151 = !DILocation(line: 17, column: 31, scope: !144)
// CHECK:STDOUT: !152 = !{!145}
// CHECK:STDOUT: !153 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Inches.Main:AddWith.c4d0b4af48449641.Core", scope: null, file: !140, line: 21, type: !22, spFlags: DISPFlagDefinition, unit: !141, retainedNodes: !164)
// CHECK:STDOUT: !154 = !DILocalVariable(arg: 1, scope: !153, type: !7)
// CHECK:STDOUT: !155 = !DILocalVariable(arg: 2, scope: !153, type: !7)
// CHECK:STDOUT: !160 = !DILocation(line: 21, column: 58, scope: !153)
// CHECK:STDOUT: !161 = !DILocation(line: 21, column: 71, scope: !153)
// CHECK:STDOUT: !162 = !DILocation(line: 21, column: 46, scope: !153)
// CHECK:STDOUT: !163 = !DILocation(line: 21, column: 39, scope: !153)
// CHECK:STDOUT: !164 = !{!154, !155}
// CHECK:STDOUT: !165 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !140, line: 26, type: !28, spFlags: DISPFlagDefinition, unit: !141)
// CHECK:STDOUT: !168 = !DILocation(line: 27, column: 19, scope: !165)
// CHECK:STDOUT: !171 = !DILocation(line: 28, column: 11, scope: !165)
// CHECK:STDOUT: !172 = !DILocation(line: 28, column: 15, scope: !165)
// CHECK:STDOUT: !173 = !DILocation(line: 28, column: 10, scope: !165)
// CHECK:STDOUT: !174 = !DILocation(line: 28, column: 3, scope: !165)
// CHECK:STDOUT: !175 = distinct !DISubprogram(name: "Op", linkageName: "_COp:cpp_thunk.Inches.Main:AddWith.c4d0b4af48449641.Core", scope: null, file: !140, line: 20, type: !26, spFlags: DISPFlagDefinition, unit: !141, retainedNodes: !181)
// CHECK:STDOUT: !176 = !DILocalVariable(arg: 1, scope: !175, type: !7)
// CHECK:STDOUT: !177 = !DILocalVariable(arg: 2, scope: !175, type: !7)
// CHECK:STDOUT: !178 = !DILocalVariable(arg: 3, scope: !175, type: !7)
// CHECK:STDOUT: !180 = !DILocation(line: 21, column: 3, scope: !175)
// CHECK:STDOUT: !181 = !{!176, !177, !178}
// CHECK:STDOUT: !182 = !{!"p1 _ZTS5Other", !79, i64 0}
// CHECK:STDOUT: !183 = !{!182, !182, i64 0}
// CHECK:STDOUT: !184 = !{!"_ZTS5Other", !74, i64 0}
// CHECK:STDOUT: !185 = !{!184, !74, i64 0}
// CHECK:STDOUT: !186 = !{!"p1 _ZTSN6Carbon4Main6InchesE", !79, i64 0}
// CHECK:STDOUT: !187 = !{!186, !186, i64 0}
// CHECK:STDOUT: !188 = !{!"p1 _ZTS3Num", !79, i64 0}
// CHECK:STDOUT: !189 = !{!188, !188, i64 0}
// CHECK:STDOUT: !191 = !{!"_ZTS3Num", !74, i64 0}
// CHECK:STDOUT: !192 = !{i64 0, i64 4, !78}
// CHECK:STDOUT: !193 = !{!191, !74, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'operator_and_named_member.carbon'
// CHECK:STDOUT: source_filename = "operator_and_named_member.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z11NegateTwiceRKN6Carbon4Main3NumE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [78 x i8] c"carbon: C++ exception escaped into Carbon through `NegateTwice`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_COp.Num.Main:Negate.Core"(ptr %self) #0 !dbg !200 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_38.1.value = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !205
// CHECK:STDOUT:   %.loc9_38.2 = load i32, ptr %.loc9_38.1.value, align 4, !dbg !205
// CHECK:STDOUT:   %Int.as.Negate.impl.Op.call = sub i32 0, %.loc9_38.2, !dbg !206
// CHECK:STDOUT:   ret i32 %Int.as.Negate.impl.Op.call, !dbg !207
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp:cpp_thunk.Num.Main:Negate.Core"(ptr noundef nonnull align 4 dereferenceable(4) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #1 !dbg !209 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Num.as.Negate.impl.Op.call = call i32 @"_COp.Num.Main:Negate.Core"(ptr %self), !dbg !213
// CHECK:STDOUT:   store i32 %Num.as.Negate.impl.Op.call, ptr %_, align 4, !dbg !212
// CHECK:STDOUT:   ret void, !dbg !213
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp:cpp_thunk.Num.Main"(ptr noundef nonnull align 4 dereferenceable(4) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #1 !dbg !215 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Num.as.Negate.impl.Op.call = call i32 @"_COp.Num.Main:Negate.Core"(ptr %self), !dbg !218
// CHECK:STDOUT:   store i32 %Num.as.Negate.impl.Op.call, ptr %_, align 4, !dbg !218
// CHECK:STDOUT:   ret void, !dbg !218
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CRunNum.Main(ptr %n) #0 !dbg !220 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %NegateTwice__carbon_thunk.call = call i32 @_Z11NegateTwiceRKN6Carbon4Main3NumE.carbon_thunk._(ptr %n), !dbg !226
// CHECK:STDOUT:   ret i32 %NegateTwice__carbon_thunk.call, !dbg !227
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_Z11NegateTwiceRKN6Carbon4Main3NumE.carbon_thunk._(ptr noundef %n) #2 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %n.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %n, ptr %n.addr, align 8, !tbaa !230
// CHECK:STDOUT:   %0 = load ptr, ptr %n.addr, align 8, !tbaa !230
// CHECK:STDOUT:   %call = invoke noundef i32 @_Z11NegateTwiceRKN6Carbon4Main3NumE(ptr noundef nonnull align 4 dereferenceable(4) %0)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   ret i32 %call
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
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 77) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #5
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %5 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %6 = extractvalue { ptr, i32 } %5, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %6) #6
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z11NegateTwiceRKN6Carbon4Main3NumE(ptr noundef nonnull align 4 dereferenceable(4) %n) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %n.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %n, ptr %n.addr, align 8, !tbaa !230
// CHECK:STDOUT:   %0 = load ptr, ptr %n.addr, align 8, !tbaa !230, !nonnull !84, !align !85
// CHECK:STDOUT:   %call = call noundef i32 @_ZNK6Carbon4Main3NumngEv(ptr noundef nonnull align 4 dereferenceable(4) %0)
// CHECK:STDOUT:   %1 = load ptr, ptr %n.addr, align 8, !tbaa !230, !nonnull !84, !align !85
// CHECK:STDOUT:   %call1 = call noundef i32 @_ZNK6Carbon4Main3Num2OpEv(ptr noundef nonnull align 4 dereferenceable(4) %1)
// CHECK:STDOUT:   %add = add nsw i32 %call, %call1
// CHECK:STDOUT:   ret i32 %add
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
// CHECK:STDOUT:   call void @_ZSt9terminatev() #6
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZSt9terminatev()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main3NumngEv(ptr noundef nonnull align 4 dereferenceable(4) %this) #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !230
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_COp:cpp_thunk.Num.Main:Negate.Core"(ptr noundef nonnull align 4 dereferenceable(4) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main3Num2OpEv(ptr noundef nonnull align 4 dereferenceable(4) %this) #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !230
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_COp:cpp_thunk.Num.Main"(ptr noundef nonnull align 4 dereferenceable(4) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { inlinehint mustprogress uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { noreturn }
// CHECK:STDOUT: attributes #6 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!195}
// CHECK:STDOUT: !llvm.module.flags = !{!86, !87, !88, !89, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!91}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !72 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !73 = !{!"omnipotent char", !72, i64 0}
// CHECK:STDOUT: !74 = !{!"int", !73, i64 0}
// CHECK:STDOUT: !79 = !{!"any pointer", !73, i64 0}
// CHECK:STDOUT: !84 = !{}
// CHECK:STDOUT: !85 = !{i64 4}
// CHECK:STDOUT: !86 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !87 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !88 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !89 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !90 = !{!"__libc_errno", !74, i64 0}
// CHECK:STDOUT: !91 = !{!90, !74, i64 0}
// CHECK:STDOUT: !194 = !DIFile(filename: "operator_and_named_member.carbon", directory: "")
// CHECK:STDOUT: !195 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !194, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !196 = !{!6, !7}
// CHECK:STDOUT: !197 = !DISubroutineType(types: !196)
// CHECK:STDOUT: !198 = !{null, !7, !6}
// CHECK:STDOUT: !199 = !DISubroutineType(types: !198)
// CHECK:STDOUT: !200 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Num.Main:Negate.Core", scope: null, file: !194, line: 9, type: !197, spFlags: DISPFlagDefinition, unit: !195, retainedNodes: !208)
// CHECK:STDOUT: !201 = !DILocalVariable(arg: 1, scope: !200, type: !7)
// CHECK:STDOUT: !205 = !DILocation(line: 9, column: 34, scope: !200)
// CHECK:STDOUT: !206 = !DILocation(line: 9, column: 33, scope: !200)
// CHECK:STDOUT: !207 = !DILocation(line: 9, column: 26, scope: !200)
// CHECK:STDOUT: !208 = !{!201}
// CHECK:STDOUT: !209 = distinct !DISubprogram(name: "Op", linkageName: "_COp:cpp_thunk.Num.Main:Negate.Core", scope: null, file: !194, line: 8, type: !199, spFlags: DISPFlagDefinition, unit: !195, retainedNodes: !214)
// CHECK:STDOUT: !210 = !DILocalVariable(arg: 1, scope: !209, type: !7)
// CHECK:STDOUT: !211 = !DILocalVariable(arg: 2, scope: !209, type: !6)
// CHECK:STDOUT: !212 = !DILocation(line: 8, column: 3, scope: !209)
// CHECK:STDOUT: !213 = !DILocation(line: 9, column: 5, scope: !209)
// CHECK:STDOUT: !214 = !{!210, !211}
// CHECK:STDOUT: !215 = distinct !DISubprogram(name: "Op", linkageName: "_COp:cpp_thunk.Num.Main", scope: null, file: !194, line: 9, type: !199, spFlags: DISPFlagDefinition, unit: !195, retainedNodes: !219)
// CHECK:STDOUT: !216 = !DILocalVariable(arg: 1, scope: !215, type: !7)
// CHECK:STDOUT: !217 = !DILocalVariable(arg: 2, scope: !215, type: !6)
// CHECK:STDOUT: !218 = !DILocation(line: 9, column: 5, scope: !215)
// CHECK:STDOUT: !219 = !{!216, !217}
// CHECK:STDOUT: !220 = distinct !DISubprogram(name: "RunNum", linkageName: "_CRunNum.Main", scope: null, file: !194, line: 17, type: !197, spFlags: DISPFlagDefinition, unit: !195, retainedNodes: !228)
// CHECK:STDOUT: !221 = !DILocalVariable(arg: 1, scope: !220, type: !7)
// CHECK:STDOUT: !226 = !DILocation(line: 17, column: 35, scope: !220)
// CHECK:STDOUT: !227 = !DILocation(line: 17, column: 28, scope: !220)
// CHECK:STDOUT: !228 = !{!221}
// CHECK:STDOUT: !229 = !{!"p1 _ZTSN6Carbon4Main3NumE", !79, i64 0}
// CHECK:STDOUT: !230 = !{!229, !229, i64 0}
// CHECK:STDOUT:
