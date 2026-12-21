// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/operators/export_compound_assign.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/operators/export_compound_assign.carbon

// --- add_and_shift_assign.carbon
library "[[@TEST_NAME]]";

import Cpp;

class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value += n; }
}

impl Meters as Core.LeftShiftAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value <<= n; }
}

inline Cpp '''
inline int UpdateInCpp(int a) {
  Carbon::Meters m = Carbon::Meters::Make(a);
  m += 3;
  m <<= 1;
  return m.value;
}
''';

fn Run() -> i32 { return Cpp.UpdateInCpp(1); }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'add_and_shift_assign.carbon'
// CHECK:STDOUT: source_filename = "add_and_shift_assign.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %"class.Carbon::Main::Meters" = type { i32 }
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z11UpdateInCppi = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [78 x i8] c"carbon: C++ exception escaped into Carbon through `UpdateInCpp`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Meters.Main(ptr sret({ i32 }) %return, i32 %n) #0 !dbg !18 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_49.2.value = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !24
// CHECK:STDOUT:   store i32 %n, ptr %.loc7_49.2.value, align 4, !dbg !24
// CHECK:STDOUT:   ret void, !dbg !25
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Meters.Main:AddAssignWith.55456748a8a2eb70.Core"(ptr %self, i32 %n) #0 !dbg !27 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_33.value = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !32
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.call = load i32, ptr %.loc11_33.value, align 4, !dbg !32
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.call1 = add i32 %Int.as.AddAssignWith.impl.Op.call, %n, !dbg !32
// CHECK:STDOUT:   store i32 %Int.as.AddAssignWith.impl.Op.call1, ptr %.loc11_33.value, align 4, !dbg !32
// CHECK:STDOUT:   ret void, !dbg !34
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Meters.Main:LeftShiftAssignWith.55456748a8a2eb70.Core"(ptr %self, i32 %n) #0 !dbg !36 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc15_33.value = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !41
// CHECK:STDOUT:   %Int.as.LeftShiftAssignWith.impl.Op.call = load i32, ptr %.loc15_33.value, align 4, !dbg !41
// CHECK:STDOUT:   %Int.as.LeftShiftAssignWith.impl.Op.call1 = shl i32 %Int.as.LeftShiftAssignWith.impl.Op.call, %n, !dbg !41
// CHECK:STDOUT:   store i32 %Int.as.LeftShiftAssignWith.impl.Op.call1, ptr %.loc15_33.value, align 4, !dbg !41
// CHECK:STDOUT:   ret void, !dbg !43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake__carbon_thunk.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %_, ptr noundef nonnull align 4 dereferenceable(4) %_1) #1 !dbg !45 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_29.2 = load i32, ptr %_, align 4, !dbg !48
// CHECK:STDOUT:   call void @_CMake.Meters.Main(ptr %_1, i32 %.loc7_29.2), !dbg !48
// CHECK:STDOUT:   ret void, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_COp__carbon_thunk.AddAssignWith.e531fba5628eaa9d.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #1 !dbg !50 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10 = load i32, ptr %_, align 4, !dbg !53
// CHECK:STDOUT:   call void @"_COp.Meters.Main:AddAssignWith.55456748a8a2eb70.Core"(ptr %self, i32 %.loc10), !dbg !54
// CHECK:STDOUT:   ret void, !dbg !54
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_COp__carbon_thunk.LeftShiftAssignWith.eb905997a8b706fd.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #1 !dbg !56 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14 = load i32, ptr %_, align 4, !dbg !59
// CHECK:STDOUT:   call void @"_COp.Meters.Main:LeftShiftAssignWith.55456748a8a2eb70.Core"(ptr %self, i32 %.loc14), !dbg !60
// CHECK:STDOUT:   ret void, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !62 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %UpdateInCpp__carbon_thunk.call = call i32 @_Z11UpdateInCppi.carbon_thunk._(i32 1), !dbg !65
// CHECK:STDOUT:   ret i32 %UpdateInCpp__carbon_thunk.call, !dbg !66
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_Z11UpdateInCppi.carbon_thunk._(i32 noundef %a) #2 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.addr = alloca i32, align 4
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store i32 %a, ptr %a.addr, align 4, !tbaa !70
// CHECK:STDOUT:   %0 = load i32, ptr %a.addr, align 4, !tbaa !70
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
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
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
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z11UpdateInCppi(i32 noundef %a) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.addr = alloca i32, align 4
// CHECK:STDOUT:   %m = alloca %"class.Carbon::Main::Meters", align 4
// CHECK:STDOUT:   store i32 %a, ptr %a.addr, align 4, !tbaa !70
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %m) #0
// CHECK:STDOUT:   %0 = load i32, ptr %a.addr, align 4, !tbaa !70
// CHECK:STDOUT:   %call = call i32 @_ZN6Carbon4Main6Meters4MakeEi(i32 noundef %0)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw %"class.Carbon::Main::Meters", ptr %m, i32 0, i32 0
// CHECK:STDOUT:   store i32 %call, ptr %coerce.dive, align 4
// CHECK:STDOUT:   call void @_ZNR6Carbon4Main6MeterspLEi(ptr noundef nonnull align 4 dereferenceable(4) %m, i32 noundef 3)
// CHECK:STDOUT:   call void @_ZNR6Carbon4Main6MeterslSEi(ptr noundef nonnull align 4 dereferenceable(4) %m, i32 noundef 1)
// CHECK:STDOUT:   %value = getelementptr inbounds nuw %"class.Carbon::Main::Meters", ptr %m, i32 0, i32 0
// CHECK:STDOUT:   %1 = load i32, ptr %value, align 4, !tbaa !72
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %m) #0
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
// CHECK:STDOUT: define internal i32 @_ZN6Carbon4Main6Meters4MakeEi(i32 noundef %0) #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %"class.Carbon::Main::Meters", align 4
// CHECK:STDOUT:   %.addr = alloca i32, align 4
// CHECK:STDOUT:   store i32 %0, ptr %.addr, align 4, !tbaa !70
// CHECK:STDOUT:   call void @_CMake__carbon_thunk.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %.addr, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw %"class.Carbon::Main::Meters", ptr %retval, i32 0, i32 0
// CHECK:STDOUT:   %1 = load i32, ptr %coerce.dive, align 4
// CHECK:STDOUT:   ret i32 %1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZNR6Carbon4Main6MeterspLEi(ptr noundef nonnull align 4 dereferenceable(4) %this, i32 noundef %0) #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !75
// CHECK:STDOUT:   store i32 %0, ptr %.addr, align 4, !tbaa !70
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_COp__carbon_thunk.AddAssignWith.e531fba5628eaa9d.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %this1, ptr noundef nonnull align 4 dereferenceable(4) %.addr)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZNR6Carbon4Main6MeterslSEi(ptr noundef nonnull align 4 dereferenceable(4) %this, i32 noundef %0) #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !75
// CHECK:STDOUT:   store i32 %0, ptr %.addr, align 4, !tbaa !70
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_COp__carbon_thunk.LeftShiftAssignWith.eb905997a8b706fd.Meters.Main(ptr noundef nonnull align 4 dereferenceable(4) %this1, ptr noundef nonnull align 4 dereferenceable(4) %.addr)
// CHECK:STDOUT:   ret void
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
// CHECK:STDOUT: !llvm.module.flags = !{!76, !77, !78, !79, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!81}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "add_and_shift_assign.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{null, !7, !6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !6, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !{!6}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !18 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Meters.Main", scope: null, file: !4, line: 7, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !26)
// CHECK:STDOUT: !19 = !DILocalVariable(arg: 1, scope: !18, type: !6)
// CHECK:STDOUT: !24 = !DILocation(line: 7, column: 38, scope: !18)
// CHECK:STDOUT: !25 = !DILocation(line: 7, column: 31, scope: !18)
// CHECK:STDOUT: !26 = !{!19}
// CHECK:STDOUT: !27 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Meters.Main:AddAssignWith.55456748a8a2eb70.Core", scope: null, file: !4, line: 11, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !35)
// CHECK:STDOUT: !28 = !DILocalVariable(arg: 1, scope: !27, type: !7)
// CHECK:STDOUT: !29 = !DILocalVariable(arg: 2, scope: !27, type: !6)
// CHECK:STDOUT: !32 = !DILocation(line: 11, column: 29, scope: !27)
// CHECK:STDOUT: !34 = !DILocation(line: 11, column: 3, scope: !27)
// CHECK:STDOUT: !35 = !{!28, !29}
// CHECK:STDOUT: !36 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Meters.Main:LeftShiftAssignWith.55456748a8a2eb70.Core", scope: null, file: !4, line: 15, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !44)
// CHECK:STDOUT: !37 = !DILocalVariable(arg: 1, scope: !36, type: !7)
// CHECK:STDOUT: !38 = !DILocalVariable(arg: 2, scope: !36, type: !6)
// CHECK:STDOUT: !41 = !DILocation(line: 15, column: 29, scope: !36)
// CHECK:STDOUT: !43 = !DILocation(line: 15, column: 3, scope: !36)
// CHECK:STDOUT: !44 = !{!37, !38}
// CHECK:STDOUT: !45 = distinct !DISubprogram(name: "Make__carbon_thunk", linkageName: "_CMake__carbon_thunk.Meters.Main", scope: null, file: !4, line: 7, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !49)
// CHECK:STDOUT: !46 = !DILocalVariable(arg: 1, scope: !45, type: !6)
// CHECK:STDOUT: !47 = !DILocalVariable(arg: 2, scope: !45, type: !7)
// CHECK:STDOUT: !48 = !DILocation(line: 7, column: 3, scope: !45)
// CHECK:STDOUT: !49 = !{!46, !47}
// CHECK:STDOUT: !50 = distinct !DISubprogram(name: "Op__carbon_thunk.AddAssignWith.e531fba5628eaa9d", linkageName: "_COp__carbon_thunk.AddAssignWith.e531fba5628eaa9d.Meters.Main", scope: null, file: !4, line: 10, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !55)
// CHECK:STDOUT: !51 = !DILocalVariable(arg: 1, scope: !50, type: !7)
// CHECK:STDOUT: !52 = !DILocalVariable(arg: 2, scope: !50, type: !6)
// CHECK:STDOUT: !53 = !DILocation(line: 10, column: 1, scope: !50)
// CHECK:STDOUT: !54 = !DILocation(line: 11, column: 3, scope: !50)
// CHECK:STDOUT: !55 = !{!51, !52}
// CHECK:STDOUT: !56 = distinct !DISubprogram(name: "Op__carbon_thunk.LeftShiftAssignWith.eb905997a8b706fd", linkageName: "_COp__carbon_thunk.LeftShiftAssignWith.eb905997a8b706fd.Meters.Main", scope: null, file: !4, line: 14, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !61)
// CHECK:STDOUT: !57 = !DILocalVariable(arg: 1, scope: !56, type: !7)
// CHECK:STDOUT: !58 = !DILocalVariable(arg: 2, scope: !56, type: !6)
// CHECK:STDOUT: !59 = !DILocation(line: 14, column: 1, scope: !56)
// CHECK:STDOUT: !60 = !DILocation(line: 15, column: 3, scope: !56)
// CHECK:STDOUT: !61 = !{!57, !58}
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !4, line: 27, type: !15, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !65 = !DILocation(line: 27, column: 26, scope: !62)
// CHECK:STDOUT: !66 = !DILocation(line: 27, column: 19, scope: !62)
// CHECK:STDOUT: !67 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !68 = !{!"omnipotent char", !67, i64 0}
// CHECK:STDOUT: !69 = !{!"int", !68, i64 0}
// CHECK:STDOUT: !70 = !{!69, !69, i64 0}
// CHECK:STDOUT: !71 = !{!"_ZTSN6Carbon4Main6MetersE", !69, i64 0}
// CHECK:STDOUT: !72 = !{!71, !69, i64 0}
// CHECK:STDOUT: !73 = !{!"any pointer", !68, i64 0}
// CHECK:STDOUT: !74 = !{!"p1 _ZTSN6Carbon4Main6MetersE", !73, i64 0}
// CHECK:STDOUT: !75 = !{!74, !74, i64 0}
// CHECK:STDOUT: !76 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !77 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !78 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !79 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !80 = !{!"__libc_errno", !69, i64 0}
// CHECK:STDOUT: !81 = !{!80, !69, i64 0}
// CHECK:STDOUT:

// --- generic_derived_cpp_class.carbon
library "[[@TEST_NAME]]";

import Cpp;

base class Meters {
  var value: i32;
  fn Make(n: i32) -> Meters { return {.value = n}; }
}

impl Meters as Core.AddAssignWith(i32) {
  fn Op(ref self, n: i32) { self.value += n; }
}

inline Cpp '''
struct D : Carbon::Meters {};
inline D MakeD(int v) { return {Carbon::Meters::Make(v)}; }
''';

fn Accumulate[T: Core.AddAssignWith(i32)](ref t: T, n: i32) {
  t += n;
}

fn Run() -> i32 {
  var d: Cpp.D = Cpp.MakeD(40);
  Accumulate(ref d, 2);
  return d.value;
}
