// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/operator_assign.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/operator_assign.carbon

// --- declared.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  C(C&&);
  auto operator=(const C&) -> C&;
  auto operator=(C&&) -> C&;
  auto operator=(int) -> C&;
  ~C();
  static auto Make() -> C;
};
''';

fn Assign(ref a: Cpp.C, ref b: Cpp.C) {
  // Calls `operator=(const C&)`.
  a = b;
  // Calls `operator=(C&&)`.
  a = Cpp.C.Make();
  // Calls `operator=(int)`.
  a = 42;
}

// --- generic.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct G {
  G(const G&);
  auto operator=(const G&) -> G&;
  auto operator=(int) -> G&;
  ~G();
};
struct CopyAndMove {
  auto operator=(const CopyAndMove&) -> CopyAndMove&;
  auto operator=(CopyAndMove&&) -> CopyAndMove&;
};
struct MemberTemplate {
  template <typename T>
  auto operator=(T&&) -> MemberTemplate&;
};
''';

fn AssignSame[T: Core.Assign](ref dst: T, src: T) {
  dst = src;
}

fn AssignFrom[U: type, T: Core.AssignWith(U)](ref dst: T, src: U) {
  dst = src;
}

// The specifics for `Cpp.G` call `operator=(const G&)` and `operator=(int)`.
// The right operand is a `const` prvalue, so the specific for
// `Cpp.CopyAndMove` calls the copy assignment, and the one for
// `Cpp.MemberTemplate` calls the template with `T = const MemberTemplate`.
fn Use(ref a: Cpp.G, b: Cpp.G, n: i32, ref c: Cpp.CopyAndMove,
       d: Cpp.CopyAndMove, ref e: Cpp.MemberTemplate, f: Cpp.MemberTemplate) {
  AssignSame(ref a, b);
  AssignFrom(ref a, n);
  AssignSame(ref c, d);
  AssignSame(ref e, f);
}

// --- implicit.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct P {
  int x;
  int y;
};
''';

// `P` declares no `operator=`. The implicit one is defined where it is used.
fn Assign(ref a: Cpp.P, b: Cpp.P) {
  a = b;
}

// --- result_types.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct V {
  auto operator=(const V&) -> void;
};
struct ByValue {
  ByValue(const ByValue&);
  auto operator=(const ByValue&) -> ByValue;
  ~ByValue();
};
''';

// The result of `operator=` is discarded, whatever its type.
fn Assign(ref a: Cpp.V, ref b: Cpp.V, ref c: Cpp.ByValue, ref d: Cpp.ByValue) {
  a = b;
  c = d;
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'declared.carbon'
// CHECK:STDOUT: source_filename = "declared.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.C = type { i8 }
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [79 x i8] c"carbon: C++ exception escaped into Carbon through `C::operator=`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.1 = private unnamed_addr constant [74 x i8] c"carbon: C++ exception escaped into Carbon through `C::Make`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CAssign.Main(ptr %a, ptr %b) #0 !dbg !16 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %_.var = alloca [1 x i8], align 1, !dbg !24
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call.loc18 = call ptr @_ZN1CaSERKS_.carbon_thunk.r_(ptr %a, ptr %b), !dbg !21
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var), !dbg !24
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %_.var), !dbg !25
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call.loc20 = call ptr @_ZN1CaSEOS_.carbon_thunk.rv(ptr %a, ptr %_.var), !dbg !23
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4d2f117a5a2332f0(ptr %_.var), !dbg !24
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call.loc22 = call ptr @_ZN1CaSEi.carbon_thunk.r_(ptr %a, i32 42), !dbg !26
// CHECK:STDOUT:   ret void, !dbg !27
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef nonnull align 1 dereferenceable(1) ptr @_ZN1CaSERKS_.carbon_thunk.r_(ptr noundef nonnull align 1 dereferenceable(1) %this, ptr noundef %0) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !41
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !41
// CHECK:STDOUT:   %1 = load ptr, ptr %this.addr, align 8, !tbaa !41, !nonnull !43
// CHECK:STDOUT:   %2 = load ptr, ptr %.addr, align 8, !tbaa !41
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
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !41
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !41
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !41
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !41
// CHECK:STDOUT:   %1 = load ptr, ptr %this.addr, align 8, !tbaa !41, !nonnull !43
// CHECK:STDOUT:   %2 = load ptr, ptr %.addr, align 8, !tbaa !41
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
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef nonnull align 1 dereferenceable(1) ptr @_ZN1CaSEi.carbon_thunk.r_(ptr noundef nonnull align 1 dereferenceable(1) %this, i32 noundef %0) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca i32, align 4
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !41
// CHECK:STDOUT:   store i32 %0, ptr %.addr, align 4, !tbaa !45
// CHECK:STDOUT:   %1 = load ptr, ptr %this.addr, align 8, !tbaa !41, !nonnull !43
// CHECK:STDOUT:   %2 = load i32, ptr %.addr, align 4, !tbaa !45
// CHECK:STDOUT:   %call = invoke noundef nonnull align 1 dereferenceable(1) ptr @_ZN1CaSEi(ptr noundef nonnull align 1 dereferenceable(1) %1, i32 noundef %2)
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
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4d2f117a5a2332f0(ptr %t) #0 !dbg !30 {
// CHECK:STDOUT:   call void @_ZN1CD1Ev(ptr %t), !dbg !34
// CHECK:STDOUT:   ret void, !dbg !35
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
// CHECK:STDOUT: declare noundef nonnull align 1 dereferenceable(1) ptr @_ZN1CaSEi(ptr noundef nonnull align 1 dereferenceable(1), i32 noundef) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @__gxx_personality_v0, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_begin_catch, { 3, 4, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @write, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_rethrow, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__clang_call_terminate, { 3, 2, 1, 0 }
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!46, !47, !48, !49, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!51}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "declared.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{null, !7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !12 = !{null, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !16 = distinct !DISubprogram(name: "Assign", linkageName: "_CAssign.Main", scope: null, file: !4, line: 16, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !28)
// CHECK:STDOUT: !17 = !DILocalVariable(arg: 1, scope: !16, type: !7)
// CHECK:STDOUT: !18 = !DILocalVariable(arg: 2, scope: !16, type: !7)
// CHECK:STDOUT: !21 = !DILocation(line: 18, column: 3, scope: !16)
// CHECK:STDOUT: !23 = !DILocation(line: 20, column: 3, scope: !16)
// CHECK:STDOUT: !24 = !DILocation(line: 9, column: 21, scope: !16)
// CHECK:STDOUT: !25 = !DILocation(line: 20, column: 7, scope: !16)
// CHECK:STDOUT: !26 = !DILocation(line: 22, column: 3, scope: !16)
// CHECK:STDOUT: !27 = !DILocation(line: 16, column: 1, scope: !16)
// CHECK:STDOUT: !28 = !{!17, !18}
// CHECK:STDOUT: !29 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4d2f117a5a2332f0", scope: null, file: !29, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !36)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 1, scope: !30, type: !7)
// CHECK:STDOUT: !34 = !DILocation(line: 38, column: 5, scope: !30)
// CHECK:STDOUT: !35 = !DILocation(line: 36, column: 1, scope: !30)
// CHECK:STDOUT: !36 = !{!31}
// CHECK:STDOUT: !37 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !38 = !{!"omnipotent char", !37, i64 0}
// CHECK:STDOUT: !39 = !{!"any pointer", !38, i64 0}
// CHECK:STDOUT: !40 = !{!"p1 _ZTS1C", !39, i64 0}
// CHECK:STDOUT: !41 = !{!40, !40, i64 0}
// CHECK:STDOUT: !43 = !{}
// CHECK:STDOUT: !44 = !{!"int", !38, i64 0}
// CHECK:STDOUT: !45 = !{!44, !44, i64 0}
// CHECK:STDOUT: !46 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !47 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !48 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !49 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !50 = !{!"__libc_errno", !44, i64 0}
// CHECK:STDOUT: !51 = !{!50, !44, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'generic.carbon'
// CHECK:STDOUT: source_filename = "generic.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [79 x i8] c"carbon: C++ exception escaped into Carbon through `G::operator=`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr %a, ptr %b, i32 %n) #0 !dbg !58 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CAssignSame.Main.d919beabb832c87a(ptr %a, ptr %b), !dbg !68
// CHECK:STDOUT:   call void @_CAssignFrom.Main.bf7e0c8881bbbbae(ptr %a, i32 %n), !dbg !72
// CHECK:STDOUT:   ret void, !dbg !73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef nonnull align 1 dereferenceable(1) ptr @_ZN1GaSERKS_.carbon_thunk.r_(ptr noundef nonnull align 1 dereferenceable(1) %this, ptr noundef %0) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !106
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !106
// CHECK:STDOUT:   %1 = load ptr, ptr %this.addr, align 8, !tbaa !106, !nonnull !43
// CHECK:STDOUT:   %2 = load ptr, ptr %.addr, align 8, !tbaa !106
// CHECK:STDOUT:   %call = invoke noundef nonnull align 1 dereferenceable(1) ptr @_ZN1GaSERKS_(ptr noundef nonnull align 1 dereferenceable(1) %1, ptr noundef nonnull align 1 dereferenceable(1) %2)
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
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_COp:thunk:AssignWith.21ab2994382441a0.Core:G.Cpp"(ptr %self, ptr %other) #2 !dbg !75 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call = call ptr @_ZN1GaSERKS_.carbon_thunk.r_(ptr %self, ptr %other), !dbg !79
// CHECK:STDOUT:   ret void, !dbg !79
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef nonnull align 1 dereferenceable(1) ptr @_ZN1GaSEi.carbon_thunk.r_(ptr noundef nonnull align 1 dereferenceable(1) %this, i32 noundef %0) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca i32, align 4
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !106
// CHECK:STDOUT:   store i32 %0, ptr %.addr, align 4, !tbaa !45
// CHECK:STDOUT:   %1 = load ptr, ptr %this.addr, align 8, !tbaa !106, !nonnull !43
// CHECK:STDOUT:   %2 = load i32, ptr %.addr, align 4, !tbaa !45
// CHECK:STDOUT:   %call = invoke noundef nonnull align 1 dereferenceable(1) ptr @_ZN1GaSEi(ptr noundef nonnull align 1 dereferenceable(1) %1, i32 noundef %2)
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
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_COp:thunk:AssignWith.f0aa8fbfdf5cbf34.Core:G.Cpp"(ptr %self, i32 %other) #2 !dbg !81 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call = call ptr @_ZN1GaSEi.carbon_thunk.r_(ptr %self, i32 %other), !dbg !85
// CHECK:STDOUT:   ret void, !dbg !85
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAssignSame.Main.d919beabb832c87a(ptr %dst, ptr %src) #0 !dbg !87 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp:thunk:AssignWith.21ab2994382441a0.Core:G.Cpp"(ptr %dst, ptr %src), !dbg !92
// CHECK:STDOUT:   ret void, !dbg !94
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAssignFrom.Main.bf7e0c8881bbbbae(ptr %dst, i32 %src) #0 !dbg !96 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp:thunk:AssignWith.f0aa8fbfdf5cbf34.Core:G.Cpp"(ptr %dst, i32 %src), !dbg !101
// CHECK:STDOUT:   ret void, !dbg !103
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare noundef nonnull align 1 dereferenceable(1) ptr @_ZN1GaSERKS_(ptr noundef nonnull align 1 dereferenceable(1), ptr noundef nonnull align 1 dereferenceable(1)) #3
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
// CHECK:STDOUT: declare noundef nonnull align 1 dereferenceable(1) ptr @_ZN1GaSEi(ptr noundef nonnull align 1 dereferenceable(1), i32 noundef) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @__gxx_personality_v0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_begin_catch, { 1, 2, 0 }
// CHECK:STDOUT: uselistorder ptr @write, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_rethrow, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__clang_call_terminate, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { noreturn }
// CHECK:STDOUT: attributes #7 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!53}
// CHECK:STDOUT: !llvm.module.flags = !{!46, !47, !48, !49, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!51}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{null, !7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !37 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !38 = !{!"omnipotent char", !37, i64 0}
// CHECK:STDOUT: !39 = !{!"any pointer", !38, i64 0}
// CHECK:STDOUT: !43 = !{}
// CHECK:STDOUT: !44 = !{!"int", !38, i64 0}
// CHECK:STDOUT: !45 = !{!44, !44, i64 0}
// CHECK:STDOUT: !46 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !47 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !48 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !49 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !50 = !{!"__libc_errno", !44, i64 0}
// CHECK:STDOUT: !51 = !{!50, !44, i64 0}
// CHECK:STDOUT: !52 = !DIFile(filename: "generic.carbon", directory: "")
// CHECK:STDOUT: !53 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !52, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !54 = !{null, !7, !7, !6}
// CHECK:STDOUT: !55 = !DISubroutineType(types: !54)
// CHECK:STDOUT: !56 = !{null, !7, !6}
// CHECK:STDOUT: !57 = !DISubroutineType(types: !56)
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !52, line: 22, type: !55, spFlags: DISPFlagDefinition, unit: !53, retainedNodes: !74)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 1, scope: !58, type: !7)
// CHECK:STDOUT: !60 = !DILocalVariable(arg: 2, scope: !58, type: !7)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 3, scope: !58, type: !6)
// CHECK:STDOUT: !68 = !DILocation(line: 23, column: 3, scope: !58)
// CHECK:STDOUT: !72 = !DILocation(line: 24, column: 3, scope: !58)
// CHECK:STDOUT: !73 = !DILocation(line: 22, column: 1, scope: !58)
// CHECK:STDOUT: !74 = !{!59, !60, !61}
// CHECK:STDOUT: !75 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:AssignWith.21ab2994382441a0.Core:G.Cpp", scope: null, file: !52, line: 7, type: !9, spFlags: DISPFlagDefinition, unit: !53, retainedNodes: !80)
// CHECK:STDOUT: !76 = !DILocalVariable(arg: 1, scope: !75, type: !7)
// CHECK:STDOUT: !77 = !DILocalVariable(arg: 2, scope: !75, type: !7)
// CHECK:STDOUT: !79 = !DILocation(line: 7, column: 8, scope: !75)
// CHECK:STDOUT: !80 = !{!76, !77}
// CHECK:STDOUT: !81 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:AssignWith.f0aa8fbfdf5cbf34.Core:G.Cpp", scope: null, file: !52, line: 8, type: !57, spFlags: DISPFlagDefinition, unit: !53, retainedNodes: !86)
// CHECK:STDOUT: !82 = !DILocalVariable(arg: 1, scope: !81, type: !7)
// CHECK:STDOUT: !83 = !DILocalVariable(arg: 2, scope: !81, type: !6)
// CHECK:STDOUT: !85 = !DILocation(line: 8, column: 8, scope: !81)
// CHECK:STDOUT: !86 = !{!82, !83}
// CHECK:STDOUT: !87 = distinct !DISubprogram(name: "AssignSame", linkageName: "_CAssignSame.Main.d919beabb832c87a", scope: null, file: !52, line: 13, type: !9, spFlags: DISPFlagDefinition, unit: !53, retainedNodes: !95)
// CHECK:STDOUT: !88 = !DILocalVariable(arg: 1, scope: !87, type: !7)
// CHECK:STDOUT: !89 = !DILocalVariable(arg: 2, scope: !87, type: !7)
// CHECK:STDOUT: !92 = !DILocation(line: 14, column: 3, scope: !87)
// CHECK:STDOUT: !94 = !DILocation(line: 13, column: 1, scope: !87)
// CHECK:STDOUT: !95 = !{!88, !89}
// CHECK:STDOUT: !96 = distinct !DISubprogram(name: "AssignFrom", linkageName: "_CAssignFrom.Main.bf7e0c8881bbbbae", scope: null, file: !52, line: 17, type: !57, spFlags: DISPFlagDefinition, unit: !53, retainedNodes: !104)
// CHECK:STDOUT: !97 = !DILocalVariable(arg: 1, scope: !96, type: !7)
// CHECK:STDOUT: !98 = !DILocalVariable(arg: 2, scope: !96, type: !6)
// CHECK:STDOUT: !101 = !DILocation(line: 18, column: 3, scope: !96)
// CHECK:STDOUT: !103 = !DILocation(line: 17, column: 1, scope: !96)
// CHECK:STDOUT: !104 = !{!97, !98}
// CHECK:STDOUT: !105 = !{!"p1 _ZTS1G", !39, i64 0}
// CHECK:STDOUT: !106 = !{!105, !105, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'implicit.carbon'
// CHECK:STDOUT: source_filename = "implicit.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CAssign.Main(ptr %a, ptr %b) #0 !dbg !110 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call = call ptr @_ZN1PaSERKS_.carbon_thunk.r_(ptr %a, ptr %b), !dbg !115
// CHECK:STDOUT:   ret void, !dbg !117
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef nonnull align 4 dereferenceable(8) ptr @_ZN1PaSERKS_.carbon_thunk.r_(ptr noundef nonnull align 4 dereferenceable(8) %this, ptr noundef %0) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !120
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !120
// CHECK:STDOUT:   %1 = load ptr, ptr %this.addr, align 8, !tbaa !120, !nonnull !43, !align !122
// CHECK:STDOUT:   %2 = load ptr, ptr %.addr, align 8, !tbaa !120
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %1, ptr align 4 %2, i64 8, i1 false), !tbaa.struct !123
// CHECK:STDOUT:   ret ptr %1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!109}
// CHECK:STDOUT: !llvm.module.flags = !{!46, !47, !48, !49, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!51}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{null, !7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !37 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !38 = !{!"omnipotent char", !37, i64 0}
// CHECK:STDOUT: !39 = !{!"any pointer", !38, i64 0}
// CHECK:STDOUT: !43 = !{}
// CHECK:STDOUT: !44 = !{!"int", !38, i64 0}
// CHECK:STDOUT: !45 = !{!44, !44, i64 0}
// CHECK:STDOUT: !46 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !47 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !48 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !49 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !50 = !{!"__libc_errno", !44, i64 0}
// CHECK:STDOUT: !51 = !{!50, !44, i64 0}
// CHECK:STDOUT: !108 = !DIFile(filename: "implicit.carbon", directory: "")
// CHECK:STDOUT: !109 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !108, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !110 = distinct !DISubprogram(name: "Assign", linkageName: "_CAssign.Main", scope: null, file: !108, line: 12, type: !9, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !118)
// CHECK:STDOUT: !111 = !DILocalVariable(arg: 1, scope: !110, type: !7)
// CHECK:STDOUT: !112 = !DILocalVariable(arg: 2, scope: !110, type: !7)
// CHECK:STDOUT: !115 = !DILocation(line: 13, column: 3, scope: !110)
// CHECK:STDOUT: !117 = !DILocation(line: 12, column: 1, scope: !110)
// CHECK:STDOUT: !118 = !{!111, !112}
// CHECK:STDOUT: !119 = !{!"p1 _ZTS1P", !39, i64 0}
// CHECK:STDOUT: !120 = !{!119, !119, i64 0}
// CHECK:STDOUT: !122 = !{i64 4}
// CHECK:STDOUT: !123 = !{i64 0, i64 4, !45, i64 4, i64 4, !45}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'result_types.carbon'
// CHECK:STDOUT: source_filename = "result_types.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.ByValue = type { i8 }
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [79 x i8] c"carbon: C++ exception escaped into Carbon through `V::operator=`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.1 = private unnamed_addr constant [85 x i8] c"carbon: C++ exception escaped into Carbon through `ByValue::operator=`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CAssign.Main(ptr %a, ptr %b, ptr %c, ptr %d) #0 !dbg !130 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc18_5.1.temp = alloca [1 x i8], align 1, !dbg !141
// CHECK:STDOUT:   call void @_ZN1VaSERKS_.carbon_thunk.r_(ptr %a, ptr %b), !dbg !139
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc18_5.1.temp), !dbg !141
// CHECK:STDOUT:   call void @_ZN7ByValueaSERKS_.carbon_thunk.r_(ptr %c, ptr %d, ptr %.loc18_5.1.temp), !dbg !141
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a48badbb45ac7757(ptr %.loc18_5.1.temp), !dbg !141
// CHECK:STDOUT:   ret void, !dbg !143
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN1VaSERKS_.carbon_thunk.r_(ptr noundef nonnull align 1 dereferenceable(1) %this, ptr noundef %0) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !153
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !153
// CHECK:STDOUT:   %1 = load ptr, ptr %this.addr, align 8, !tbaa !153, !nonnull !43
// CHECK:STDOUT:   %2 = load ptr, ptr %.addr, align 8, !tbaa !153
// CHECK:STDOUT:   invoke void @_ZN1VaSERKS_(ptr noundef nonnull align 1 dereferenceable(1) %1, ptr noundef nonnull align 1 dereferenceable(1) %2)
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
// CHECK:STDOUT:   %call = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 78) #0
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
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN7ByValueaSERKS_.carbon_thunk.r_(ptr noundef nonnull align 1 dereferenceable(1) %this, ptr noundef %0, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !156
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !156
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !156
// CHECK:STDOUT:   %1 = load ptr, ptr %return.addr, align 8, !tbaa !156
// CHECK:STDOUT:   %2 = load ptr, ptr %this.addr, align 8, !tbaa !156, !nonnull !43
// CHECK:STDOUT:   %3 = load ptr, ptr %.addr, align 8, !tbaa !156
// CHECK:STDOUT:   invoke void @_ZN7ByValueaSERKS_(ptr dead_on_unwind writable sret(%struct.ByValue) align 1 %1, ptr noundef nonnull align 1 dereferenceable(1) %2, ptr noundef nonnull align 1 dereferenceable(1) %3)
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
// CHECK:STDOUT:   %7 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.1, i64 noundef 84) #0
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
// CHECK:STDOUT: declare void @_ZN7ByValueD1Ev(ptr noundef nonnull align 1 dereferenceable(1)) unnamed_addr #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.a48badbb45ac7757(ptr %t) #0 !dbg !145 {
// CHECK:STDOUT:   call void @_ZN7ByValueD1Ev(ptr %t), !dbg !149
// CHECK:STDOUT:   ret void, !dbg !150
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZN1VaSERKS_(ptr noundef nonnull align 1 dereferenceable(1), ptr noundef nonnull align 1 dereferenceable(1)) #4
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
// CHECK:STDOUT: declare void @_ZN7ByValueaSERKS_(ptr dead_on_unwind writable sret(%struct.ByValue) align 1, ptr noundef nonnull align 1 dereferenceable(1), ptr noundef nonnull align 1 dereferenceable(1)) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @__gxx_personality_v0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_begin_catch, { 1, 2, 0 }
// CHECK:STDOUT: uselistorder ptr @write, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_rethrow, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__clang_call_terminate, { 1, 0 }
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!125}
// CHECK:STDOUT: !llvm.module.flags = !{!46, !47, !48, !49, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!51}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !12 = !{null, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !29 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !37 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !38 = !{!"omnipotent char", !37, i64 0}
// CHECK:STDOUT: !39 = !{!"any pointer", !38, i64 0}
// CHECK:STDOUT: !43 = !{}
// CHECK:STDOUT: !44 = !{!"int", !38, i64 0}
// CHECK:STDOUT: !46 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !47 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !48 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !49 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !50 = !{!"__libc_errno", !44, i64 0}
// CHECK:STDOUT: !51 = !{!50, !44, i64 0}
// CHECK:STDOUT: !124 = !DIFile(filename: "result_types.carbon", directory: "")
// CHECK:STDOUT: !125 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !124, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !126 = !{null, !7, !7, !7, !7}
// CHECK:STDOUT: !127 = !DISubroutineType(types: !126)
// CHECK:STDOUT: !130 = distinct !DISubprogram(name: "Assign", linkageName: "_CAssign.Main", scope: null, file: !124, line: 16, type: !127, spFlags: DISPFlagDefinition, unit: !125, retainedNodes: !144)
// CHECK:STDOUT: !131 = !DILocalVariable(arg: 1, scope: !130, type: !7)
// CHECK:STDOUT: !132 = !DILocalVariable(arg: 2, scope: !130, type: !7)
// CHECK:STDOUT: !133 = !DILocalVariable(arg: 3, scope: !130, type: !7)
// CHECK:STDOUT: !134 = !DILocalVariable(arg: 4, scope: !130, type: !7)
// CHECK:STDOUT: !139 = !DILocation(line: 17, column: 3, scope: !130)
// CHECK:STDOUT: !141 = !DILocation(line: 18, column: 3, scope: !130)
// CHECK:STDOUT: !143 = !DILocation(line: 16, column: 1, scope: !130)
// CHECK:STDOUT: !144 = !{!131, !132, !133, !134}
// CHECK:STDOUT: !145 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.a48badbb45ac7757", scope: null, file: !29, line: 36, type: !13, spFlags: DISPFlagDefinition, unit: !125, retainedNodes: !151)
// CHECK:STDOUT: !146 = !DILocalVariable(arg: 1, scope: !145, type: !7)
// CHECK:STDOUT: !149 = !DILocation(line: 38, column: 5, scope: !145)
// CHECK:STDOUT: !150 = !DILocation(line: 36, column: 1, scope: !145)
// CHECK:STDOUT: !151 = !{!146}
// CHECK:STDOUT: !152 = !{!"p1 _ZTS1V", !39, i64 0}
// CHECK:STDOUT: !153 = !{!152, !152, i64 0}
// CHECK:STDOUT: !155 = !{!"p1 _ZTS7ByValue", !39, i64 0}
// CHECK:STDOUT: !156 = !{!155, !155, i64 0}
// CHECK:STDOUT:
