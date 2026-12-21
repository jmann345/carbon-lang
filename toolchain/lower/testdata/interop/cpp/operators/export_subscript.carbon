// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/operators/export_subscript.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/operators/export_subscript.carbon

// --- at.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Ramp {
  var start: i32;
  fn Make(n: i32) -> Ramp { return {.start = n}; }
}

impl Ramp as Core.IndexWith(i32) where .ElementType = i32 {
  fn At(self, i: i32) -> i32 { return self.start + i; }
}

inline Cpp '''
inline int IndexInCpp(int a, int i) {
  Carbon::Ramp r = Carbon::Ramp::Make(a);
  return r[i];
}
''';

fn Run() -> i32 { return Cpp.IndexInCpp(40, 2); }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'at.carbon'
// CHECK:STDOUT: source_filename = "at.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %"class.Carbon::Main::Ramp" = type { i32 }
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z10IndexInCppii = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [77 x i8] c"carbon: C++ exception escaped into Carbon through `IndexInCpp`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Ramp.Main(ptr sret({ i32 }) %return, i32 %n) #0 !dbg !20 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_47.2.start = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !26
// CHECK:STDOUT:   store i32 %n, ptr %.loc7_47.2.start, align 4, !dbg !26
// CHECK:STDOUT:   ret void, !dbg !27
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CAt.Ramp.Main:IndexWith.55456748a8a2eb70.Core"(ptr %self, i32 %i) #0 !dbg !29 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_43.1.start = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !36
// CHECK:STDOUT:   %.loc11_43.2 = load i32, ptr %.loc11_43.1.start, align 4, !dbg !36
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc11_43.2, %i, !dbg !36
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !38
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake__carbon_thunk.Ramp.Main(ptr noundef nonnull align 4 dereferenceable(4) %_, ptr noundef nonnull align 4 dereferenceable(4) %_1) #1 !dbg !40 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_27.2 = load i32, ptr %_, align 4, !dbg !43
// CHECK:STDOUT:   call void @_CMake.Ramp.Main(ptr %_1, i32 %.loc7_27.2), !dbg !43
// CHECK:STDOUT:   ret void, !dbg !43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAt__carbon_thunk.IndexWith.At.36df3f0982557271.Ramp.Main(ptr noundef nonnull align 4 dereferenceable(4) %self, ptr noundef nonnull align 4 dereferenceable(4) %_, ptr noundef nonnull align 4 dereferenceable(4) %_1) #1 !dbg !45 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_59.2 = load i32, ptr %_, align 4, !dbg !49
// CHECK:STDOUT:   %Ramp.as.IndexWith.impl.At.call = call i32 @"_CAt.Ramp.Main:IndexWith.55456748a8a2eb70.Core"(ptr %self, i32 %.loc10_59.2), !dbg !50
// CHECK:STDOUT:   store i32 %Ramp.as.IndexWith.impl.At.call, ptr %_1, align 4, !dbg !49
// CHECK:STDOUT:   ret void, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !52 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %IndexInCpp__carbon_thunk.call = call i32 @_Z10IndexInCppii.carbon_thunk.__(i32 40, i32 2), !dbg !55
// CHECK:STDOUT:   ret i32 %IndexInCpp__carbon_thunk.call, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_Z10IndexInCppii.carbon_thunk.__(i32 noundef %a, i32 noundef %i) #2 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.addr = alloca i32, align 4
// CHECK:STDOUT:   %i.addr = alloca i32, align 4
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store i32 %a, ptr %a.addr, align 4, !tbaa !60
// CHECK:STDOUT:   store i32 %i, ptr %i.addr, align 4, !tbaa !60
// CHECK:STDOUT:   %0 = load i32, ptr %a.addr, align 4, !tbaa !60
// CHECK:STDOUT:   %1 = load i32, ptr %i.addr, align 4, !tbaa !60
// CHECK:STDOUT:   %call = invoke noundef i32 @_Z10IndexInCppii(i32 noundef %0, i32 noundef %1)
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
// CHECK:STDOUT:   %5 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 76) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %6 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %7 = extractvalue { ptr, i32 } %6, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %7) #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z10IndexInCppii(i32 noundef %a, i32 noundef %i) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.addr = alloca i32, align 4
// CHECK:STDOUT:   %i.addr = alloca i32, align 4
// CHECK:STDOUT:   %r = alloca %"class.Carbon::Main::Ramp", align 4
// CHECK:STDOUT:   store i32 %a, ptr %a.addr, align 4, !tbaa !60
// CHECK:STDOUT:   store i32 %i, ptr %i.addr, align 4, !tbaa !60
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %r) #0
// CHECK:STDOUT:   %0 = load i32, ptr %a.addr, align 4, !tbaa !60
// CHECK:STDOUT:   %call = call i32 @_ZN6Carbon4Main4Ramp4MakeEi(i32 noundef %0)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw %"class.Carbon::Main::Ramp", ptr %r, i32 0, i32 0
// CHECK:STDOUT:   store i32 %call, ptr %coerce.dive, align 4
// CHECK:STDOUT:   %1 = load i32, ptr %i.addr, align 4, !tbaa !60
// CHECK:STDOUT:   %call1 = call noundef i32 @_ZNK6Carbon4Main4RampixEi(ptr noundef nonnull align 4 dereferenceable(4) %r, i32 noundef %1)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %r) #0
// CHECK:STDOUT:   ret i32 %call1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @__gxx_personality_v0(...)
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @__cxa_begin_catch(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare noundef i64 @write(i32 noundef, ptr noundef, i64 noundef) #1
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
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #5
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal i32 @_ZN6Carbon4Main4Ramp4MakeEi(i32 noundef %0) #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %"class.Carbon::Main::Ramp", align 4
// CHECK:STDOUT:   %.addr = alloca i32, align 4
// CHECK:STDOUT:   store i32 %0, ptr %.addr, align 4, !tbaa !60
// CHECK:STDOUT:   call void @_CMake__carbon_thunk.Ramp.Main(ptr noundef nonnull align 4 dereferenceable(4) %.addr, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw %"class.Carbon::Main::Ramp", ptr %retval, i32 0, i32 0
// CHECK:STDOUT:   %1 = load i32, ptr %coerce.dive, align 4
// CHECK:STDOUT:   ret i32 %1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main4RampixEi(ptr noundef nonnull align 4 dereferenceable(4) %this, i32 noundef %0) #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !64
// CHECK:STDOUT:   store i32 %0, ptr %.addr, align 4, !tbaa !60
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_CAt__carbon_thunk.IndexWith.At.36df3f0982557271.Ramp.Main(ptr noundef nonnull align 4 dereferenceable(4) %this1, ptr noundef nonnull align 4 dereferenceable(4) %.addr, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %1 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.end.p0(ptr captures(none)) #5
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { inlinehint mustprogress uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #6 = { noreturn }
// CHECK:STDOUT: attributes #7 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!65, !66, !67, !68, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!70}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "at.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!6, !7, !6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !6, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !{null, !7, !6, !6}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !16 = !{!6}
// CHECK:STDOUT: !17 = !DISubroutineType(types: !16)
// CHECK:STDOUT: !20 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Ramp.Main", scope: null, file: !4, line: 7, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !28)
// CHECK:STDOUT: !21 = !DILocalVariable(arg: 1, scope: !20, type: !6)
// CHECK:STDOUT: !26 = !DILocation(line: 7, column: 36, scope: !20)
// CHECK:STDOUT: !27 = !DILocation(line: 7, column: 29, scope: !20)
// CHECK:STDOUT: !28 = !{!21}
// CHECK:STDOUT: !29 = distinct !DISubprogram(name: "At", linkageName: "_CAt.Ramp.Main:IndexWith.55456748a8a2eb70.Core", scope: null, file: !4, line: 11, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !39)
// CHECK:STDOUT: !30 = !DILocalVariable(arg: 1, scope: !29, type: !7)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 2, scope: !29, type: !6)
// CHECK:STDOUT: !36 = !DILocation(line: 11, column: 39, scope: !29)
// CHECK:STDOUT: !38 = !DILocation(line: 11, column: 32, scope: !29)
// CHECK:STDOUT: !39 = !{!30, !31}
// CHECK:STDOUT: !40 = distinct !DISubprogram(name: "Make__carbon_thunk", linkageName: "_CMake__carbon_thunk.Ramp.Main", scope: null, file: !4, line: 7, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !44)
// CHECK:STDOUT: !41 = !DILocalVariable(arg: 1, scope: !40, type: !6)
// CHECK:STDOUT: !42 = !DILocalVariable(arg: 2, scope: !40, type: !7)
// CHECK:STDOUT: !43 = !DILocation(line: 7, column: 3, scope: !40)
// CHECK:STDOUT: !44 = !{!41, !42}
// CHECK:STDOUT: !45 = distinct !DISubprogram(name: "At__carbon_thunk.IndexWith.At.36df3f0982557271", linkageName: "_CAt__carbon_thunk.IndexWith.At.36df3f0982557271.Ramp.Main", scope: null, file: !4, line: 10, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !51)
// CHECK:STDOUT: !46 = !DILocalVariable(arg: 1, scope: !45, type: !7)
// CHECK:STDOUT: !47 = !DILocalVariable(arg: 2, scope: !45, type: !6)
// CHECK:STDOUT: !48 = !DILocalVariable(arg: 3, scope: !45, type: !6)
// CHECK:STDOUT: !49 = !DILocation(line: 10, column: 1, scope: !45)
// CHECK:STDOUT: !50 = !DILocation(line: 11, column: 3, scope: !45)
// CHECK:STDOUT: !51 = !{!46, !47, !48}
// CHECK:STDOUT: !52 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !4, line: 21, type: !17, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !55 = !DILocation(line: 21, column: 26, scope: !52)
// CHECK:STDOUT: !56 = !DILocation(line: 21, column: 19, scope: !52)
// CHECK:STDOUT: !57 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !58 = !{!"omnipotent char", !57, i64 0}
// CHECK:STDOUT: !59 = !{!"int", !58, i64 0}
// CHECK:STDOUT: !60 = !{!59, !59, i64 0}
// CHECK:STDOUT: !62 = !{!"any pointer", !58, i64 0}
// CHECK:STDOUT: !63 = !{!"p1 _ZTSN6Carbon4Main4RampE", !62, i64 0}
// CHECK:STDOUT: !64 = !{!63, !63, i64 0}
// CHECK:STDOUT: !65 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !66 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !67 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !68 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !69 = !{!"__libc_errno", !59, i64 0}
// CHECK:STDOUT: !70 = !{!69, !59, i64 0}
// CHECK:STDOUT:
