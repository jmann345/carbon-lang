// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/assign_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/assign_holdout.carbon

// --- move_only_by_value_operator.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct M {
  M(M&&);
  M(const M&) = delete;
  auto operator=(M) -> M&;
  ~M();
  static auto Make() -> M;
};
''';

class Holder {
  var pad: i32;
  var m: Cpp.M;
}

fn SetM[template T: type](ref t: T) {
  t.m = Cpp.M.Make();
}

fn UseTemplate(ref h: Holder) {
  SetM(ref h);
}

fn UseConcrete(ref h: Holder) {
  h.m = Cpp.M.Make();
}

// --- nested_initializer_to_impl.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  static auto Make() -> C;
};
''';

class W {
  var n: i32;
  impl as Core.AssignWith((Cpp.C, i32)) {
    fn Op(ref self, other: (Cpp.C, i32)) { self.n = other.1; }
  }
}

class Holder {
  var pad: i32;
  var w: W;
}

fn SetW[template T: type](ref t: T) {
  t.w = (Cpp.C.Make(), 5 as i32);
}

fn UseTemplate(ref h: Holder) {
  SetW(ref h);
}

fn UseConcrete(ref h: Holder) {
  h.w = (Cpp.C.Make(), 5 as i32);
}

// --- non_dependent_struct_literal_two_specifics.carbon
library "[[@TEST_NAME]]";

class Part {
  var n: i32;
  fn Make(n: i32) -> Self { return {.n = n}; }
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n}; }
  }
}

class HolderA { var p: {.a: Part, .b: Part}; var pad: i32; }
class HolderB { var pad: i32; var p: {.a: Part, .b: Part}; }

fn SetP[template T: type](ref t: T) {
  t.p = {.a = Part.Make(1), .b = Part.Make(2)};
}

fn Use(ref a: HolderA, ref b: HolderB) {
  SetP(ref a);
  SetP(ref b);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'move_only_by_value_operator.carbon'
// CHECK:STDOUT: source_filename = "move_only_by_value_operator.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.M = type { i8 }
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [74 x i8] c"carbon: C++ exception escaped into Carbon through `M::Make`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.1 = private unnamed_addr constant [79 x i8] c"carbon: C++ exception escaped into Carbon through `M::operator=`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN1M4MakeEv.carbon_thunk.(ptr noundef %return) #0 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !48
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !48
// CHECK:STDOUT:   invoke void @_ZN1M4MakeEv(ptr dead_on_unwind writable sret(%struct.M) align 1 %0)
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
// CHECK:STDOUT:   %4 = call ptr @__cxa_begin_catch(ptr %exn) #1
// CHECK:STDOUT:   %call = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 73) #1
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
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUseTemplate.Main(ptr %h) #1 !dbg !12 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSetM.Main.1c08f05df8896765(ptr %h), !dbg !17
// CHECK:STDOUT:   ret void, !dbg !18
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUseConcrete.Main(ptr %h) #1 !dbg !20 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %_.var = alloca [1 x i8], align 1, !dbg !24
// CHECK:STDOUT:   %.loc27_4.m = getelementptr inbounds nuw i8, ptr %h, i64 4, !dbg !23
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var), !dbg !24
// CHECK:STDOUT:   call void @_ZN1M4MakeEv.carbon_thunk.(ptr %_.var), !dbg !25
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call = call ptr @_ZN1MaSES_.carbon_thunk.rv(ptr %.loc27_4.m, ptr %_.var), !dbg !23
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.97a252a72cdee0bf(ptr %_.var), !dbg !24
// CHECK:STDOUT:   ret void, !dbg !26
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef nonnull align 1 dereferenceable(1) ptr @_ZN1MaSES_.carbon_thunk.rv(ptr noundef nonnull align 1 dereferenceable(1) %this, ptr noundef %0) #0 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   %agg.tmp = alloca %struct.M, align 1
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !48
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !48
// CHECK:STDOUT:   %1 = load ptr, ptr %this.addr, align 8, !tbaa !48, !nonnull !50
// CHECK:STDOUT:   %2 = load ptr, ptr %.addr, align 8, !tbaa !48
// CHECK:STDOUT:   invoke void @_ZN1MC1EOS_(ptr noundef nonnull align 1 dereferenceable(1) %agg.tmp, ptr noundef nonnull align 1 dereferenceable(1) %2)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   %call = invoke noundef nonnull align 1 dereferenceable(1) ptr @_ZN1MaSES_(ptr noundef nonnull align 1 dereferenceable(1) %1, ptr nofreeobj noundef align 1 dereferenceable(1) %agg.tmp)
// CHECK:STDOUT:           to label %invoke.cont2 unwind label %lpad1
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont2:                                     ; preds = %invoke.cont
// CHECK:STDOUT:   call void @_ZN1MD1Ev(ptr noundef nonnull align 1 dereferenceable(1) %agg.tmp) #1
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
// CHECK:STDOUT: lpad1:                                            ; preds = %invoke.cont
// CHECK:STDOUT:   %6 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %7 = extractvalue { ptr, i32 } %6, 0
// CHECK:STDOUT:   store ptr %7, ptr %exn.slot, align 8
// CHECK:STDOUT:   %8 = extractvalue { ptr, i32 } %6, 1
// CHECK:STDOUT:   store i32 %8, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   call void @_ZN1MD1Ev(ptr noundef nonnull align 1 dereferenceable(1) %agg.tmp) #1
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad1, %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %9 = call ptr @__cxa_begin_catch(ptr %exn) #1
// CHECK:STDOUT:   %call3 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.1, i64 noundef 78) #1
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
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
// CHECK:STDOUT: declare void @_ZN1MD1Ev(ptr noundef nonnull align 1 dereferenceable(1)) unnamed_addr #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSetM.Main.1c08f05df8896765(ptr %t) #1 !dbg !28 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %_.var = alloca [1 x i8], align 1, !dbg !33
// CHECK:STDOUT:   %.103.m = getelementptr inbounds nuw i8, ptr %t, i64 4, !dbg !31
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var), !dbg !33
// CHECK:STDOUT:   call void @_ZN1M4MakeEv.carbon_thunk.(ptr %_.var), !dbg !32
// CHECK:STDOUT:   %operator_Equal__carbon_thunk.call = call ptr @_ZN1MaSES_.carbon_thunk.rv(ptr %.103.m, ptr %_.var), !dbg !31
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.97a252a72cdee0bf(ptr %_.var), !dbg !33
// CHECK:STDOUT:   ret void, !dbg !34
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.97a252a72cdee0bf(ptr %t) #1 !dbg !37 {
// CHECK:STDOUT:   call void @_ZN1MD1Ev(ptr %t), !dbg !41
// CHECK:STDOUT:   ret void, !dbg !42
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZN1M4MakeEv(ptr dead_on_unwind writable sret(%struct.M) align 1) #4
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
// CHECK:STDOUT:   %2 = call ptr @__cxa_begin_catch(ptr %0) #1
// CHECK:STDOUT:   call void @_ZSt9terminatev() #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZSt9terminatev()
// CHECK:STDOUT:
// CHECK:STDOUT: declare noundef nonnull align 1 dereferenceable(1) ptr @_ZN1MaSES_(ptr noundef nonnull align 1 dereferenceable(1), ptr nofreeobj noundef align 1 dereferenceable(1)) #4
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZN1MC1EOS_(ptr noundef nonnull align 1 dereferenceable(1), ptr noundef nonnull align 1 dereferenceable(1)) unnamed_addr #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZN1MD1Ev, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.97a252a72cdee0bf, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__gxx_personality_v0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_begin_catch, { 1, 2, 0 }
// CHECK:STDOUT: uselistorder ptr @write, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_rethrow, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__clang_call_terminate, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nounwind }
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
// CHECK:STDOUT: !4 = !DIFile(filename: "move_only_by_value_operator.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{null, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !12 = distinct !DISubprogram(name: "UseTemplate", linkageName: "_CUseTemplate.Main", scope: null, file: !4, line: 22, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !19)
// CHECK:STDOUT: !13 = !DILocalVariable(arg: 1, scope: !12, type: !7)
// CHECK:STDOUT: !17 = !DILocation(line: 23, column: 3, scope: !12)
// CHECK:STDOUT: !18 = !DILocation(line: 22, column: 1, scope: !12)
// CHECK:STDOUT: !19 = !{!13}
// CHECK:STDOUT: !20 = distinct !DISubprogram(name: "UseConcrete", linkageName: "_CUseConcrete.Main", scope: null, file: !4, line: 26, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !27)
// CHECK:STDOUT: !21 = !DILocalVariable(arg: 1, scope: !20, type: !7)
// CHECK:STDOUT: !23 = !DILocation(line: 27, column: 3, scope: !20)
// CHECK:STDOUT: !24 = !DILocation(line: 7, column: 19, scope: !20)
// CHECK:STDOUT: !25 = !DILocation(line: 27, column: 9, scope: !20)
// CHECK:STDOUT: !26 = !DILocation(line: 26, column: 1, scope: !20)
// CHECK:STDOUT: !27 = !{!21}
// CHECK:STDOUT: !28 = distinct !DISubprogram(name: "SetM", linkageName: "_CSetM.Main.1c08f05df8896765", scope: null, file: !4, line: 18, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !35)
// CHECK:STDOUT: !29 = !DILocalVariable(arg: 1, scope: !28, type: !7)
// CHECK:STDOUT: !31 = !DILocation(line: 19, column: 3, scope: !28)
// CHECK:STDOUT: !32 = !DILocation(line: 19, column: 9, scope: !28)
// CHECK:STDOUT: !33 = !DILocation(line: 7, column: 19, scope: !28)
// CHECK:STDOUT: !34 = !DILocation(line: 18, column: 1, scope: !28)
// CHECK:STDOUT: !35 = !{!29}
// CHECK:STDOUT: !36 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.97a252a72cdee0bf", scope: null, file: !36, line: 32, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !43)
// CHECK:STDOUT: !38 = !DILocalVariable(arg: 1, scope: !37, type: !7)
// CHECK:STDOUT: !41 = !DILocation(line: 34, column: 5, scope: !37)
// CHECK:STDOUT: !42 = !DILocation(line: 32, column: 1, scope: !37)
// CHECK:STDOUT: !43 = !{!38}
// CHECK:STDOUT: !44 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !45 = !{!"omnipotent char", !44, i64 0}
// CHECK:STDOUT: !46 = !{!"any pointer", !45, i64 0}
// CHECK:STDOUT: !47 = !{!"p1 _ZTS1M", !46, i64 0}
// CHECK:STDOUT: !48 = !{!47, !47, i64 0}
// CHECK:STDOUT: !50 = !{}
// CHECK:STDOUT: !51 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !52 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !53 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !54 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !55 = !{!"int", !45, i64 0}
// CHECK:STDOUT: !56 = !{!"__libc_errno", !55, i64 0}
// CHECK:STDOUT: !57 = !{!56, !55, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'nested_initializer_to_impl.carbon'
// CHECK:STDOUT: source_filename = "nested_initializer_to_impl.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.C = type { i8 }
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [74 x i8] c"carbon: C++ exception escaped into Carbon through `C::Make`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.W.Main:AssignWith.8c79edbe89d3bbd2.Core"(ptr %self, ptr %other) #0 !dbg !62 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_48.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !67
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %other, i64 8, !dbg !68
// CHECK:STDOUT:   %tuple.elem1.tuple.elem.load = load i32, ptr %tuple.elem1.tuple.elem, align 4, !dbg !68
// CHECK:STDOUT:   store i32 %tuple.elem1.tuple.elem.load, ptr %.loc14_48.n, align 4, !dbg !67
// CHECK:STDOUT:   ret void, !dbg !69
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN1C4MakeEv.carbon_thunk.(ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !103
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !103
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
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUseTemplate.Main(ptr %h) #0 !dbg !71 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSetW.Main.1c08f05df8896765(ptr %h), !dbg !76
// CHECK:STDOUT:   ret void, !dbg !77
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUseConcrete.Main(ptr %h) #0 !dbg !79 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc32_21.1.temp = alloca [1 x i8], align 1, !dbg !83
// CHECK:STDOUT:   %tuple = alloca <{ ptr, i32 }>, align 8, !dbg !84
// CHECK:STDOUT:   %.loc32_4.w = getelementptr inbounds nuw i8, ptr %h, i64 4, !dbg !82
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc32_21.1.temp), !dbg !83
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.loc32_21.1.temp), !dbg !83
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple), !dbg !84
// CHECK:STDOUT:   %tuple1 = getelementptr inbounds nuw i8, ptr %tuple, i64 0, !dbg !84
// CHECK:STDOUT:   store ptr %.loc32_21.1.temp, ptr %tuple1, align 8, !dbg !84
// CHECK:STDOUT:   %tuple2 = getelementptr inbounds nuw i8, ptr %tuple, i64 8, !dbg !84
// CHECK:STDOUT:   store i32 5, ptr %tuple2, align 4, !dbg !84
// CHECK:STDOUT:   call void @"_COp.W.Main:AssignWith.8c79edbe89d3bbd2.Core"(ptr %.loc32_4.w, ptr %tuple), !dbg !82
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bce8a5c8b034fb0b(ptr %.loc32_21.1.temp), !dbg !83
// CHECK:STDOUT:   ret void, !dbg !85
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare void @_ZN1CD1Ev(ptr noundef nonnull align 1 dereferenceable(1)) unnamed_addr #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSetW.Main.1c08f05df8896765(ptr %t) #0 !dbg !87 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.126.temp = alloca [1 x i8], align 1, !dbg !91
// CHECK:STDOUT:   %tuple.915 = alloca <{ ptr, i32 }>, align 8, !dbg !92
// CHECK:STDOUT:   %.db7.w = getelementptr inbounds nuw i8, ptr %t, i64 4, !dbg !90
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.126.temp), !dbg !91
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.126.temp), !dbg !91
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple.915), !dbg !92
// CHECK:STDOUT:   %tuple.9151 = getelementptr inbounds nuw i8, ptr %tuple.915, i64 0, !dbg !92
// CHECK:STDOUT:   store ptr %.126.temp, ptr %tuple.9151, align 8, !dbg !92
// CHECK:STDOUT:   %tuple.9152 = getelementptr inbounds nuw i8, ptr %tuple.915, i64 8, !dbg !92
// CHECK:STDOUT:   store i32 5, ptr %tuple.9152, align 4, !dbg !92
// CHECK:STDOUT:   call void @"_COp.W.Main:AssignWith.8c79edbe89d3bbd2.Core"(ptr %.db7.w, ptr %tuple.915), !dbg !90
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.bce8a5c8b034fb0b(ptr %.126.temp), !dbg !91
// CHECK:STDOUT:   ret void, !dbg !93
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.bce8a5c8b034fb0b(ptr %t) #0 !dbg !95 {
// CHECK:STDOUT:   call void @_ZN1CD1Ev(ptr %t), !dbg !99
// CHECK:STDOUT:   ret void, !dbg !100
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZN1C4MakeEv(ptr dead_on_unwind writable sret(%struct.C) align 1) #4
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
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.bce8a5c8b034fb0b, { 1, 0 }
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
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{null, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !36 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !44 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !45 = !{!"omnipotent char", !44, i64 0}
// CHECK:STDOUT: !46 = !{!"any pointer", !45, i64 0}
// CHECK:STDOUT: !51 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !52 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !53 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !54 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !55 = !{!"int", !45, i64 0}
// CHECK:STDOUT: !56 = !{!"__libc_errno", !55, i64 0}
// CHECK:STDOUT: !57 = !{!56, !55, i64 0}
// CHECK:STDOUT: !58 = !DIFile(filename: "nested_initializer_to_impl.carbon", directory: "")
// CHECK:STDOUT: !59 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !58, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !60 = !{null, !7, !7}
// CHECK:STDOUT: !61 = !DISubroutineType(types: !60)
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "Op", linkageName: "_COp.W.Main:AssignWith.8c79edbe89d3bbd2.Core", scope: null, file: !58, line: 14, type: !61, spFlags: DISPFlagDefinition, unit: !59, retainedNodes: !70)
// CHECK:STDOUT: !63 = !DILocalVariable(arg: 1, scope: !62, type: !7)
// CHECK:STDOUT: !64 = !DILocalVariable(arg: 2, scope: !62, type: !7)
// CHECK:STDOUT: !67 = !DILocation(line: 14, column: 44, scope: !62)
// CHECK:STDOUT: !68 = !DILocation(line: 14, column: 53, scope: !62)
// CHECK:STDOUT: !69 = !DILocation(line: 14, column: 5, scope: !62)
// CHECK:STDOUT: !70 = !{!63, !64}
// CHECK:STDOUT: !71 = distinct !DISubprogram(name: "UseTemplate", linkageName: "_CUseTemplate.Main", scope: null, file: !58, line: 27, type: !9, spFlags: DISPFlagDefinition, unit: !59, retainedNodes: !78)
// CHECK:STDOUT: !72 = !DILocalVariable(arg: 1, scope: !71, type: !7)
// CHECK:STDOUT: !76 = !DILocation(line: 28, column: 3, scope: !71)
// CHECK:STDOUT: !77 = !DILocation(line: 27, column: 1, scope: !71)
// CHECK:STDOUT: !78 = !{!72}
// CHECK:STDOUT: !79 = distinct !DISubprogram(name: "UseConcrete", linkageName: "_CUseConcrete.Main", scope: null, file: !58, line: 31, type: !9, spFlags: DISPFlagDefinition, unit: !59, retainedNodes: !86)
// CHECK:STDOUT: !80 = !DILocalVariable(arg: 1, scope: !79, type: !7)
// CHECK:STDOUT: !82 = !DILocation(line: 32, column: 3, scope: !79)
// CHECK:STDOUT: !83 = !DILocation(line: 32, column: 10, scope: !79)
// CHECK:STDOUT: !84 = !DILocation(line: 32, column: 9, scope: !79)
// CHECK:STDOUT: !85 = !DILocation(line: 31, column: 1, scope: !79)
// CHECK:STDOUT: !86 = !{!80}
// CHECK:STDOUT: !87 = distinct !DISubprogram(name: "SetW", linkageName: "_CSetW.Main.1c08f05df8896765", scope: null, file: !58, line: 23, type: !9, spFlags: DISPFlagDefinition, unit: !59, retainedNodes: !94)
// CHECK:STDOUT: !88 = !DILocalVariable(arg: 1, scope: !87, type: !7)
// CHECK:STDOUT: !90 = !DILocation(line: 24, column: 3, scope: !87)
// CHECK:STDOUT: !91 = !DILocation(line: 24, column: 10, scope: !87)
// CHECK:STDOUT: !92 = !DILocation(line: 24, column: 9, scope: !87)
// CHECK:STDOUT: !93 = !DILocation(line: 23, column: 1, scope: !87)
// CHECK:STDOUT: !94 = !{!88}
// CHECK:STDOUT: !95 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.bce8a5c8b034fb0b", scope: null, file: !36, line: 32, type: !9, spFlags: DISPFlagDefinition, unit: !59, retainedNodes: !101)
// CHECK:STDOUT: !96 = !DILocalVariable(arg: 1, scope: !95, type: !7)
// CHECK:STDOUT: !99 = !DILocation(line: 34, column: 5, scope: !95)
// CHECK:STDOUT: !100 = !DILocation(line: 32, column: 1, scope: !95)
// CHECK:STDOUT: !101 = !{!96}
// CHECK:STDOUT: !102 = !{!"p1 _ZTS1C", !46, i64 0}
// CHECK:STDOUT: !103 = !{!102, !102, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'non_dependent_struct_literal_two_specifics.carbon'
// CHECK:STDOUT: source_filename = "non_dependent_struct_literal_two_specifics.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Part.Main(ptr sret({ i32 }) %return, i32 %n) #0 !dbg !111 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_43.2.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !117
// CHECK:STDOUT:   store i32 %n, ptr %.loc5_43.2.n, align 4, !dbg !117
// CHECK:STDOUT:   ret void, !dbg !118
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Part.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !120 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_44.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !125
// CHECK:STDOUT:   %.loc7_44.2 = load i32, ptr %.loc7_44.1.n, align 4, !dbg !125
// CHECK:STDOUT:   %.loc7_46.2.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !126
// CHECK:STDOUT:   store i32 %.loc7_44.2, ptr %.loc7_46.2.n, align 4, !dbg !126
// CHECK:STDOUT:   ret void, !dbg !127
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr %a, ptr %b) #0 !dbg !129 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSetP.Main.6f0b895dd1f20200(ptr %a), !dbg !136
// CHECK:STDOUT:   call void @_CSetP.Main.cf2752d6293d1864(ptr %b), !dbg !139
// CHECK:STDOUT:   ret void, !dbg !140
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSetP.Main.6f0b895dd1f20200(ptr %t) #0 !dbg !142 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.39e.assign.temp = alloca { { i32 }, { i32 } }, align 4, !dbg !145
// CHECK:STDOUT:   %.4ba.p = getelementptr inbounds nuw i8, ptr %t, i64 0, !dbg !145
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.39e.assign.temp), !dbg !145
// CHECK:STDOUT:   %.f46.a = getelementptr inbounds nuw i8, ptr %.39e.assign.temp, i64 0, !dbg !147
// CHECK:STDOUT:   call void @_CMake.Part.Main(ptr %.f46.a, i32 1), !dbg !146
// CHECK:STDOUT:   %.680.b = getelementptr inbounds nuw i8, ptr %.39e.assign.temp, i64 4, !dbg !147
// CHECK:STDOUT:   call void @_CMake.Part.Main(ptr %.680.b, i32 2), !dbg !148
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.4ba.p, ptr align 4 %.39e.assign.temp, i64 8, i1 false), !dbg !145
// CHECK:STDOUT:   ret void, !dbg !149
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSetP.Main.cf2752d6293d1864(ptr %t) #0 !dbg !151 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.fc5.assign.temp = alloca { { i32 }, { i32 } }, align 4, !dbg !154
// CHECK:STDOUT:   %.346.p = getelementptr inbounds nuw i8, ptr %t, i64 4, !dbg !154
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.fc5.assign.temp), !dbg !154
// CHECK:STDOUT:   %.53b.a = getelementptr inbounds nuw i8, ptr %.fc5.assign.temp, i64 0, !dbg !156
// CHECK:STDOUT:   call void @_CMake.Part.Main(ptr %.53b.a, i32 1), !dbg !155
// CHECK:STDOUT:   %.d91.b = getelementptr inbounds nuw i8, ptr %.fc5.assign.temp, i64 4, !dbg !156
// CHECK:STDOUT:   call void @_CMake.Part.Main(ptr %.d91.b, i32 2), !dbg !157
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.346.p, ptr align 4 %.fc5.assign.temp, i64 8, i1 false), !dbg !154
// CHECK:STDOUT:   ret void, !dbg !158
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!106}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{null, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !60 = !{null, !7, !7}
// CHECK:STDOUT: !61 = !DISubroutineType(types: !60)
// CHECK:STDOUT: !105 = !DIFile(filename: "non_dependent_struct_literal_two_specifics.carbon", directory: "")
// CHECK:STDOUT: !106 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !105, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !107 = !{!7, !6}
// CHECK:STDOUT: !108 = !DISubroutineType(types: !107)
// CHECK:STDOUT: !109 = !{!7, !7}
// CHECK:STDOUT: !110 = !DISubroutineType(types: !109)
// CHECK:STDOUT: !111 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Part.Main", scope: null, file: !105, line: 5, type: !108, spFlags: DISPFlagDefinition, unit: !106, retainedNodes: !119)
// CHECK:STDOUT: !112 = !DILocalVariable(arg: 1, scope: !111, type: !6)
// CHECK:STDOUT: !117 = !DILocation(line: 5, column: 36, scope: !111)
// CHECK:STDOUT: !118 = !DILocation(line: 5, column: 29, scope: !111)
// CHECK:STDOUT: !119 = !{!112}
// CHECK:STDOUT: !120 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Part.Main:Copy.Core", scope: null, file: !105, line: 7, type: !110, spFlags: DISPFlagDefinition, unit: !106, retainedNodes: !128)
// CHECK:STDOUT: !121 = !DILocalVariable(arg: 1, scope: !120, type: !7)
// CHECK:STDOUT: !125 = !DILocation(line: 7, column: 40, scope: !120)
// CHECK:STDOUT: !126 = !DILocation(line: 7, column: 34, scope: !120)
// CHECK:STDOUT: !127 = !DILocation(line: 7, column: 27, scope: !120)
// CHECK:STDOUT: !128 = !{!121}
// CHECK:STDOUT: !129 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !105, line: 18, type: !61, spFlags: DISPFlagDefinition, unit: !106, retainedNodes: !141)
// CHECK:STDOUT: !130 = !DILocalVariable(arg: 1, scope: !129, type: !7)
// CHECK:STDOUT: !131 = !DILocalVariable(arg: 2, scope: !129, type: !7)
// CHECK:STDOUT: !136 = !DILocation(line: 19, column: 3, scope: !129)
// CHECK:STDOUT: !139 = !DILocation(line: 20, column: 3, scope: !129)
// CHECK:STDOUT: !140 = !DILocation(line: 18, column: 1, scope: !129)
// CHECK:STDOUT: !141 = !{!130, !131}
// CHECK:STDOUT: !142 = distinct !DISubprogram(name: "SetP", linkageName: "_CSetP.Main.6f0b895dd1f20200", scope: null, file: !105, line: 14, type: !9, spFlags: DISPFlagDefinition, unit: !106, retainedNodes: !150)
// CHECK:STDOUT: !143 = !DILocalVariable(arg: 1, scope: !142, type: !7)
// CHECK:STDOUT: !145 = !DILocation(line: 15, column: 3, scope: !142)
// CHECK:STDOUT: !146 = !DILocation(line: 15, column: 15, scope: !142)
// CHECK:STDOUT: !147 = !DILocation(line: 15, column: 9, scope: !142)
// CHECK:STDOUT: !148 = !DILocation(line: 15, column: 34, scope: !142)
// CHECK:STDOUT: !149 = !DILocation(line: 14, column: 1, scope: !142)
// CHECK:STDOUT: !150 = !{!143}
// CHECK:STDOUT: !151 = distinct !DISubprogram(name: "SetP", linkageName: "_CSetP.Main.cf2752d6293d1864", scope: null, file: !105, line: 14, type: !9, spFlags: DISPFlagDefinition, unit: !106, retainedNodes: !159)
// CHECK:STDOUT: !152 = !DILocalVariable(arg: 1, scope: !151, type: !7)
// CHECK:STDOUT: !154 = !DILocation(line: 15, column: 3, scope: !151)
// CHECK:STDOUT: !155 = !DILocation(line: 15, column: 15, scope: !151)
// CHECK:STDOUT: !156 = !DILocation(line: 15, column: 9, scope: !151)
// CHECK:STDOUT: !157 = !DILocation(line: 15, column: 34, scope: !151)
// CHECK:STDOUT: !158 = !DILocation(line: 14, column: 1, scope: !151)
// CHECK:STDOUT: !159 = !{!152}
// CHECK:STDOUT:
