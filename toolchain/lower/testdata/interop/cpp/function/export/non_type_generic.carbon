// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/function/export/non_type_generic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/function/export/non_type_generic.carbon

// --- int_param.carbon
library "[[@TEST_NAME]]";

import Cpp;

fn Constant[N: i32]() -> i32 { return N; }

inline Cpp '''
int CallConstant() { return Carbon::Constant<3>() + Carbon::Constant<-4>(); }
''';

fn Run() -> i32 { return Cpp.CallConstant(); }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'int_param.carbon'
// CHECK:STDOUT: source_filename = "int_param.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [79 x i8] c"carbon: C++ exception escaped into Carbon through `CallConstant`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress uwtable
// CHECK:STDOUT: define dso_local noundef i32 @_Z12CallConstantv() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %call = call noundef i32 @_ZN6Carbon4Main8ConstantILi3EEEiv()
// CHECK:STDOUT:   %call1 = call noundef i32 @_ZN6Carbon4Main8ConstantILin4EEEiv()
// CHECK:STDOUT:   %add = add nsw i32 %call, %call1
// CHECK:STDOUT:   ret i32 %add
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZN6Carbon4Main8ConstantILi3EEEiv() #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   call void @_CConstant__carbon_thunk.e5213e63d0e37a17.Main(ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZN6Carbon4Main8ConstantILin4EEEiv() #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   call void @_CConstant__carbon_thunk.a621b629ebdabac4.Main(ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CConstant__carbon_thunk.e5213e63d0e37a17.Main(ptr noundef nonnull align 4 dereferenceable(4) %_) #2 !dbg !11 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Constant.call = call i32 @_CConstant.Main.e5213e63d0e37a17(), !dbg !13
// CHECK:STDOUT:   store i32 %Constant.call, ptr %_, align 4, !dbg !13
// CHECK:STDOUT:   ret void, !dbg !13
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CConstant__carbon_thunk.a621b629ebdabac4.Main(ptr noundef nonnull align 4 dereferenceable(4) %_) #2 !dbg !15 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Constant.call = call i32 @_CConstant.Main.a621b629ebdabac4(), !dbg !17
// CHECK:STDOUT:   store i32 %Constant.call, ptr %_, align 4, !dbg !17
// CHECK:STDOUT:   ret void, !dbg !17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #3 !dbg !19 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %CallConstant__carbon_thunk.call = call i32 @_Z12CallConstantv.carbon_thunk.(), !dbg !22
// CHECK:STDOUT:   ret i32 %CallConstant__carbon_thunk.call, !dbg !23
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_Z12CallConstantv.carbon_thunk.() #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   %call = invoke noundef i32 @_Z12CallConstantv()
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
// CHECK:STDOUT:   %3 = call ptr @__cxa_begin_catch(ptr %exn) #3
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 78) #3
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #5
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %4 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %5 = extractvalue { ptr, i32 } %4, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %5) #6
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CConstant.Main.e5213e63d0e37a17() #3 !dbg !24 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 3, !dbg !27
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CConstant.Main.a621b629ebdabac4() #3 !dbg !28 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 -4, !dbg !31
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
// CHECK:STDOUT: define linkonce_odr hidden void @__clang_call_terminate(ptr noundef %0) #4 comdat {
// CHECK:STDOUT:   %2 = call ptr @__cxa_begin_catch(ptr %0) #3
// CHECK:STDOUT:   call void @_ZSt9terminatev() #6
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZSt9terminatev()
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { nounwind }
// CHECK:STDOUT: attributes #4 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { noreturn }
// CHECK:STDOUT: attributes #6 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!35, !36, !37, !38, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!40}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "int_param.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{null, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = !{!6}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = distinct !DISubprogram(name: "Constant__carbon_thunk.e5213e63d0e37a17", linkageName: "_CConstant__carbon_thunk.e5213e63d0e37a17.Main", scope: null, file: !4, line: 5, type: !8, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !14)
// CHECK:STDOUT: !12 = !DILocalVariable(arg: 1, scope: !11, type: !6)
// CHECK:STDOUT: !13 = !DILocation(line: 5, column: 1, scope: !11)
// CHECK:STDOUT: !14 = !{!12}
// CHECK:STDOUT: !15 = distinct !DISubprogram(name: "Constant__carbon_thunk.a621b629ebdabac4", linkageName: "_CConstant__carbon_thunk.a621b629ebdabac4.Main", scope: null, file: !4, line: 5, type: !8, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !18)
// CHECK:STDOUT: !16 = !DILocalVariable(arg: 1, scope: !15, type: !6)
// CHECK:STDOUT: !17 = !DILocation(line: 5, column: 1, scope: !15)
// CHECK:STDOUT: !18 = !{!16}
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !4, line: 11, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !22 = !DILocation(line: 11, column: 26, scope: !19)
// CHECK:STDOUT: !23 = !DILocation(line: 11, column: 19, scope: !19)
// CHECK:STDOUT: !24 = distinct !DISubprogram(name: "Constant", linkageName: "_CConstant.Main.e5213e63d0e37a17", scope: null, file: !4, line: 5, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !27 = !DILocation(line: 5, column: 32, scope: !24)
// CHECK:STDOUT: !28 = distinct !DISubprogram(name: "Constant", linkageName: "_CConstant.Main.a621b629ebdabac4", scope: null, file: !4, line: 5, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !31 = !DILocation(line: 5, column: 32, scope: !28)
// CHECK:STDOUT: !32 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !33 = !{!"omnipotent char", !32, i64 0}
// CHECK:STDOUT: !34 = !{!"int", !33, i64 0}
// CHECK:STDOUT: !35 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !36 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !37 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !38 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !39 = !{!"__libc_errno", !34, i64 0}
// CHECK:STDOUT: !40 = !{!39, !34, i64 0}
// CHECK:STDOUT:

// --- holdout_edges.carbon
library "[[@TEST_NAME]]";

import Cpp;

fn AddN(generic N: i32, x: i32) -> i32 { return x + N; }
fn Wide[N: u64]() -> u64 { return N; }
fn Low[N: i64]() -> i64 { return N; }
fn Constant[N: i32]() -> i32 { return N; }

inline Cpp '''
template <int K> int Fwd() { return Carbon::Constant<K>(); }

int CallAll() {
  unsigned long long w = Carbon::Wide<18446744073709551615ull>();
  long long l = Carbon::Low<(-9223372036854775807ll - 1)>();
  return Carbon::AddN<5>(3) + Fwd<7>() + (w == 18446744073709551615ull) +
         (l < 0);
}
''';

fn Run() -> i32 { return Cpp.CallAll(); }
