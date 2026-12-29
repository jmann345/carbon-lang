// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-Xclang --clang-arg=-fmodule-feature --clang-arg=-Xclang --clang-arg=internal_names_per_module --clang-arg=-std=c++20
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/internal_names_per_module.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/internal_names_per_module.carbon

// The names come from `bazel/llvm_project/0013_*.patch`: each entity that isn't
// externally visible has a hash of its module, here its file, in its name.

// --- names.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Pair { int a, b; };
static int count;
static int operator+(Pair p, int x) { return p.a + x; }
static int operator""_lit(unsigned long long x) { return 1; }
static auto [first, second] = Pair{1, 2};
static union { int member; float other; };
namespace {
int hidden;
struct Hidden { int value; };
}
Hidden object_of_hidden_type;
int visible;
inline int Use() {
  return ++count + (Pair{1, 2} + 3) + 0_lit + ++first + ++member + ++hidden +
         ++object_of_hidden_type.value + ++visible;
}
''';

fn Run() {
  Cpp.Use();
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'names.carbon'
// CHECK:STDOUT: source_filename = "names.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.Pair = type { i32, i32 }
// CHECK:STDOUT: %union.anon = type { i32 }
// CHECK:STDOUT: %"struct.(anonymous namespace)::Hidden" = type { i32 }
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z3Usev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @visible = dso_local global i32 0, align 4
// CHECK:STDOUT: @.str = private unnamed_addr constant [70 x i8] c"carbon: C++ exception escaped into Carbon through `Use`; terminating\0A\00", align 1
// CHECK:STDOUT: @_ZL5countB22modulee380c8fd9f12ee59 = internal global i32 0, align 4
// CHECK:STDOUT: @_ZDC5first6secondEB22modulee380c8fd9f12ee59 = internal global %struct.Pair { i32 1, i32 2 }, align 4
// CHECK:STDOUT: @_Z6memberB22modulee380c8fd9f12ee59 = internal global %union.anon zeroinitializer, align 4
// CHECK:STDOUT: @_ZN34_GLOBAL__N_1modulee380c8fd9f12ee596hiddenE = internal global i32 0, align 4
// CHECK:STDOUT: @_Z21object_of_hidden_typeB22modulee380c8fd9f12ee59 = internal global %"struct.(anonymous namespace)::Hidden" zeroinitializer, align 4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Use__carbon_thunk.call = call i32 @_Z3Usev.carbon_thunk.(), !dbg !26
// CHECK:STDOUT:   ret i32 0, !dbg !27
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_Z3Usev.carbon_thunk.() #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   %call = invoke noundef i32 @_Z3Usev()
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
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 69) #0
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
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z3Usev() #2 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %agg.tmp = alloca %struct.Pair, align 4
// CHECK:STDOUT:   %0 = load i32, ptr @_ZL5countB22modulee380c8fd9f12ee59, align 4, !tbaa !31
// CHECK:STDOUT:   %inc = add nsw i32 %0, 1
// CHECK:STDOUT:   store i32 %inc, ptr @_ZL5countB22modulee380c8fd9f12ee59, align 4, !tbaa !31
// CHECK:STDOUT:   %a = getelementptr inbounds nuw i8, ptr %agg.tmp, i64 0
// CHECK:STDOUT:   store i32 1, ptr %a, align 4, !tbaa !33
// CHECK:STDOUT:   %b = getelementptr inbounds nuw i8, ptr %agg.tmp, i64 4
// CHECK:STDOUT:   store i32 2, ptr %b, align 4, !tbaa !34
// CHECK:STDOUT:   %1 = load i64, ptr %agg.tmp, align 4
// CHECK:STDOUT:   %call = call noundef i32 @_ZplB22modulee380c8fd9f12ee594Pairi(i64 %1, i32 noundef 3)
// CHECK:STDOUT:   %add = add nsw i32 %inc, %call
// CHECK:STDOUT:   %call1 = call noundef i32 @_Zli4_litB22modulee380c8fd9f12ee59y(i64 noundef 0)
// CHECK:STDOUT:   %add2 = add nsw i32 %add, %call1
// CHECK:STDOUT:   %2 = load i32, ptr @_ZDC5first6secondEB22modulee380c8fd9f12ee59, align 4, !tbaa !33
// CHECK:STDOUT:   %inc3 = add nsw i32 %2, 1
// CHECK:STDOUT:   store i32 %inc3, ptr @_ZDC5first6secondEB22modulee380c8fd9f12ee59, align 4, !tbaa !33
// CHECK:STDOUT:   %add4 = add nsw i32 %add2, %inc3
// CHECK:STDOUT:   %3 = load i32, ptr @_Z6memberB22modulee380c8fd9f12ee59, align 4, !tbaa !35
// CHECK:STDOUT:   %inc5 = add nsw i32 %3, 1
// CHECK:STDOUT:   store i32 %inc5, ptr @_Z6memberB22modulee380c8fd9f12ee59, align 4, !tbaa !35
// CHECK:STDOUT:   %add6 = add nsw i32 %add4, %inc5
// CHECK:STDOUT:   %4 = load i32, ptr @_ZN34_GLOBAL__N_1modulee380c8fd9f12ee596hiddenE, align 4, !tbaa !31
// CHECK:STDOUT:   %inc7 = add nsw i32 %4, 1
// CHECK:STDOUT:   store i32 %inc7, ptr @_ZN34_GLOBAL__N_1modulee380c8fd9f12ee596hiddenE, align 4, !tbaa !31
// CHECK:STDOUT:   %add8 = add nsw i32 %add6, %inc7
// CHECK:STDOUT:   %5 = load i32, ptr @_Z21object_of_hidden_typeB22modulee380c8fd9f12ee59, align 4, !tbaa !37
// CHECK:STDOUT:   %inc9 = add nsw i32 %5, 1
// CHECK:STDOUT:   store i32 %inc9, ptr @_Z21object_of_hidden_typeB22modulee380c8fd9f12ee59, align 4, !tbaa !37
// CHECK:STDOUT:   %add10 = add nsw i32 %add8, %inc9
// CHECK:STDOUT:   %6 = load i32, ptr @visible, align 4, !tbaa !31
// CHECK:STDOUT:   %inc11 = add nsw i32 %6, 1
// CHECK:STDOUT:   store i32 %inc11, ptr @visible, align 4, !tbaa !31
// CHECK:STDOUT:   %add12 = add nsw i32 %add10, %inc11
// CHECK:STDOUT:   ret i32 %add12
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
// CHECK:STDOUT: define linkonce_odr hidden void @__clang_call_terminate(ptr noundef %0) #4 comdat {
// CHECK:STDOUT:   %2 = call ptr @__cxa_begin_catch(ptr %0) #0
// CHECK:STDOUT:   call void @_ZSt9terminatev() #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZSt9terminatev()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZplB22modulee380c8fd9f12ee594Pairi(i64 %p.coerce, i32 noundef %x) #5 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %p = alloca %struct.Pair, align 4
// CHECK:STDOUT:   %x.addr = alloca i32, align 4
// CHECK:STDOUT:   store i64 %p.coerce, ptr %p, align 4
// CHECK:STDOUT:   store i32 %x, ptr %x.addr, align 4, !tbaa !31
// CHECK:STDOUT:   %a = getelementptr inbounds nuw i8, ptr %p, i64 0
// CHECK:STDOUT:   %0 = load i32, ptr %a, align 4, !tbaa !33
// CHECK:STDOUT:   %1 = load i32, ptr %x.addr, align 4, !tbaa !31
// CHECK:STDOUT:   %add = add nsw i32 %0, %1
// CHECK:STDOUT:   ret i32 %add
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_Zli4_litB22modulee380c8fd9f12ee59y(i64 noundef %x) #5 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %x.addr = alloca i64, align 8
// CHECK:STDOUT:   store i64 %x, ptr %x.addr, align 8, !tbaa !39
// CHECK:STDOUT:   ret i32 1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { inlinehint mustprogress uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { noreturn }
// CHECK:STDOUT: attributes #7 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!40, !41, !42, !43, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!45}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "names.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !{!22}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !20, line: 23, type: !24, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !26 = !DILocation(line: 24, column: 3, scope: !25)
// CHECK:STDOUT: !27 = !DILocation(line: 23, column: 1, scope: !25)
// CHECK:STDOUT: !28 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !29 = !{!"omnipotent char", !28, i64 0}
// CHECK:STDOUT: !30 = !{!"int", !29, i64 0}
// CHECK:STDOUT: !31 = !{!30, !30, i64 0}
// CHECK:STDOUT: !32 = !{!"_ZTS4Pair", !30, i64 0, !30, i64 4}
// CHECK:STDOUT: !33 = !{!32, !30, i64 0}
// CHECK:STDOUT: !34 = !{!32, !30, i64 4}
// CHECK:STDOUT: !35 = !{!29, !29, i64 0}
// CHECK:STDOUT: !36 = !{!"_ZTSN34_GLOBAL__N_1modulee380c8fd9f12ee596HiddenE", !30, i64 0}
// CHECK:STDOUT: !37 = !{!36, !30, i64 0}
// CHECK:STDOUT: !38 = !{!"long long", !29, i64 0}
// CHECK:STDOUT: !39 = !{!38, !38, i64 0}
// CHECK:STDOUT: !40 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !41 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !42 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !43 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !44 = !{!"__libc_errno", !30, i64 0}
// CHECK:STDOUT: !45 = !{!44, !30, i64 0}
// CHECK:STDOUT:
