// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/globals_carbon_defined.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/globals_carbon_defined.carbon

// The F8a mechanism probe for defect TA-D3 (fork/f008/plan.md §2.1/§2.3):
// CARBON-defined file-scope globals of imported C++ class types — the
// SPECIALIZATION-typed shape that was measured to compile but link with
// `undefined symbol: _Cgcount.Main.1` (real `<atomic>`,
// fork/design-sprint/threading-atomics.md:103), next to the plain
// imported-class control that links fine (matrix row 14). The autoupdated
// IR dump shows, in a reviewed diff, whether `g`'s global is one defined
// object, a bare declaration missed by the definition walk, or a duplicate
// `.1`-suffixed pair — distinguishing fix-site hypotheses H1-H3. Dump-only:
// this golden never LINKS, so it cannot adjudicate H0 ("fixed upstream");
// H0 is settled by F8c's first-step runner run of the real-header pair
// cpp_atomic_global_counter_diff (plan §2.3, adjudication D). The imported
// direction (C++-owned globals, no Carbon-side definition emitted) is
// covered by globals.carbon and must not move (plan §5 R-5).
//
// The third split (added at F8c) mirrors the failing pair's full shape —
// member CALLS on the specialization-typed global from more than one
// function — which the field-access split does not exercise; its pin is
// described at the split.

// --- box.h

template <typename T> struct Box {
  T value;
};

struct Plain {
  int n;
};

// --- carbon_defined_globals.carbon

library "[[@TEST_NAME]]";

import Cpp library "box.h";

// The defect shape: a file-scope Carbon var typed by an imported C++
// template specialization.
var g: Cpp.Box(i32);

// The control: a plain imported-class-typed Carbon global.
var m: Cpp.Plain;

fn ReadSpecialized() -> i32 {
  return g.value;
}

fn ReadPlain() -> i32 {
  return m.n;
}

// --- counter.h

template <typename T> struct Counter {
  T value;
  void store(T v) { value = v; }
  T fetch_add(T v) {
    T old = value;
    value += v;
    return old;
  }
  T load() { return value; }
};

// --- carbon_defined_member_calls.carbon

library "[[@TEST_NAME]]";

import Cpp library "counter.h";

// The failing conformance pair's shape (fork/f008/plan.md §2.3;
// cpp_atomic_global_counter_diff): a file-scope Carbon var typed by an
// imported C++ template SPECIALIZATION whose members the Carbon side CALLS,
// from more than one function — the ingredient the field-access split above
// lacks. The measured defect bound each function's thunk-call references to
// a fresh `.N`-renamed duplicate of the global (`undefined symbol:
// _Ctotal.Main.2` / `.3`, adjudication run 2026-08-17) while the definition
// stayed on another object. The pin (plan §5 R-4): the dump must contain the
// DEFINITION `@_Ctotal.Main = global ...` and every reference must use that
// SAME symbol; a reference to a symbol no definition carries, or any
// `.N`-suffixed duplicate of the global, falsifies the fix.
var total: Cpp.Counter(i32);

// Mirrors the pair's `Bump` (there, run on bridge-spawned threads).
fn Bump() { total.fetch_add(1); }

// Mirrors the pair's `Run`: a second function calling members on the same
// global — the measured shape diverged per function.
fn Run() -> i32 {
  total.store(20);
  Bump();
  return total.load();
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'carbon_defined_globals.carbon'
// CHECK:STDOUT: source_filename = "carbon_defined_globals.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Cg.Main = global [4 x i8] zeroinitializer, align 4
// CHECK:STDOUT: @_Cm.Main = global [4 x i8] zeroinitializer, align 4
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN3BoxIiEC1Ev.carbon_thunk.(ptr noundef %return) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !65
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !65
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_COp:thunk:Default.652492629afea138.Core:Box.Cpp"(ptr sret([4 x i8]) %return) #1 !dbg !31 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_ZN3BoxIiEC1Ev.carbon_thunk.(ptr %return), !dbg !32
// CHECK:STDOUT:   ret void, !dbg !32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN5PlainC1Ev.carbon_thunk.(ptr noundef %return) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !67
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !67
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_COp:thunk:Default.76763489ed3696d2.Core:Plain.Cpp"(ptr sret([4 x i8]) %return) #1 !dbg !33 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_ZN5PlainC1Ev.carbon_thunk.(ptr %return), !dbg !34
// CHECK:STDOUT:   ret void, !dbg !34
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadSpecialized.Main() #2 !dbg !35 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_11.2 = load i32, ptr @_Cg.Main, align 4, !dbg !38
// CHECK:STDOUT:   ret i32 %.loc14_11.2, !dbg !39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadPlain.Main() #2 !dbg !40 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc18_11.2 = load i32, ptr @_Cm.Main, align 4, !dbg !43
// CHECK:STDOUT:   ret i32 %.loc18_11.2, !dbg !44
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #2 !dbg !47 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.b71acf8f520c2a8b:DefaultOrUnformed.Core.a42d5198b84d10a4"(ptr @_Cg.Main), !dbg !48
// CHECK:STDOUT:   call void @"_COp.b71acf8f520c2a8b:DefaultOrUnformed.Core.5b56c200f0e5e4e5"(ptr @_Cm.Main), !dbg !49
// CHECK:STDOUT:   ret void, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.b71acf8f520c2a8b:DefaultOrUnformed.Core.a42d5198b84d10a4"(ptr sret([4 x i8]) %return) #2 !dbg !51 {
// CHECK:STDOUT:   call void @"_COp:thunk:Default.652492629afea138.Core:Box.Cpp"(ptr %return), !dbg !54
// CHECK:STDOUT:   ret void, !dbg !55
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.b71acf8f520c2a8b:DefaultOrUnformed.Core.5b56c200f0e5e4e5"(ptr sret([4 x i8]) %return) #2 !dbg !56 {
// CHECK:STDOUT:   call void @"_COp:thunk:Default.76763489ed3696d2.Core:Plain.Cpp"(ptr %return), !dbg !59
// CHECK:STDOUT:   ret void, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!68, !69, !70, !71, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!74}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "min_prelude/parts/default.carbon", directory: "")
// CHECK:STDOUT: !20 = !DIFile(filename: "carbon_defined_globals.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !26 = !{!23}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = !{!22}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !30 = !DIFile(filename: "./box.h", directory: "")
// CHECK:STDOUT: !31 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:Default.652492629afea138.Core:Box.Cpp", scope: null, file: !30, line: 2, type: !27, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !32 = !DILocation(line: 2, column: 30, scope: !31)
// CHECK:STDOUT: !33 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:Default.76763489ed3696d2.Core:Plain.Cpp", scope: null, file: !30, line: 6, type: !27, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !34 = !DILocation(line: 6, column: 8, scope: !33)
// CHECK:STDOUT: !35 = distinct !DISubprogram(name: "ReadSpecialized", linkageName: "_CReadSpecialized.Main", scope: null, file: !20, line: 13, type: !29, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !38 = !DILocation(line: 14, column: 10, scope: !35)
// CHECK:STDOUT: !39 = !DILocation(line: 14, column: 3, scope: !35)
// CHECK:STDOUT: !40 = distinct !DISubprogram(name: "ReadPlain", linkageName: "_CReadPlain.Main", scope: null, file: !20, line: 17, type: !29, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !43 = !DILocation(line: 18, column: 10, scope: !40)
// CHECK:STDOUT: !44 = !DILocation(line: 18, column: 3, scope: !40)
// CHECK:STDOUT: !45 = !{null}
// CHECK:STDOUT: !46 = !DISubroutineType(types: !45)
// CHECK:STDOUT: !47 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !20, type: !46, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !48 = !DILocation(line: 8, column: 1, scope: !47)
// CHECK:STDOUT: !49 = !DILocation(line: 11, column: 1, scope: !47)
// CHECK:STDOUT: !50 = !DILocation(line: 0, scope: !47)
// CHECK:STDOUT: !51 = distinct !DISubprogram(name: "Op", linkageName: "_COp.b71acf8f520c2a8b:DefaultOrUnformed.Core.a42d5198b84d10a4", scope: null, file: !4, line: 9, type: !27, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !54 = !DILocation(line: 9, column: 28, scope: !51)
// CHECK:STDOUT: !55 = !DILocation(line: 9, column: 21, scope: !51)
// CHECK:STDOUT: !56 = distinct !DISubprogram(name: "Op", linkageName: "_COp.b71acf8f520c2a8b:DefaultOrUnformed.Core.5b56c200f0e5e4e5", scope: null, file: !4, line: 9, type: !27, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !59 = !DILocation(line: 9, column: 28, scope: !56)
// CHECK:STDOUT: !60 = !DILocation(line: 9, column: 21, scope: !56)
// CHECK:STDOUT: !61 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !62 = !{!"omnipotent char", !61, i64 0}
// CHECK:STDOUT: !63 = !{!"any pointer", !62, i64 0}
// CHECK:STDOUT: !64 = !{!"p1 _ZTS3BoxIiE", !63, i64 0}
// CHECK:STDOUT: !65 = !{!64, !64, i64 0}
// CHECK:STDOUT: !66 = !{!"p1 _ZTS5Plain", !63, i64 0}
// CHECK:STDOUT: !67 = !{!66, !66, i64 0}
// CHECK:STDOUT: !68 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !69 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !70 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !71 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !72 = !{!"int", !62, i64 0}
// CHECK:STDOUT: !73 = !{!"__libc_errno", !72, i64 0}
// CHECK:STDOUT: !74 = !{!73, !72, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'carbon_defined_member_calls.carbon'
// CHECK:STDOUT: source_filename = "carbon_defined_member_calls.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN7CounterIiE9fetch_addEi = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN7CounterIiE5storeEi = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN7CounterIiE4loadEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_Ctotal.Main = global [4 x i8] zeroinitializer, align 4
// CHECK:STDOUT: @.str = private unnamed_addr constant [90 x i8] c"carbon: C++ exception escaped into Carbon through `Counter<int>::fetch_add`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.1 = private unnamed_addr constant [86 x i8] c"carbon: C++ exception escaped into Carbon through `Counter<int>::store`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.2 = private unnamed_addr constant [85 x i8] c"carbon: C++ exception escaped into Carbon through `Counter<int>::load`; terminating\0A\00", align 1
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN7CounterIiEC1Ev.carbon_thunk.(ptr noundef %return) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !105
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !105
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_COp:thunk:Default.e327aedc91a14804.Core:Counter.Cpp"(ptr sret([4 x i8]) %return) #1 !dbg !84 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_ZN7CounterIiEC1Ev.carbon_thunk.(ptr %return), !dbg !85
// CHECK:STDOUT:   ret void, !dbg !85
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CBump.Main() #2 !dbg !86 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %fetch_add__carbon_thunk.call = call i32 @_ZN7CounterIiE9fetch_addEi.carbon_thunk.r_(ptr @_Ctotal.Main, i32 1), !dbg !87
// CHECK:STDOUT:   ret void, !dbg !88
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZN7CounterIiE9fetch_addEi.carbon_thunk.r_(ptr noundef nonnull align 4 dereferenceable(4) %this, i32 noundef %v) #0 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %v.addr = alloca i32, align 4
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !105
// CHECK:STDOUT:   store i32 %v, ptr %v.addr, align 4, !tbaa !106
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !105, !nonnull !108, !align !109
// CHECK:STDOUT:   %1 = load i32, ptr %v.addr, align 4, !tbaa !106
// CHECK:STDOUT:   %call = invoke noundef i32 @_ZN7CounterIiE9fetch_addEi(ptr noundef nonnull align 4 dereferenceable(4) %0, i32 noundef %1)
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
// CHECK:STDOUT:   %5 = call ptr @__cxa_begin_catch(ptr %exn) #2
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 89) #2
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #7
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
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
// CHECK:STDOUT: define i32 @main() #2 !dbg !89 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_ZN7CounterIiE5storeEi.carbon_thunk.r_(ptr @_Ctotal.Main, i32 20), !dbg !92
// CHECK:STDOUT:   call void @_CBump.Main(), !dbg !93
// CHECK:STDOUT:   %load__carbon_thunk.call = call i32 @_ZN7CounterIiE4loadEv.carbon_thunk.r(ptr @_Ctotal.Main), !dbg !94
// CHECK:STDOUT:   ret i32 %load__carbon_thunk.call, !dbg !95
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN7CounterIiE5storeEi.carbon_thunk.r_(ptr noundef nonnull align 4 dereferenceable(4) %this, i32 noundef %v) #0 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %v.addr = alloca i32, align 4
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !105
// CHECK:STDOUT:   store i32 %v, ptr %v.addr, align 4, !tbaa !106
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !105, !nonnull !108, !align !109
// CHECK:STDOUT:   %1 = load i32, ptr %v.addr, align 4, !tbaa !106
// CHECK:STDOUT:   invoke void @_ZN7CounterIiE5storeEi(ptr noundef nonnull align 4 dereferenceable(4) %0, i32 noundef %1)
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
// CHECK:STDOUT:   %5 = call ptr @__cxa_begin_catch(ptr %exn) #2
// CHECK:STDOUT:   %call = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.1, i64 noundef 85) #2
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
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZN7CounterIiE4loadEv.carbon_thunk.r(ptr noundef nonnull align 4 dereferenceable(4) %this) #0 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !105
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !105, !nonnull !108, !align !109
// CHECK:STDOUT:   %call = invoke noundef i32 @_ZN7CounterIiE4loadEv(ptr noundef nonnull align 4 dereferenceable(4) %0)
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
// CHECK:STDOUT:   %4 = call ptr @__cxa_begin_catch(ptr %exn) #2
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.2, i64 noundef 84) #2
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #7
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %5 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %6 = extractvalue { ptr, i32 } %5, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %6) #8
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #2 !dbg !96 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.b71acf8f520c2a8b:DefaultOrUnformed.Core.056bfc626458d993"(ptr @_Ctotal.Main), !dbg !97
// CHECK:STDOUT:   ret void, !dbg !98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.b71acf8f520c2a8b:DefaultOrUnformed.Core.056bfc626458d993"(ptr sret([4 x i8]) %return) #2 !dbg !99 {
// CHECK:STDOUT:   call void @"_COp:thunk:Default.e327aedc91a14804.Core:Counter.Cpp"(ptr %return), !dbg !102
// CHECK:STDOUT:   ret void, !dbg !103
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN7CounterIiE9fetch_addEi(ptr noundef nonnull align 4 dereferenceable(4) %this, i32 noundef %v) #3 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %v.addr = alloca i32, align 4
// CHECK:STDOUT:   %old = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !105
// CHECK:STDOUT:   store i32 %v, ptr %v.addr, align 4, !tbaa !106
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %old)
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %this1, i64 0
// CHECK:STDOUT:   %0 = load i32, ptr %value, align 4, !tbaa !110
// CHECK:STDOUT:   store i32 %0, ptr %old, align 4, !tbaa !106
// CHECK:STDOUT:   %1 = load i32, ptr %v.addr, align 4, !tbaa !106
// CHECK:STDOUT:   %value2 = getelementptr inbounds nuw i8, ptr %this1, i64 0
// CHECK:STDOUT:   %2 = load i32, ptr %value2, align 4, !tbaa !110
// CHECK:STDOUT:   %add = add nsw i32 %2, %1
// CHECK:STDOUT:   store i32 %add, ptr %value2, align 4, !tbaa !110
// CHECK:STDOUT:   %3 = load i32, ptr %old, align 4, !tbaa !106
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %old)
// CHECK:STDOUT:   ret i32 %3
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
// CHECK:STDOUT:   %2 = call ptr @__cxa_begin_catch(ptr %0) #2
// CHECK:STDOUT:   call void @_ZSt9terminatev() #8
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZSt9terminatev()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #6
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.end.p0(ptr captures(none)) #6
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN7CounterIiE5storeEi(ptr noundef nonnull align 4 dereferenceable(4) %this, i32 noundef %v) #3 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %v.addr = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !105
// CHECK:STDOUT:   store i32 %v, ptr %v.addr, align 4, !tbaa !106
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %0 = load i32, ptr %v.addr, align 4, !tbaa !106
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %this1, i64 0
// CHECK:STDOUT:   store i32 %0, ptr %value, align 4, !tbaa !110
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN7CounterIiE4loadEv(ptr noundef nonnull align 4 dereferenceable(4) %this) #3 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !105
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %this1, i64 0
// CHECK:STDOUT:   %0 = load i32, ptr %value, align 4, !tbaa !110
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @__gxx_personality_v0, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_begin_catch, { 2, 3, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @write, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_rethrow, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__clang_call_terminate, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { nounwind }
// CHECK:STDOUT: attributes #3 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #7 = { noreturn }
// CHECK:STDOUT: attributes #8 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!76}
// CHECK:STDOUT: !llvm.module.flags = !{!68, !69, !70, !71, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!74}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "min_prelude/parts/default.carbon", directory: "")
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !26 = !{!23}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = !{!22}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !45 = !{null}
// CHECK:STDOUT: !46 = !DISubroutineType(types: !45)
// CHECK:STDOUT: !61 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !62 = !{!"omnipotent char", !61, i64 0}
// CHECK:STDOUT: !63 = !{!"any pointer", !62, i64 0}
// CHECK:STDOUT: !68 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !69 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !70 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !71 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !72 = !{!"int", !62, i64 0}
// CHECK:STDOUT: !73 = !{!"__libc_errno", !72, i64 0}
// CHECK:STDOUT: !74 = !{!73, !72, i64 0}
// CHECK:STDOUT: !75 = !DIFile(filename: "carbon_defined_member_calls.carbon", directory: "")
// CHECK:STDOUT: !76 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !75, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !83 = !DIFile(filename: "./counter.h", directory: "")
// CHECK:STDOUT: !84 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:Default.e327aedc91a14804.Core:Counter.Cpp", scope: null, file: !83, line: 2, type: !27, spFlags: DISPFlagDefinition, unit: !76)
// CHECK:STDOUT: !85 = !DILocation(line: 2, column: 30, scope: !84)
// CHECK:STDOUT: !86 = distinct !DISubprogram(name: "Bump", linkageName: "_CBump.Main", scope: null, file: !75, line: 20, type: !46, spFlags: DISPFlagDefinition, unit: !76)
// CHECK:STDOUT: !87 = !DILocation(line: 20, column: 13, scope: !86)
// CHECK:STDOUT: !88 = !DILocation(line: 20, column: 1, scope: !86)
// CHECK:STDOUT: !89 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !75, line: 24, type: !29, spFlags: DISPFlagDefinition, unit: !76)
// CHECK:STDOUT: !92 = !DILocation(line: 25, column: 3, scope: !89)
// CHECK:STDOUT: !93 = !DILocation(line: 26, column: 3, scope: !89)
// CHECK:STDOUT: !94 = !DILocation(line: 27, column: 10, scope: !89)
// CHECK:STDOUT: !95 = !DILocation(line: 27, column: 3, scope: !89)
// CHECK:STDOUT: !96 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !75, type: !46, spFlags: DISPFlagDefinition, unit: !76)
// CHECK:STDOUT: !97 = !DILocation(line: 17, column: 1, scope: !96)
// CHECK:STDOUT: !98 = !DILocation(line: 0, scope: !96)
// CHECK:STDOUT: !99 = distinct !DISubprogram(name: "Op", linkageName: "_COp.b71acf8f520c2a8b:DefaultOrUnformed.Core.056bfc626458d993", scope: null, file: !4, line: 9, type: !27, spFlags: DISPFlagDefinition, unit: !76)
// CHECK:STDOUT: !102 = !DILocation(line: 9, column: 28, scope: !99)
// CHECK:STDOUT: !103 = !DILocation(line: 9, column: 21, scope: !99)
// CHECK:STDOUT: !104 = !{!"p1 _ZTS7CounterIiE", !63, i64 0}
// CHECK:STDOUT: !105 = !{!104, !104, i64 0}
// CHECK:STDOUT: !106 = !{!72, !72, i64 0}
// CHECK:STDOUT: !107 = !{!"_ZTS7CounterIiE", !72, i64 0}
// CHECK:STDOUT: !108 = !{}
// CHECK:STDOUT: !109 = !{i64 4}
// CHECK:STDOUT: !110 = !{!107, !72, i64 0}
// CHECK:STDOUT:
