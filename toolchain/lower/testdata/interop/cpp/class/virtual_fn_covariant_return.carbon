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
// CHECK:STDOUT: define i32 @_CH.D.Main(ptr %self) #1 !dbg !32 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 5, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CH:cpp_thunk.D.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #2 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %D.H.call = call i32 @_CH.D.Main(ptr %self), !dbg !42
// CHECK:STDOUT:   store i32 %D.H.call, ptr %_, align 4, !dbg !42
// CHECK:STDOUT:   ret void, !dbg !42
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallH.Main(ptr %d) #1 !dbg !44 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %D.H.call.vtable = load ptr, ptr %d, align 8, !dbg !49
// CHECK:STDOUT:   %D.H.call = getelementptr i8, ptr %D.H.call.vtable, i64 16, !dbg !49
// CHECK:STDOUT:   %D.H.call.memptr.virtualfn = load ptr, ptr %D.H.call, align 8, !dbg !49
// CHECK:STDOUT:   %D.H.call1 = call i32 %D.H.call.memptr.virtualfn(ptr %d), !dbg !49
// CHECK:STDOUT:   ret i32 %D.H.call1, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CCallF.Main(ptr %c) #1 !dbg !52 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %C.f.call.vtable = load ptr, ptr %c, align 8, !dbg !57
// CHECK:STDOUT:   %C.f.call = getelementptr i8, ptr %C.f.call.vtable, i64 8, !dbg !57
// CHECK:STDOUT:   %C.f.call.memptr.virtualfn = load ptr, ptr %C.f.call, align 8, !dbg !57
// CHECK:STDOUT:   %C.f.call1 = call ptr %C.f.call.memptr.virtualfn(ptr %c), !dbg !57
// CHECK:STDOUT:   ret ptr %C.f.call1, !dbg !58
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.D.Main"(ptr %self) #3 !dbg !60 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind uwtable
// CHECK:STDOUT: define available_externally noundef ptr @_ZTch0_h4_N1C1fEv(ptr noundef %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !68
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !70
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
// CHECK:STDOUT: attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #4 = { nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!75, !76, !77, !78, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!80}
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
// CHECK:STDOUT: !28 = !{null, !23, !22}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !30 = !{null, !23}
// CHECK:STDOUT: !31 = !DISubroutineType(types: !30)
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "H", linkageName: "_CH.D.Main", scope: null, file: !20, line: 8, type: !27, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !38)
// CHECK:STDOUT: !33 = !DILocalVariable(arg: 1, scope: !32, type: !23)
// CHECK:STDOUT: !37 = !DILocation(line: 8, column: 38, scope: !32)
// CHECK:STDOUT: !38 = !{!33}
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "H", linkageName: "_CH:cpp_thunk.D.Main", scope: null, file: !20, line: 8, type: !29, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !43)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !23)
// CHECK:STDOUT: !41 = !DILocalVariable(arg: 2, scope: !39, type: !22)
// CHECK:STDOUT: !42 = !DILocation(line: 8, column: 3, scope: !39)
// CHECK:STDOUT: !43 = !{!40, !41}
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "CallH", linkageName: "_CCallH.Main", scope: null, file: !20, line: 11, type: !27, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !51)
// CHECK:STDOUT: !45 = !DILocalVariable(arg: 1, scope: !44, type: !23)
// CHECK:STDOUT: !49 = !DILocation(line: 12, column: 10, scope: !44)
// CHECK:STDOUT: !50 = !DILocation(line: 12, column: 3, scope: !44)
// CHECK:STDOUT: !51 = !{!45}
// CHECK:STDOUT: !52 = distinct !DISubprogram(name: "CallF", linkageName: "_CCallF.Main", scope: null, file: !20, line: 15, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !59)
// CHECK:STDOUT: !53 = !DILocalVariable(arg: 1, scope: !52, type: !23)
// CHECK:STDOUT: !57 = !DILocation(line: 16, column: 10, scope: !52)
// CHECK:STDOUT: !58 = !DILocation(line: 16, column: 3, scope: !52)
// CHECK:STDOUT: !59 = !{!53}
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.D.Main", scope: null, file: !20, line: 6, type: !31, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !63)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !23)
// CHECK:STDOUT: !62 = !DILocation(line: 6, column: 1, scope: !60)
// CHECK:STDOUT: !63 = !{!61}
// CHECK:STDOUT: !64 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !65 = !{!"omnipotent char", !64, i64 0}
// CHECK:STDOUT: !66 = !{!"any pointer", !65, i64 0}
// CHECK:STDOUT: !67 = !{!"p1 _ZTS1C", !66, i64 0}
// CHECK:STDOUT: !68 = !{!67, !67, i64 0}
// CHECK:STDOUT: !69 = !{!"p1 _ZTSN6Carbon4Main1DE", !66, i64 0}
// CHECK:STDOUT: !70 = !{!69, !69, i64 0}
// CHECK:STDOUT: !74 = !{!"int", !65, i64 0}
// CHECK:STDOUT: !75 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !76 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !77 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !78 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !79 = !{!"__libc_errno", !74, i64 0}
// CHECK:STDOUT: !80 = !{!79, !74, i64 0}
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
// CHECK:STDOUT: define weak_odr ptr @"_Cf:thunk:C.Cpp:E.Main"(ptr %self) #1 !dbg !85 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %E.f.call = call ptr @_Cf.E.Main(ptr %self), !dbg !88
// CHECK:STDOUT:   ret ptr %E.f.call, !dbg !88
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_Cf:cpp_thunk.E.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 8 dereferenceable(8) %_) #2 !dbg !90 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %E.f.call = call ptr @_Cf.E.Main(ptr %self), !dbg !93
// CHECK:STDOUT:   store ptr %E.f.call, ptr %_, align 8, !dbg !93
// CHECK:STDOUT:   ret void, !dbg !93
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CCallF.Main(ptr %e) #3 !dbg !95 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_11.2.base = getelementptr inbounds nuw i8, ptr %e, i64 0, !dbg !100
// CHECK:STDOUT:   %C.f.call.vtable = load ptr, ptr %.loc12_11.2.base, align 8, !dbg !100
// CHECK:STDOUT:   %C.f.call = getelementptr i8, ptr %C.f.call.vtable, i64 8, !dbg !100
// CHECK:STDOUT:   %C.f.call.memptr.virtualfn = load ptr, ptr %C.f.call, align 8, !dbg !100
// CHECK:STDOUT:   %C.f.call1 = call ptr %C.f.call.memptr.virtualfn(ptr %.loc12_11.2.base), !dbg !100
// CHECK:STDOUT:   ret ptr %C.f.call1, !dbg !101
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.E.Main"(ptr %self) #1 !dbg !103 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !105
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind uwtable
// CHECK:STDOUT: define available_externally noundef ptr @_ZTch0_h4_N1C1fEv(ptr noundef %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !68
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !108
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !108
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!82}
// CHECK:STDOUT: !llvm.module.flags = !{!75, !76, !77, !78, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!80}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !24 = !{!23, !23}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !30 = !{null, !23}
// CHECK:STDOUT: !31 = !DISubroutineType(types: !30)
// CHECK:STDOUT: !64 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !65 = !{!"omnipotent char", !64, i64 0}
// CHECK:STDOUT: !66 = !{!"any pointer", !65, i64 0}
// CHECK:STDOUT: !67 = !{!"p1 _ZTS1C", !66, i64 0}
// CHECK:STDOUT: !68 = !{!67, !67, i64 0}
// CHECK:STDOUT: !74 = !{!"int", !65, i64 0}
// CHECK:STDOUT: !75 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !76 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !77 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !78 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !79 = !{!"__libc_errno", !74, i64 0}
// CHECK:STDOUT: !80 = !{!79, !74, i64 0}
// CHECK:STDOUT: !81 = !DIFile(filename: "override.carbon", directory: "")
// CHECK:STDOUT: !82 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !81, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !83 = !{null, !23, !23}
// CHECK:STDOUT: !84 = !DISubroutineType(types: !83)
// CHECK:STDOUT: !85 = distinct !DISubprogram(name: "f", linkageName: "_Cf:thunk:C.Cpp:E.Main", scope: null, file: !81, line: 8, type: !25, spFlags: DISPFlagDefinition, unit: !82, retainedNodes: !89)
// CHECK:STDOUT: !86 = !DILocalVariable(arg: 1, scope: !85, type: !23)
// CHECK:STDOUT: !88 = !DILocation(line: 8, column: 3, scope: !85)
// CHECK:STDOUT: !89 = !{!86}
// CHECK:STDOUT: !90 = distinct !DISubprogram(name: "f", linkageName: "_Cf:cpp_thunk.E.Main", scope: null, file: !81, line: 8, type: !84, spFlags: DISPFlagDefinition, unit: !82, retainedNodes: !94)
// CHECK:STDOUT: !91 = !DILocalVariable(arg: 1, scope: !90, type: !23)
// CHECK:STDOUT: !92 = !DILocalVariable(arg: 2, scope: !90, type: !23)
// CHECK:STDOUT: !93 = !DILocation(line: 8, column: 3, scope: !90)
// CHECK:STDOUT: !94 = !{!91, !92}
// CHECK:STDOUT: !95 = distinct !DISubprogram(name: "CallF", linkageName: "_CCallF.Main", scope: null, file: !81, line: 11, type: !25, spFlags: DISPFlagDefinition, unit: !82, retainedNodes: !102)
// CHECK:STDOUT: !96 = !DILocalVariable(arg: 1, scope: !95, type: !23)
// CHECK:STDOUT: !100 = !DILocation(line: 12, column: 10, scope: !95)
// CHECK:STDOUT: !101 = !DILocation(line: 12, column: 3, scope: !95)
// CHECK:STDOUT: !102 = !{!96}
// CHECK:STDOUT: !103 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.E.Main", scope: null, file: !81, line: 6, type: !31, spFlags: DISPFlagDefinition, unit: !82, retainedNodes: !106)
// CHECK:STDOUT: !104 = !DILocalVariable(arg: 1, scope: !103, type: !23)
// CHECK:STDOUT: !105 = !DILocation(line: 6, column: 1, scope: !103)
// CHECK:STDOUT: !106 = !{!104}
// CHECK:STDOUT: !107 = !{!"p1 _ZTSN6Carbon4Main1EE", !66, i64 0}
// CHECK:STDOUT: !108 = !{!107, !107, i64 0}
// CHECK:STDOUT:
