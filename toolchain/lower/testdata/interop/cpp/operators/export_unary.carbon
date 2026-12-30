// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/operators/export_unary.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/operators/export_unary.carbon

// --- negate_and_inc.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.Negate where .Result = Meters {
  fn Op(self) -> Meters { return {.value = -self.value}; }
}

impl Meters as Core.Inc { fn Op(ref self) { ++self.value; } }

inline Cpp '''
inline int UpdateInCpp(int a) {
  Carbon::Meters m = Carbon::Meters::Make(a);
  ++m;
  return (-m).value;
}
''';

fn Run() -> i32 { return Cpp.UpdateInCpp(1); }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'negate_and_inc.carbon'
// CHECK:STDOUT: source_filename = "negate_and_inc.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %"class.Carbon::Main::Meters" = type { i32 }
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z11UpdateInCppi = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @int_1.68a = internal constant i32 1
// CHECK:STDOUT: @.str = private unnamed_addr constant [78 x i8] c"carbon: C++ exception escaped into Carbon through `UpdateInCpp`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Meters.Main(ptr sret({ i32 }) %return, i32 %n) #0 !dbg !22 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_49.2.value = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !28
// CHECK:STDOUT:   store i32 %n, ptr %.loc7_49.2.value, align 4, !dbg !28
// CHECK:STDOUT:   ret void, !dbg !29
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Meters.Main:Negate.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !31 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_49.1.value = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !36
// CHECK:STDOUT:   %.loc11_49.2 = load i32, ptr %.loc11_49.1.value, align 4, !dbg !36
// CHECK:STDOUT:   %Int.as.Negate.impl.Op.call = sub i32 0, %.loc11_49.2, !dbg !37
// CHECK:STDOUT:   %.loc11_55.2.value = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !38
// CHECK:STDOUT:   store i32 %Int.as.Negate.impl.Op.call, ptr %.loc11_55.2.value, align 4, !dbg !38
// CHECK:STDOUT:   ret void, !dbg !39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Meters.Main:Inc.Core"(ptr %self) #0 !dbg !41 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14.value = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !44
// CHECK:STDOUT:   call void @"_COp.Int.e1be0ef58f3b95bf.Core:Inc.Core.be1e879c1ad406d8"(ptr %.loc14.value), !dbg !45
// CHECK:STDOUT:   ret void, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CMake:cpp_thunk.Meters.Main"(i32 noundef %_, ptr noundef nonnull align 4 dereferenceable(4) %_1) #1 !dbg !50 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMake.Meters.Main(ptr %_1, i32 %_), !dbg !53
// CHECK:STDOUT:   ret void, !dbg !53
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !55 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %UpdateInCpp__carbon_thunk.call = call i32 @_Z11UpdateInCppi.carbon_thunk._(i32 1), !dbg !58
// CHECK:STDOUT:   ret i32 %UpdateInCpp__carbon_thunk.call, !dbg !59
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_Z11UpdateInCppi.carbon_thunk._(i32 noundef %a) #2 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.addr = alloca i32, align 4
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store i32 %a, ptr %a.addr, align 4, !tbaa !115
// CHECK:STDOUT:   %0 = load i32, ptr %a.addr, align 4, !tbaa !115
// CHECK:STDOUT:   %call = invoke noundef i32 @_Z11UpdateInCppi(i32 noundef %0)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   ret i32 %call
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
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 77) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #7
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %5 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %6 = extractvalue { ptr, i32 } %5, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %6) #8
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp:cpp_thunk.Meters.Main:Inc.Core"(ptr noundef nonnull align 4 dereferenceable(4) %self) #1 !dbg !60 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.Meters.Main:Inc.Core"(ptr %self), !dbg !63
// CHECK:STDOUT:   ret void, !dbg !63
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp:cpp_thunk.Meters.Main:Negate.Core"(ptr noundef nonnull align 4 dereferenceable(4) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #1 !dbg !65 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.Meters.Main:Negate.Core"(ptr %_, ptr %self), !dbg !69
// CHECK:STDOUT:   ret void, !dbg !69
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.Int.e1be0ef58f3b95bf.Core:Inc.Core.be1e879c1ad406d8"(ptr %self) #0 !dbg !72 {
// CHECK:STDOUT:   %temp = alloca i32, align 4, !dbg !76
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !76
// CHECK:STDOUT:   store i32 1, ptr %temp, align 4, !dbg !76
// CHECK:STDOUT:   call void @"_COp:thunk:AddAssignWith.be8923d8bf94dd2c.Core:Int.e1be0ef58f3b95bf.Core:AddAssignWith.c0162510fe42c563.Core.0c3b49f69866960a"(ptr %self, i32 1), !dbg !75
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %temp), !dbg !76
// CHECK:STDOUT:   ret void, !dbg !79
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp:thunk:AddAssignWith.be8923d8bf94dd2c.Core:Int.e1be0ef58f3b95bf.Core:AddAssignWith.c0162510fe42c563.Core.0c3b49f69866960a"(ptr %self, i32 %other) #4 !dbg !81 {
// CHECK:STDOUT:   %temp = alloca i32, align 4, !dbg !85
// CHECK:STDOUT:   %1 = call i32 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.63bd6fc28158f701"(i32 %other), !dbg !85
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !85
// CHECK:STDOUT:   store i32 %1, ptr %temp, align 4, !dbg !85
// CHECK:STDOUT:   %2 = load i32, ptr %temp, align 4, !dbg !85
// CHECK:STDOUT:   %3 = load i32, ptr %self, align 4, !dbg !85
// CHECK:STDOUT:   %4 = add i32 %3, %2, !dbg !85
// CHECK:STDOUT:   store i32 %4, ptr %self, align 4, !dbg !85
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %temp), !dbg !85
// CHECK:STDOUT:   ret void, !dbg !85
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %t) #0 !dbg !88 {
// CHECK:STDOUT:   ret void, !dbg !93
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.63bd6fc28158f701"(i32 %self) #0 !dbg !95 {
// CHECK:STDOUT:   %temp = alloca i32, align 4, !dbg !100
// CHECK:STDOUT:   %1 = call i32 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self), !dbg !100
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !100
// CHECK:STDOUT:   store i32 %1, ptr %temp, align 4, !dbg !100
// CHECK:STDOUT:   %2 = load i32, ptr %temp, align 4, !dbg !100
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %temp), !dbg !100
// CHECK:STDOUT:   ret i32 %2, !dbg !102
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self) #0 !dbg !104 {
// CHECK:STDOUT:   ret i32 %self, !dbg !110
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z11UpdateInCppi(i32 noundef %a) #5 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.addr = alloca i32, align 4
// CHECK:STDOUT:   %m = alloca %"class.Carbon::Main::Meters", align 4
// CHECK:STDOUT:   %ref.tmp = alloca %"class.Carbon::Main::Meters", align 4
// CHECK:STDOUT:   store i32 %a, ptr %a.addr, align 4, !tbaa !115
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %m)
// CHECK:STDOUT:   %0 = load i32, ptr %a.addr, align 4, !tbaa !115
// CHECK:STDOUT:   %call = call i32 @_ZN6Carbon4Main6Meters4MakeEi(i32 noundef %0)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %m, i64 0
// CHECK:STDOUT:   store i32 %call, ptr %coerce.dive, align 4
// CHECK:STDOUT:   call void @_ZNR6Carbon4Main6MetersppEv(ptr noundef nonnull align 4 dereferenceable(4) %m)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ref.tmp)
// CHECK:STDOUT:   %call1 = call i32 @_ZNK6Carbon4Main6MetersngEv(ptr noundef nonnull align 4 dereferenceable(4) %m)
// CHECK:STDOUT:   %coerce.dive2 = getelementptr inbounds nuw i8, ptr %ref.tmp, i64 0
// CHECK:STDOUT:   store i32 %call1, ptr %coerce.dive2, align 4
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %ref.tmp, i64 0
// CHECK:STDOUT:   %1 = load i32, ptr %value, align 4, !tbaa !117
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %ref.tmp)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %m)
// CHECK:STDOUT:   ret i32 %1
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
// CHECK:STDOUT: define linkonce_odr hidden void @__clang_call_terminate(ptr noundef %0) #6 comdat {
// CHECK:STDOUT:   %2 = call ptr @__cxa_begin_catch(ptr %0) #0
// CHECK:STDOUT:   call void @_ZSt9terminatev() #8
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZSt9terminatev()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal i32 @_ZN6Carbon4Main6Meters4MakeEi(i32 noundef %0) #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %"class.Carbon::Main::Meters", align 4
// CHECK:STDOUT:   %.addr = alloca i32, align 4
// CHECK:STDOUT:   store i32 %0, ptr %.addr, align 4, !tbaa !115
// CHECK:STDOUT:   %1 = load i32, ptr %.addr, align 4, !tbaa !115
// CHECK:STDOUT:   call void @"_CMake:cpp_thunk.Meters.Main"(i32 noundef %1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %retval, i64 0
// CHECK:STDOUT:   %2 = load i32, ptr %coerce.dive, align 4
// CHECK:STDOUT:   ret i32 %2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZNR6Carbon4Main6MetersppEv(ptr noundef nonnull align 4 dereferenceable(4) %this) #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !120
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_COp:cpp_thunk.Meters.Main:Inc.Core"(ptr noundef nonnull align 4 dereferenceable(4) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal i32 @_ZNK6Carbon4Main6MetersngEv(ptr noundef nonnull align 4 dereferenceable(4) %this) #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %"class.Carbon::Main::Meters", align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !120
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_COp:cpp_thunk.Meters.Main:Negate.Core"(ptr noundef nonnull align 4 dereferenceable(4) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %retval, i64 0
// CHECK:STDOUT:   %0 = load i32, ptr %coerce.dive, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.end.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.ff96e1fc24ffe9c2, { 0, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.end.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #4 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #5 = { inlinehint mustprogress uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #7 = { noreturn }
// CHECK:STDOUT: attributes #8 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!121, !122, !123, !124, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!126}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "negate_and_inc.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!7, !7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !{null, !6, !7}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !16 = !{!6}
// CHECK:STDOUT: !17 = !DISubroutineType(types: !16)
// CHECK:STDOUT: !18 = !{!6, !6}
// CHECK:STDOUT: !19 = !DISubroutineType(types: !18)
// CHECK:STDOUT: !20 = !{null, !7, !7}
// CHECK:STDOUT: !21 = !DISubroutineType(types: !20)
// CHECK:STDOUT: !22 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Meters.Main", scope: null, file: !4, line: 7, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !30)
// CHECK:STDOUT: !23 = !DILocalVariable(arg: 1, scope: !22, type: !6)
// CHECK:STDOUT: !28 = !DILocation(line: 7, column: 38, scope: !22)
// CHECK:STDOUT: !29 = !DILocation(line: 7, column: 31, scope: !22)
// CHECK:STDOUT: !30 = !{!23}
// CHECK:STDOUT: !31 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Meters.Main:Negate.Core", scope: null, file: !4, line: 11, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !40)
// CHECK:STDOUT: !32 = !DILocalVariable(arg: 1, scope: !31, type: !7)
// CHECK:STDOUT: !36 = !DILocation(line: 11, column: 45, scope: !31)
// CHECK:STDOUT: !37 = !DILocation(line: 11, column: 44, scope: !31)
// CHECK:STDOUT: !38 = !DILocation(line: 11, column: 34, scope: !31)
// CHECK:STDOUT: !39 = !DILocation(line: 11, column: 27, scope: !31)
// CHECK:STDOUT: !40 = !{!32}
// CHECK:STDOUT: !41 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Meters.Main:Inc.Core", scope: null, file: !4, line: 14, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !49)
// CHECK:STDOUT: !42 = !DILocalVariable(arg: 1, scope: !41, type: !7)
// CHECK:STDOUT: !44 = !DILocation(line: 14, column: 47, scope: !41)
// CHECK:STDOUT: !45 = !DILocation(line: 14, column: 45, scope: !41)
// CHECK:STDOUT: !46 = !{null, !6}
// CHECK:STDOUT: !47 = !DISubroutineType(types: !46)
// CHECK:STDOUT: !48 = !DILocation(line: 14, column: 27, scope: !41)
// CHECK:STDOUT: !49 = !{!42}
// CHECK:STDOUT: !50 = distinct !DISubprogram(name: "Make", linkageName: "_CMake:cpp_thunk.Meters.Main", scope: null, file: !4, line: 7, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !54)
// CHECK:STDOUT: !51 = !DILocalVariable(arg: 1, scope: !50, type: !6)
// CHECK:STDOUT: !52 = !DILocalVariable(arg: 2, scope: !50, type: !7)
// CHECK:STDOUT: !53 = !DILocation(line: 7, column: 3, scope: !50)
// CHECK:STDOUT: !54 = !{!51, !52}
// CHECK:STDOUT: !55 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !4, line: 24, type: !17, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !58 = !DILocation(line: 24, column: 26, scope: !55)
// CHECK:STDOUT: !59 = !DILocation(line: 24, column: 19, scope: !55)
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "Op", linkageName: "_COp:cpp_thunk.Meters.Main:Inc.Core", scope: null, file: !4, line: 14, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !64)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !7)
// CHECK:STDOUT: !63 = !DILocation(line: 14, column: 27, scope: !60)
// CHECK:STDOUT: !64 = !{!61}
// CHECK:STDOUT: !65 = distinct !DISubprogram(name: "Op", linkageName: "_COp:cpp_thunk.Meters.Main:Negate.Core", scope: null, file: !4, line: 10, type: !21, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !70)
// CHECK:STDOUT: !66 = !DILocalVariable(arg: 1, scope: !65, type: !7)
// CHECK:STDOUT: !67 = !DILocalVariable(arg: 2, scope: !65, type: !7)
// CHECK:STDOUT: !69 = !DILocation(line: 11, column: 3, scope: !65)
// CHECK:STDOUT: !70 = !{!66, !67}
// CHECK:STDOUT: !71 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !72 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Int.e1be0ef58f3b95bf.Core:Inc.Core.be1e879c1ad406d8", scope: null, file: !71, line: 396, type: !47, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !80)
// CHECK:STDOUT: !73 = !DILocalVariable(arg: 1, scope: !72, type: !6)
// CHECK:STDOUT: !75 = !DILocation(line: 398, column: 5, scope: !72)
// CHECK:STDOUT: !76 = !DILocation(line: 398, column: 13, scope: !72)
// CHECK:STDOUT: !77 = !{null, !6, !6}
// CHECK:STDOUT: !78 = !DISubroutineType(types: !77)
// CHECK:STDOUT: !79 = !DILocation(line: 396, column: 3, scope: !72)
// CHECK:STDOUT: !80 = !{!73}
// CHECK:STDOUT: !81 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:AddAssignWith.be8923d8bf94dd2c.Core:Int.e1be0ef58f3b95bf.Core:AddAssignWith.c0162510fe42c563.Core.0c3b49f69866960a", scope: null, file: !71, line: 331, type: !78, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !86)
// CHECK:STDOUT: !82 = !DILocalVariable(arg: 1, scope: !81, type: !6)
// CHECK:STDOUT: !83 = !DILocalVariable(arg: 2, scope: !81, type: !6)
// CHECK:STDOUT: !85 = !DILocation(line: 331, column: 3, scope: !81)
// CHECK:STDOUT: !86 = !{!82, !83}
// CHECK:STDOUT: !87 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !88 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ff96e1fc24ffe9c2", scope: null, file: !87, line: 32, type: !47, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !94)
// CHECK:STDOUT: !89 = !DILocalVariable(arg: 1, scope: !88, type: !6)
// CHECK:STDOUT: !93 = !DILocation(line: 32, column: 1, scope: !88)
// CHECK:STDOUT: !94 = !{!89}
// CHECK:STDOUT: !95 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.63bd6fc28158f701", scope: null, file: !71, line: 64, type: !19, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !103)
// CHECK:STDOUT: !96 = !DILocalVariable(arg: 1, scope: !95, type: !6)
// CHECK:STDOUT: !100 = !DILocation(line: 66, column: 17, scope: !95)
// CHECK:STDOUT: !102 = !DILocation(line: 66, column: 5, scope: !95)
// CHECK:STDOUT: !103 = !{!96}
// CHECK:STDOUT: !104 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8", scope: null, file: !71, line: 59, type: !19, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !111)
// CHECK:STDOUT: !105 = !DILocalVariable(arg: 1, scope: !104, type: !6)
// CHECK:STDOUT: !110 = !DILocation(line: 59, column: 28, scope: !104)
// CHECK:STDOUT: !111 = !{!105}
// CHECK:STDOUT: !112 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !113 = !{!"omnipotent char", !112, i64 0}
// CHECK:STDOUT: !114 = !{!"int", !113, i64 0}
// CHECK:STDOUT: !115 = !{!114, !114, i64 0}
// CHECK:STDOUT: !116 = !{!"_ZTSN6Carbon4Main6MetersE", !114, i64 0}
// CHECK:STDOUT: !117 = !{!116, !114, i64 0}
// CHECK:STDOUT: !118 = !{!"any pointer", !113, i64 0}
// CHECK:STDOUT: !119 = !{!"p1 _ZTSN6Carbon4Main6MetersE", !118, i64 0}
// CHECK:STDOUT: !120 = !{!119, !119, i64 0}
// CHECK:STDOUT: !121 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !122 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !123 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !124 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !125 = !{!"__libc_errno", !114, i64 0}
// CHECK:STDOUT: !126 = !{!125, !114, i64 0}
// CHECK:STDOUT:
