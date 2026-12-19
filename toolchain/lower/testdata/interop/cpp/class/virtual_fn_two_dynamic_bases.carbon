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
// CHECK:STDOUT: @_ZTVN6Carbon4Main1DE = linkonce_odr dso_local constant { [4 x ptr], [3 x ptr] } { [4 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main1DE, ptr @_ZN6Carbon4Main1D1fEv, ptr @_ZNK6Carbon4Main1D1HEv], [3 x ptr] [ptr inttoptr (i64 -8 to ptr), ptr @_ZTIN6Carbon4Main1DE, ptr @_ZN2B21gEv] }, comdat, align 8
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !103
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN2B21gEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !105
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_Cf.D.Main(ptr %self) #1 !dbg !28 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 3, !dbg !33
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CH.D.Main(ptr %self) #1 !dbg !35 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 5, !dbg !40
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr i32 @"_Cf:thunk:B1.Cpp:D.Main"(ptr %self) #2 !dbg !42 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %D.f.call = call i32 @_Cf.D.Main(ptr %self), !dbg !45
// CHECK:STDOUT:   ret i32 %D.f.call, !dbg !45
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.D.Main"(ptr %self) #2 !dbg !47 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0ee92c77788c7639(ptr %self), !dbg !49
// CHECK:STDOUT:   ret void, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.8d9e568ef6b73bda:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !51 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_14.1.base = getelementptr inbounds nuw { [16 x i8] }, ptr %self, i32 0, i32 0, !dbg !53
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4d2f117a5a2332f0(ptr %.loc5_14.1.base), !dbg !53
// CHECK:STDOUT:   ret void, !dbg !53
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a50fd899f969e609:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !55 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_14.1.base = getelementptr inbounds nuw { [16 x i8] }, ptr %self, i32 0, i32 0, !dbg !57
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4d2f117a5a2332f0(ptr %.loc5_14.1.base), !dbg !57
// CHECK:STDOUT:   ret void, !dbg !57
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_Cf__carbon_thunk.D.Main(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !59 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %D.f.call = call i32 @_Cf.D.Main(ptr %self), !dbg !62
// CHECK:STDOUT:   store i32 %D.f.call, ptr %_, align 4, !dbg !62
// CHECK:STDOUT:   ret void, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CH__carbon_thunk.D.Main(ptr noundef nonnull align 8 dereferenceable(16) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !64 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %D.H.call = call i32 @_CH.D.Main(ptr %self), !dbg !67
// CHECK:STDOUT:   store i32 %D.H.call, ptr %_, align 4, !dbg !67
// CHECK:STDOUT:   ret void, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallF.Main(ptr %d) #1 !dbg !69 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_11.2.base = getelementptr inbounds nuw { [16 x i8] }, ptr %d, i32 0, i32 0, !dbg !74
// CHECK:STDOUT:   %.loc12_11.3.base = getelementptr inbounds nuw [16 x i8], ptr %.loc12_11.2.base, i32 0, i32 0, !dbg !74
// CHECK:STDOUT:   %B1.f.call.vtable = load ptr, ptr %.loc12_11.3.base, align 8, !dbg !74
// CHECK:STDOUT:   %B1.f.call = getelementptr ptr, ptr %B1.f.call.vtable, i32 0, !dbg !74
// CHECK:STDOUT:   %B1.f.call.memptr.virtualfn = load ptr, ptr %B1.f.call, align 8, !dbg !74
// CHECK:STDOUT:   %B1.f.call1 = call i32 %B1.f.call.memptr.virtualfn(ptr %.loc12_11.3.base), !dbg !74
// CHECK:STDOUT:   ret i32 %B1.f.call1, !dbg !75
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallH.Main(ptr %d) #1 !dbg !77 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %D.H.call.vtable = load ptr, ptr %d, align 8, !dbg !82
// CHECK:STDOUT:   %D.H.call = getelementptr ptr, ptr %D.H.call.vtable, i32 1, !dbg !82
// CHECK:STDOUT:   %D.H.call.memptr.virtualfn = load ptr, ptr %D.H.call, align 8, !dbg !82
// CHECK:STDOUT:   %D.H.call1 = call i32 %D.H.call.memptr.virtualfn(ptr %d), !dbg !82
// CHECK:STDOUT:   ret i32 %D.H.call1, !dbg !83
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.0ee92c77788c7639(ptr %t) #1 !dbg !85 {
// CHECK:STDOUT:   call void @"_COp.a50fd899f969e609:core.SubobjectDestroy.Core"(ptr %t), !dbg !89
// CHECK:STDOUT:   ret void, !dbg !90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4d2f117a5a2332f0(ptr %t) #1 !dbg !92 {
// CHECK:STDOUT:   ret void, !dbg !97
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZN6Carbon4Main1D1fEv(ptr noundef nonnull align 8 dereferenceable(16) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !107
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_Cf__carbon_thunk.D.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main1D1HEv(ptr noundef nonnull align 8 dereferenceable(16) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !107
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_CH__carbon_thunk.D.Main(ptr noundef nonnull align 8 dereferenceable(16) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZTI1C, { 0, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @_ZTIN6Carbon4Main1DE, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZN2B11fEv, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZN2B21gEv, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.4d2f117a5a2332f0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nounwind }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!19}
// CHECK:STDOUT: !llvm.module.flags = !{!113, !114, !115, !116, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!118}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !10 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !18 = !DIFile(filename: "override_primary.carbon", directory: "")
// CHECK:STDOUT: !19 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !18, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !20 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !21 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !22 = !{!20, !21}
// CHECK:STDOUT: !23 = !DISubroutineType(types: !22)
// CHECK:STDOUT: !24 = !{null, !21}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !26 = !{null, !21, !20}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = distinct !DISubprogram(name: "f", linkageName: "_Cf.D.Main", scope: null, file: !18, line: 7, type: !23, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !34)
// CHECK:STDOUT: !29 = !DILocalVariable(arg: 1, scope: !28, type: !21)
// CHECK:STDOUT: !33 = !DILocation(line: 7, column: 43, scope: !28)
// CHECK:STDOUT: !34 = !{!29}
// CHECK:STDOUT: !35 = distinct !DISubprogram(name: "H", linkageName: "_CH.D.Main", scope: null, file: !18, line: 8, type: !23, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !41)
// CHECK:STDOUT: !36 = !DILocalVariable(arg: 1, scope: !35, type: !21)
// CHECK:STDOUT: !40 = !DILocation(line: 8, column: 38, scope: !35)
// CHECK:STDOUT: !41 = !{!36}
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "f", linkageName: "_Cf:thunk:B1.Cpp:D.Main", scope: null, file: !18, line: 7, type: !23, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !46)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 1, scope: !42, type: !21)
// CHECK:STDOUT: !45 = !DILocation(line: 7, column: 3, scope: !42)
// CHECK:STDOUT: !46 = !{!43}
// CHECK:STDOUT: !47 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.D.Main", scope: null, file: !18, line: 5, type: !25, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !50)
// CHECK:STDOUT: !48 = !DILocalVariable(arg: 1, scope: !47, type: !21)
// CHECK:STDOUT: !49 = !DILocation(line: 5, column: 1, scope: !47)
// CHECK:STDOUT: !50 = !{!48}
// CHECK:STDOUT: !51 = distinct !DISubprogram(name: "Op", linkageName: "_COp.8d9e568ef6b73bda:core.SubobjectDestroy.Core", scope: null, file: !18, line: 5, type: !25, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !54)
// CHECK:STDOUT: !52 = !DILocalVariable(arg: 1, scope: !51, type: !21)
// CHECK:STDOUT: !53 = !DILocation(line: 5, column: 1, scope: !51)
// CHECK:STDOUT: !54 = !{!52}
// CHECK:STDOUT: !55 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a50fd899f969e609:core.SubobjectDestroy.Core", scope: null, file: !18, line: 5, type: !25, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !58)
// CHECK:STDOUT: !56 = !DILocalVariable(arg: 1, scope: !55, type: !21)
// CHECK:STDOUT: !57 = !DILocation(line: 5, column: 1, scope: !55)
// CHECK:STDOUT: !58 = !{!56}
// CHECK:STDOUT: !59 = distinct !DISubprogram(name: "f__carbon_thunk", linkageName: "_Cf__carbon_thunk.D.Main", scope: null, file: !18, line: 7, type: !27, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !63)
// CHECK:STDOUT: !60 = !DILocalVariable(arg: 1, scope: !59, type: !21)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 2, scope: !59, type: !20)
// CHECK:STDOUT: !62 = !DILocation(line: 7, column: 3, scope: !59)
// CHECK:STDOUT: !63 = !{!60, !61}
// CHECK:STDOUT: !64 = distinct !DISubprogram(name: "H__carbon_thunk", linkageName: "_CH__carbon_thunk.D.Main", scope: null, file: !18, line: 8, type: !27, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !68)
// CHECK:STDOUT: !65 = !DILocalVariable(arg: 1, scope: !64, type: !21)
// CHECK:STDOUT: !66 = !DILocalVariable(arg: 2, scope: !64, type: !20)
// CHECK:STDOUT: !67 = !DILocation(line: 8, column: 3, scope: !64)
// CHECK:STDOUT: !68 = !{!65, !66}
// CHECK:STDOUT: !69 = distinct !DISubprogram(name: "CallF", linkageName: "_CCallF.Main", scope: null, file: !18, line: 11, type: !23, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !76)
// CHECK:STDOUT: !70 = !DILocalVariable(arg: 1, scope: !69, type: !21)
// CHECK:STDOUT: !74 = !DILocation(line: 12, column: 10, scope: !69)
// CHECK:STDOUT: !75 = !DILocation(line: 12, column: 3, scope: !69)
// CHECK:STDOUT: !76 = !{!70}
// CHECK:STDOUT: !77 = distinct !DISubprogram(name: "CallH", linkageName: "_CCallH.Main", scope: null, file: !18, line: 15, type: !23, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !84)
// CHECK:STDOUT: !78 = !DILocalVariable(arg: 1, scope: !77, type: !21)
// CHECK:STDOUT: !82 = !DILocation(line: 16, column: 10, scope: !77)
// CHECK:STDOUT: !83 = !DILocation(line: 16, column: 3, scope: !77)
// CHECK:STDOUT: !84 = !{!78}
// CHECK:STDOUT: !85 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.0ee92c77788c7639", scope: null, file: !10, line: 32, type: !25, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !91)
// CHECK:STDOUT: !86 = !DILocalVariable(arg: 1, scope: !85, type: !21)
// CHECK:STDOUT: !89 = !DILocation(line: 34, column: 5, scope: !85)
// CHECK:STDOUT: !90 = !DILocation(line: 32, column: 1, scope: !85)
// CHECK:STDOUT: !91 = !{!86}
// CHECK:STDOUT: !92 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4d2f117a5a2332f0", scope: null, file: !10, line: 32, type: !25, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !98)
// CHECK:STDOUT: !93 = !DILocalVariable(arg: 1, scope: !92, type: !21)
// CHECK:STDOUT: !97 = !DILocation(line: 32, column: 1, scope: !92)
// CHECK:STDOUT: !98 = !{!93}
// CHECK:STDOUT: !99 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !100 = !{!"omnipotent char", !99, i64 0}
// CHECK:STDOUT: !101 = !{!"any pointer", !100, i64 0}
// CHECK:STDOUT: !102 = !{!"p1 _ZTS2B1", !101, i64 0}
// CHECK:STDOUT: !103 = !{!102, !102, i64 0}
// CHECK:STDOUT: !104 = !{!"p1 _ZTS2B2", !101, i64 0}
// CHECK:STDOUT: !105 = !{!104, !104, i64 0}
// CHECK:STDOUT: !106 = !{!"p1 _ZTSN6Carbon4Main1DE", !101, i64 0}
// CHECK:STDOUT: !107 = !{!106, !106, i64 0}
// CHECK:STDOUT: !112 = !{!"int", !100, i64 0}
// CHECK:STDOUT: !113 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !114 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !115 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !116 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !117 = !{!"__libc_errno", !112, i64 0}
// CHECK:STDOUT: !118 = !{!117, !112, i64 0}
// CHECK:STDOUT:
