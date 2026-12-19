// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/virtual_fn_covariant_return_defined.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/virtual_fn_covariant_return_defined.carbon

// --- covariant.h

struct R1 { int a; };
struct R2 { int b; };
struct R : R1, R2 {};

struct B {
  virtual auto f() -> R2* _Nonnull;
};

// `R2` is at a non-zero offset in `R`, so `C::f` needs a return adjustment
// from `B::f`, and C++ gives it a second slot in `C`'s primary vtable.
struct C : B {
  auto f() -> R* _Nonnull override;
};

// --- new_virtual.carbon

library "[[@TEST_NAME]]";

import Cpp library "covariant.h";

base class D {
  extend base: Cpp.C;
  virtual fn H(unused self) -> i32 { return 5; }
}

fn CallH(d: D*) -> i32 {
  return d->H();
}

fn CallF(c: Cpp.C*) -> Cpp.R* {
  return c->f();
}

// --- override.carbon

library "[[@TEST_NAME]]";

import Cpp library "covariant.h";

class E {
  extend base: Cpp.C;
  override fn f(ref self) -> Cpp.R*;
}

fn CallF(e: E*) -> Cpp.R* {
  return e->f();
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'new_virtual.carbon'
// CHECK:STDOUT: source_filename = "new_virtual.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTVN6Carbon4Main1DE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTIN6Carbon4Main1DE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTSN6Carbon4Main1DE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV1C = available_externally constant { [4 x ptr] } { [4 x ptr] [ptr null, ptr @_ZTI1C, ptr @_ZTch0_h4_N1C1fEv, ptr @_ZN1C1fEv] }, align 8
// CHECK:STDOUT: @_ZTV1B = available_externally constant { [3 x ptr] } { [3 x ptr] [ptr null, ptr @_ZTI1B, ptr @_ZN1B1fEv] }, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main1DE = linkonce_odr dso_local constant { [5 x ptr] } { [5 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main1DE, ptr @_ZTch0_h4_N1C1fEv, ptr @_ZN1C1fEv, ptr @_ZNK6Carbon4Main1D1HEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTI1C = external constant ptr
// CHECK:STDOUT: @_ZTI1B = external constant ptr
// CHECK:STDOUT: @_ZTIN6Carbon4Main1DE = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTSN6Carbon4Main1DE, ptr @_ZTI1C }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv120__si_class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTSN6Carbon4Main1DE = linkonce_odr dso_local constant [17 x i8] c"N6Carbon4Main1DE\00", comdat, align 1
// CHECK:STDOUT:
// CHECK:STDOUT: declare noundef ptr @_ZN1C1fEv(ptr noundef nonnull align 8 dereferenceable(8)) unnamed_addr #0
// CHECK:STDOUT:
// CHECK:STDOUT: declare noundef ptr @_ZN1B1fEv(ptr noundef nonnull align 8 dereferenceable(8)) unnamed_addr #0
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CH.D.Main(ptr %self) #1 !dbg !30 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 5, !dbg !35
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.D.Main"(ptr %self) #2 !dbg !37 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0ee92c77788c7639(ptr %self), !dbg !39
// CHECK:STDOUT:   ret void, !dbg !39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.8d9e568ef6b73bda:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !41 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_14.1.base = getelementptr inbounds nuw { [8 x i8] }, ptr %self, i32 0, i32 0, !dbg !43
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4d2f117a5a2332f0(ptr %.loc6_14.1.base), !dbg !43
// CHECK:STDOUT:   ret void, !dbg !43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a50fd899f969e609:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !45 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_14.1.base = getelementptr inbounds nuw { [8 x i8] }, ptr %self, i32 0, i32 0, !dbg !47
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4d2f117a5a2332f0(ptr %.loc6_14.1.base), !dbg !47
// CHECK:STDOUT:   ret void, !dbg !47
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CH__carbon_thunk.D.Main(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !49 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %D.H.call = call i32 @_CH.D.Main(ptr %self), !dbg !52
// CHECK:STDOUT:   store i32 %D.H.call, ptr %_, align 4, !dbg !52
// CHECK:STDOUT:   ret void, !dbg !52
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallH.Main(ptr %d) #1 !dbg !54 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %D.H.call.vtable = load ptr, ptr %d, align 8, !dbg !59
// CHECK:STDOUT:   %D.H.call = getelementptr ptr, ptr %D.H.call.vtable, i32 2, !dbg !59
// CHECK:STDOUT:   %D.H.call.memptr.virtualfn = load ptr, ptr %D.H.call, align 8, !dbg !59
// CHECK:STDOUT:   %D.H.call1 = call i32 %D.H.call.memptr.virtualfn(ptr %d), !dbg !59
// CHECK:STDOUT:   ret i32 %D.H.call1, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CCallF.Main(ptr %c) #1 !dbg !62 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %C.f.call.vtable = load ptr, ptr %c, align 8, !dbg !67
// CHECK:STDOUT:   %C.f.call = getelementptr ptr, ptr %C.f.call.vtable, i32 1, !dbg !67
// CHECK:STDOUT:   %C.f.call.memptr.virtualfn = load ptr, ptr %C.f.call, align 8, !dbg !67
// CHECK:STDOUT:   %C.f.call1 = call ptr %C.f.call.memptr.virtualfn(ptr %c), !dbg !67
// CHECK:STDOUT:   ret ptr %C.f.call1, !dbg !68
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.0ee92c77788c7639(ptr %t) #1 !dbg !70 {
// CHECK:STDOUT:   call void @"_COp.a50fd899f969e609:core.SubobjectDestroy.Core"(ptr %t), !dbg !74
// CHECK:STDOUT:   ret void, !dbg !75
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4d2f117a5a2332f0(ptr %t) #1 !dbg !77 {
// CHECK:STDOUT:   ret void, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind uwtable
// CHECK:STDOUT: define available_externally noundef ptr @_ZTch0_h4_N1C1fEv(ptr noundef %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !88
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %call = call noundef ptr @_ZN1C1fEv(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   %0 = icmp eq ptr %call, null
// CHECK:STDOUT:   br i1 %0, label %adjust.null, label %adjust.notnull
// CHECK:STDOUT:
// CHECK:STDOUT: adjust.notnull:                                   ; preds = %entry
// CHECK:STDOUT:   %1 = getelementptr inbounds i8, ptr %call, i64 4
// CHECK:STDOUT:   br label %adjust.end
// CHECK:STDOUT:
// CHECK:STDOUT: adjust.null:                                      ; preds = %entry
// CHECK:STDOUT:   br label %adjust.end
// CHECK:STDOUT:
// CHECK:STDOUT: adjust.end:                                       ; preds = %adjust.null, %adjust.notnull
// CHECK:STDOUT:   %2 = phi ptr [ %1, %adjust.notnull ], [ null, %adjust.null ]
// CHECK:STDOUT:   ret ptr %2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main1D1HEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #5 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !90
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_CH__carbon_thunk.D.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZN1C1fEv, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.4d2f117a5a2332f0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZTch0_h4_N1C1fEv, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nounwind }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!19}
// CHECK:STDOUT: !llvm.module.flags = !{!95, !96, !97, !98, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!100}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !10 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !18 = !DIFile(filename: "new_virtual.carbon", directory: "")
// CHECK:STDOUT: !19 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !18, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !20 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !21 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !22 = !{!21, !21}
// CHECK:STDOUT: !23 = !DISubroutineType(types: !22)
// CHECK:STDOUT: !24 = !{!20, !21}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !26 = !{null, !21}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = !{null, !21, !20}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "H", linkageName: "_CH.D.Main", scope: null, file: !18, line: 8, type: !25, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !36)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 1, scope: !30, type: !21)
// CHECK:STDOUT: !35 = !DILocation(line: 8, column: 38, scope: !30)
// CHECK:STDOUT: !36 = !{!31}
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.D.Main", scope: null, file: !18, line: 6, type: !27, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !40)
// CHECK:STDOUT: !38 = !DILocalVariable(arg: 1, scope: !37, type: !21)
// CHECK:STDOUT: !39 = !DILocation(line: 6, column: 1, scope: !37)
// CHECK:STDOUT: !40 = !{!38}
// CHECK:STDOUT: !41 = distinct !DISubprogram(name: "Op", linkageName: "_COp.8d9e568ef6b73bda:core.SubobjectDestroy.Core", scope: null, file: !18, line: 6, type: !27, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !44)
// CHECK:STDOUT: !42 = !DILocalVariable(arg: 1, scope: !41, type: !21)
// CHECK:STDOUT: !43 = !DILocation(line: 6, column: 1, scope: !41)
// CHECK:STDOUT: !44 = !{!42}
// CHECK:STDOUT: !45 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a50fd899f969e609:core.SubobjectDestroy.Core", scope: null, file: !18, line: 6, type: !27, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !48)
// CHECK:STDOUT: !46 = !DILocalVariable(arg: 1, scope: !45, type: !21)
// CHECK:STDOUT: !47 = !DILocation(line: 6, column: 1, scope: !45)
// CHECK:STDOUT: !48 = !{!46}
// CHECK:STDOUT: !49 = distinct !DISubprogram(name: "H__carbon_thunk", linkageName: "_CH__carbon_thunk.D.Main", scope: null, file: !18, line: 8, type: !29, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !53)
// CHECK:STDOUT: !50 = !DILocalVariable(arg: 1, scope: !49, type: !21)
// CHECK:STDOUT: !51 = !DILocalVariable(arg: 2, scope: !49, type: !20)
// CHECK:STDOUT: !52 = !DILocation(line: 8, column: 3, scope: !49)
// CHECK:STDOUT: !53 = !{!50, !51}
// CHECK:STDOUT: !54 = distinct !DISubprogram(name: "CallH", linkageName: "_CCallH.Main", scope: null, file: !18, line: 11, type: !25, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !61)
// CHECK:STDOUT: !55 = !DILocalVariable(arg: 1, scope: !54, type: !21)
// CHECK:STDOUT: !59 = !DILocation(line: 12, column: 10, scope: !54)
// CHECK:STDOUT: !60 = !DILocation(line: 12, column: 3, scope: !54)
// CHECK:STDOUT: !61 = !{!55}
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "CallF", linkageName: "_CCallF.Main", scope: null, file: !18, line: 15, type: !23, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !69)
// CHECK:STDOUT: !63 = !DILocalVariable(arg: 1, scope: !62, type: !21)
// CHECK:STDOUT: !67 = !DILocation(line: 16, column: 10, scope: !62)
// CHECK:STDOUT: !68 = !DILocation(line: 16, column: 3, scope: !62)
// CHECK:STDOUT: !69 = !{!63}
// CHECK:STDOUT: !70 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.0ee92c77788c7639", scope: null, file: !10, line: 32, type: !27, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !76)
// CHECK:STDOUT: !71 = !DILocalVariable(arg: 1, scope: !70, type: !21)
// CHECK:STDOUT: !74 = !DILocation(line: 34, column: 5, scope: !70)
// CHECK:STDOUT: !75 = !DILocation(line: 32, column: 1, scope: !70)
// CHECK:STDOUT: !76 = !{!71}
// CHECK:STDOUT: !77 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4d2f117a5a2332f0", scope: null, file: !10, line: 32, type: !27, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !83)
// CHECK:STDOUT: !78 = !DILocalVariable(arg: 1, scope: !77, type: !21)
// CHECK:STDOUT: !82 = !DILocation(line: 32, column: 1, scope: !77)
// CHECK:STDOUT: !83 = !{!78}
// CHECK:STDOUT: !84 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !85 = !{!"omnipotent char", !84, i64 0}
// CHECK:STDOUT: !86 = !{!"any pointer", !85, i64 0}
// CHECK:STDOUT: !87 = !{!"p1 _ZTS1C", !86, i64 0}
// CHECK:STDOUT: !88 = !{!87, !87, i64 0}
// CHECK:STDOUT: !89 = !{!"p1 _ZTSN6Carbon4Main1DE", !86, i64 0}
// CHECK:STDOUT: !90 = !{!89, !89, i64 0}
// CHECK:STDOUT: !94 = !{!"int", !85, i64 0}
// CHECK:STDOUT: !95 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !96 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !97 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !98 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !99 = !{!"__libc_errno", !94, i64 0}
// CHECK:STDOUT: !100 = !{!99, !94, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'override.carbon'
// CHECK:STDOUT: source_filename = "override.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTVN6Carbon4Main1EE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTIN6Carbon4Main1EE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTSN6Carbon4Main1EE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV1C = available_externally constant { [4 x ptr] } { [4 x ptr] [ptr null, ptr @_ZTI1C, ptr @_ZTch0_h4_N1C1fEv, ptr @_ZN1C1fEv] }, align 8
// CHECK:STDOUT: @_ZTV1B = available_externally constant { [3 x ptr] } { [3 x ptr] [ptr null, ptr @_ZTI1B, ptr @_ZN1B1fEv] }, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main1EE = linkonce_odr dso_local constant { [4 x ptr] } { [4 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main1EE, ptr @_ZTch0_h4_N6Carbon4Main1E1fEv, ptr @_ZN6Carbon4Main1E1fEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTI1C = external constant ptr
// CHECK:STDOUT: @_ZTI1B = external constant ptr
// CHECK:STDOUT: @_ZTIN6Carbon4Main1EE = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTSN6Carbon4Main1EE, ptr @_ZTI1C }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv120__si_class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTSN6Carbon4Main1EE = linkonce_odr dso_local constant [17 x i8] c"N6Carbon4Main1EE\00", comdat, align 1
// CHECK:STDOUT:
// CHECK:STDOUT: declare noundef ptr @_ZN1C1fEv(ptr noundef nonnull align 8 dereferenceable(8)) unnamed_addr #0
// CHECK:STDOUT:
// CHECK:STDOUT: declare noundef ptr @_ZN1B1fEv(ptr noundef nonnull align 8 dereferenceable(8)) unnamed_addr #0
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @_Cf.E.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr ptr @"_Cf:thunk:C.Cpp:E.Main"(ptr %self) #1 !dbg !105 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %E.f.call = call ptr @_Cf.E.Main(ptr %self), !dbg !108
// CHECK:STDOUT:   ret ptr %E.f.call, !dbg !108
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.E.Main"(ptr %self) #1 !dbg !110 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c7ed9312657875b2(ptr %self), !dbg !112
// CHECK:STDOUT:   ret void, !dbg !112
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.8d9e568ef6b73bda:core.SubobjectDestroy.Core"(ptr %self) #2 !dbg !114 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_9.1.base = getelementptr inbounds nuw { [8 x i8] }, ptr %self, i32 0, i32 0, !dbg !116
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4d2f117a5a2332f0(ptr %.loc6_9.1.base), !dbg !116
// CHECK:STDOUT:   ret void, !dbg !116
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.8671465c40cc352f:core.SubobjectDestroy.Core"(ptr %self) #2 !dbg !118 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_9.1.base = getelementptr inbounds nuw { [8 x i8] }, ptr %self, i32 0, i32 0, !dbg !120
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4d2f117a5a2332f0(ptr %.loc6_9.1.base), !dbg !120
// CHECK:STDOUT:   ret void, !dbg !120
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_Cf__carbon_thunk.E.Main(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 8 dereferenceable(8) %_) #3 !dbg !122 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %E.f.call = call ptr @_Cf.E.Main(ptr %self), !dbg !125
// CHECK:STDOUT:   store ptr %E.f.call, ptr %_, align 8, !dbg !125
// CHECK:STDOUT:   ret void, !dbg !125
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CCallF.Main(ptr %e) #2 !dbg !127 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_11.2.base = getelementptr inbounds nuw { [8 x i8] }, ptr %e, i32 0, i32 0, !dbg !132
// CHECK:STDOUT:   %C.f.call.vtable = load ptr, ptr %.loc12_11.2.base, align 8, !dbg !132
// CHECK:STDOUT:   %C.f.call = getelementptr ptr, ptr %C.f.call.vtable, i32 1, !dbg !132
// CHECK:STDOUT:   %C.f.call.memptr.virtualfn = load ptr, ptr %C.f.call, align 8, !dbg !132
// CHECK:STDOUT:   %C.f.call1 = call ptr %C.f.call.memptr.virtualfn(ptr %.loc12_11.2.base), !dbg !132
// CHECK:STDOUT:   ret ptr %C.f.call1, !dbg !133
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.c7ed9312657875b2(ptr %t) #2 !dbg !135 {
// CHECK:STDOUT:   call void @"_COp.8671465c40cc352f:core.SubobjectDestroy.Core"(ptr %t), !dbg !139
// CHECK:STDOUT:   ret void, !dbg !140
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4d2f117a5a2332f0(ptr %t) #2 !dbg !142 {
// CHECK:STDOUT:   ret void, !dbg !147
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind uwtable
// CHECK:STDOUT: define available_externally noundef ptr @_ZTch0_h4_N1C1fEv(ptr noundef %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !88
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %call = call noundef ptr @_ZN1C1fEv(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   %0 = icmp eq ptr %call, null
// CHECK:STDOUT:   br i1 %0, label %adjust.null, label %adjust.notnull
// CHECK:STDOUT:
// CHECK:STDOUT: adjust.notnull:                                   ; preds = %entry
// CHECK:STDOUT:   %1 = getelementptr inbounds i8, ptr %call, i64 4
// CHECK:STDOUT:   br label %adjust.end
// CHECK:STDOUT:
// CHECK:STDOUT: adjust.null:                                      ; preds = %entry
// CHECK:STDOUT:   br label %adjust.end
// CHECK:STDOUT:
// CHECK:STDOUT: adjust.end:                                       ; preds = %adjust.null, %adjust.notnull
// CHECK:STDOUT:   %2 = phi ptr [ %1, %adjust.notnull ], [ null, %adjust.null ]
// CHECK:STDOUT:   ret ptr %2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind uwtable
// CHECK:STDOUT: define internal noundef ptr @_ZTch0_h4_N6Carbon4Main1E1fEv(ptr noundef %this) unnamed_addr #5 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !150
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %call = call noundef ptr @_ZN6Carbon4Main1E1fEv(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   %0 = icmp eq ptr %call, null
// CHECK:STDOUT:   br i1 %0, label %adjust.null, label %adjust.notnull
// CHECK:STDOUT:
// CHECK:STDOUT: adjust.notnull:                                   ; preds = %entry
// CHECK:STDOUT:   %1 = getelementptr inbounds i8, ptr %call, i64 4
// CHECK:STDOUT:   br label %adjust.end
// CHECK:STDOUT:
// CHECK:STDOUT: adjust.null:                                      ; preds = %entry
// CHECK:STDOUT:   br label %adjust.end
// CHECK:STDOUT:
// CHECK:STDOUT: adjust.end:                                       ; preds = %adjust.null, %adjust.notnull
// CHECK:STDOUT:   %2 = phi ptr [ %1, %adjust.notnull ], [ null, %adjust.null ]
// CHECK:STDOUT:   ret ptr %2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef ptr @_ZN6Carbon4Main1E1fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #6 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca ptr, align 8
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !150
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_Cf__carbon_thunk.E.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 8 dereferenceable(8) %retval)
// CHECK:STDOUT:   %0 = load ptr, ptr %retval, align 8
// CHECK:STDOUT:   ret ptr %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZN1C1fEv, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.4d2f117a5a2332f0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { alwaysinline nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!102}
// CHECK:STDOUT: !llvm.module.flags = !{!95, !96, !97, !98, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!100}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !10 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !21 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !22 = !{!21, !21}
// CHECK:STDOUT: !23 = !DISubroutineType(types: !22)
// CHECK:STDOUT: !26 = !{null, !21}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !84 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !85 = !{!"omnipotent char", !84, i64 0}
// CHECK:STDOUT: !86 = !{!"any pointer", !85, i64 0}
// CHECK:STDOUT: !87 = !{!"p1 _ZTS1C", !86, i64 0}
// CHECK:STDOUT: !88 = !{!87, !87, i64 0}
// CHECK:STDOUT: !94 = !{!"int", !85, i64 0}
// CHECK:STDOUT: !95 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !96 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !97 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !98 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !99 = !{!"__libc_errno", !94, i64 0}
// CHECK:STDOUT: !100 = !{!99, !94, i64 0}
// CHECK:STDOUT: !101 = !DIFile(filename: "override.carbon", directory: "")
// CHECK:STDOUT: !102 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !101, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !103 = !{null, !21, !21}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !105 = distinct !DISubprogram(name: "f", linkageName: "_Cf:thunk:C.Cpp:E.Main", scope: null, file: !101, line: 8, type: !23, spFlags: DISPFlagDefinition, unit: !102, retainedNodes: !109)
// CHECK:STDOUT: !106 = !DILocalVariable(arg: 1, scope: !105, type: !21)
// CHECK:STDOUT: !108 = !DILocation(line: 8, column: 3, scope: !105)
// CHECK:STDOUT: !109 = !{!106}
// CHECK:STDOUT: !110 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.E.Main", scope: null, file: !101, line: 6, type: !27, spFlags: DISPFlagDefinition, unit: !102, retainedNodes: !113)
// CHECK:STDOUT: !111 = !DILocalVariable(arg: 1, scope: !110, type: !21)
// CHECK:STDOUT: !112 = !DILocation(line: 6, column: 1, scope: !110)
// CHECK:STDOUT: !113 = !{!111}
// CHECK:STDOUT: !114 = distinct !DISubprogram(name: "Op", linkageName: "_COp.8d9e568ef6b73bda:core.SubobjectDestroy.Core", scope: null, file: !101, line: 6, type: !27, spFlags: DISPFlagDefinition, unit: !102, retainedNodes: !117)
// CHECK:STDOUT: !115 = !DILocalVariable(arg: 1, scope: !114, type: !21)
// CHECK:STDOUT: !116 = !DILocation(line: 6, column: 1, scope: !114)
// CHECK:STDOUT: !117 = !{!115}
// CHECK:STDOUT: !118 = distinct !DISubprogram(name: "Op", linkageName: "_COp.8671465c40cc352f:core.SubobjectDestroy.Core", scope: null, file: !101, line: 6, type: !27, spFlags: DISPFlagDefinition, unit: !102, retainedNodes: !121)
// CHECK:STDOUT: !119 = !DILocalVariable(arg: 1, scope: !118, type: !21)
// CHECK:STDOUT: !120 = !DILocation(line: 6, column: 1, scope: !118)
// CHECK:STDOUT: !121 = !{!119}
// CHECK:STDOUT: !122 = distinct !DISubprogram(name: "f__carbon_thunk", linkageName: "_Cf__carbon_thunk.E.Main", scope: null, file: !101, line: 8, type: !104, spFlags: DISPFlagDefinition, unit: !102, retainedNodes: !126)
// CHECK:STDOUT: !123 = !DILocalVariable(arg: 1, scope: !122, type: !21)
// CHECK:STDOUT: !124 = !DILocalVariable(arg: 2, scope: !122, type: !21)
// CHECK:STDOUT: !125 = !DILocation(line: 8, column: 3, scope: !122)
// CHECK:STDOUT: !126 = !{!123, !124}
// CHECK:STDOUT: !127 = distinct !DISubprogram(name: "CallF", linkageName: "_CCallF.Main", scope: null, file: !101, line: 11, type: !23, spFlags: DISPFlagDefinition, unit: !102, retainedNodes: !134)
// CHECK:STDOUT: !128 = !DILocalVariable(arg: 1, scope: !127, type: !21)
// CHECK:STDOUT: !132 = !DILocation(line: 12, column: 10, scope: !127)
// CHECK:STDOUT: !133 = !DILocation(line: 12, column: 3, scope: !127)
// CHECK:STDOUT: !134 = !{!128}
// CHECK:STDOUT: !135 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.c7ed9312657875b2", scope: null, file: !10, line: 32, type: !27, spFlags: DISPFlagDefinition, unit: !102, retainedNodes: !141)
// CHECK:STDOUT: !136 = !DILocalVariable(arg: 1, scope: !135, type: !21)
// CHECK:STDOUT: !139 = !DILocation(line: 34, column: 5, scope: !135)
// CHECK:STDOUT: !140 = !DILocation(line: 32, column: 1, scope: !135)
// CHECK:STDOUT: !141 = !{!136}
// CHECK:STDOUT: !142 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4d2f117a5a2332f0", scope: null, file: !10, line: 32, type: !27, spFlags: DISPFlagDefinition, unit: !102, retainedNodes: !148)
// CHECK:STDOUT: !143 = !DILocalVariable(arg: 1, scope: !142, type: !21)
// CHECK:STDOUT: !147 = !DILocation(line: 32, column: 1, scope: !142)
// CHECK:STDOUT: !148 = !{!143}
// CHECK:STDOUT: !149 = !{!"p1 _ZTSN6Carbon4Main1EE", !86, i64 0}
// CHECK:STDOUT: !150 = !{!149, !149, i64 0}
// CHECK:STDOUT:
