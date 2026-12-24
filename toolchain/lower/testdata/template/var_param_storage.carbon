// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/var_param_storage.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/var_param_storage.carbon

// An initialization in a template that builds a call with a by-value
// parameter makes the same calls as the concrete initialization, and destroys
// the temporaries and parameters that the concrete one destroys.

// --- by_value_ctor.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct A { A(const A&); ~A(); static auto Make() -> A; };
struct B { B(A); ~B(); };
''';

fn UseConcrete() {
  // CHECK:STDERR:        ╭─┤ by_value_ctor.carbon:[[@LINE+6]]:7
  // CHECK:STDERR: ->     │   var b: Cpp.B = Cpp.A.Make();
  // CHECK:STDERR:        ·       ━━━━┳━━━
  // CHECK:STDERR:        ·           ┗━━┫ warning: binding `b` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var b: Cpp.B = Cpp.A.Make();
}

fn F(template T: type) {
  // CHECK:STDERR:        ╭─┤ by_value_ctor.carbon:[[@LINE+6]]:7
  // CHECK:STDERR: ->     │   var b: T = Cpp.A.Make();
  // CHECK:STDERR:        ·       ━━┳━
  // CHECK:STDERR:        ·         ┗━━┫ warning: binding `b` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var b: T = Cpp.A.Make();
}

fn UseTemplate() {
  F(Cpp.B);
}

// --- var_self_conversion.carbon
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
  var o: T = Part.Make();
  return o.n;
}

fn UseTemplate() -> i32 {
  return F(Other);
}

// --- dependent_var_param_call.carbon
library "[[@TEST_NAME]]";

class Part {
  var n: i32;
  fn Make() -> Self { return {.n = 1}; }
  impl as Core.Copy {
    fn Op(self: Self) -> Self { return {.n = self.n + 10}; }
  }
}

class Other {
  var n: i32;
  fn From(var p: Part) -> Self { return {.n = p.n}; }
}

fn UseConcrete() -> i32 {
  var o: Other = Other.From(Part.Make());
  return o.n;
}

fn F(template T: type) -> i32 {
  var o: T = T.From(Part.Make());
  return o.n;
}

fn UseTemplate() -> i32 {
  return F(Other);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'by_value_ctor.carbon'
// CHECK:STDOUT: source_filename = "by_value_ctor.carbon"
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
// CHECK:STDOUT:   %.loc15_29.1.temp = alloca [1 x i8], align 1, !dbg !15
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !14
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc15_29.1.temp), !dbg !15
// CHECK:STDOUT:   call void @_ZN1A4MakeEv.carbon_thunk.(ptr %.loc15_29.1.temp), !dbg !15
// CHECK:STDOUT:   call void @_ZN1BC1E1A.carbon_thunk._(ptr %.loc15_29.1.temp, ptr %b.var), !dbg !14
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8258ec0c28705217(ptr %.loc15_29.1.temp), !dbg !15
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f5094434e2a73028(ptr %b.var), !dbg !14
// CHECK:STDOUT:   ret void, !dbg !17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN1A4MakeEv.carbon_thunk.(ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !45
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !45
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
// CHECK:STDOUT: define internal void @_ZN1BC1E1A.carbon_thunk._(ptr noundef %0, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %agg.tmp = alloca %struct.A, align 1
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !45
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !48
// CHECK:STDOUT:   %1 = load ptr, ptr %return.addr, align 8, !tbaa !48
// CHECK:STDOUT:   %2 = load ptr, ptr %.addr, align 8, !tbaa !45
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
// CHECK:STDOUT: define void @_CUseTemplate.Main() #0 !dbg !18 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.Main.a4574bdcfae803ef(), !dbg !19
// CHECK:STDOUT:   ret void, !dbg !20
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.8258ec0c28705217(ptr %t) #0 !dbg !22 {
// CHECK:STDOUT:   call void @_ZN1AD1Ev(ptr %t), !dbg !26
// CHECK:STDOUT:   ret void, !dbg !27
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f5094434e2a73028(ptr %t) #0 !dbg !29 {
// CHECK:STDOUT:   call void @_ZN1BD1Ev(ptr %t), !dbg !33
// CHECK:STDOUT:   ret void, !dbg !34
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.a4574bdcfae803ef() #0 !dbg !36 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca [1 x i8], align 1, !dbg !37
// CHECK:STDOUT:   %.ac6.temp = alloca [1 x i8], align 1, !dbg !38
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !37
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.ac6.temp), !dbg !38
// CHECK:STDOUT:   call void @_ZN1A4MakeEv.carbon_thunk.(ptr %.ac6.temp), !dbg !38
// CHECK:STDOUT:   call void @_ZN1BC1E1A.carbon_thunk._(ptr %.ac6.temp, ptr %b.var), !dbg !37
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8258ec0c28705217(ptr %.ac6.temp), !dbg !38
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f5094434e2a73028(ptr %b.var), !dbg !37
// CHECK:STDOUT:   ret void, !dbg !40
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!49, !50, !51, !52, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!55}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "by_value_ctor.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !{null}
// CHECK:STDOUT: !7 = !DISubroutineType(types: !6)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{null, !8}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !13 = distinct !DISubprogram(name: "UseConcrete", linkageName: "_CUseConcrete.Main", scope: null, file: !4, line: 8, type: !7, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !14 = !DILocation(line: 15, column: 3, scope: !13)
// CHECK:STDOUT: !15 = !DILocation(line: 15, column: 18, scope: !13)
// CHECK:STDOUT: !17 = !DILocation(line: 8, column: 1, scope: !13)
// CHECK:STDOUT: !18 = distinct !DISubprogram(name: "UseTemplate", linkageName: "_CUseTemplate.Main", scope: null, file: !4, line: 28, type: !7, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !19 = !DILocation(line: 29, column: 3, scope: !18)
// CHECK:STDOUT: !20 = !DILocation(line: 28, column: 1, scope: !18)
// CHECK:STDOUT: !21 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !22 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.8258ec0c28705217", scope: null, file: !21, line: 32, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !28)
// CHECK:STDOUT: !23 = !DILocalVariable(arg: 1, scope: !22, type: !8)
// CHECK:STDOUT: !26 = !DILocation(line: 34, column: 5, scope: !22)
// CHECK:STDOUT: !27 = !DILocation(line: 32, column: 1, scope: !22)
// CHECK:STDOUT: !28 = !{!23}
// CHECK:STDOUT: !29 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f5094434e2a73028", scope: null, file: !21, line: 32, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !35)
// CHECK:STDOUT: !30 = !DILocalVariable(arg: 1, scope: !29, type: !8)
// CHECK:STDOUT: !33 = !DILocation(line: 34, column: 5, scope: !29)
// CHECK:STDOUT: !34 = !DILocation(line: 32, column: 1, scope: !29)
// CHECK:STDOUT: !35 = !{!30}
// CHECK:STDOUT: !36 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.a4574bdcfae803ef", scope: null, file: !4, line: 18, type: !7, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !37 = !DILocation(line: 25, column: 3, scope: !36)
// CHECK:STDOUT: !38 = !DILocation(line: 25, column: 14, scope: !36)
// CHECK:STDOUT: !40 = !DILocation(line: 18, column: 1, scope: !36)
// CHECK:STDOUT: !41 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !42 = !{!"omnipotent char", !41, i64 0}
// CHECK:STDOUT: !43 = !{!"any pointer", !42, i64 0}
// CHECK:STDOUT: !44 = !{!"p1 _ZTS1A", !43, i64 0}
// CHECK:STDOUT: !45 = !{!44, !44, i64 0}
// CHECK:STDOUT: !47 = !{!"p1 _ZTS1B", !43, i64 0}
// CHECK:STDOUT: !48 = !{!47, !47, i64 0}
// CHECK:STDOUT: !49 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !50 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !51 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !52 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !53 = !{!"int", !42, i64 0}
// CHECK:STDOUT: !54 = !{!"__libc_errno", !53, i64 0}
// CHECK:STDOUT: !55 = !{!54, !53, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'var_self_conversion.carbon'
// CHECK:STDOUT: source_filename = "var_self_conversion.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Part.val.loc7_38 = internal constant { i32 } { i32 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Part.Main(ptr sret({ i32 }) %return) #0 !dbg !65 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_37.3.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !68
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Part.val.loc7_38, i64 4, i1 false), !dbg !69
// CHECK:STDOUT:   ret void, !dbg !69
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Part.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !70 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_50.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !75
// CHECK:STDOUT:   %.loc9_50.2 = load i32, ptr %.loc9_50.1.n, align 4, !dbg !75
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc9_50.2, 10, !dbg !75
// CHECK:STDOUT:   %.loc9_57.2.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !76
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %.loc9_57.2.n, align 4, !dbg !76
// CHECK:STDOUT:   ret void, !dbg !77
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CConvert.Part.Main:ImplicitAs.efea104058052f62.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !79 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_60.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !85
// CHECK:STDOUT:   %.loc12_60.2 = load i32, ptr %.loc12_60.1.n, align 4, !dbg !85
// CHECK:STDOUT:   %.loc12_62.2.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !86
// CHECK:STDOUT:   store i32 %.loc12_60.2, ptr %.loc12_62.2.n, align 4, !dbg !86
// CHECK:STDOUT:   ret void, !dbg !87
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_CConvert:thunk:ImplicitAs.45fe6b57a9ab845e.Core:Part.Main:ImplicitAs.efea104058052f62.Core"(ptr sret({ i32 }) %return, ptr %self) #1 !dbg !89 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %self.var = alloca { i32 }, align 4, !dbg !93
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %self.var), !dbg !93
// CHECK:STDOUT:   call void @"_COp.Part.Main:Copy.Core"(ptr %self.var, ptr %self), !dbg !93
// CHECK:STDOUT:   call void @"_CConvert.Part.Main:ImplicitAs.efea104058052f62.Core"(ptr %return, ptr %self.var), !dbg !92
// CHECK:STDOUT:   ret void, !dbg !92
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseConcrete.Main() #0 !dbg !95 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca { i32 }, align 4, !dbg !98
// CHECK:STDOUT:   %.loc17_28.1.temp = alloca { i32 }, align 4, !dbg !99
// CHECK:STDOUT:   %.loc17_3.1.temp = alloca { i32 }, align 4, !dbg !98
// CHECK:STDOUT:   %self.var = alloca { i32 }, align 4, !dbg !100
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !98
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc17_28.1.temp), !dbg !99
// CHECK:STDOUT:   call void @_CMake.Part.Main(ptr %.loc17_28.1.temp), !dbg !99
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc17_3.1.temp), !dbg !98
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %self.var), !dbg !100
// CHECK:STDOUT:   call void @"_COp.Part.Main:Copy.Core"(ptr %self.var, ptr %.loc17_28.1.temp), !dbg !99
// CHECK:STDOUT:   call void @"_CConvert.Part.Main:ImplicitAs.efea104058052f62.Core"(ptr %o.var, ptr %self.var), !dbg !98
// CHECK:STDOUT:   %.loc18_11.1.n = getelementptr inbounds nuw i8, ptr %o.var, i64 0, !dbg !102
// CHECK:STDOUT:   %.loc18_11.2 = load i32, ptr %.loc18_11.1.n, align 4, !dbg !102
// CHECK:STDOUT:   ret i32 %.loc18_11.2, !dbg !103
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseTemplate.Main() #0 !dbg !104 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %F.call = call i32 @_CF.Main.efea104058052f62(), !dbg !107
// CHECK:STDOUT:   ret i32 %F.call, !dbg !108
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CF.Main.efea104058052f62() #0 !dbg !109 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca { i32 }, align 4, !dbg !112
// CHECK:STDOUT:   %.40a.temp = alloca { i32 }, align 4, !dbg !113
// CHECK:STDOUT:   %.6b0.temp = alloca { i32 }, align 4, !dbg !112
// CHECK:STDOUT:   %self.var = alloca { i32 }, align 4, !dbg !114
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !112
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.40a.temp), !dbg !113
// CHECK:STDOUT:   call void @_CMake.Part.Main(ptr %.40a.temp), !dbg !113
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.6b0.temp), !dbg !112
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %self.var), !dbg !114
// CHECK:STDOUT:   call void @"_COp.Part.Main:Copy.Core"(ptr %self.var, ptr %.40a.temp), !dbg !113
// CHECK:STDOUT:   call void @"_CConvert.Part.Main:ImplicitAs.efea104058052f62.Core"(ptr %o.var, ptr %self.var), !dbg !112
// CHECK:STDOUT:   %.c0f.n = getelementptr inbounds nuw i8, ptr %o.var, i64 0, !dbg !116
// CHECK:STDOUT:   %.056 = load i32, ptr %.c0f.n, align 4, !dbg !116
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0ea787b95fe658d2(ptr %o.var), !dbg !112
// CHECK:STDOUT:   ret i32 %.056, !dbg !117
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.0ea787b95fe658d2(ptr %t) #0 !dbg !118 {
// CHECK:STDOUT:   ret void, !dbg !123
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 2, 3, 8, 7, 6, 5, 4 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!57}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{null, !8}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !21 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !56 = !DIFile(filename: "var_self_conversion.carbon", directory: "")
// CHECK:STDOUT: !57 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !56, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !58 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !59 = !{!8}
// CHECK:STDOUT: !60 = !DISubroutineType(types: !59)
// CHECK:STDOUT: !61 = !{!8, !8}
// CHECK:STDOUT: !62 = !DISubroutineType(types: !61)
// CHECK:STDOUT: !63 = !{!58}
// CHECK:STDOUT: !64 = !DISubroutineType(types: !63)
// CHECK:STDOUT: !65 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Part.Main", scope: null, file: !56, line: 7, type: !60, spFlags: DISPFlagDefinition, unit: !57)
// CHECK:STDOUT: !68 = !DILocation(line: 7, column: 30, scope: !65)
// CHECK:STDOUT: !69 = !DILocation(line: 7, column: 23, scope: !65)
// CHECK:STDOUT: !70 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Part.Main:Copy.Core", scope: null, file: !56, line: 9, type: !62, spFlags: DISPFlagDefinition, unit: !57, retainedNodes: !78)
// CHECK:STDOUT: !71 = !DILocalVariable(arg: 1, scope: !70, type: !8)
// CHECK:STDOUT: !75 = !DILocation(line: 9, column: 46, scope: !70)
// CHECK:STDOUT: !76 = !DILocation(line: 9, column: 40, scope: !70)
// CHECK:STDOUT: !77 = !DILocation(line: 9, column: 33, scope: !70)
// CHECK:STDOUT: !78 = !{!71}
// CHECK:STDOUT: !79 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.Part.Main:ImplicitAs.efea104058052f62.Core", scope: null, file: !56, line: 12, type: !62, spFlags: DISPFlagDefinition, unit: !57, retainedNodes: !88)
// CHECK:STDOUT: !80 = !DILocalVariable(arg: 1, scope: !79, type: !8)
// CHECK:STDOUT: !85 = !DILocation(line: 12, column: 56, scope: !79)
// CHECK:STDOUT: !86 = !DILocation(line: 12, column: 50, scope: !79)
// CHECK:STDOUT: !87 = !DILocation(line: 12, column: 43, scope: !79)
// CHECK:STDOUT: !88 = !{!80}
// CHECK:STDOUT: !89 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert:thunk:ImplicitAs.45fe6b57a9ab845e.Core:Part.Main:ImplicitAs.efea104058052f62.Core", scope: null, file: !56, line: 12, type: !62, spFlags: DISPFlagDefinition, unit: !57, retainedNodes: !94)
// CHECK:STDOUT: !90 = !DILocalVariable(arg: 1, scope: !89, type: !8)
// CHECK:STDOUT: !92 = !DILocation(line: 12, column: 5, scope: !89)
// CHECK:STDOUT: !93 = !DILocation(line: 12, column: 16, scope: !89)
// CHECK:STDOUT: !94 = !{!90}
// CHECK:STDOUT: !95 = distinct !DISubprogram(name: "UseConcrete", linkageName: "_CUseConcrete.Main", scope: null, file: !56, line: 16, type: !64, spFlags: DISPFlagDefinition, unit: !57)
// CHECK:STDOUT: !98 = !DILocation(line: 17, column: 3, scope: !95)
// CHECK:STDOUT: !99 = !DILocation(line: 17, column: 18, scope: !95)
// CHECK:STDOUT: !100 = !DILocation(line: 12, column: 16, scope: !95)
// CHECK:STDOUT: !102 = !DILocation(line: 18, column: 10, scope: !95)
// CHECK:STDOUT: !103 = !DILocation(line: 18, column: 3, scope: !95)
// CHECK:STDOUT: !104 = distinct !DISubprogram(name: "UseTemplate", linkageName: "_CUseTemplate.Main", scope: null, file: !56, line: 26, type: !64, spFlags: DISPFlagDefinition, unit: !57)
// CHECK:STDOUT: !107 = !DILocation(line: 27, column: 10, scope: !104)
// CHECK:STDOUT: !108 = !DILocation(line: 27, column: 3, scope: !104)
// CHECK:STDOUT: !109 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.efea104058052f62", scope: null, file: !56, line: 21, type: !64, spFlags: DISPFlagDefinition, unit: !57)
// CHECK:STDOUT: !112 = !DILocation(line: 22, column: 3, scope: !109)
// CHECK:STDOUT: !113 = !DILocation(line: 22, column: 14, scope: !109)
// CHECK:STDOUT: !114 = !DILocation(line: 12, column: 16, scope: !109)
// CHECK:STDOUT: !116 = !DILocation(line: 23, column: 10, scope: !109)
// CHECK:STDOUT: !117 = !DILocation(line: 23, column: 3, scope: !109)
// CHECK:STDOUT: !118 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.0ea787b95fe658d2", scope: null, file: !21, line: 32, type: !10, spFlags: DISPFlagDefinition, unit: !57, retainedNodes: !124)
// CHECK:STDOUT: !119 = !DILocalVariable(arg: 1, scope: !118, type: !8)
// CHECK:STDOUT: !123 = !DILocation(line: 32, column: 1, scope: !118)
// CHECK:STDOUT: !124 = !{!119}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'dependent_var_param_call.carbon'
// CHECK:STDOUT: source_filename = "dependent_var_param_call.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Part.val.loc5_38 = internal constant { i32 } { i32 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Part.Main(ptr sret({ i32 }) %return) #0 !dbg !127 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_37.3.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !130
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Part.val.loc5_38, i64 4, i1 false), !dbg !131
// CHECK:STDOUT:   ret void, !dbg !131
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Part.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !132 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_50.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !137
// CHECK:STDOUT:   %.loc7_50.2 = load i32, ptr %.loc7_50.1.n, align 4, !dbg !137
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc7_50.2, 10, !dbg !137
// CHECK:STDOUT:   %.loc7_57.2.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !138
// CHECK:STDOUT:   store i32 %Int.as.AddWith.impl.Op.call, ptr %.loc7_57.2.n, align 4, !dbg !138
// CHECK:STDOUT:   ret void, !dbg !139
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CFrom.Other.Main(ptr sret({ i32 }) %return, ptr %p) #0 !dbg !141 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_48.1.n = getelementptr inbounds nuw i8, ptr %p, i64 0, !dbg !147
// CHECK:STDOUT:   %.loc13_48.2 = load i32, ptr %.loc13_48.1.n, align 4, !dbg !147
// CHECK:STDOUT:   %.loc13_50.2.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !148
// CHECK:STDOUT:   store i32 %.loc13_48.2, ptr %.loc13_50.2.n, align 4, !dbg !148
// CHECK:STDOUT:   ret void, !dbg !149
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseConcrete.Main() #0 !dbg !151 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca { i32 }, align 4, !dbg !154
// CHECK:STDOUT:   %p.var = alloca { i32 }, align 4, !dbg !155
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !154
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %p.var), !dbg !155
// CHECK:STDOUT:   call void @_CMake.Part.Main(ptr %p.var), !dbg !156
// CHECK:STDOUT:   call void @_CFrom.Other.Main(ptr %o.var, ptr %p.var), !dbg !157
// CHECK:STDOUT:   %.loc18_11.1.n = getelementptr inbounds nuw i8, ptr %o.var, i64 0, !dbg !159
// CHECK:STDOUT:   %.loc18_11.2 = load i32, ptr %.loc18_11.1.n, align 4, !dbg !159
// CHECK:STDOUT:   ret i32 %.loc18_11.2, !dbg !160
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseTemplate.Main() #0 !dbg !161 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %F.call = call i32 @_CF.Main.efea104058052f62(), !dbg !164
// CHECK:STDOUT:   ret i32 %F.call, !dbg !165
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CF.Main.efea104058052f62() #0 !dbg !166 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca { i32 }, align 4, !dbg !169
// CHECK:STDOUT:   %p.var = alloca { i32 }, align 4, !dbg !171
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !169
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %p.var), !dbg !171
// CHECK:STDOUT:   call void @_CMake.Part.Main(ptr %p.var), !dbg !170
// CHECK:STDOUT:   call void @_CFrom.Other.Main(ptr %o.var, ptr %p.var), !dbg !172
// CHECK:STDOUT:   %.c0f.n = getelementptr inbounds nuw i8, ptr %o.var, i64 0, !dbg !174
// CHECK:STDOUT:   %.056 = load i32, ptr %.c0f.n, align 4, !dbg !174
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0ea787b95fe658d2(ptr %o.var), !dbg !169
// CHECK:STDOUT:   ret i32 %.056, !dbg !175
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.0ea787b95fe658d2(ptr %t) #0 !dbg !176 {
// CHECK:STDOUT:   ret void, !dbg !181
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 3, 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!126}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{null, !8}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !21 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !58 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !59 = !{!8}
// CHECK:STDOUT: !60 = !DISubroutineType(types: !59)
// CHECK:STDOUT: !61 = !{!8, !8}
// CHECK:STDOUT: !62 = !DISubroutineType(types: !61)
// CHECK:STDOUT: !63 = !{!58}
// CHECK:STDOUT: !64 = !DISubroutineType(types: !63)
// CHECK:STDOUT: !125 = !DIFile(filename: "dependent_var_param_call.carbon", directory: "")
// CHECK:STDOUT: !126 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !125, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !127 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Part.Main", scope: null, file: !125, line: 5, type: !60, spFlags: DISPFlagDefinition, unit: !126)
// CHECK:STDOUT: !130 = !DILocation(line: 5, column: 30, scope: !127)
// CHECK:STDOUT: !131 = !DILocation(line: 5, column: 23, scope: !127)
// CHECK:STDOUT: !132 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Part.Main:Copy.Core", scope: null, file: !125, line: 7, type: !62, spFlags: DISPFlagDefinition, unit: !126, retainedNodes: !140)
// CHECK:STDOUT: !133 = !DILocalVariable(arg: 1, scope: !132, type: !8)
// CHECK:STDOUT: !137 = !DILocation(line: 7, column: 46, scope: !132)
// CHECK:STDOUT: !138 = !DILocation(line: 7, column: 40, scope: !132)
// CHECK:STDOUT: !139 = !DILocation(line: 7, column: 33, scope: !132)
// CHECK:STDOUT: !140 = !{!133}
// CHECK:STDOUT: !141 = distinct !DISubprogram(name: "From", linkageName: "_CFrom.Other.Main", scope: null, file: !125, line: 13, type: !62, spFlags: DISPFlagDefinition, unit: !126, retainedNodes: !150)
// CHECK:STDOUT: !142 = !DILocalVariable(arg: 1, scope: !141, type: !8)
// CHECK:STDOUT: !147 = !DILocation(line: 13, column: 47, scope: !141)
// CHECK:STDOUT: !148 = !DILocation(line: 13, column: 41, scope: !141)
// CHECK:STDOUT: !149 = !DILocation(line: 13, column: 34, scope: !141)
// CHECK:STDOUT: !150 = !{!142}
// CHECK:STDOUT: !151 = distinct !DISubprogram(name: "UseConcrete", linkageName: "_CUseConcrete.Main", scope: null, file: !125, line: 16, type: !64, spFlags: DISPFlagDefinition, unit: !126)
// CHECK:STDOUT: !154 = !DILocation(line: 17, column: 3, scope: !151)
// CHECK:STDOUT: !155 = !DILocation(line: 13, column: 11, scope: !151)
// CHECK:STDOUT: !156 = !DILocation(line: 17, column: 29, scope: !151)
// CHECK:STDOUT: !157 = !DILocation(line: 17, column: 18, scope: !151)
// CHECK:STDOUT: !159 = !DILocation(line: 18, column: 10, scope: !151)
// CHECK:STDOUT: !160 = !DILocation(line: 18, column: 3, scope: !151)
// CHECK:STDOUT: !161 = distinct !DISubprogram(name: "UseTemplate", linkageName: "_CUseTemplate.Main", scope: null, file: !125, line: 26, type: !64, spFlags: DISPFlagDefinition, unit: !126)
// CHECK:STDOUT: !164 = !DILocation(line: 27, column: 10, scope: !161)
// CHECK:STDOUT: !165 = !DILocation(line: 27, column: 3, scope: !161)
// CHECK:STDOUT: !166 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main.efea104058052f62", scope: null, file: !125, line: 21, type: !64, spFlags: DISPFlagDefinition, unit: !126)
// CHECK:STDOUT: !169 = !DILocation(line: 22, column: 3, scope: !166)
// CHECK:STDOUT: !170 = !DILocation(line: 22, column: 21, scope: !166)
// CHECK:STDOUT: !171 = !DILocation(line: 13, column: 11, scope: !166)
// CHECK:STDOUT: !172 = !DILocation(line: 22, column: 14, scope: !166)
// CHECK:STDOUT: !174 = !DILocation(line: 23, column: 10, scope: !166)
// CHECK:STDOUT: !175 = !DILocation(line: 23, column: 3, scope: !166)
// CHECK:STDOUT: !176 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.0ea787b95fe658d2", scope: null, file: !21, line: 32, type: !10, spFlags: DISPFlagDefinition, unit: !126, retainedNodes: !182)
// CHECK:STDOUT: !177 = !DILocalVariable(arg: 1, scope: !176, type: !8)
// CHECK:STDOUT: !181 = !DILocation(line: 32, column: 1, scope: !176)
// CHECK:STDOUT: !182 = !{!177}
// CHECK:STDOUT:
