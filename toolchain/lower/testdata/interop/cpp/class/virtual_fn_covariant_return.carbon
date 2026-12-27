// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/virtual_fn_covariant_return.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/virtual_fn_covariant_return.carbon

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
// CHECK:STDOUT: @_ZTVN6Carbon4Main1DE = linkonce_odr dso_local constant { [6 x ptr] } { [6 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main1DE, ptr @_ZTch0_h4_N1C1fEv, ptr @_ZN1C1fEv, ptr @_ZNK6Carbon4Main1D1HEv, ptr @"_CH.D.Main:carbon_entry"] }, comdat, align 8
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
// CHECK:STDOUT: define i32 @_CH.D.Main(ptr %self) #1 !dbg !32 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 5, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.D.Main"(ptr %self) #2 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !41
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CH:cpp_thunk.D.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !43 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %D.H.call = call i32 @_CH.D.Main(ptr %self), !dbg !46
// CHECK:STDOUT:   store i32 %D.H.call, ptr %_, align 4, !dbg !46
// CHECK:STDOUT:   ret void, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main1D1HEv.carbon_thunk.r(ptr noundef nonnull align 8 dereferenceable(8) %this) #4 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !75
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !75, !nonnull !79, !align !80
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !82
// CHECK:STDOUT:   %vfn = getelementptr inbounds i8, ptr %vtable, i64 16
// CHECK:STDOUT:   %1 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   %call = call noundef i32 %1(ptr noundef nonnull align 8 dereferenceable(8) %0)
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CH.D.Main:carbon_entry"(ptr %self) #1 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %H__carbon_thunk.call = call i32 @_ZNK6Carbon4Main1D1HEv.carbon_thunk.r(ptr %self), !dbg !50
// CHECK:STDOUT:   ret i32 %H__carbon_thunk.call, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallH.Main(ptr %d) #1 !dbg !53 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %D.H.call.vtable = load ptr, ptr %d, align 8, !dbg !58
// CHECK:STDOUT:   %D.H.call = getelementptr i8, ptr %D.H.call.vtable, i64 24, !dbg !58
// CHECK:STDOUT:   %D.H.call.memptr.virtualfn = load ptr, ptr %D.H.call, align 8, !dbg !58
// CHECK:STDOUT:   %D.H.call1 = call i32 %D.H.call.memptr.virtualfn(ptr %d), !dbg !58
// CHECK:STDOUT:   ret i32 %D.H.call1, !dbg !59
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CCallF.Main(ptr %c) #1 !dbg !61 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %C.f.call.vtable = load ptr, ptr %c, align 8, !dbg !66
// CHECK:STDOUT:   %C.f.call = getelementptr i8, ptr %C.f.call.vtable, i64 8, !dbg !66
// CHECK:STDOUT:   %C.f.call.memptr.virtualfn = load ptr, ptr %C.f.call, align 8, !dbg !66
// CHECK:STDOUT:   %C.f.call1 = call ptr %C.f.call.memptr.virtualfn(ptr %c), !dbg !66
// CHECK:STDOUT:   ret ptr %C.f.call1, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind uwtable
// CHECK:STDOUT: define available_externally noundef ptr @_ZTch0_h4_N1C1fEv(ptr noundef %this) unnamed_addr #5 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !73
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
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main1D1HEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !75
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CH:cpp_thunk.D.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZN1C1fEv, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZTch0_h4_N1C1fEv, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nounwind }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!84, !85, !86, !87, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!89}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "new_virtual.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !24 = !{!23, !23}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !26 = !{!22, !23}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = !{null, !23}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !30 = !{null, !23, !22}
// CHECK:STDOUT: !31 = !DISubroutineType(types: !30)
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "H", linkageName: "_CH.D.Main", scope: null, file: !20, line: 8, type: !27, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !38)
// CHECK:STDOUT: !33 = !DILocalVariable(arg: 1, scope: !32, type: !23)
// CHECK:STDOUT: !37 = !DILocation(line: 8, column: 38, scope: !32)
// CHECK:STDOUT: !38 = !{!33}
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.D.Main", scope: null, file: !20, line: 6, type: !29, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !42)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !23)
// CHECK:STDOUT: !41 = !DILocation(line: 6, column: 1, scope: !39)
// CHECK:STDOUT: !42 = !{!40}
// CHECK:STDOUT: !43 = distinct !DISubprogram(name: "H", linkageName: "_CH:cpp_thunk.D.Main", scope: null, file: !20, line: 8, type: !31, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !47)
// CHECK:STDOUT: !44 = !DILocalVariable(arg: 1, scope: !43, type: !23)
// CHECK:STDOUT: !45 = !DILocalVariable(arg: 2, scope: !43, type: !22)
// CHECK:STDOUT: !46 = !DILocation(line: 8, column: 3, scope: !43)
// CHECK:STDOUT: !47 = !{!44, !45}
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "H", scope: null, file: !20, line: 8, type: !27, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !52)
// CHECK:STDOUT: !49 = !DILocalVariable(arg: 1, scope: !48, type: !23)
// CHECK:STDOUT: !50 = !DILocation(line: 8, column: 3, scope: !48)
// CHECK:STDOUT: !52 = !{!49}
// CHECK:STDOUT: !53 = distinct !DISubprogram(name: "CallH", linkageName: "_CCallH.Main", scope: null, file: !20, line: 11, type: !27, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !60)
// CHECK:STDOUT: !54 = !DILocalVariable(arg: 1, scope: !53, type: !23)
// CHECK:STDOUT: !58 = !DILocation(line: 12, column: 10, scope: !53)
// CHECK:STDOUT: !59 = !DILocation(line: 12, column: 3, scope: !53)
// CHECK:STDOUT: !60 = !{!54}
// CHECK:STDOUT: !61 = distinct !DISubprogram(name: "CallF", linkageName: "_CCallF.Main", scope: null, file: !20, line: 15, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !68)
// CHECK:STDOUT: !62 = !DILocalVariable(arg: 1, scope: !61, type: !23)
// CHECK:STDOUT: !66 = !DILocation(line: 16, column: 10, scope: !61)
// CHECK:STDOUT: !67 = !DILocation(line: 16, column: 3, scope: !61)
// CHECK:STDOUT: !68 = !{!62}
// CHECK:STDOUT: !69 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !70 = !{!"omnipotent char", !69, i64 0}
// CHECK:STDOUT: !71 = !{!"any pointer", !70, i64 0}
// CHECK:STDOUT: !72 = !{!"p1 _ZTS1C", !71, i64 0}
// CHECK:STDOUT: !73 = !{!72, !72, i64 0}
// CHECK:STDOUT: !74 = !{!"p1 _ZTSN6Carbon4Main1DE", !71, i64 0}
// CHECK:STDOUT: !75 = !{!74, !74, i64 0}
// CHECK:STDOUT: !79 = !{}
// CHECK:STDOUT: !80 = !{i64 8}
// CHECK:STDOUT: !81 = !{!"vtable pointer", !69, i64 0}
// CHECK:STDOUT: !82 = !{!81, !81, i64 0}
// CHECK:STDOUT: !83 = !{!"int", !70, i64 0}
// CHECK:STDOUT: !84 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !85 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !86 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !87 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !88 = !{!"__libc_errno", !83, i64 0}
// CHECK:STDOUT: !89 = !{!88, !83, i64 0}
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
// CHECK:STDOUT: define weak_odr ptr @"_Cf:thunk:C.Cpp:E.Main"(ptr %self) #1 !dbg !94 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %E.f.call = call ptr @_Cf.E.Main(ptr %self), !dbg !97
// CHECK:STDOUT:   ret ptr %E.f.call, !dbg !97
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.E.Main"(ptr %self) #1 !dbg !99 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !101
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_Cf:cpp_thunk.E.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 8 dereferenceable(8) %_) #2 !dbg !103 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %E.f.call = call ptr @_Cf.E.Main(ptr %self), !dbg !106
// CHECK:STDOUT:   store ptr %E.f.call, ptr %_, align 8, !dbg !106
// CHECK:STDOUT:   ret void, !dbg !106
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CCallF.Main(ptr %e) #3 !dbg !108 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_11.2.base = getelementptr inbounds nuw i8, ptr %e, i64 0, !dbg !113
// CHECK:STDOUT:   %C.f.call.vtable = load ptr, ptr %.loc12_11.2.base, align 8, !dbg !113
// CHECK:STDOUT:   %C.f.call = getelementptr i8, ptr %C.f.call.vtable, i64 8, !dbg !113
// CHECK:STDOUT:   %C.f.call.memptr.virtualfn = load ptr, ptr %C.f.call, align 8, !dbg !113
// CHECK:STDOUT:   %C.f.call1 = call ptr %C.f.call.memptr.virtualfn(ptr %.loc12_11.2.base), !dbg !113
// CHECK:STDOUT:   ret ptr %C.f.call1, !dbg !114
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind uwtable
// CHECK:STDOUT: define available_externally noundef ptr @_ZTch0_h4_N1C1fEv(ptr noundef %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !73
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !117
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !117
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_Cf:cpp_thunk.E.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 8 dereferenceable(8) %retval)
// CHECK:STDOUT:   %0 = load ptr, ptr %retval, align 8
// CHECK:STDOUT:   ret ptr %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZN1C1fEv, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { nounwind }
// CHECK:STDOUT: attributes #4 = { nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { alwaysinline nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!91}
// CHECK:STDOUT: !llvm.module.flags = !{!84, !85, !86, !87, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!89}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !24 = !{!23, !23}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !28 = !{null, !23}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !69 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !70 = !{!"omnipotent char", !69, i64 0}
// CHECK:STDOUT: !71 = !{!"any pointer", !70, i64 0}
// CHECK:STDOUT: !72 = !{!"p1 _ZTS1C", !71, i64 0}
// CHECK:STDOUT: !73 = !{!72, !72, i64 0}
// CHECK:STDOUT: !83 = !{!"int", !70, i64 0}
// CHECK:STDOUT: !84 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !85 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !86 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !87 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !88 = !{!"__libc_errno", !83, i64 0}
// CHECK:STDOUT: !89 = !{!88, !83, i64 0}
// CHECK:STDOUT: !90 = !DIFile(filename: "override.carbon", directory: "")
// CHECK:STDOUT: !91 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !90, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !92 = !{null, !23, !23}
// CHECK:STDOUT: !93 = !DISubroutineType(types: !92)
// CHECK:STDOUT: !94 = distinct !DISubprogram(name: "f", linkageName: "_Cf:thunk:C.Cpp:E.Main", scope: null, file: !90, line: 8, type: !25, spFlags: DISPFlagDefinition, unit: !91, retainedNodes: !98)
// CHECK:STDOUT: !95 = !DILocalVariable(arg: 1, scope: !94, type: !23)
// CHECK:STDOUT: !97 = !DILocation(line: 8, column: 3, scope: !94)
// CHECK:STDOUT: !98 = !{!95}
// CHECK:STDOUT: !99 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.E.Main", scope: null, file: !90, line: 6, type: !29, spFlags: DISPFlagDefinition, unit: !91, retainedNodes: !102)
// CHECK:STDOUT: !100 = !DILocalVariable(arg: 1, scope: !99, type: !23)
// CHECK:STDOUT: !101 = !DILocation(line: 6, column: 1, scope: !99)
// CHECK:STDOUT: !102 = !{!100}
// CHECK:STDOUT: !103 = distinct !DISubprogram(name: "f", linkageName: "_Cf:cpp_thunk.E.Main", scope: null, file: !90, line: 8, type: !93, spFlags: DISPFlagDefinition, unit: !91, retainedNodes: !107)
// CHECK:STDOUT: !104 = !DILocalVariable(arg: 1, scope: !103, type: !23)
// CHECK:STDOUT: !105 = !DILocalVariable(arg: 2, scope: !103, type: !23)
// CHECK:STDOUT: !106 = !DILocation(line: 8, column: 3, scope: !103)
// CHECK:STDOUT: !107 = !{!104, !105}
// CHECK:STDOUT: !108 = distinct !DISubprogram(name: "CallF", linkageName: "_CCallF.Main", scope: null, file: !90, line: 11, type: !25, spFlags: DISPFlagDefinition, unit: !91, retainedNodes: !115)
// CHECK:STDOUT: !109 = !DILocalVariable(arg: 1, scope: !108, type: !23)
// CHECK:STDOUT: !113 = !DILocation(line: 12, column: 10, scope: !108)
// CHECK:STDOUT: !114 = !DILocation(line: 12, column: 3, scope: !108)
// CHECK:STDOUT: !115 = !{!109}
// CHECK:STDOUT: !116 = !{!"p1 _ZTSN6Carbon4Main1EE", !71, i64 0}
// CHECK:STDOUT: !117 = !{!116, !116, i64 0}
// CHECK:STDOUT:
