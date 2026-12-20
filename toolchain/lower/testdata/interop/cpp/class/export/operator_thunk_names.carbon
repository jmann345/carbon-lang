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

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'meters.carbon'
// CHECK:STDOUT: source_filename = "meters.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Meters.Main(ptr sret({ i32 }) %return, i32 %n) #0 !dbg !10 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_49.2.value = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !16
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
// CHECK:STDOUT:   %.loc8_47.2.value = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !35
// CHECK:STDOUT:   store i32 %n, ptr %.loc8_47.2.value, align 4, !dbg !35
// CHECK:STDOUT:   ret void, !dbg !36
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Meters.Main:AddWith.d288aa3b7e8bad8d.Core"(ptr sret({ i32 }) %return, ptr %self, ptr %other) #0 !dbg !38 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_28.1.value = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !45
// CHECK:STDOUT:   %.loc14_28.2 = load i32, ptr %.loc14_28.1.value, align 4, !dbg !45
// CHECK:STDOUT:   %.loc14_42.1.value = getelementptr inbounds nuw { i32 }, ptr %other, i32 0, i32 0, !dbg !46
// CHECK:STDOUT:   %.loc14_42.2 = load i32, ptr %.loc14_42.1.value, align 4, !dbg !46
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc14_28.2, %.loc14_42.2, !dbg !45
// CHECK:STDOUT:   call void @_CMake.Meters.Main(ptr %return, i32 %Int.as.AddWith.impl.Op.call), !dbg !47
// CHECK:STDOUT:   ret void, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMake.Meters.Main(ptr sret({ i32 }), i32)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake__carbon_thunk.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %_, ptr noundef nonnull align 4 dereferenceable(4) %_1) #1 !dbg !50 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.2 = load i32, ptr %_, align 4, !dbg !53
// CHECK:STDOUT:   call void @_CMake.Meters.Main(ptr %_1, i32 %.2), !dbg !53
// CHECK:STDOUT:   ret void, !dbg !53
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake__carbon_thunk.Feet.Main(ptr noundef nonnull align 4 dereferenceable(4) %_, ptr noundef nonnull align 4 dereferenceable(4) %_1) #1 !dbg !55 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_27.2 = load i32, ptr %_, align 4, !dbg !58
// CHECK:STDOUT:   call void @_CMake.Feet.Main(ptr %_1, i32 %.loc8_27.2), !dbg !58
// CHECK:STDOUT:   ret void, !dbg !58
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_COp__carbon_thunk.AddWith.5bedc2037831ccd1.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %self, ptr noundef nonnull align 4 dereferenceable(4) %_, ptr noundef nonnull align 4 dereferenceable(4) %_1) #1 !dbg !60 {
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
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ref.tmp) #0
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ref.tmp1) #0
// CHECK:STDOUT:   %call = call i32 @_ZN6Carbon4Main6Meters4MakeEi(i32 noundef 1)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw %"class.Carbon::Main::Meters", ptr %ref.tmp1, i32 0, i32 0
// CHECK:STDOUT:   store i32 %call, ptr %coerce.dive, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ref.tmp2) #0
// CHECK:STDOUT:   %call3 = call i32 @_ZN6Carbon4Main4Feet4MakeEi(i32 noundef 2)
// CHECK:STDOUT:   %coerce.dive4 = getelementptr inbounds nuw %"class.Carbon::Main::Feet", ptr %ref.tmp2, i32 0, i32 0
// CHECK:STDOUT:   store i32 %call3, ptr %coerce.dive4, align 4
// CHECK:STDOUT:   %call5 = call i32 @_ZNK6Carbon4Main6MetersplERKNS0_4FeetE(ptr noundef nonnull align 4 dereferenceable(4) %ref.tmp1, ptr noundef nonnull align 4 dereferenceable(4) %ref.tmp2)
// CHECK:STDOUT:   %coerce.dive6 = getelementptr inbounds nuw %"class.Carbon::Main::Meters", ptr %ref.tmp, i32 0, i32 0
// CHECK:STDOUT:   store i32 %call5, ptr %coerce.dive6, align 4
// CHECK:STDOUT:   %value = getelementptr inbounds nuw %"class.Carbon::Main::Meters", ptr %ref.tmp, i32 0, i32 0
// CHECK:STDOUT:   %0 = load i32, ptr %value, align 4, !tbaa !77
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %ref.tmp2) #0
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %ref.tmp1) #0
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %ref.tmp) #0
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
// CHECK:STDOUT:   call void @_CMake__carbon_thunk.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %.addr, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw %"class.Carbon::Main::Meters", ptr %retval, i32 0, i32 0
// CHECK:STDOUT:   %1 = load i32, ptr %coerce.dive, align 4
// CHECK:STDOUT:   ret i32 %1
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
// CHECK:STDOUT:   call void @_COp__carbon_thunk.AddWith.5bedc2037831ccd1.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %this1, ptr noundef nonnull align 4 dereferenceable(4) %1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw %"class.Carbon::Main::Meters", ptr %retval, i32 0, i32 0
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
// CHECK:STDOUT:   call void @_CMake__carbon_thunk.Feet.Main(ptr noundef nonnull align 4 dereferenceable(4) %.addr, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw %"class.Carbon::Main::Feet", ptr %retval, i32 0, i32 0
// CHECK:STDOUT:   %1 = load i32, ptr %coerce.dive, align 4
// CHECK:STDOUT:   ret i32 %1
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
// CHECK:STDOUT: !50 = distinct !DISubprogram(name: "Make__carbon_thunk", linkageName: "_CMake__carbon_thunk.Meters.Main", scope: null, file: !4, line: 5, type: !24, spFlags: DISPFlagDefinition, unit: !20, retainedNodes: !54)
// CHECK:STDOUT: !51 = !DILocalVariable(arg: 1, scope: !50, type: !6)
// CHECK:STDOUT: !52 = !DILocalVariable(arg: 2, scope: !50, type: !7)
// CHECK:STDOUT: !53 = !DILocation(line: 5, column: 3, scope: !50)
// CHECK:STDOUT: !54 = !{!51, !52}
// CHECK:STDOUT: !55 = distinct !DISubprogram(name: "Make__carbon_thunk", linkageName: "_CMake__carbon_thunk.Feet.Main", scope: null, file: !19, line: 8, type: !24, spFlags: DISPFlagDefinition, unit: !20, retainedNodes: !59)
// CHECK:STDOUT: !56 = !DILocalVariable(arg: 1, scope: !55, type: !6)
// CHECK:STDOUT: !57 = !DILocalVariable(arg: 2, scope: !55, type: !7)
// CHECK:STDOUT: !58 = !DILocation(line: 8, column: 3, scope: !55)
// CHECK:STDOUT: !59 = !{!56, !57}
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "Op__carbon_thunk.AddWith.5bedc2037831ccd1", linkageName: "_COp__carbon_thunk.AddWith.5bedc2037831ccd1.Meters.Main", scope: null, file: !19, line: 12, type: !26, spFlags: DISPFlagDefinition, unit: !20, retainedNodes: !66)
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
// CHECK:STDOUT:   %.loc8_48.2.value = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !100
// CHECK:STDOUT:   store i32 %n, ptr %.loc8_48.2.value, align 4, !dbg !100
// CHECK:STDOUT:   ret void, !dbg !101
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Meters.Main:AddWith.7a1eea552d30b374.Core"(ptr sret({ i32 }) %return, ptr %self, ptr %other) #0 !dbg !103 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_28.1.value = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !110
// CHECK:STDOUT:   %.loc13_28.2 = load i32, ptr %.loc13_28.1.value, align 4, !dbg !110
// CHECK:STDOUT:   %.loc13_42.1.value = getelementptr inbounds nuw { i32 }, ptr %other, i32 0, i32 0, !dbg !111
// CHECK:STDOUT:   %.loc13_42.2 = load i32, ptr %.loc13_42.1.value, align 4, !dbg !111
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc13_28.2, %.loc13_42.2, !dbg !110
// CHECK:STDOUT:   call void @_CMake.Meters.Main(ptr %return, i32 %Int.as.AddWith.impl.Op.call), !dbg !112
// CHECK:STDOUT:   ret void, !dbg !113
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMake.Meters.Main(ptr sret({ i32 }), i32)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake__carbon_thunk.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %_, ptr noundef nonnull align 4 dereferenceable(4) %_1) #1 !dbg !115 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.2 = load i32, ptr %_, align 4, !dbg !118
// CHECK:STDOUT:   call void @_CMake.Meters.Main(ptr %_1, i32 %.2), !dbg !118
// CHECK:STDOUT:   ret void, !dbg !118
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake__carbon_thunk.Yards.Main(ptr noundef nonnull align 4 dereferenceable(4) %_, ptr noundef nonnull align 4 dereferenceable(4) %_1) #1 !dbg !120 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_28.2 = load i32, ptr %_, align 4, !dbg !123
// CHECK:STDOUT:   call void @_CMake.Yards.Main(ptr %_1, i32 %.loc8_28.2), !dbg !123
// CHECK:STDOUT:   ret void, !dbg !123
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_COp__carbon_thunk.AddWith.10dbd6a6e30cf672.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %self, ptr noundef nonnull align 4 dereferenceable(4) %_, ptr noundef nonnull align 4 dereferenceable(4) %_1) #1 !dbg !125 {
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
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ref.tmp) #0
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ref.tmp1) #0
// CHECK:STDOUT:   %call = call i32 @_ZN6Carbon4Main6Meters4MakeEi(i32 noundef 1)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw %"class.Carbon::Main::Meters.6", ptr %ref.tmp1, i32 0, i32 0
// CHECK:STDOUT:   store i32 %call, ptr %coerce.dive, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ref.tmp2) #0
// CHECK:STDOUT:   %call3 = call i32 @_ZN6Carbon4Main5Yards4MakeEi(i32 noundef 2)
// CHECK:STDOUT:   %coerce.dive4 = getelementptr inbounds nuw %"class.Carbon::Main::Yards", ptr %ref.tmp2, i32 0, i32 0
// CHECK:STDOUT:   store i32 %call3, ptr %coerce.dive4, align 4
// CHECK:STDOUT:   %call5 = call i32 @_ZNK6Carbon4Main6MetersplERKNS0_5YardsE(ptr noundef nonnull align 4 dereferenceable(4) %ref.tmp1, ptr noundef nonnull align 4 dereferenceable(4) %ref.tmp2)
// CHECK:STDOUT:   %coerce.dive6 = getelementptr inbounds nuw %"class.Carbon::Main::Meters.6", ptr %ref.tmp, i32 0, i32 0
// CHECK:STDOUT:   store i32 %call5, ptr %coerce.dive6, align 4
// CHECK:STDOUT:   %value = getelementptr inbounds nuw %"class.Carbon::Main::Meters.6", ptr %ref.tmp, i32 0, i32 0
// CHECK:STDOUT:   %0 = load i32, ptr %value, align 4, !tbaa !77
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %ref.tmp2) #0
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %ref.tmp1) #0
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %ref.tmp) #0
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
// CHECK:STDOUT:   call void @_CMake__carbon_thunk.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %.addr, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw %"class.Carbon::Main::Meters.6", ptr %retval, i32 0, i32 0
// CHECK:STDOUT:   %1 = load i32, ptr %coerce.dive, align 4
// CHECK:STDOUT:   ret i32 %1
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
// CHECK:STDOUT:   call void @_COp__carbon_thunk.AddWith.10dbd6a6e30cf672.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %this1, ptr noundef nonnull align 4 dereferenceable(4) %1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw %"class.Carbon::Main::Meters.6", ptr %retval, i32 0, i32 0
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
// CHECK:STDOUT:   call void @_CMake__carbon_thunk.Yards.Main(ptr noundef nonnull align 4 dereferenceable(4) %.addr, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw %"class.Carbon::Main::Yards", ptr %retval, i32 0, i32 0
// CHECK:STDOUT:   %1 = load i32, ptr %coerce.dive, align 4
// CHECK:STDOUT:   ret i32 %1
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
// CHECK:STDOUT: !115 = distinct !DISubprogram(name: "Make__carbon_thunk", linkageName: "_CMake__carbon_thunk.Meters.Main", scope: null, file: !4, line: 5, type: !24, spFlags: DISPFlagDefinition, unit: !93, retainedNodes: !119)
// CHECK:STDOUT: !116 = !DILocalVariable(arg: 1, scope: !115, type: !6)
// CHECK:STDOUT: !117 = !DILocalVariable(arg: 2, scope: !115, type: !7)
// CHECK:STDOUT: !118 = !DILocation(line: 5, column: 3, scope: !115)
// CHECK:STDOUT: !119 = !{!116, !117}
// CHECK:STDOUT: !120 = distinct !DISubprogram(name: "Make__carbon_thunk", linkageName: "_CMake__carbon_thunk.Yards.Main", scope: null, file: !92, line: 8, type: !24, spFlags: DISPFlagDefinition, unit: !93, retainedNodes: !124)
// CHECK:STDOUT: !121 = !DILocalVariable(arg: 1, scope: !120, type: !6)
// CHECK:STDOUT: !122 = !DILocalVariable(arg: 2, scope: !120, type: !7)
// CHECK:STDOUT: !123 = !DILocation(line: 8, column: 3, scope: !120)
// CHECK:STDOUT: !124 = !{!121, !122}
// CHECK:STDOUT: !125 = distinct !DISubprogram(name: "Op__carbon_thunk.AddWith.10dbd6a6e30cf672", linkageName: "_COp__carbon_thunk.AddWith.10dbd6a6e30cf672.Meters.Main", scope: null, file: !92, line: 11, type: !26, spFlags: DISPFlagDefinition, unit: !93, retainedNodes: !131)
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
