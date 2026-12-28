// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/virtual_fn_two_dynamic_bases.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/virtual_fn_two_dynamic_bases.carbon

// --- two_bases.h
struct B1 {
  virtual auto f() -> int { return 1; }
};

struct B2 {
  virtual auto g() -> int { return 2; }
};

struct C : B1, B2 {};

// --- override_primary.carbon
library "[[@TEST_NAME]]";

import Cpp library "two_bases.h";

base class D {
  extend base: Cpp.C;
  override fn f(unused ref self) -> i32 { return 3; }
  virtual fn H(unused self) -> i32 { return 5; }
}

fn CallF(d: D*) -> i32 {
  return d->f();
}

fn CallH(d: D*) -> i32 {
  return d->H();
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'override_primary.carbon'
// CHECK:STDOUT: source_filename = "override_primary.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN2B11fEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN2B21gEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV1C = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV2B2 = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV2B1 = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTVN6Carbon4Main1DE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI1C = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS1C = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI2B1 = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS2B1 = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI2B2 = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS2B2 = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTIN6Carbon4Main1DE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTSN6Carbon4Main1DE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV1C = linkonce_odr dso_local constant { [3 x ptr], [3 x ptr] } { [3 x ptr] [ptr null, ptr @_ZTI1C, ptr @_ZN2B11fEv], [3 x ptr] [ptr inttoptr (i64 -8 to ptr), ptr @_ZTI1C, ptr @_ZN2B21gEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTV2B2 = linkonce_odr dso_local constant { [3 x ptr] } { [3 x ptr] [ptr null, ptr @_ZTI2B2, ptr @_ZN2B21gEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTV2B1 = linkonce_odr dso_local constant { [3 x ptr] } { [3 x ptr] [ptr null, ptr @_ZTI2B1, ptr @_ZN2B11fEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main1DE = linkonce_odr dso_local constant { [5 x ptr], [3 x ptr] } { [5 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main1DE, ptr @_ZN6Carbon4Main1D1fEv, ptr @_ZNK6Carbon4Main1D1HEv, ptr @"_CH.D.Main:carbon_entry"], [3 x ptr] [ptr inttoptr (i64 -8 to ptr), ptr @_ZTIN6Carbon4Main1DE, ptr @_ZN2B21gEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTI1C = linkonce_odr dso_local constant { ptr, ptr, i32, i32, ptr, i64, ptr, i64 } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv121__vmi_class_type_infoE, i64 16), ptr @_ZTS1C, i32 0, i32 2, ptr @_ZTI2B1, i64 2, ptr @_ZTI2B2, i64 2050 }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv121__vmi_class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS1C = linkonce_odr dso_local constant [3 x i8] c"1C\00", comdat, align 1
// CHECK:STDOUT: @_ZTI2B1 = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS2B1 }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv117__class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS2B1 = linkonce_odr dso_local constant [4 x i8] c"2B1\00", comdat, align 1
// CHECK:STDOUT: @_ZTI2B2 = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS2B2 }, comdat, align 8
// CHECK:STDOUT: @_ZTS2B2 = linkonce_odr dso_local constant [4 x i8] c"2B2\00", comdat, align 1
// CHECK:STDOUT: @_ZTIN6Carbon4Main1DE = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTSN6Carbon4Main1DE, ptr @_ZTI1C }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv120__si_class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTSN6Carbon4Main1DE = linkonce_odr dso_local constant [17 x i8] c"N6Carbon4Main1DE\00", comdat, align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN2B11fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !88
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN2B21gEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !90
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_Cf.D.Main(ptr %self) #1 !dbg !30 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 3, !dbg !35
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CH.D.Main(ptr %self) #1 !dbg !37 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 5, !dbg !42
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr i32 @"_Cf:thunk:B1.Cpp:D.Main"(ptr %self) #2 !dbg !44 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %D.f.call = call i32 @_Cf.D.Main(ptr %self), !dbg !47
// CHECK:STDOUT:   ret i32 %D.f.call, !dbg !47
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.D.Main"(ptr %self) #2 !dbg !49 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !51
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_Cf:cpp_thunk.D.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !53 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %D.f.call = call i32 @_Cf.D.Main(ptr %self), !dbg !56
// CHECK:STDOUT:   store i32 %D.f.call, ptr %_, align 4, !dbg !56
// CHECK:STDOUT:   ret void, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CH:cpp_thunk.D.Main"(ptr noundef nonnull align 8 dereferenceable(16) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !58 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %D.H.call = call i32 @_CH.D.Main(ptr %self), !dbg !61
// CHECK:STDOUT:   store i32 %D.H.call, ptr %_, align 4, !dbg !61
// CHECK:STDOUT:   ret void, !dbg !61
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main1D1HEv.carbon_thunk.r(ptr noundef nonnull align 8 dereferenceable(16) %this) #4 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !92
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !92, !nonnull !97, !align !98
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !100
// CHECK:STDOUT:   %vfn = getelementptr inbounds i8, ptr %vtable, i64 8
// CHECK:STDOUT:   %1 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   %call = call noundef i32 %1(ptr noundef nonnull align 8 dereferenceable(16) %0)
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CH.D.Main:carbon_entry"(ptr %self) #1 !dbg !63 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %H__carbon_thunk.call = call i32 @_ZNK6Carbon4Main1D1HEv.carbon_thunk.r(ptr %self), !dbg !65
// CHECK:STDOUT:   ret i32 %H__carbon_thunk.call, !dbg !65
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallF.Main(ptr %d) #1 !dbg !68 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_11.2.base = getelementptr inbounds nuw i8, ptr %d, i64 0, !dbg !73
// CHECK:STDOUT:   %.loc12_11.3.base = getelementptr inbounds nuw i8, ptr %.loc12_11.2.base, i64 0, !dbg !73
// CHECK:STDOUT:   %B1.f.call.vtable = load ptr, ptr %.loc12_11.3.base, align 8, !dbg !73
// CHECK:STDOUT:   %B1.f.call = getelementptr i8, ptr %B1.f.call.vtable, i64 0, !dbg !73
// CHECK:STDOUT:   %B1.f.call.memptr.virtualfn = load ptr, ptr %B1.f.call, align 8, !dbg !73
// CHECK:STDOUT:   %B1.f.call1 = call i32 %B1.f.call.memptr.virtualfn(ptr %.loc12_11.3.base), !dbg !73
// CHECK:STDOUT:   ret i32 %B1.f.call1, !dbg !74
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallH.Main(ptr %d) #1 !dbg !76 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %D.H.call.vtable = load ptr, ptr %d, align 8, !dbg !81
// CHECK:STDOUT:   %D.H.call = getelementptr i8, ptr %D.H.call.vtable, i64 16, !dbg !81
// CHECK:STDOUT:   %D.H.call.memptr.virtualfn = load ptr, ptr %D.H.call, align 8, !dbg !81
// CHECK:STDOUT:   %D.H.call1 = call i32 %D.H.call.memptr.virtualfn(ptr %d), !dbg !81
// CHECK:STDOUT:   ret i32 %D.H.call1, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZN6Carbon4Main1D1fEv(ptr noundef nonnull align 8 dereferenceable(16) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !92
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_Cf:cpp_thunk.D.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main1D1HEv(ptr noundef nonnull align 8 dereferenceable(16) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !92
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CH:cpp_thunk.D.Main"(ptr noundef nonnull align 8 dereferenceable(16) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZTI1C, { 0, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @_ZTIN6Carbon4Main1DE, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZN2B11fEv, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZN2B21gEv, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nounwind }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!102, !103, !104, !105, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!107}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "override_primary.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !24 = !{!22, !23}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !26 = !{null, !23}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = !{null, !23, !22}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "f", linkageName: "_Cf.D.Main", scope: null, file: !20, line: 7, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !36)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 1, scope: !30, type: !23)
// CHECK:STDOUT: !35 = !DILocation(line: 7, column: 43, scope: !30)
// CHECK:STDOUT: !36 = !{!31}
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "H", linkageName: "_CH.D.Main", scope: null, file: !20, line: 8, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !43)
// CHECK:STDOUT: !38 = !DILocalVariable(arg: 1, scope: !37, type: !23)
// CHECK:STDOUT: !42 = !DILocation(line: 8, column: 38, scope: !37)
// CHECK:STDOUT: !43 = !{!38}
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "f", linkageName: "_Cf:thunk:B1.Cpp:D.Main", scope: null, file: !20, line: 7, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !48)
// CHECK:STDOUT: !45 = !DILocalVariable(arg: 1, scope: !44, type: !23)
// CHECK:STDOUT: !47 = !DILocation(line: 7, column: 3, scope: !44)
// CHECK:STDOUT: !48 = !{!45}
// CHECK:STDOUT: !49 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.D.Main", scope: null, file: !20, line: 5, type: !27, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !52)
// CHECK:STDOUT: !50 = !DILocalVariable(arg: 1, scope: !49, type: !23)
// CHECK:STDOUT: !51 = !DILocation(line: 5, column: 1, scope: !49)
// CHECK:STDOUT: !52 = !{!50}
// CHECK:STDOUT: !53 = distinct !DISubprogram(name: "f", linkageName: "_Cf:cpp_thunk.D.Main", scope: null, file: !20, line: 7, type: !29, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !57)
// CHECK:STDOUT: !54 = !DILocalVariable(arg: 1, scope: !53, type: !23)
// CHECK:STDOUT: !55 = !DILocalVariable(arg: 2, scope: !53, type: !22)
// CHECK:STDOUT: !56 = !DILocation(line: 7, column: 3, scope: !53)
// CHECK:STDOUT: !57 = !{!54, !55}
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "H", linkageName: "_CH:cpp_thunk.D.Main", scope: null, file: !20, line: 8, type: !29, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !62)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 1, scope: !58, type: !23)
// CHECK:STDOUT: !60 = !DILocalVariable(arg: 2, scope: !58, type: !22)
// CHECK:STDOUT: !61 = !DILocation(line: 8, column: 3, scope: !58)
// CHECK:STDOUT: !62 = !{!59, !60}
// CHECK:STDOUT: !63 = distinct !DISubprogram(name: "H", scope: null, file: !20, line: 8, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !67)
// CHECK:STDOUT: !64 = !DILocalVariable(arg: 1, scope: !63, type: !23)
// CHECK:STDOUT: !65 = !DILocation(line: 8, column: 3, scope: !63)
// CHECK:STDOUT: !67 = !{!64}
// CHECK:STDOUT: !68 = distinct !DISubprogram(name: "CallF", linkageName: "_CCallF.Main", scope: null, file: !20, line: 11, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !75)
// CHECK:STDOUT: !69 = !DILocalVariable(arg: 1, scope: !68, type: !23)
// CHECK:STDOUT: !73 = !DILocation(line: 12, column: 10, scope: !68)
// CHECK:STDOUT: !74 = !DILocation(line: 12, column: 3, scope: !68)
// CHECK:STDOUT: !75 = !{!69}
// CHECK:STDOUT: !76 = distinct !DISubprogram(name: "CallH", linkageName: "_CCallH.Main", scope: null, file: !20, line: 15, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !83)
// CHECK:STDOUT: !77 = !DILocalVariable(arg: 1, scope: !76, type: !23)
// CHECK:STDOUT: !81 = !DILocation(line: 16, column: 10, scope: !76)
// CHECK:STDOUT: !82 = !DILocation(line: 16, column: 3, scope: !76)
// CHECK:STDOUT: !83 = !{!77}
// CHECK:STDOUT: !84 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !85 = !{!"omnipotent char", !84, i64 0}
// CHECK:STDOUT: !86 = !{!"any pointer", !85, i64 0}
// CHECK:STDOUT: !87 = !{!"p1 _ZTS2B1", !86, i64 0}
// CHECK:STDOUT: !88 = !{!87, !87, i64 0}
// CHECK:STDOUT: !89 = !{!"p1 _ZTS2B2", !86, i64 0}
// CHECK:STDOUT: !90 = !{!89, !89, i64 0}
// CHECK:STDOUT: !91 = !{!"p1 _ZTSN6Carbon4Main1DE", !86, i64 0}
// CHECK:STDOUT: !92 = !{!91, !91, i64 0}
// CHECK:STDOUT: !97 = !{}
// CHECK:STDOUT: !98 = !{i64 8}
// CHECK:STDOUT: !99 = !{!"vtable pointer", !84, i64 0}
// CHECK:STDOUT: !100 = !{!99, !99, i64 0}
// CHECK:STDOUT: !101 = !{!"int", !85, i64 0}
// CHECK:STDOUT: !102 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !103 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !104 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !105 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !106 = !{!"__libc_errno", !101, i64 0}
// CHECK:STDOUT: !107 = !{!106, !101, i64 0}
// CHECK:STDOUT:
