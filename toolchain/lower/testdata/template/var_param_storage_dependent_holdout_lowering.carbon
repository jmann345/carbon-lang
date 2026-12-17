// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/var_param_storage_dependent_holdout_lowering.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/var_param_storage_dependent_holdout_lowering.carbon

// The first two splits of var_param_storage_dependent_holdout.carbon, apart
// from its third, which is rejected, so that their lowering is checked. Each
// template should make the same calls as its concrete twin. The template does
// not yet destroy the temporaries and parameters that the concrete one
// destroys: delayed actions have no cleanup scope of their own yet.

// --- nested_template_by_value_ctor.carbon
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

fn G(template U: type) {
  F(U);
}

fn UseTemplate() {
  G(Cpp.A);
}

// --- two_specifics_var_self_conversion.carbon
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

class Part2 {
  var n: i32;
  fn Make() -> Self { return {.n = 2}; }
  impl as Core.Copy {
    fn Op(self: Self) -> Self { return {.n = self.n + 100}; }
  }
  impl as Core.ImplicitAs(Other) {
    fn Convert(var self: Self) -> Other { return {.n = self.n}; }
  }
}

fn UseConcrete() -> i32 {
  var o: Other = Part.Make();
  var o2: Other = Part2.Make();
  return o.n + o2.n;
}

fn F(template T: type) -> i32 {
  var o: Other = T.Make();
  return o.n;
}

fn UseTemplate() -> i32 {
  return F(Part) + F(Part2);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'nested_template_by_value_ctor.carbon'
// CHECK:STDOUT: source_filename = "nested_template_by_value_ctor.carbon"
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
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !50
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !50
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
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !50
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !53
// CHECK:STDOUT:   %1 = load ptr, ptr %return.addr, align 8, !tbaa !53
// CHECK:STDOUT:   %2 = load ptr, ptr %.addr, align 8, !tbaa !50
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
// CHECK:STDOUT:   call void @_CG.Main.35eff4004be89a7e(), !dbg !20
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
// CHECK:STDOUT: define linkonce_odr void @_CG.Main.35eff4004be89a7e() #0 !dbg !37 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.Main.35eff4004be89a7e(), !dbg !38
// CHECK:STDOUT:   ret void, !dbg !39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.35eff4004be89a7e() #0 !dbg !40 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca [1 x i8], align 1, !dbg !41
// CHECK:STDOUT:   %_.var = alloca [1 x i8], align 1, !dbg !43
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !41
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var), !dbg !43
// CHECK:STDOUT:   call void @_ZN1A4MakeEv.carbon_thunk.(ptr %_.var), !dbg !42
// CHECK:STDOUT:   call void @_ZN1BC1E1A.carbon_thunk.v(ptr %_.var, ptr %b.var), !dbg !41
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e885b4b34ded440e(ptr %_.var), !dbg !43
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b993e18582fc56e0(ptr %b.var), !dbg !41
// CHECK:STDOUT:   ret void, !dbg !45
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
// CHECK:STDOUT: !llvm.module.flags = !{!54, !55, !56, !57, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!60}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "nested_template_by_value_ctor.carbon", directory: "")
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
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "UseTemplate", linkageName: "_CUseTemplate.Main", scope: null, file: !4, line: 25, type: !7, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !20 = !DILocation(line: 26, column: 3, scope: !19)
// CHECK:STDOUT: !21 = !DILocation(line: 25, column: 1, scope: !19)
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
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.35eff4004be89a7e", scope: null, file: !4, line: 21, type: !7, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !38 = !DILocation(line: 22, column: 3, scope: !37)
// CHECK:STDOUT: !39 = !DILocation(line: 21, column: 1, scope: !37)
// CHECK:STDOUT: !40 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.35eff4004be89a7e", scope: null, file: !4, line: 17, type: !7, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !41 = !DILocation(line: 18, column: 3, scope: !40)
// CHECK:STDOUT: !42 = !DILocation(line: 18, column: 25, scope: !40)
// CHECK:STDOUT: !43 = !DILocation(line: 10, column: 15, scope: !40)
// CHECK:STDOUT: !45 = !DILocation(line: 17, column: 1, scope: !40)
// CHECK:STDOUT: !46 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !47 = !{!"omnipotent char", !46, i64 0}
// CHECK:STDOUT: !48 = !{!"any pointer", !47, i64 0}
// CHECK:STDOUT: !49 = !{!"p1 _ZTS1A", !48, i64 0}
// CHECK:STDOUT: !50 = !{!49, !49, i64 0}
// CHECK:STDOUT: !52 = !{!"p1 _ZTS1B", !48, i64 0}
// CHECK:STDOUT: !53 = !{!52, !52, i64 0}
// CHECK:STDOUT: !54 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !55 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !56 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !57 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !58 = !{!"int", !47, i64 0}
// CHECK:STDOUT: !59 = !{!"__libc_errno", !58, i64 0}
// CHECK:STDOUT: !60 = !{!59, !58, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'two_specifics_var_self_conversion.carbon'
// CHECK:STDOUT: source_filename = "two_specifics_var_self_conversion.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Part.val.loc7_38 = internal constant { i32 } { i32 1 }
// CHECK:STDOUT: @Part2.val.loc18_38 = internal constant { i32 } { i32 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Part.Main(ptr sret({ i32 }) %return) #0 !dbg !70 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_37.3.n = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !73
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Part.val.loc7_38, i64 4, i1 false), !dbg !74
// CHECK:STDOUT:   ret void, !dbg !74
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Part.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !75 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_50.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !80
// CHECK:STDOUT:   %.loc9_50.2 = load i32, ptr %.loc9_50.1.n, align 4, !dbg !80
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc9_50.2, 10, !dbg !80
// CHECK:STDOUT:   %.loc9_57.2.n = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !81
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %.loc9_57.2.n, align 4, !dbg !81
// CHECK:STDOUT:   ret void, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CConvert.Part.Main:ImplicitAs.efea104058052f62.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !84 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_60.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !90
// CHECK:STDOUT:   %.loc12_60.2 = load i32, ptr %.loc12_60.1.n, align 4, !dbg !90
// CHECK:STDOUT:   %.loc12_62.2.n = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !91
// CHECK:STDOUT:   store i32 %.loc12_60.2, ptr %.loc12_62.2.n, align 4, !dbg !91
// CHECK:STDOUT:   ret void, !dbg !92
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_CConvert:thunk:ImplicitAs.bcd2147c4e381075.Core:Part.Main:ImplicitAs.efea104058052f62.Core"(ptr sret({ i32 }) %return, ptr %self) #1 !dbg !94 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %self.var = alloca { i32 }, align 4, !dbg !98
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %self.var), !dbg !98
// CHECK:STDOUT:   call void @"_COp.Part.Main:Copy.Core"(ptr %self.var, ptr %self), !dbg !98
// CHECK:STDOUT:   call void @"_CConvert.Part.Main:ImplicitAs.efea104058052f62.Core"(ptr %return, ptr %self.var), !dbg !97
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bf4ed607decec4e2(ptr %self.var), !dbg !98
// CHECK:STDOUT:   ret void, !dbg !97
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.4d465ab19434f81c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !100 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_16.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !102
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc12_16.1.n), !dbg !102
// CHECK:STDOUT:   ret void, !dbg !102
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.fb8dffe2301a6469:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !106 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_16.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !108
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc12_16.1.n), !dbg !108
// CHECK:STDOUT:   ret void, !dbg !108
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Part2.Main(ptr sret({ i32 }) %return) #0 !dbg !110 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc18_37.3.n = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !113
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Part2.val.loc18_38, i64 4, i1 false), !dbg !114
// CHECK:STDOUT:   ret void, !dbg !114
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Part2.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !115 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_50.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !120
// CHECK:STDOUT:   %.loc20_50.2 = load i32, ptr %.loc20_50.1.n, align 4, !dbg !120
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc20_50.2, 100, !dbg !120
// CHECK:STDOUT:   %.loc20_58.2.n = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !121
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %.loc20_58.2.n, align 4, !dbg !121
// CHECK:STDOUT:   ret void, !dbg !122
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CConvert.Part2.Main:ImplicitAs.efea104058052f62.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !124 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc23_60.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !130
// CHECK:STDOUT:   %.loc23_60.2 = load i32, ptr %.loc23_60.1.n, align 4, !dbg !130
// CHECK:STDOUT:   %.loc23_62.2.n = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !131
// CHECK:STDOUT:   store i32 %.loc23_60.2, ptr %.loc23_62.2.n, align 4, !dbg !131
// CHECK:STDOUT:   ret void, !dbg !132
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_CConvert:thunk:ImplicitAs.4f856f8046399bcd.Core:Part2.Main:ImplicitAs.efea104058052f62.Core"(ptr sret({ i32 }) %return, ptr %self) #1 !dbg !134 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %self.var = alloca { i32 }, align 4, !dbg !138
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %self.var), !dbg !138
// CHECK:STDOUT:   call void @"_COp.Part2.Main:Copy.Core"(ptr %self.var, ptr %self), !dbg !138
// CHECK:STDOUT:   call void @"_CConvert.Part2.Main:ImplicitAs.efea104058052f62.Core"(ptr %return, ptr %self.var), !dbg !137
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.96734557e444bf27(ptr %self.var), !dbg !138
// CHECK:STDOUT:   ret void, !dbg !137
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.55be1b020a666fea:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !140 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc23_16.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !142
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc23_16.1.n), !dbg !142
// CHECK:STDOUT:   ret void, !dbg !142
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseConcrete.Main() #0 !dbg !144 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca { i32 }, align 4, !dbg !147
// CHECK:STDOUT:   %.loc28_28.1.temp = alloca { i32 }, align 4, !dbg !148
// CHECK:STDOUT:   %.loc28_3.1.temp = alloca { i32 }, align 4, !dbg !147
// CHECK:STDOUT:   %self.var.loc12 = alloca { i32 }, align 4, !dbg !149
// CHECK:STDOUT:   %o2.var = alloca { i32 }, align 4, !dbg !151
// CHECK:STDOUT:   %.loc29_30.1.temp = alloca { i32 }, align 4, !dbg !152
// CHECK:STDOUT:   %.loc29_3.1.temp = alloca { i32 }, align 4, !dbg !151
// CHECK:STDOUT:   %self.var.loc23 = alloca { i32 }, align 4, !dbg !153
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !147
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc28_28.1.temp), !dbg !148
// CHECK:STDOUT:   call void @_CMake.Part.Main(ptr %.loc28_28.1.temp), !dbg !148
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc28_3.1.temp), !dbg !147
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %self.var.loc12), !dbg !149
// CHECK:STDOUT:   call void @"_COp.Part.Main:Copy.Core"(ptr %self.var.loc12, ptr %.loc28_28.1.temp), !dbg !148
// CHECK:STDOUT:   call void @"_CConvert.Part.Main:ImplicitAs.efea104058052f62.Core"(ptr %o.var, ptr %self.var.loc12), !dbg !147
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o2.var), !dbg !151
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc29_30.1.temp), !dbg !152
// CHECK:STDOUT:   call void @_CMake.Part2.Main(ptr %.loc29_30.1.temp), !dbg !152
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc29_3.1.temp), !dbg !151
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %self.var.loc23), !dbg !153
// CHECK:STDOUT:   call void @"_COp.Part2.Main:Copy.Core"(ptr %self.var.loc23, ptr %.loc29_30.1.temp), !dbg !152
// CHECK:STDOUT:   call void @"_CConvert.Part2.Main:ImplicitAs.efea104058052f62.Core"(ptr %o2.var, ptr %self.var.loc23), !dbg !151
// CHECK:STDOUT:   %.loc30_11.1.n = getelementptr inbounds nuw { i32 }, ptr %o.var, i32 0, i32 0, !dbg !155
// CHECK:STDOUT:   %.loc30_18.1.n = getelementptr inbounds nuw { i32 }, ptr %o2.var, i32 0, i32 0, !dbg !156
// CHECK:STDOUT:   %.loc30_11.2 = load i32, ptr %.loc30_11.1.n, align 4, !dbg !155
// CHECK:STDOUT:   %.loc30_18.2 = load i32, ptr %.loc30_18.1.n, align 4, !dbg !156
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc30_11.2, %.loc30_18.2, !dbg !155
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.96734557e444bf27(ptr %self.var.loc23), !dbg !153
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.96734557e444bf27(ptr %.loc29_30.1.temp), !dbg !152
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6804c0187df0ed58(ptr %o2.var), !dbg !151
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bf4ed607decec4e2(ptr %self.var.loc12), !dbg !149
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bf4ed607decec4e2(ptr %.loc28_28.1.temp), !dbg !148
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6804c0187df0ed58(ptr %o.var), !dbg !147
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !157
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6a519b95f6f059eb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !158 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc29_3.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !160
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc29_3.1.n), !dbg !160
// CHECK:STDOUT:   ret void, !dbg !160
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseTemplate.Main() #0 !dbg !162 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %F.call.loc39_16 = call i32 @_CF.Main.57ab0828d9d66387(), !dbg !165
// CHECK:STDOUT:   %F.call.loc39_27 = call i32 @_CF.Main.15d0d8c2d33e8002(), !dbg !166
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %F.call.loc39_16, %F.call.loc39_27, !dbg !165
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !167
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.bf4ed607decec4e2(ptr %t) #0 !dbg !168 {
// CHECK:STDOUT:   call void @"_COp.fb8dffe2301a6469:core.SubobjectDestroy.Core"(ptr %t), !dbg !172
// CHECK:STDOUT:   ret void, !dbg !173
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !175 {
// CHECK:STDOUT:   ret void, !dbg !180
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.96734557e444bf27(ptr %t) #0 !dbg !182 {
// CHECK:STDOUT:   call void @"_COp.55be1b020a666fea:core.SubobjectDestroy.Core"(ptr %t), !dbg !186
// CHECK:STDOUT:   ret void, !dbg !187
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.6804c0187df0ed58(ptr %t) #0 !dbg !189 {
// CHECK:STDOUT:   call void @"_COp.6a519b95f6f059eb:core.SubobjectDestroy.Core"(ptr %t), !dbg !193
// CHECK:STDOUT:   ret void, !dbg !194
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CF.Main.57ab0828d9d66387() #0 !dbg !196 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca { i32 }, align 4, !dbg !199
// CHECK:STDOUT:   %.40a.temp = alloca { i32 }, align 4, !dbg !200
// CHECK:STDOUT:   %.6b0348.2.temp = alloca { i32 }, align 4, !dbg !199
// CHECK:STDOUT:   %self.var.6f0 = alloca { i32 }, align 4, !dbg !201
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !199
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.40a.temp), !dbg !200
// CHECK:STDOUT:   call void @_CMake.Part.Main(ptr %.40a.temp), !dbg !200
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.6b0348.2.temp), !dbg !199
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %self.var.6f0), !dbg !201
// CHECK:STDOUT:   call void @"_COp.Part.Main:Copy.Core"(ptr %self.var.6f0, ptr %.40a.temp), !dbg !200
// CHECK:STDOUT:   call void @"_CConvert.Part.Main:ImplicitAs.efea104058052f62.Core"(ptr %o.var, ptr %self.var.6f0), !dbg !199
// CHECK:STDOUT:   %.loc35_11.1.n = getelementptr inbounds nuw { i32 }, ptr %o.var, i32 0, i32 0, !dbg !203
// CHECK:STDOUT:   %.loc35_11.2 = load i32, ptr %.loc35_11.1.n, align 4, !dbg !203
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bf4ed607decec4e2(ptr %self.var.6f0), !dbg !201
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bf4ed607decec4e2(ptr %.40a.temp), !dbg !200
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6804c0187df0ed58(ptr %o.var), !dbg !199
// CHECK:STDOUT:   ret i32 %.loc35_11.2, !dbg !204
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CF.Main.15d0d8c2d33e8002() #0 !dbg !205 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca { i32 }, align 4, !dbg !208
// CHECK:STDOUT:   %.71c.temp = alloca { i32 }, align 4, !dbg !209
// CHECK:STDOUT:   %.6b0348.1.temp = alloca { i32 }, align 4, !dbg !208
// CHECK:STDOUT:   %self.var.41e = alloca { i32 }, align 4, !dbg !210
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !208
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.71c.temp), !dbg !209
// CHECK:STDOUT:   call void @_CMake.Part2.Main(ptr %.71c.temp), !dbg !209
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.6b0348.1.temp), !dbg !208
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %self.var.41e), !dbg !210
// CHECK:STDOUT:   call void @"_COp.Part2.Main:Copy.Core"(ptr %self.var.41e, ptr %.71c.temp), !dbg !209
// CHECK:STDOUT:   call void @"_CConvert.Part2.Main:ImplicitAs.efea104058052f62.Core"(ptr %o.var, ptr %self.var.41e), !dbg !208
// CHECK:STDOUT:   %.loc35_11.1.n = getelementptr inbounds nuw { i32 }, ptr %o.var, i32 0, i32 0, !dbg !212
// CHECK:STDOUT:   %.loc35_11.2 = load i32, ptr %.loc35_11.1.n, align 4, !dbg !212
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.96734557e444bf27(ptr %self.var.41e), !dbg !210
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.96734557e444bf27(ptr %.71c.temp), !dbg !209
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6804c0187df0ed58(ptr %o.var), !dbg !208
// CHECK:STDOUT:   ret i32 %.loc35_11.2, !dbg !213
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 2, 3, 4, 5, 6, 7, 17, 16, 15, 14, 13, 12, 11, 10, 9, 8 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.bf4ed607decec4e2, { 0, 1, 4, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.96734557e444bf27, { 0, 1, 4, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.6804c0187df0ed58, { 0, 1, 3, 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!62}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{null, !8}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !22 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !61 = !DIFile(filename: "two_specifics_var_self_conversion.carbon", directory: "")
// CHECK:STDOUT: !62 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !61, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !63 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !64 = !{!8}
// CHECK:STDOUT: !65 = !DISubroutineType(types: !64)
// CHECK:STDOUT: !66 = !{!8, !8}
// CHECK:STDOUT: !67 = !DISubroutineType(types: !66)
// CHECK:STDOUT: !68 = !{!63}
// CHECK:STDOUT: !69 = !DISubroutineType(types: !68)
// CHECK:STDOUT: !70 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Part.Main", scope: null, file: !61, line: 7, type: !65, spFlags: DISPFlagDefinition, unit: !62)
// CHECK:STDOUT: !73 = !DILocation(line: 7, column: 30, scope: !70)
// CHECK:STDOUT: !74 = !DILocation(line: 7, column: 23, scope: !70)
// CHECK:STDOUT: !75 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Part.Main:Copy.Core", scope: null, file: !61, line: 9, type: !67, spFlags: DISPFlagDefinition, unit: !62, retainedNodes: !83)
// CHECK:STDOUT: !76 = !DILocalVariable(arg: 1, scope: !75, type: !8)
// CHECK:STDOUT: !80 = !DILocation(line: 9, column: 46, scope: !75)
// CHECK:STDOUT: !81 = !DILocation(line: 9, column: 40, scope: !75)
// CHECK:STDOUT: !82 = !DILocation(line: 9, column: 33, scope: !75)
// CHECK:STDOUT: !83 = !{!76}
// CHECK:STDOUT: !84 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.Part.Main:ImplicitAs.efea104058052f62.Core", scope: null, file: !61, line: 12, type: !67, spFlags: DISPFlagDefinition, unit: !62, retainedNodes: !93)
// CHECK:STDOUT: !85 = !DILocalVariable(arg: 1, scope: !84, type: !8)
// CHECK:STDOUT: !90 = !DILocation(line: 12, column: 56, scope: !84)
// CHECK:STDOUT: !91 = !DILocation(line: 12, column: 50, scope: !84)
// CHECK:STDOUT: !92 = !DILocation(line: 12, column: 43, scope: !84)
// CHECK:STDOUT: !93 = !{!85}
// CHECK:STDOUT: !94 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert:thunk:ImplicitAs.bcd2147c4e381075.Core:Part.Main:ImplicitAs.efea104058052f62.Core", scope: null, file: !61, line: 12, type: !67, spFlags: DISPFlagDefinition, unit: !62, retainedNodes: !99)
// CHECK:STDOUT: !95 = !DILocalVariable(arg: 1, scope: !94, type: !8)
// CHECK:STDOUT: !97 = !DILocation(line: 12, column: 5, scope: !94)
// CHECK:STDOUT: !98 = !DILocation(line: 12, column: 16, scope: !94)
// CHECK:STDOUT: !99 = !{!95}
// CHECK:STDOUT: !100 = distinct !DISubprogram(name: "Op", linkageName: "_COp.4d465ab19434f81c:core.SubobjectDestroy.Core", scope: null, file: !61, line: 12, type: !10, spFlags: DISPFlagDefinition, unit: !62, retainedNodes: !105)
// CHECK:STDOUT: !101 = !DILocalVariable(arg: 1, scope: !100, type: !8)
// CHECK:STDOUT: !102 = !DILocation(line: 12, column: 16, scope: !100)
// CHECK:STDOUT: !103 = !{null, !63}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !105 = !{!101}
// CHECK:STDOUT: !106 = distinct !DISubprogram(name: "Op", linkageName: "_COp.fb8dffe2301a6469:core.SubobjectDestroy.Core", scope: null, file: !61, line: 12, type: !10, spFlags: DISPFlagDefinition, unit: !62, retainedNodes: !109)
// CHECK:STDOUT: !107 = !DILocalVariable(arg: 1, scope: !106, type: !8)
// CHECK:STDOUT: !108 = !DILocation(line: 12, column: 16, scope: !106)
// CHECK:STDOUT: !109 = !{!107}
// CHECK:STDOUT: !110 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Part2.Main", scope: null, file: !61, line: 18, type: !65, spFlags: DISPFlagDefinition, unit: !62)
// CHECK:STDOUT: !113 = !DILocation(line: 18, column: 30, scope: !110)
// CHECK:STDOUT: !114 = !DILocation(line: 18, column: 23, scope: !110)
// CHECK:STDOUT: !115 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Part2.Main:Copy.Core", scope: null, file: !61, line: 20, type: !67, spFlags: DISPFlagDefinition, unit: !62, retainedNodes: !123)
// CHECK:STDOUT: !116 = !DILocalVariable(arg: 1, scope: !115, type: !8)
// CHECK:STDOUT: !120 = !DILocation(line: 20, column: 46, scope: !115)
// CHECK:STDOUT: !121 = !DILocation(line: 20, column: 40, scope: !115)
// CHECK:STDOUT: !122 = !DILocation(line: 20, column: 33, scope: !115)
// CHECK:STDOUT: !123 = !{!116}
// CHECK:STDOUT: !124 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.Part2.Main:ImplicitAs.efea104058052f62.Core", scope: null, file: !61, line: 23, type: !67, spFlags: DISPFlagDefinition, unit: !62, retainedNodes: !133)
// CHECK:STDOUT: !125 = !DILocalVariable(arg: 1, scope: !124, type: !8)
// CHECK:STDOUT: !130 = !DILocation(line: 23, column: 56, scope: !124)
// CHECK:STDOUT: !131 = !DILocation(line: 23, column: 50, scope: !124)
// CHECK:STDOUT: !132 = !DILocation(line: 23, column: 43, scope: !124)
// CHECK:STDOUT: !133 = !{!125}
// CHECK:STDOUT: !134 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert:thunk:ImplicitAs.4f856f8046399bcd.Core:Part2.Main:ImplicitAs.efea104058052f62.Core", scope: null, file: !61, line: 23, type: !67, spFlags: DISPFlagDefinition, unit: !62, retainedNodes: !139)
// CHECK:STDOUT: !135 = !DILocalVariable(arg: 1, scope: !134, type: !8)
// CHECK:STDOUT: !137 = !DILocation(line: 23, column: 5, scope: !134)
// CHECK:STDOUT: !138 = !DILocation(line: 23, column: 16, scope: !134)
// CHECK:STDOUT: !139 = !{!135}
// CHECK:STDOUT: !140 = distinct !DISubprogram(name: "Op", linkageName: "_COp.55be1b020a666fea:core.SubobjectDestroy.Core", scope: null, file: !61, line: 23, type: !10, spFlags: DISPFlagDefinition, unit: !62, retainedNodes: !143)
// CHECK:STDOUT: !141 = !DILocalVariable(arg: 1, scope: !140, type: !8)
// CHECK:STDOUT: !142 = !DILocation(line: 23, column: 16, scope: !140)
// CHECK:STDOUT: !143 = !{!141}
// CHECK:STDOUT: !144 = distinct !DISubprogram(name: "UseConcrete", linkageName: "_CUseConcrete.Main", scope: null, file: !61, line: 27, type: !69, spFlags: DISPFlagDefinition, unit: !62)
// CHECK:STDOUT: !147 = !DILocation(line: 28, column: 3, scope: !144)
// CHECK:STDOUT: !148 = !DILocation(line: 28, column: 18, scope: !144)
// CHECK:STDOUT: !149 = !DILocation(line: 12, column: 16, scope: !144)
// CHECK:STDOUT: !151 = !DILocation(line: 29, column: 3, scope: !144)
// CHECK:STDOUT: !152 = !DILocation(line: 29, column: 19, scope: !144)
// CHECK:STDOUT: !153 = !DILocation(line: 23, column: 16, scope: !144)
// CHECK:STDOUT: !155 = !DILocation(line: 30, column: 10, scope: !144)
// CHECK:STDOUT: !156 = !DILocation(line: 30, column: 16, scope: !144)
// CHECK:STDOUT: !157 = !DILocation(line: 30, column: 3, scope: !144)
// CHECK:STDOUT: !158 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6a519b95f6f059eb:core.SubobjectDestroy.Core", scope: null, file: !61, line: 29, type: !10, spFlags: DISPFlagDefinition, unit: !62, retainedNodes: !161)
// CHECK:STDOUT: !159 = !DILocalVariable(arg: 1, scope: !158, type: !8)
// CHECK:STDOUT: !160 = !DILocation(line: 29, column: 3, scope: !158)
// CHECK:STDOUT: !161 = !{!159}
// CHECK:STDOUT: !162 = distinct !DISubprogram(name: "UseTemplate", linkageName: "_CUseTemplate.Main", scope: null, file: !61, line: 38, type: !69, spFlags: DISPFlagDefinition, unit: !62)
// CHECK:STDOUT: !165 = !DILocation(line: 39, column: 10, scope: !162)
// CHECK:STDOUT: !166 = !DILocation(line: 39, column: 20, scope: !162)
// CHECK:STDOUT: !167 = !DILocation(line: 39, column: 3, scope: !162)
// CHECK:STDOUT: !168 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.bf4ed607decec4e2", scope: null, file: !22, line: 36, type: !10, spFlags: DISPFlagDefinition, unit: !62, retainedNodes: !174)
// CHECK:STDOUT: !169 = !DILocalVariable(arg: 1, scope: !168, type: !8)
// CHECK:STDOUT: !172 = !DILocation(line: 38, column: 5, scope: !168)
// CHECK:STDOUT: !173 = !DILocation(line: 36, column: 1, scope: !168)
// CHECK:STDOUT: !174 = !{!169}
// CHECK:STDOUT: !175 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !22, line: 36, type: !104, spFlags: DISPFlagDefinition, unit: !62, retainedNodes: !181)
// CHECK:STDOUT: !176 = !DILocalVariable(arg: 1, scope: !175, type: !63)
// CHECK:STDOUT: !180 = !DILocation(line: 36, column: 1, scope: !175)
// CHECK:STDOUT: !181 = !{!176}
// CHECK:STDOUT: !182 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.96734557e444bf27", scope: null, file: !22, line: 36, type: !10, spFlags: DISPFlagDefinition, unit: !62, retainedNodes: !188)
// CHECK:STDOUT: !183 = !DILocalVariable(arg: 1, scope: !182, type: !8)
// CHECK:STDOUT: !186 = !DILocation(line: 38, column: 5, scope: !182)
// CHECK:STDOUT: !187 = !DILocation(line: 36, column: 1, scope: !182)
// CHECK:STDOUT: !188 = !{!183}
// CHECK:STDOUT: !189 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.6804c0187df0ed58", scope: null, file: !22, line: 36, type: !10, spFlags: DISPFlagDefinition, unit: !62, retainedNodes: !195)
// CHECK:STDOUT: !190 = !DILocalVariable(arg: 1, scope: !189, type: !8)
// CHECK:STDOUT: !193 = !DILocation(line: 38, column: 5, scope: !189)
// CHECK:STDOUT: !194 = !DILocation(line: 36, column: 1, scope: !189)
// CHECK:STDOUT: !195 = !{!190}
// CHECK:STDOUT: !196 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.57ab0828d9d66387", scope: null, file: !61, line: 33, type: !69, spFlags: DISPFlagDefinition, unit: !62)
// CHECK:STDOUT: !199 = !DILocation(line: 34, column: 3, scope: !196)
// CHECK:STDOUT: !200 = !DILocation(line: 34, column: 18, scope: !196)
// CHECK:STDOUT: !201 = !DILocation(line: 12, column: 16, scope: !196)
// CHECK:STDOUT: !203 = !DILocation(line: 35, column: 10, scope: !196)
// CHECK:STDOUT: !204 = !DILocation(line: 35, column: 3, scope: !196)
// CHECK:STDOUT: !205 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.15d0d8c2d33e8002", scope: null, file: !61, line: 33, type: !69, spFlags: DISPFlagDefinition, unit: !62)
// CHECK:STDOUT: !208 = !DILocation(line: 34, column: 3, scope: !205)
// CHECK:STDOUT: !209 = !DILocation(line: 34, column: 18, scope: !205)
// CHECK:STDOUT: !210 = !DILocation(line: 23, column: 16, scope: !205)
// CHECK:STDOUT: !212 = !DILocation(line: 35, column: 10, scope: !205)
// CHECK:STDOUT: !213 = !DILocation(line: 35, column: 3, scope: !205)
// CHECK:STDOUT:
