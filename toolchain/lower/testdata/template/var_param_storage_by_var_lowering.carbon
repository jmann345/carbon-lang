// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/var_param_storage_by_var_lowering.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/var_param_storage_by_var_lowering.carbon

// The first two splits of var_param_storage_by_var.carbon, apart from its
// third, whose concrete twin is rejected, so that their lowering is checked:
// the argument is initialized in the by-value parameter's storage. The
// template does not yet destroy the parameter: delayed actions have no cleanup
// scope of their own yet.

// --- by_var_ctor.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct A { A(A&&); A(const A&) = delete; ~A(); static auto Make() -> A; };
struct B { B(A); ~B(); };
''';

fn UseConcrete() {
  var unused b: Cpp.B = Cpp.A.Make();
}

fn F(template T: type) {
  var unused b: T = Cpp.A.Make();
}

fn UseTemplate() {
  F(Cpp.B);
}

// --- by_var_ctor_tuple.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct A { A(A&&); A(const A&) = delete; ~A(); static auto Make() -> A; };
struct B { B(A); ~B(); };
''';

fn UseConcrete() {
  var unused t: (Cpp.B, Cpp.B) = (Cpp.A.Make(), Cpp.A.Make());
}

fn F(template T: type) {
  var unused t: T = (Cpp.A.Make(), Cpp.A.Make());
}

fn UseTemplate() {
  F((Cpp.B, Cpp.B));
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'by_var_ctor.carbon'
// CHECK:STDOUT: source_filename = "by_var_ctor.carbon"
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
// CHECK:STDOUT:   call void @_CF.Main.a4574bdcfae803ef(), !dbg !20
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
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.a4574bdcfae803ef() #0 !dbg !37 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca [1 x i8], align 1, !dbg !38
// CHECK:STDOUT:   %_.var = alloca [1 x i8], align 1, !dbg !39
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !38
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var), !dbg !39
// CHECK:STDOUT:   call void @_ZN1A4MakeEv.carbon_thunk.(ptr %_.var), !dbg !40
// CHECK:STDOUT:   call void @_ZN1BC1E1A.carbon_thunk.v(ptr %_.var, ptr %b.var), !dbg !38
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e885b4b34ded440e(ptr %_.var), !dbg !39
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
// CHECK:STDOUT: !4 = !DIFile(filename: "by_var_ctor.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !{null}
// CHECK:STDOUT: !7 = !DISubroutineType(types: !6)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{null, !8}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !13 = distinct !DISubprogram(name: "UseConcrete", linkageName: "_CUseConcrete.Main", scope: null, file: !4, line: 8, type: !7, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !14 = !DILocation(line: 9, column: 3, scope: !13)
// CHECK:STDOUT: !15 = !DILocation(line: 5, column: 15, scope: !13)
// CHECK:STDOUT: !16 = !DILocation(line: 9, column: 25, scope: !13)
// CHECK:STDOUT: !18 = !DILocation(line: 8, column: 1, scope: !13)
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "UseTemplate", linkageName: "_CUseTemplate.Main", scope: null, file: !4, line: 16, type: !7, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !20 = !DILocation(line: 17, column: 3, scope: !19)
// CHECK:STDOUT: !21 = !DILocation(line: 16, column: 1, scope: !19)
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
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.a4574bdcfae803ef", scope: null, file: !4, line: 12, type: !7, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !38 = !DILocation(line: 13, column: 3, scope: !37)
// CHECK:STDOUT: !39 = !DILocation(line: 5, column: 15, scope: !37)
// CHECK:STDOUT: !40 = !DILocation(line: 13, column: 21, scope: !37)
// CHECK:STDOUT: !42 = !DILocation(line: 12, column: 1, scope: !37)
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
// CHECK:STDOUT: ; ModuleID = 'by_var_ctor_tuple.carbon'
// CHECK:STDOUT: source_filename = "by_var_ctor_tuple.carbon"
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
// CHECK:STDOUT:   %t.var = alloca { [1 x i8], [1 x i8] }, align 1, !dbg !61
// CHECK:STDOUT:   %_.var.1 = alloca [1 x i8], align 1, !dbg !62
// CHECK:STDOUT:   %_.var.2 = alloca [1 x i8], align 1, !dbg !62
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %t.var), !dbg !61
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var.1), !dbg !62
// CHECK:STDOUT:   call void @_ZN1A4MakeEv.carbon_thunk.(ptr %_.var.1), !dbg !63
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var.2), !dbg !62
// CHECK:STDOUT:   call void @_ZN1A4MakeEv.carbon_thunk.(ptr %_.var.2), !dbg !64
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { [1 x i8], [1 x i8] }, ptr %t.var, i32 0, i32 0, !dbg !65
// CHECK:STDOUT:   call void @_ZN1BC1E1A.carbon_thunk.v(ptr %_.var.1, ptr %tuple.elem0.tuple.elem), !dbg !65
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { [1 x i8], [1 x i8] }, ptr %t.var, i32 0, i32 1, !dbg !65
// CHECK:STDOUT:   call void @_ZN1BC1E1A.carbon_thunk.v(ptr %_.var.2, ptr %tuple.elem1.tuple.elem), !dbg !65
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e885b4b34ded440e(ptr %_.var.2), !dbg !62
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e885b4b34ded440e(ptr %_.var.1), !dbg !62
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b371b351990bf6d0(ptr %t.var), !dbg !61
// CHECK:STDOUT:   ret void, !dbg !67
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
// CHECK:STDOUT: define internal void @_ZN1BC1E1A.carbon_thunk.v(ptr noundef %0, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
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
// CHECK:STDOUT: define weak_odr void @"_COp.a956580e57c9c127:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !68 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { [1 x i8], [1 x i8] }, ptr %self, i32 0, i32 1, !dbg !70
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b993e18582fc56e0(ptr %tuple.elem1.tuple.elem), !dbg !70
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { [1 x i8], [1 x i8] }, ptr %self, i32 0, i32 0, !dbg !70
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b993e18582fc56e0(ptr %tuple.elem0.tuple.elem), !dbg !70
// CHECK:STDOUT:   ret void, !dbg !70
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUseTemplate.Main() #0 !dbg !72 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.Main.4b14de3056fd0121(), !dbg !73
// CHECK:STDOUT:   ret void, !dbg !74
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.e885b4b34ded440e(ptr %t) #0 !dbg !75 {
// CHECK:STDOUT:   call void @_ZN1AD1Ev(ptr %t), !dbg !79
// CHECK:STDOUT:   ret void, !dbg !80
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.b371b351990bf6d0(ptr %t) #0 !dbg !82 {
// CHECK:STDOUT:   call void @"_COp.a956580e57c9c127:core.SubobjectDestroy.Core"(ptr %t), !dbg !86
// CHECK:STDOUT:   ret void, !dbg !87
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.b993e18582fc56e0(ptr %t) #0 !dbg !89 {
// CHECK:STDOUT:   call void @_ZN1BD1Ev(ptr %t), !dbg !93
// CHECK:STDOUT:   ret void, !dbg !94
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.4b14de3056fd0121() #0 !dbg !96 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %t.var = alloca { [1 x i8], [1 x i8] }, align 1, !dbg !97
// CHECK:STDOUT:   %_.var.7bc42c.1 = alloca [1 x i8], align 1, !dbg !98
// CHECK:STDOUT:   %_.var.7bc42c.2 = alloca [1 x i8], align 1, !dbg !98
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %t.var), !dbg !97
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var.7bc42c.1), !dbg !98
// CHECK:STDOUT:   call void @_ZN1A4MakeEv.carbon_thunk.(ptr %_.var.7bc42c.1), !dbg !99
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var.7bc42c.2), !dbg !98
// CHECK:STDOUT:   call void @_ZN1A4MakeEv.carbon_thunk.(ptr %_.var.7bc42c.2), !dbg !100
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { [1 x i8], [1 x i8] }, ptr %t.var, i32 0, i32 0, !dbg !101
// CHECK:STDOUT:   call void @_ZN1BC1E1A.carbon_thunk.v(ptr %_.var.7bc42c.1, ptr %tuple.elem0.tuple.elem), !dbg !101
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { [1 x i8], [1 x i8] }, ptr %t.var, i32 0, i32 1, !dbg !101
// CHECK:STDOUT:   call void @_ZN1BC1E1A.carbon_thunk.v(ptr %_.var.7bc42c.2, ptr %tuple.elem1.tuple.elem), !dbg !101
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e885b4b34ded440e(ptr %_.var.7bc42c.2), !dbg !98
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e885b4b34ded440e(ptr %_.var.7bc42c.1), !dbg !98
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b371b351990bf6d0(ptr %t.var), !dbg !97
// CHECK:STDOUT:   ret void, !dbg !103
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
// CHECK:STDOUT: declare void @_ZN1AC1EOS_(ptr noundef nonnull align 1 dereferenceable(1), ptr noundef nonnull align 1 dereferenceable(1)) unnamed_addr #4
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZN1BC1E1A(ptr noundef nonnull align 1 dereferenceable(1), ptr nofreeobj noundef align 1 dereferenceable(1)) unnamed_addr #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZN1A4MakeEv.carbon_thunk., { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @_ZN1BC1E1A.carbon_thunk.v, { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @_ZN1AD1Ev, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 2, 5, 4, 3 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.e885b4b34ded440e, { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.b993e18582fc56e0, { 1, 0 }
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
// CHECK:STDOUT: !58 = !DIFile(filename: "by_var_ctor_tuple.carbon", directory: "")
// CHECK:STDOUT: !59 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !58, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "UseConcrete", linkageName: "_CUseConcrete.Main", scope: null, file: !58, line: 8, type: !7, spFlags: DISPFlagDefinition, unit: !59)
// CHECK:STDOUT: !61 = !DILocation(line: 9, column: 3, scope: !60)
// CHECK:STDOUT: !62 = !DILocation(line: 5, column: 15, scope: !60)
// CHECK:STDOUT: !63 = !DILocation(line: 9, column: 35, scope: !60)
// CHECK:STDOUT: !64 = !DILocation(line: 9, column: 49, scope: !60)
// CHECK:STDOUT: !65 = !DILocation(line: 9, column: 34, scope: !60)
// CHECK:STDOUT: !67 = !DILocation(line: 8, column: 1, scope: !60)
// CHECK:STDOUT: !68 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a956580e57c9c127:core.SubobjectDestroy.Core", scope: null, file: !58, line: 9, type: !10, spFlags: DISPFlagDefinition, unit: !59, retainedNodes: !71)
// CHECK:STDOUT: !69 = !DILocalVariable(arg: 1, scope: !68, type: !8)
// CHECK:STDOUT: !70 = !DILocation(line: 9, column: 3, scope: !68)
// CHECK:STDOUT: !71 = !{!69}
// CHECK:STDOUT: !72 = distinct !DISubprogram(name: "UseTemplate", linkageName: "_CUseTemplate.Main", scope: null, file: !58, line: 16, type: !7, spFlags: DISPFlagDefinition, unit: !59)
// CHECK:STDOUT: !73 = !DILocation(line: 17, column: 3, scope: !72)
// CHECK:STDOUT: !74 = !DILocation(line: 16, column: 1, scope: !72)
// CHECK:STDOUT: !75 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.e885b4b34ded440e", scope: null, file: !22, line: 36, type: !10, spFlags: DISPFlagDefinition, unit: !59, retainedNodes: !81)
// CHECK:STDOUT: !76 = !DILocalVariable(arg: 1, scope: !75, type: !8)
// CHECK:STDOUT: !79 = !DILocation(line: 38, column: 5, scope: !75)
// CHECK:STDOUT: !80 = !DILocation(line: 36, column: 1, scope: !75)
// CHECK:STDOUT: !81 = !{!76}
// CHECK:STDOUT: !82 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.b371b351990bf6d0", scope: null, file: !22, line: 36, type: !10, spFlags: DISPFlagDefinition, unit: !59, retainedNodes: !88)
// CHECK:STDOUT: !83 = !DILocalVariable(arg: 1, scope: !82, type: !8)
// CHECK:STDOUT: !86 = !DILocation(line: 38, column: 5, scope: !82)
// CHECK:STDOUT: !87 = !DILocation(line: 36, column: 1, scope: !82)
// CHECK:STDOUT: !88 = !{!83}
// CHECK:STDOUT: !89 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.b993e18582fc56e0", scope: null, file: !22, line: 36, type: !10, spFlags: DISPFlagDefinition, unit: !59, retainedNodes: !95)
// CHECK:STDOUT: !90 = !DILocalVariable(arg: 1, scope: !89, type: !8)
// CHECK:STDOUT: !93 = !DILocation(line: 38, column: 5, scope: !89)
// CHECK:STDOUT: !94 = !DILocation(line: 36, column: 1, scope: !89)
// CHECK:STDOUT: !95 = !{!90}
// CHECK:STDOUT: !96 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.4b14de3056fd0121", scope: null, file: !58, line: 12, type: !7, spFlags: DISPFlagDefinition, unit: !59)
// CHECK:STDOUT: !97 = !DILocation(line: 13, column: 3, scope: !96)
// CHECK:STDOUT: !98 = !DILocation(line: 5, column: 15, scope: !96)
// CHECK:STDOUT: !99 = !DILocation(line: 13, column: 22, scope: !96)
// CHECK:STDOUT: !100 = !DILocation(line: 13, column: 36, scope: !96)
// CHECK:STDOUT: !101 = !DILocation(line: 13, column: 21, scope: !96)
// CHECK:STDOUT: !103 = !DILocation(line: 12, column: 1, scope: !96)
// CHECK:STDOUT:
