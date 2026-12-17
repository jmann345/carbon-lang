// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/var_param_storage_dependent.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/var_param_storage_dependent.carbon

// An initializer that depends on the template, and whose value initializes a
// by-value parameter of the call that the conversion builds. Each template
// should make the same calls as its concrete twin (template generics,
// p2200). The template does not yet destroy the temporaries and parameters
// that the concrete one destroys: delayed actions have no cleanup scope of
// their own yet.

// --- dependent_initializer_by_value_ctor.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct A {
  A(A&&);
  A(const A&) = delete;
  ~A();
  static auto Make() -> A;
};
struct B { B(A); ~B(); };
''';

fn UseConcrete() {
  var unused b: Cpp.B = Cpp.A.Make();
}

fn F(template T: type) {
  var unused b: Cpp.B = T.Make();
}

fn UseTemplate() {
  F(Cpp.A);
}

// --- dependent_initializer_copyable_by_value_ctor.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct A { A(const A&); ~A(); static auto Make() -> A; };
struct B { B(A); ~B(); };
''';

fn UseConcrete() {
  var unused b: Cpp.B = Cpp.A.Make();
}

fn F(template T: type) {
  var unused b: Cpp.B = T.Make();
}

fn UseTemplate() {
  F(Cpp.A);
}

// --- dependent_initializer_var_self_conversion.carbon
library "[[@TEST_NAME]]";

class Other { var n: i32; }

class Part {
  var n: i32;
  fn Make() -> Self { return {.n = 1}; }
  impl as Core.Copy {
    fn Op(self: Self) -> Self { return {.n = self.n + 10}; }
  }
  impl as Core.ImplicitAs(Other) {
    fn Convert(var self: Self) -> Other { return {.n = self.n}; }
  }
}

fn UseConcrete() -> i32 {
  var o: Other = Part.Make();
  return o.n;
}

fn F(template T: type) -> i32 {
  var o: Other = T.Make();
  return o.n;
}

fn UseTemplate() -> i32 {
  return F(Part);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'dependent_initializer_by_value_ctor.carbon'
// CHECK:STDOUT: source_filename = "dependent_initializer_by_value_ctor.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.A = type { i8 }
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [74 x i8] c"carbon: C++ exception escaped into Carbon through `A::Make`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.1 = private unnamed_addr constant [71 x i8] c"carbon: C++ exception escaped into Carbon through `B::B`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUseConcrete.Main() #0 !dbg !13 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca [1 x i8], align 1, !dbg !14
// CHECK:STDOUT:   %_.var = alloca [1 x i8], align 1, !dbg !15
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !14
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var), !dbg !15
// CHECK:STDOUT:   call void @_ZN1A4MakeEv.carbon_thunk.(ptr %_.var), !dbg !16
// CHECK:STDOUT:   call void @_ZN1BC1E1A.carbon_thunk.v(ptr %_.var, ptr %b.var), !dbg !14
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e885b4b34ded440e(ptr %_.var), !dbg !15
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b993e18582fc56e0(ptr %b.var), !dbg !14
// CHECK:STDOUT:   ret void, !dbg !18
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN1A4MakeEv.carbon_thunk.(ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !47
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !47
// CHECK:STDOUT:   invoke void @_ZN1A4MakeEv(ptr dead_on_unwind writable sret(%struct.A) align 1 %0)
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
// CHECK:STDOUT:   %call = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 73) #0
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
// CHECK:STDOUT: define internal void @_ZN1BC1E1A.carbon_thunk.v(ptr noundef %0, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %agg.tmp = alloca %struct.A, align 1
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !47
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !50
// CHECK:STDOUT:   %1 = load ptr, ptr %return.addr, align 8, !tbaa !50
// CHECK:STDOUT:   %2 = load ptr, ptr %.addr, align 8, !tbaa !47
// CHECK:STDOUT:   invoke void @_ZN1AC1EOS_(ptr noundef nonnull align 1 dereferenceable(1) %agg.tmp, ptr noundef nonnull align 1 dereferenceable(1) %2)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   invoke void @_ZN1BC1E1A(ptr noundef nonnull align 1 dereferenceable(1) %1, ptr nofreeobj noundef align 1 dereferenceable(1) %agg.tmp)
// CHECK:STDOUT:           to label %invoke.cont2 unwind label %lpad1
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont2:                                     ; preds = %invoke.cont
// CHECK:STDOUT:   call void @_ZN1AD1Ev(ptr noundef nonnull align 1 dereferenceable(1) %agg.tmp) #0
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
// CHECK:STDOUT: lpad1:                                            ; preds = %invoke.cont
// CHECK:STDOUT:   %6 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %7 = extractvalue { ptr, i32 } %6, 0
// CHECK:STDOUT:   store ptr %7, ptr %exn.slot, align 8
// CHECK:STDOUT:   %8 = extractvalue { ptr, i32 } %6, 1
// CHECK:STDOUT:   store i32 %8, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   call void @_ZN1AD1Ev(ptr noundef nonnull align 1 dereferenceable(1) %agg.tmp) #0
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad1, %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %9 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.1, i64 noundef 70) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont2
// CHECK:STDOUT:   ret void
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
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare void @_ZN1AD1Ev(ptr noundef nonnull align 1 dereferenceable(1)) unnamed_addr #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare void @_ZN1BD1Ev(ptr noundef nonnull align 1 dereferenceable(1)) unnamed_addr #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUseTemplate.Main() #0 !dbg !19 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.Main.35eff4004be89a7e(), !dbg !20
// CHECK:STDOUT:   ret void, !dbg !21
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.e885b4b34ded440e(ptr %t) #0 !dbg !23 {
// CHECK:STDOUT:   call void @_ZN1AD1Ev(ptr %t), !dbg !27
// CHECK:STDOUT:   ret void, !dbg !28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.b993e18582fc56e0(ptr %t) #0 !dbg !30 {
// CHECK:STDOUT:   call void @_ZN1BD1Ev(ptr %t), !dbg !34
// CHECK:STDOUT:   ret void, !dbg !35
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.35eff4004be89a7e() #0 !dbg !37 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca [1 x i8], align 1, !dbg !38
// CHECK:STDOUT:   %_.var = alloca [1 x i8], align 1, !dbg !40
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !38
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var), !dbg !40
// CHECK:STDOUT:   call void @_ZN1A4MakeEv.carbon_thunk.(ptr %_.var), !dbg !39
// CHECK:STDOUT:   call void @_ZN1BC1E1A.carbon_thunk.v(ptr %_.var, ptr %b.var), !dbg !38
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e885b4b34ded440e(ptr %_.var), !dbg !40
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b993e18582fc56e0(ptr %b.var), !dbg !38
// CHECK:STDOUT:   ret void, !dbg !42
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZN1A4MakeEv(ptr dead_on_unwind writable sret(%struct.A) align 1) #4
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
// CHECK:STDOUT: declare void @_ZN1AC1EOS_(ptr noundef nonnull align 1 dereferenceable(1), ptr noundef nonnull align 1 dereferenceable(1)) unnamed_addr #4
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZN1BC1E1A(ptr noundef nonnull align 1 dereferenceable(1), ptr nofreeobj noundef align 1 dereferenceable(1)) unnamed_addr #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZN1AD1Ev, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 3, 2 }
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!51, !52, !53, !54, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!57}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "dependent_initializer_by_value_ctor.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !{null}
// CHECK:STDOUT: !7 = !DISubroutineType(types: !6)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{null, !8}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !13 = distinct !DISubprogram(name: "UseConcrete", linkageName: "_CUseConcrete.Main", scope: null, file: !4, line: 13, type: !7, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !14 = !DILocation(line: 14, column: 3, scope: !13)
// CHECK:STDOUT: !15 = !DILocation(line: 10, column: 15, scope: !13)
// CHECK:STDOUT: !16 = !DILocation(line: 14, column: 25, scope: !13)
// CHECK:STDOUT: !18 = !DILocation(line: 13, column: 1, scope: !13)
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "UseTemplate", linkageName: "_CUseTemplate.Main", scope: null, file: !4, line: 21, type: !7, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !20 = !DILocation(line: 22, column: 3, scope: !19)
// CHECK:STDOUT: !21 = !DILocation(line: 21, column: 1, scope: !19)
// CHECK:STDOUT: !22 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !23 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.e885b4b34ded440e", scope: null, file: !22, line: 36, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !29)
// CHECK:STDOUT: !24 = !DILocalVariable(arg: 1, scope: !23, type: !8)
// CHECK:STDOUT: !27 = !DILocation(line: 38, column: 5, scope: !23)
// CHECK:STDOUT: !28 = !DILocation(line: 36, column: 1, scope: !23)
// CHECK:STDOUT: !29 = !{!24}
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.b993e18582fc56e0", scope: null, file: !22, line: 36, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !36)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 1, scope: !30, type: !8)
// CHECK:STDOUT: !34 = !DILocation(line: 38, column: 5, scope: !30)
// CHECK:STDOUT: !35 = !DILocation(line: 36, column: 1, scope: !30)
// CHECK:STDOUT: !36 = !{!31}
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.35eff4004be89a7e", scope: null, file: !4, line: 17, type: !7, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !38 = !DILocation(line: 18, column: 3, scope: !37)
// CHECK:STDOUT: !39 = !DILocation(line: 18, column: 25, scope: !37)
// CHECK:STDOUT: !40 = !DILocation(line: 10, column: 15, scope: !37)
// CHECK:STDOUT: !42 = !DILocation(line: 17, column: 1, scope: !37)
// CHECK:STDOUT: !43 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !44 = !{!"omnipotent char", !43, i64 0}
// CHECK:STDOUT: !45 = !{!"any pointer", !44, i64 0}
// CHECK:STDOUT: !46 = !{!"p1 _ZTS1A", !45, i64 0}
// CHECK:STDOUT: !47 = !{!46, !46, i64 0}
// CHECK:STDOUT: !49 = !{!"p1 _ZTS1B", !45, i64 0}
// CHECK:STDOUT: !50 = !{!49, !49, i64 0}
// CHECK:STDOUT: !51 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !52 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !53 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !54 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !55 = !{!"int", !44, i64 0}
// CHECK:STDOUT: !56 = !{!"__libc_errno", !55, i64 0}
// CHECK:STDOUT: !57 = !{!56, !55, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'dependent_initializer_copyable_by_value_ctor.carbon'
// CHECK:STDOUT: source_filename = "dependent_initializer_copyable_by_value_ctor.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.A.4 = type { i8 }
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [74 x i8] c"carbon: C++ exception escaped into Carbon through `A::Make`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.1 = private unnamed_addr constant [71 x i8] c"carbon: C++ exception escaped into Carbon through `B::B`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUseConcrete.Main() #0 !dbg !60 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca [1 x i8], align 1, !dbg !61
// CHECK:STDOUT:   %.loc9_36.1.temp = alloca [1 x i8], align 1, !dbg !62
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !61
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc9_36.1.temp), !dbg !62
// CHECK:STDOUT:   call void @_ZN1A4MakeEv.carbon_thunk.(ptr %.loc9_36.1.temp), !dbg !62
// CHECK:STDOUT:   call void @_ZN1BC1E1A.carbon_thunk._(ptr %.loc9_36.1.temp, ptr %b.var), !dbg !61
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e885b4b34ded440e(ptr %.loc9_36.1.temp), !dbg !62
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b993e18582fc56e0(ptr %b.var), !dbg !61
// CHECK:STDOUT:   ret void, !dbg !64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN1A4MakeEv.carbon_thunk.(ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !47
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !47
// CHECK:STDOUT:   invoke void @_ZN1A4MakeEv(ptr dead_on_unwind writable sret(%struct.A.4) align 1 %0)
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
// CHECK:STDOUT:   %call = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 73) #0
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
// CHECK:STDOUT: define internal void @_ZN1BC1E1A.carbon_thunk._(ptr noundef %0, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %agg.tmp = alloca %struct.A.4, align 1
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !47
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !50
// CHECK:STDOUT:   %1 = load ptr, ptr %return.addr, align 8, !tbaa !50
// CHECK:STDOUT:   %2 = load ptr, ptr %.addr, align 8, !tbaa !47
// CHECK:STDOUT:   invoke void @_ZN1AC1ERKS_(ptr noundef nonnull align 1 dereferenceable(1) %agg.tmp, ptr noundef nonnull align 1 dereferenceable(1) %2)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   invoke void @_ZN1BC1E1A(ptr noundef nonnull align 1 dereferenceable(1) %1, ptr nofreeobj noundef align 1 dereferenceable(1) %agg.tmp)
// CHECK:STDOUT:           to label %invoke.cont2 unwind label %lpad1
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont2:                                     ; preds = %invoke.cont
// CHECK:STDOUT:   call void @_ZN1AD1Ev(ptr noundef nonnull align 1 dereferenceable(1) %agg.tmp) #0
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
// CHECK:STDOUT: lpad1:                                            ; preds = %invoke.cont
// CHECK:STDOUT:   %6 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %7 = extractvalue { ptr, i32 } %6, 0
// CHECK:STDOUT:   store ptr %7, ptr %exn.slot, align 8
// CHECK:STDOUT:   %8 = extractvalue { ptr, i32 } %6, 1
// CHECK:STDOUT:   store i32 %8, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   call void @_ZN1AD1Ev(ptr noundef nonnull align 1 dereferenceable(1) %agg.tmp) #0
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad1, %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %9 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.1, i64 noundef 70) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont2
// CHECK:STDOUT:   ret void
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
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare void @_ZN1AD1Ev(ptr noundef nonnull align 1 dereferenceable(1)) unnamed_addr #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare void @_ZN1BD1Ev(ptr noundef nonnull align 1 dereferenceable(1)) unnamed_addr #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUseTemplate.Main() #0 !dbg !65 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.Main.35eff4004be89a7e(), !dbg !66
// CHECK:STDOUT:   ret void, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.e885b4b34ded440e(ptr %t) #0 !dbg !68 {
// CHECK:STDOUT:   call void @_ZN1AD1Ev(ptr %t), !dbg !72
// CHECK:STDOUT:   ret void, !dbg !73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.b993e18582fc56e0(ptr %t) #0 !dbg !75 {
// CHECK:STDOUT:   call void @_ZN1BD1Ev(ptr %t), !dbg !79
// CHECK:STDOUT:   ret void, !dbg !80
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.35eff4004be89a7e() #0 !dbg !82 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca [1 x i8], align 1, !dbg !83
// CHECK:STDOUT:   %.ac6.temp = alloca [1 x i8], align 1, !dbg !84
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !83
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.ac6.temp), !dbg !84
// CHECK:STDOUT:   call void @_ZN1A4MakeEv.carbon_thunk.(ptr %.ac6.temp), !dbg !84
// CHECK:STDOUT:   call void @_ZN1BC1E1A.carbon_thunk._(ptr %.ac6.temp, ptr %b.var), !dbg !83
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e885b4b34ded440e(ptr %.ac6.temp), !dbg !84
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b993e18582fc56e0(ptr %b.var), !dbg !83
// CHECK:STDOUT:   ret void, !dbg !86
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZN1A4MakeEv(ptr dead_on_unwind writable sret(%struct.A.4) align 1) #4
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
// CHECK:STDOUT: declare void @_ZN1AC1ERKS_(ptr noundef nonnull align 1 dereferenceable(1), ptr noundef nonnull align 1 dereferenceable(1)) unnamed_addr #4
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZN1BC1E1A(ptr noundef nonnull align 1 dereferenceable(1), ptr nofreeobj noundef align 1 dereferenceable(1)) unnamed_addr #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZN1AD1Ev, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 3, 2 }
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!59}
// CHECK:STDOUT: !llvm.module.flags = !{!51, !52, !53, !54, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!57}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !{null}
// CHECK:STDOUT: !7 = !DISubroutineType(types: !6)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{null, !8}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !22 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !43 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !44 = !{!"omnipotent char", !43, i64 0}
// CHECK:STDOUT: !45 = !{!"any pointer", !44, i64 0}
// CHECK:STDOUT: !46 = !{!"p1 _ZTS1A", !45, i64 0}
// CHECK:STDOUT: !47 = !{!46, !46, i64 0}
// CHECK:STDOUT: !49 = !{!"p1 _ZTS1B", !45, i64 0}
// CHECK:STDOUT: !50 = !{!49, !49, i64 0}
// CHECK:STDOUT: !51 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !52 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !53 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !54 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !55 = !{!"int", !44, i64 0}
// CHECK:STDOUT: !56 = !{!"__libc_errno", !55, i64 0}
// CHECK:STDOUT: !57 = !{!56, !55, i64 0}
// CHECK:STDOUT: !58 = !DIFile(filename: "dependent_initializer_copyable_by_value_ctor.carbon", directory: "")
// CHECK:STDOUT: !59 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !58, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "UseConcrete", linkageName: "_CUseConcrete.Main", scope: null, file: !58, line: 8, type: !7, spFlags: DISPFlagDefinition, unit: !59)
// CHECK:STDOUT: !61 = !DILocation(line: 9, column: 3, scope: !60)
// CHECK:STDOUT: !62 = !DILocation(line: 9, column: 25, scope: !60)
// CHECK:STDOUT: !64 = !DILocation(line: 8, column: 1, scope: !60)
// CHECK:STDOUT: !65 = distinct !DISubprogram(name: "UseTemplate", linkageName: "_CUseTemplate.Main", scope: null, file: !58, line: 16, type: !7, spFlags: DISPFlagDefinition, unit: !59)
// CHECK:STDOUT: !66 = !DILocation(line: 17, column: 3, scope: !65)
// CHECK:STDOUT: !67 = !DILocation(line: 16, column: 1, scope: !65)
// CHECK:STDOUT: !68 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.e885b4b34ded440e", scope: null, file: !22, line: 36, type: !10, spFlags: DISPFlagDefinition, unit: !59, retainedNodes: !74)
// CHECK:STDOUT: !69 = !DILocalVariable(arg: 1, scope: !68, type: !8)
// CHECK:STDOUT: !72 = !DILocation(line: 38, column: 5, scope: !68)
// CHECK:STDOUT: !73 = !DILocation(line: 36, column: 1, scope: !68)
// CHECK:STDOUT: !74 = !{!69}
// CHECK:STDOUT: !75 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.b993e18582fc56e0", scope: null, file: !22, line: 36, type: !10, spFlags: DISPFlagDefinition, unit: !59, retainedNodes: !81)
// CHECK:STDOUT: !76 = !DILocalVariable(arg: 1, scope: !75, type: !8)
// CHECK:STDOUT: !79 = !DILocation(line: 38, column: 5, scope: !75)
// CHECK:STDOUT: !80 = !DILocation(line: 36, column: 1, scope: !75)
// CHECK:STDOUT: !81 = !{!76}
// CHECK:STDOUT: !82 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.35eff4004be89a7e", scope: null, file: !58, line: 12, type: !7, spFlags: DISPFlagDefinition, unit: !59)
// CHECK:STDOUT: !83 = !DILocation(line: 13, column: 3, scope: !82)
// CHECK:STDOUT: !84 = !DILocation(line: 13, column: 25, scope: !82)
// CHECK:STDOUT: !86 = !DILocation(line: 12, column: 1, scope: !82)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'dependent_initializer_var_self_conversion.carbon'
// CHECK:STDOUT: source_filename = "dependent_initializer_var_self_conversion.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Part.val.loc7_38 = internal constant { i32 } { i32 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Part.Main(ptr sret({ i32 }) %return) #0 !dbg !96 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_37.3.n = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !99
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Part.val.loc7_38, i64 4, i1 false), !dbg !100
// CHECK:STDOUT:   ret void, !dbg !100
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Part.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !101 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_50.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !106
// CHECK:STDOUT:   %.loc9_50.2 = load i32, ptr %.loc9_50.1.n, align 4, !dbg !106
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc9_50.2, 10, !dbg !106
// CHECK:STDOUT:   %.loc9_57.2.n = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !107
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %.loc9_57.2.n, align 4, !dbg !107
// CHECK:STDOUT:   ret void, !dbg !108
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CConvert.Part.Main:ImplicitAs.efea104058052f62.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !110 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_60.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !116
// CHECK:STDOUT:   %.loc12_60.2 = load i32, ptr %.loc12_60.1.n, align 4, !dbg !116
// CHECK:STDOUT:   %.loc12_62.2.n = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !117
// CHECK:STDOUT:   store i32 %.loc12_60.2, ptr %.loc12_62.2.n, align 4, !dbg !117
// CHECK:STDOUT:   ret void, !dbg !118
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_CConvert:thunk:ImplicitAs.bcd2147c4e381075.Core:Part.Main:ImplicitAs.efea104058052f62.Core"(ptr sret({ i32 }) %return, ptr %self) #1 !dbg !120 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %self.var = alloca { i32 }, align 4, !dbg !124
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %self.var), !dbg !124
// CHECK:STDOUT:   call void @"_COp.Part.Main:Copy.Core"(ptr %self.var, ptr %self), !dbg !124
// CHECK:STDOUT:   call void @"_CConvert.Part.Main:ImplicitAs.efea104058052f62.Core"(ptr %return, ptr %self.var), !dbg !123
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bf4ed607decec4e2(ptr %self.var), !dbg !124
// CHECK:STDOUT:   ret void, !dbg !123
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.4d465ab19434f81c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !126 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_16.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !128
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc12_16.1.n), !dbg !128
// CHECK:STDOUT:   ret void, !dbg !128
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.fb8dffe2301a6469:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !132 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_16.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !134
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc12_16.1.n), !dbg !134
// CHECK:STDOUT:   ret void, !dbg !134
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseConcrete.Main() #0 !dbg !136 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca { i32 }, align 4, !dbg !139
// CHECK:STDOUT:   %.loc17_28.1.temp = alloca { i32 }, align 4, !dbg !140
// CHECK:STDOUT:   %.loc17_3.1.temp = alloca { i32 }, align 4, !dbg !139
// CHECK:STDOUT:   %self.var = alloca { i32 }, align 4, !dbg !141
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !139
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc17_28.1.temp), !dbg !140
// CHECK:STDOUT:   call void @_CMake.Part.Main(ptr %.loc17_28.1.temp), !dbg !140
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc17_3.1.temp), !dbg !139
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %self.var), !dbg !141
// CHECK:STDOUT:   call void @"_COp.Part.Main:Copy.Core"(ptr %self.var, ptr %.loc17_28.1.temp), !dbg !140
// CHECK:STDOUT:   call void @"_CConvert.Part.Main:ImplicitAs.efea104058052f62.Core"(ptr %o.var, ptr %self.var), !dbg !139
// CHECK:STDOUT:   %.loc18_11.1.n = getelementptr inbounds nuw { i32 }, ptr %o.var, i32 0, i32 0, !dbg !143
// CHECK:STDOUT:   %.loc18_11.2 = load i32, ptr %.loc18_11.1.n, align 4, !dbg !143
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bf4ed607decec4e2(ptr %self.var), !dbg !141
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bf4ed607decec4e2(ptr %.loc17_28.1.temp), !dbg !140
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6804c0187df0ed58(ptr %o.var), !dbg !139
// CHECK:STDOUT:   ret i32 %.loc18_11.2, !dbg !144
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6a519b95f6f059eb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !145 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_3.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !147
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_3.1.n), !dbg !147
// CHECK:STDOUT:   ret void, !dbg !147
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseTemplate.Main() #0 !dbg !149 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %F.call = call i32 @_CF.Main.57ab0828d9d66387(), !dbg !152
// CHECK:STDOUT:   ret i32 %F.call, !dbg !153
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.bf4ed607decec4e2(ptr %t) #0 !dbg !154 {
// CHECK:STDOUT:   call void @"_COp.fb8dffe2301a6469:core.SubobjectDestroy.Core"(ptr %t), !dbg !158
// CHECK:STDOUT:   ret void, !dbg !159
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !161 {
// CHECK:STDOUT:   ret void, !dbg !166
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.6804c0187df0ed58(ptr %t) #0 !dbg !168 {
// CHECK:STDOUT:   call void @"_COp.6a519b95f6f059eb:core.SubobjectDestroy.Core"(ptr %t), !dbg !172
// CHECK:STDOUT:   ret void, !dbg !173
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CF.Main.57ab0828d9d66387() #0 !dbg !175 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca { i32 }, align 4, !dbg !178
// CHECK:STDOUT:   %.40a.temp = alloca { i32 }, align 4, !dbg !179
// CHECK:STDOUT:   %.6b0.temp = alloca { i32 }, align 4, !dbg !178
// CHECK:STDOUT:   %self.var = alloca { i32 }, align 4, !dbg !180
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !178
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.40a.temp), !dbg !179
// CHECK:STDOUT:   call void @_CMake.Part.Main(ptr %.40a.temp), !dbg !179
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.6b0.temp), !dbg !178
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %self.var), !dbg !180
// CHECK:STDOUT:   call void @"_COp.Part.Main:Copy.Core"(ptr %self.var, ptr %.40a.temp), !dbg !179
// CHECK:STDOUT:   call void @"_CConvert.Part.Main:ImplicitAs.efea104058052f62.Core"(ptr %o.var, ptr %self.var), !dbg !178
// CHECK:STDOUT:   %.loc23_11.1.n = getelementptr inbounds nuw { i32 }, ptr %o.var, i32 0, i32 0, !dbg !182
// CHECK:STDOUT:   %.loc23_11.2 = load i32, ptr %.loc23_11.1.n, align 4, !dbg !182
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bf4ed607decec4e2(ptr %self.var), !dbg !180
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bf4ed607decec4e2(ptr %.40a.temp), !dbg !179
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6804c0187df0ed58(ptr %o.var), !dbg !178
// CHECK:STDOUT:   ret i32 %.loc23_11.2, !dbg !183
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 2, 3, 8, 7, 6, 5, 4 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.bf4ed607decec4e2, { 0, 1, 4, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!88}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{null, !8}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !22 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !87 = !DIFile(filename: "dependent_initializer_var_self_conversion.carbon", directory: "")
// CHECK:STDOUT: !88 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !87, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !89 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !90 = !{!8}
// CHECK:STDOUT: !91 = !DISubroutineType(types: !90)
// CHECK:STDOUT: !92 = !{!8, !8}
// CHECK:STDOUT: !93 = !DISubroutineType(types: !92)
// CHECK:STDOUT: !94 = !{!89}
// CHECK:STDOUT: !95 = !DISubroutineType(types: !94)
// CHECK:STDOUT: !96 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Part.Main", scope: null, file: !87, line: 7, type: !91, spFlags: DISPFlagDefinition, unit: !88)
// CHECK:STDOUT: !99 = !DILocation(line: 7, column: 30, scope: !96)
// CHECK:STDOUT: !100 = !DILocation(line: 7, column: 23, scope: !96)
// CHECK:STDOUT: !101 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Part.Main:Copy.Core", scope: null, file: !87, line: 9, type: !93, spFlags: DISPFlagDefinition, unit: !88, retainedNodes: !109)
// CHECK:STDOUT: !102 = !DILocalVariable(arg: 1, scope: !101, type: !8)
// CHECK:STDOUT: !106 = !DILocation(line: 9, column: 46, scope: !101)
// CHECK:STDOUT: !107 = !DILocation(line: 9, column: 40, scope: !101)
// CHECK:STDOUT: !108 = !DILocation(line: 9, column: 33, scope: !101)
// CHECK:STDOUT: !109 = !{!102}
// CHECK:STDOUT: !110 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.Part.Main:ImplicitAs.efea104058052f62.Core", scope: null, file: !87, line: 12, type: !93, spFlags: DISPFlagDefinition, unit: !88, retainedNodes: !119)
// CHECK:STDOUT: !111 = !DILocalVariable(arg: 1, scope: !110, type: !8)
// CHECK:STDOUT: !116 = !DILocation(line: 12, column: 56, scope: !110)
// CHECK:STDOUT: !117 = !DILocation(line: 12, column: 50, scope: !110)
// CHECK:STDOUT: !118 = !DILocation(line: 12, column: 43, scope: !110)
// CHECK:STDOUT: !119 = !{!111}
// CHECK:STDOUT: !120 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert:thunk:ImplicitAs.bcd2147c4e381075.Core:Part.Main:ImplicitAs.efea104058052f62.Core", scope: null, file: !87, line: 12, type: !93, spFlags: DISPFlagDefinition, unit: !88, retainedNodes: !125)
// CHECK:STDOUT: !121 = !DILocalVariable(arg: 1, scope: !120, type: !8)
// CHECK:STDOUT: !123 = !DILocation(line: 12, column: 5, scope: !120)
// CHECK:STDOUT: !124 = !DILocation(line: 12, column: 16, scope: !120)
// CHECK:STDOUT: !125 = !{!121}
// CHECK:STDOUT: !126 = distinct !DISubprogram(name: "Op", linkageName: "_COp.4d465ab19434f81c:core.SubobjectDestroy.Core", scope: null, file: !87, line: 12, type: !10, spFlags: DISPFlagDefinition, unit: !88, retainedNodes: !131)
// CHECK:STDOUT: !127 = !DILocalVariable(arg: 1, scope: !126, type: !8)
// CHECK:STDOUT: !128 = !DILocation(line: 12, column: 16, scope: !126)
// CHECK:STDOUT: !129 = !{null, !89}
// CHECK:STDOUT: !130 = !DISubroutineType(types: !129)
// CHECK:STDOUT: !131 = !{!127}
// CHECK:STDOUT: !132 = distinct !DISubprogram(name: "Op", linkageName: "_COp.fb8dffe2301a6469:core.SubobjectDestroy.Core", scope: null, file: !87, line: 12, type: !10, spFlags: DISPFlagDefinition, unit: !88, retainedNodes: !135)
// CHECK:STDOUT: !133 = !DILocalVariable(arg: 1, scope: !132, type: !8)
// CHECK:STDOUT: !134 = !DILocation(line: 12, column: 16, scope: !132)
// CHECK:STDOUT: !135 = !{!133}
// CHECK:STDOUT: !136 = distinct !DISubprogram(name: "UseConcrete", linkageName: "_CUseConcrete.Main", scope: null, file: !87, line: 16, type: !95, spFlags: DISPFlagDefinition, unit: !88)
// CHECK:STDOUT: !139 = !DILocation(line: 17, column: 3, scope: !136)
// CHECK:STDOUT: !140 = !DILocation(line: 17, column: 18, scope: !136)
// CHECK:STDOUT: !141 = !DILocation(line: 12, column: 16, scope: !136)
// CHECK:STDOUT: !143 = !DILocation(line: 18, column: 10, scope: !136)
// CHECK:STDOUT: !144 = !DILocation(line: 18, column: 3, scope: !136)
// CHECK:STDOUT: !145 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6a519b95f6f059eb:core.SubobjectDestroy.Core", scope: null, file: !87, line: 17, type: !10, spFlags: DISPFlagDefinition, unit: !88, retainedNodes: !148)
// CHECK:STDOUT: !146 = !DILocalVariable(arg: 1, scope: !145, type: !8)
// CHECK:STDOUT: !147 = !DILocation(line: 17, column: 3, scope: !145)
// CHECK:STDOUT: !148 = !{!146}
// CHECK:STDOUT: !149 = distinct !DISubprogram(name: "UseTemplate", linkageName: "_CUseTemplate.Main", scope: null, file: !87, line: 26, type: !95, spFlags: DISPFlagDefinition, unit: !88)
// CHECK:STDOUT: !152 = !DILocation(line: 27, column: 10, scope: !149)
// CHECK:STDOUT: !153 = !DILocation(line: 27, column: 3, scope: !149)
// CHECK:STDOUT: !154 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.bf4ed607decec4e2", scope: null, file: !22, line: 36, type: !10, spFlags: DISPFlagDefinition, unit: !88, retainedNodes: !160)
// CHECK:STDOUT: !155 = !DILocalVariable(arg: 1, scope: !154, type: !8)
// CHECK:STDOUT: !158 = !DILocation(line: 38, column: 5, scope: !154)
// CHECK:STDOUT: !159 = !DILocation(line: 36, column: 1, scope: !154)
// CHECK:STDOUT: !160 = !{!155}
// CHECK:STDOUT: !161 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !22, line: 36, type: !130, spFlags: DISPFlagDefinition, unit: !88, retainedNodes: !167)
// CHECK:STDOUT: !162 = !DILocalVariable(arg: 1, scope: !161, type: !89)
// CHECK:STDOUT: !166 = !DILocation(line: 36, column: 1, scope: !161)
// CHECK:STDOUT: !167 = !{!162}
// CHECK:STDOUT: !168 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.6804c0187df0ed58", scope: null, file: !22, line: 36, type: !10, spFlags: DISPFlagDefinition, unit: !88, retainedNodes: !174)
// CHECK:STDOUT: !169 = !DILocalVariable(arg: 1, scope: !168, type: !8)
// CHECK:STDOUT: !172 = !DILocation(line: 38, column: 5, scope: !168)
// CHECK:STDOUT: !173 = !DILocation(line: 36, column: 1, scope: !168)
// CHECK:STDOUT: !174 = !{!169}
// CHECK:STDOUT: !175 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.57ab0828d9d66387", scope: null, file: !87, line: 21, type: !95, spFlags: DISPFlagDefinition, unit: !88)
// CHECK:STDOUT: !178 = !DILocation(line: 22, column: 3, scope: !175)
// CHECK:STDOUT: !179 = !DILocation(line: 22, column: 18, scope: !175)
// CHECK:STDOUT: !180 = !DILocation(line: 12, column: 16, scope: !175)
// CHECK:STDOUT: !182 = !DILocation(line: 23, column: 10, scope: !175)
// CHECK:STDOUT: !183 = !DILocation(line: 23, column: 3, scope: !175)
// CHECK:STDOUT:
