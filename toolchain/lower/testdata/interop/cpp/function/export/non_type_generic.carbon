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
// CHECK:STDOUT: define linkonce_odr void @_CConstant__carbon_thunk.e5213e63d0e37a17.Main(ptr noundef nonnull align 4 dereferenceable(4) %_) #2 !dbg !15 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Constant.call = call i32 @_CConstant.Main.e5213e63d0e37a17(), !dbg !17
// CHECK:STDOUT:   store i32 %Constant.call, ptr %_, align 4, !dbg !17
// CHECK:STDOUT:   ret void, !dbg !17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CConstant__carbon_thunk.a621b629ebdabac4.Main(ptr noundef nonnull align 4 dereferenceable(4) %_) #2 !dbg !19 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Constant.call = call i32 @_CConstant.Main.a621b629ebdabac4(), !dbg !21
// CHECK:STDOUT:   store i32 %Constant.call, ptr %_, align 4, !dbg !21
// CHECK:STDOUT:   ret void, !dbg !21
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #3 !dbg !23 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %CallConstant__carbon_thunk.call = call i32 @_Z12CallConstantv.carbon_thunk.(), !dbg !26
// CHECK:STDOUT:   ret i32 %CallConstant__carbon_thunk.call, !dbg !27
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
// CHECK:STDOUT: define linkonce_odr i32 @_CConstant.Main.e5213e63d0e37a17() #3 !dbg !28 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 3, !dbg !31
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CConstant.Main.a621b629ebdabac4() #3 !dbg !32 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 -4, !dbg !35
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!9}
// CHECK:STDOUT: !llvm.module.flags = !{!37, !38, !39, !40, !6, !7}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!42}
// CHECK:STDOUT:
// CHECK:STDOUT: !0 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !1 = !{!"omnipotent char", !0, i64 0}
// CHECK:STDOUT: !6 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !7 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !8 = !DIFile(filename: "int_param.carbon", directory: "")
// CHECK:STDOUT: !9 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !8, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !10 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !11 = !{null, !10}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = !{!10}
// CHECK:STDOUT: !14 = !DISubroutineType(types: !13)
// CHECK:STDOUT: !15 = distinct !DISubprogram(name: "Constant__carbon_thunk.e5213e63d0e37a17", linkageName: "_CConstant__carbon_thunk.e5213e63d0e37a17.Main", scope: null, file: !8, line: 5, type: !12, spFlags: DISPFlagDefinition, unit: !9, retainedNodes: !18)
// CHECK:STDOUT: !16 = !DILocalVariable(arg: 1, scope: !15, type: !10)
// CHECK:STDOUT: !17 = !DILocation(line: 5, column: 1, scope: !15)
// CHECK:STDOUT: !18 = !{!16}
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "Constant__carbon_thunk.a621b629ebdabac4", linkageName: "_CConstant__carbon_thunk.a621b629ebdabac4.Main", scope: null, file: !8, line: 5, type: !12, spFlags: DISPFlagDefinition, unit: !9, retainedNodes: !22)
// CHECK:STDOUT: !20 = !DILocalVariable(arg: 1, scope: !19, type: !10)
// CHECK:STDOUT: !21 = !DILocation(line: 5, column: 1, scope: !19)
// CHECK:STDOUT: !22 = !{!20}
// CHECK:STDOUT: !23 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !8, line: 11, type: !14, spFlags: DISPFlagDefinition, unit: !9)
// CHECK:STDOUT: !26 = !DILocation(line: 11, column: 26, scope: !23)
// CHECK:STDOUT: !27 = !DILocation(line: 11, column: 19, scope: !23)
// CHECK:STDOUT: !28 = distinct !DISubprogram(name: "Constant", linkageName: "_CConstant.Main.e5213e63d0e37a17", scope: null, file: !8, line: 5, type: !14, spFlags: DISPFlagDefinition, unit: !9)
// CHECK:STDOUT: !31 = !DILocation(line: 5, column: 32, scope: !28)
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "Constant", linkageName: "_CConstant.Main.a621b629ebdabac4", scope: null, file: !8, line: 5, type: !14, spFlags: DISPFlagDefinition, unit: !9)
// CHECK:STDOUT: !35 = !DILocation(line: 5, column: 32, scope: !32)
// CHECK:STDOUT: !36 = !{!"int", !1, i64 0}
// CHECK:STDOUT: !37 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !38 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !39 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !40 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !41 = !{!"__libc_errno", !36, i64 0}
// CHECK:STDOUT: !42 = !{!41, !36, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'holdout_edges.carbon'
// CHECK:STDOUT: source_filename = "holdout_edges.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z3FwdILi7EEiv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [74 x i8] c"carbon: C++ exception escaped into Carbon through `CallAll`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress uwtable
// CHECK:STDOUT: define dso_local noundef i32 @_Z7CallAllv() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %w = alloca i64, align 8
// CHECK:STDOUT:   %l = alloca i64, align 8
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %w) #4
// CHECK:STDOUT:   %call = call noundef i64 @_ZN6Carbon4Main4WideILm18446744073709551615EEEmv()
// CHECK:STDOUT:   store i64 %call, ptr %w, align 8, !tbaa !3
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %l) #4
// CHECK:STDOUT:   %call1 = call noundef i64 @_ZN6Carbon4Main3LowILln9223372036854775808EEElv()
// CHECK:STDOUT:   store i64 %call1, ptr %l, align 8, !tbaa !3
// CHECK:STDOUT:   %call2 = call noundef i32 @_ZN6Carbon4Main4AddNILi5EEEiRKi(i32 noundef 3)
// CHECK:STDOUT:   %call3 = call noundef i32 @_Z3FwdILi7EEiv()
// CHECK:STDOUT:   %add = add nsw i32 %call2, %call3
// CHECK:STDOUT:   %0 = load i64, ptr %w, align 8, !tbaa !3
// CHECK:STDOUT:   %cmp = icmp eq i64 %0, -1
// CHECK:STDOUT:   %conv = zext i1 %cmp to i32
// CHECK:STDOUT:   %add4 = add nsw i32 %add, %conv
// CHECK:STDOUT:   %1 = load i64, ptr %l, align 8, !tbaa !3
// CHECK:STDOUT:   %cmp5 = icmp slt i64 %1, 0
// CHECK:STDOUT:   %conv6 = zext i1 %cmp5 to i32
// CHECK:STDOUT:   %add7 = add nsw i32 %add4, %conv6
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %l) #4
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %w) #4
// CHECK:STDOUT:   ret i32 %add7
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i64 @_ZN6Carbon4Main4WideILm18446744073709551615EEEmv() #2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i64, align 8
// CHECK:STDOUT:   call void @_CWide__carbon_thunk.078f23a2e6676125.Main(ptr noundef nonnull align 8 dereferenceable(8) %retval)
// CHECK:STDOUT:   %0 = load i64, ptr %retval, align 8
// CHECK:STDOUT:   ret i64 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i64 @_ZN6Carbon4Main3LowILln9223372036854775808EEElv() #2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i64, align 8
// CHECK:STDOUT:   call void @_CLow__carbon_thunk.05c298716779af7b.Main(ptr noundef nonnull align 8 dereferenceable(8) %retval)
// CHECK:STDOUT:   %0 = load i64, ptr %retval, align 8
// CHECK:STDOUT:   ret i64 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZN6Carbon4Main4AddNILi5EEEiRKi(i32 noundef %0) #2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %.addr = alloca i32, align 4
// CHECK:STDOUT:   store i32 %0, ptr %.addr, align 4, !tbaa !102
// CHECK:STDOUT:   call void @_CAddN__carbon_thunk.e94d8a4357cacfc4.Main(ptr noundef nonnull align 4 dereferenceable(4) %.addr, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %1 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z3FwdILi7EEiv() #0 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %call = call noundef i32 @_ZN6Carbon4Main8ConstantILi7EEEiv()
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.end.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CWide__carbon_thunk.078f23a2e6676125.Main(ptr noundef nonnull align 8 dereferenceable(8) %_) #3 !dbg !53 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Wide.call = call i64 @_CWide.Main.078f23a2e6676125(), !dbg !55
// CHECK:STDOUT:   store i64 %Wide.call, ptr %_, align 8, !dbg !55
// CHECK:STDOUT:   ret void, !dbg !55
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CLow__carbon_thunk.05c298716779af7b.Main(ptr noundef nonnull align 8 dereferenceable(8) %_) #3 !dbg !59 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Low.call = call i64 @_CLow.Main.05c298716779af7b(), !dbg !61
// CHECK:STDOUT:   store i64 %Low.call, ptr %_, align 8, !dbg !61
// CHECK:STDOUT:   ret void, !dbg !61
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAddN__carbon_thunk.e94d8a4357cacfc4.Main(ptr noundef nonnull align 4 dereferenceable(4) %_, ptr noundef nonnull align 4 dereferenceable(4) %_1) #3 !dbg !65 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5 = load i32, ptr %_, align 4, !dbg !68
// CHECK:STDOUT:   %AddN.call = call i32 @_CAddN.Main.e94d8a4357cacfc4(i32 %.loc5), !dbg !68
// CHECK:STDOUT:   store i32 %AddN.call, ptr %_1, align 4, !dbg !68
// CHECK:STDOUT:   ret void, !dbg !68
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #4 !dbg !72 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %CallAll__carbon_thunk.call = call i32 @_Z7CallAllv.carbon_thunk.(), !dbg !75
// CHECK:STDOUT:   ret i32 %CallAll__carbon_thunk.call, !dbg !76
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_Z7CallAllv.carbon_thunk.() #2 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   %call = invoke noundef i32 @_Z7CallAllv()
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
// CHECK:STDOUT:   %3 = call ptr @__cxa_begin_catch(ptr %exn) #4
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 73) #4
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
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CConstant__carbon_thunk.281db9702ec12a78.Main(ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !77 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Constant.call = call i32 @_CConstant.Main.281db9702ec12a78(), !dbg !79
// CHECK:STDOUT:   store i32 %Constant.call, ptr %_, align 4, !dbg !79
// CHECK:STDOUT:   ret void, !dbg !79
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CWide.Main.078f23a2e6676125() #4 !dbg !81 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 -1, !dbg !84
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CLow.Main.05c298716779af7b() #4 !dbg !85 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i64 -9223372036854775808, !dbg !88
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CAddN.Main.e94d8a4357cacfc4(i32 %x) #4 !dbg !89 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %x, 5, !dbg !94
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !95
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CConstant.Main.281db9702ec12a78() #4 !dbg !97 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 7, !dbg !100
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZN6Carbon4Main8ConstantILi7EEEiv() #2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   call void @_CConstant__carbon_thunk.281db9702ec12a78.Main(ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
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
// CHECK:STDOUT: define linkonce_odr hidden void @__clang_call_terminate(ptr noundef %0) #5 comdat {
// CHECK:STDOUT:   %2 = call ptr @__cxa_begin_catch(ptr %0) #4
// CHECK:STDOUT:   call void @_ZSt9terminatev() #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZSt9terminatev()
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.end.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #2 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nounwind }
// CHECK:STDOUT: attributes #5 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { noreturn }
// CHECK:STDOUT: attributes #7 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!44}
// CHECK:STDOUT: !llvm.module.flags = !{!37, !38, !39, !40, !6, !7}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!42}
// CHECK:STDOUT:
// CHECK:STDOUT: !0 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !1 = !{!"omnipotent char", !0, i64 0}
// CHECK:STDOUT: !2 = !{!"long long", !1, i64 0}
// CHECK:STDOUT: !3 = !{!2, !2, i64 0}
// CHECK:STDOUT: !6 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !7 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !10 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !11 = !{null, !10}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = !{!10}
// CHECK:STDOUT: !14 = !DISubroutineType(types: !13)
// CHECK:STDOUT: !36 = !{!"int", !1, i64 0}
// CHECK:STDOUT: !37 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !38 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !39 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !40 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !41 = !{!"__libc_errno", !36, i64 0}
// CHECK:STDOUT: !42 = !{!41, !36, i64 0}
// CHECK:STDOUT: !43 = !DIFile(filename: "holdout_edges.carbon", directory: "")
// CHECK:STDOUT: !44 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !43, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !45 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !46 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !47 = !{null, !45}
// CHECK:STDOUT: !48 = !DISubroutineType(types: !47)
// CHECK:STDOUT: !49 = !{null, !46}
// CHECK:STDOUT: !50 = !DISubroutineType(types: !49)
// CHECK:STDOUT: !51 = !{null, !10, !10}
// CHECK:STDOUT: !52 = !DISubroutineType(types: !51)
// CHECK:STDOUT: !53 = distinct !DISubprogram(name: "Wide__carbon_thunk.078f23a2e6676125", linkageName: "_CWide__carbon_thunk.078f23a2e6676125.Main", scope: null, file: !43, line: 6, type: !48, spFlags: DISPFlagDefinition, unit: !44, retainedNodes: !58)
// CHECK:STDOUT: !54 = !DILocalVariable(arg: 1, scope: !53, type: !45)
// CHECK:STDOUT: !55 = !DILocation(line: 6, column: 1, scope: !53)
// CHECK:STDOUT: !56 = !{!45}
// CHECK:STDOUT: !57 = !DISubroutineType(types: !56)
// CHECK:STDOUT: !58 = !{!54}
// CHECK:STDOUT: !59 = distinct !DISubprogram(name: "Low__carbon_thunk.05c298716779af7b", linkageName: "_CLow__carbon_thunk.05c298716779af7b.Main", scope: null, file: !43, line: 7, type: !50, spFlags: DISPFlagDefinition, unit: !44, retainedNodes: !64)
// CHECK:STDOUT: !60 = !DILocalVariable(arg: 1, scope: !59, type: !46)
// CHECK:STDOUT: !61 = !DILocation(line: 7, column: 1, scope: !59)
// CHECK:STDOUT: !62 = !{!46}
// CHECK:STDOUT: !63 = !DISubroutineType(types: !62)
// CHECK:STDOUT: !64 = !{!60}
// CHECK:STDOUT: !65 = distinct !DISubprogram(name: "AddN__carbon_thunk.e94d8a4357cacfc4", linkageName: "_CAddN__carbon_thunk.e94d8a4357cacfc4.Main", scope: null, file: !43, line: 5, type: !52, spFlags: DISPFlagDefinition, unit: !44, retainedNodes: !71)
// CHECK:STDOUT: !66 = !DILocalVariable(arg: 1, scope: !65, type: !10)
// CHECK:STDOUT: !67 = !DILocalVariable(arg: 2, scope: !65, type: !10)
// CHECK:STDOUT: !68 = !DILocation(line: 5, column: 1, scope: !65)
// CHECK:STDOUT: !69 = !{!10, !10}
// CHECK:STDOUT: !70 = !DISubroutineType(types: !69)
// CHECK:STDOUT: !71 = !{!66, !67}
// CHECK:STDOUT: !72 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !43, line: 21, type: !14, spFlags: DISPFlagDefinition, unit: !44)
// CHECK:STDOUT: !75 = !DILocation(line: 21, column: 26, scope: !72)
// CHECK:STDOUT: !76 = !DILocation(line: 21, column: 19, scope: !72)
// CHECK:STDOUT: !77 = distinct !DISubprogram(name: "Constant__carbon_thunk.281db9702ec12a78", linkageName: "_CConstant__carbon_thunk.281db9702ec12a78.Main", scope: null, file: !43, line: 8, type: !12, spFlags: DISPFlagDefinition, unit: !44, retainedNodes: !80)
// CHECK:STDOUT: !78 = !DILocalVariable(arg: 1, scope: !77, type: !10)
// CHECK:STDOUT: !79 = !DILocation(line: 8, column: 1, scope: !77)
// CHECK:STDOUT: !80 = !{!78}
// CHECK:STDOUT: !81 = distinct !DISubprogram(name: "Wide", linkageName: "_CWide.Main.078f23a2e6676125", scope: null, file: !43, line: 6, type: !57, spFlags: DISPFlagDefinition, unit: !44)
// CHECK:STDOUT: !84 = !DILocation(line: 6, column: 28, scope: !81)
// CHECK:STDOUT: !85 = distinct !DISubprogram(name: "Low", linkageName: "_CLow.Main.05c298716779af7b", scope: null, file: !43, line: 7, type: !63, spFlags: DISPFlagDefinition, unit: !44)
// CHECK:STDOUT: !88 = !DILocation(line: 7, column: 27, scope: !85)
// CHECK:STDOUT: !89 = distinct !DISubprogram(name: "AddN", linkageName: "_CAddN.Main.e94d8a4357cacfc4", scope: null, file: !43, line: 5, type: !70, spFlags: DISPFlagDefinition, unit: !44, retainedNodes: !96)
// CHECK:STDOUT: !90 = !DILocalVariable(arg: 1, scope: !89, type: !10)
// CHECK:STDOUT: !94 = !DILocation(line: 5, column: 49, scope: !89)
// CHECK:STDOUT: !95 = !DILocation(line: 5, column: 42, scope: !89)
// CHECK:STDOUT: !96 = !{!90}
// CHECK:STDOUT: !97 = distinct !DISubprogram(name: "Constant", linkageName: "_CConstant.Main.281db9702ec12a78", scope: null, file: !43, line: 8, type: !14, spFlags: DISPFlagDefinition, unit: !44)
// CHECK:STDOUT: !100 = !DILocation(line: 8, column: 32, scope: !97)
// CHECK:STDOUT: !102 = !{!36, !36, i64 0}
// CHECK:STDOUT:
