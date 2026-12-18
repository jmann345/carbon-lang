// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/override_again_over_carbon_class.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/override_again_over_carbon_class.carbon

// --- hierarchy.h
#ifndef HIERARCHY_H
#define HIERARCHY_H
struct E {
  int e;
};
struct X {
  virtual void f() {}
};
struct Y : E, X {
  void CallF() {
    X& x = *this;
    x.f();
  }
};
#endif

// --- one_file.carbon
library "one_file";
import Cpp library "hierarchy.h";

base class Z {
  extend base: Cpp.Y;
  override fn f(unused self) {}
}

class D {
  extend base: Z;
  override fn f(unused self) {}
}

fn Call(d: D*) {
  d->CallF();
}

// `Z`'s override of `f` is hidden in Carbon, so its C++ method is private. A
// C++ call through a `Z` goes through `X`, and is a virtual call.
inline Cpp '''
void CallThroughZ(Carbon::Z& z) {
  X& x = z;
  x.f();
}
''';

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'one_file.carbon'
// CHECK:STDOUT: source_filename = "one_file.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN1X1fEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN1Y5CallFEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV1Y = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV1X = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTVN6Carbon4Main1ZE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTVN6Carbon4Main1DE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI1Y = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS1Y = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI1E = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS1E = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI1X = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS1X = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTIN6Carbon4Main1ZE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTSN6Carbon4Main1ZE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTIN6Carbon4Main1DE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTSN6Carbon4Main1DE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV1Y = linkonce_odr dso_local constant { [3 x ptr] } { [3 x ptr] [ptr null, ptr @_ZTI1Y, ptr @_ZN1X1fEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTV1X = linkonce_odr dso_local constant { [3 x ptr] } { [3 x ptr] [ptr null, ptr @_ZTI1X, ptr @_ZN1X1fEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main1ZE = linkonce_odr dso_local constant { [3 x ptr] } { [3 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main1ZE, ptr @_ZN6Carbon4Main1Z1fEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main1DE = linkonce_odr dso_local constant { [3 x ptr] } { [3 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main1DE, ptr @_ZN6Carbon4Main1D1fEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTI1Y = linkonce_odr dso_local constant { ptr, ptr, i32, i32, ptr, i64, ptr, i64 } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv121__vmi_class_type_infoE, i64 16), ptr @_ZTS1Y, i32 0, i32 2, ptr @_ZTI1E, i64 2050, ptr @_ZTI1X, i64 2 }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv121__vmi_class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS1Y = linkonce_odr dso_local constant [3 x i8] c"1Y\00", comdat, align 1
// CHECK:STDOUT: @_ZTI1E = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS1E }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv117__class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS1E = linkonce_odr dso_local constant [3 x i8] c"1E\00", comdat, align 1
// CHECK:STDOUT: @_ZTI1X = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS1X }, comdat, align 8
// CHECK:STDOUT: @_ZTS1X = linkonce_odr dso_local constant [3 x i8] c"1X\00", comdat, align 1
// CHECK:STDOUT: @_ZTIN6Carbon4Main1ZE = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTSN6Carbon4Main1ZE, ptr @_ZTI1Y }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv120__si_class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTSN6Carbon4Main1ZE = linkonce_odr dso_local constant [17 x i8] c"N6Carbon4Main1ZE\00", comdat, align 1
// CHECK:STDOUT: @_ZTIN6Carbon4Main1DE = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTSN6Carbon4Main1DE, ptr @_ZTIN6Carbon4Main1ZE }, comdat, align 8
// CHECK:STDOUT: @_ZTSN6Carbon4Main1DE = linkonce_odr dso_local constant [17 x i8] c"N6Carbon4Main1DE\00", comdat, align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define dso_local void @_Z12CallThroughZRN6Carbon4Main1ZE(ptr noundef nonnull align 8 dereferenceable(12) %z) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %z.addr = alloca ptr, align 8
// CHECK:STDOUT:   %x = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %z, ptr %z.addr, align 8, !tbaa !4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %x) #2
// CHECK:STDOUT:   %0 = load ptr, ptr %z.addr, align 8, !tbaa !4, !nonnull !11, !align !12
// CHECK:STDOUT:   store ptr %0, ptr %x, align 8, !tbaa !13
// CHECK:STDOUT:   %1 = load ptr, ptr %x, align 8, !tbaa !13, !nonnull !11, !align !12
// CHECK:STDOUT:   %vtable = load ptr, ptr %1, align 8, !tbaa !15
// CHECK:STDOUT:   %vfn = getelementptr inbounds ptr, ptr %vtable, i64 0
// CHECK:STDOUT:   %2 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   call void %2(ptr noundef nonnull align 8 dereferenceable(8) %1)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %x) #2
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.end.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN1X1fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !13
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_Cf.Z.Main(ptr %self) #2 !dbg !40 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_Cf:thunk:X.Cpp:Z.Main"(ptr %self) #3 !dbg !45 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.Z.Main(ptr %self), !dbg !48
// CHECK:STDOUT:   ret void, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Z.Main"(ptr %self) #3 !dbg !50 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff24853a526ad6af(ptr %self), !dbg !52
// CHECK:STDOUT:   ret void, !dbg !52
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.4a337be25b689bd9:core.SubobjectDestroy.Core"(ptr %self) #2 !dbg !54 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc4_14.1.base = getelementptr inbounds nuw { [16 x i8] }, ptr %self, i32 0, i32 0, !dbg !56
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5d1f4d5634dc3faa(ptr %.loc4_14.1.base), !dbg !56
// CHECK:STDOUT:   ret void, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.680f7fa3ef86df7a:core.SubobjectDestroy.Core"(ptr %self) #2 !dbg !58 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc4_14.1.base = getelementptr inbounds nuw { [16 x i8] }, ptr %self, i32 0, i32 0, !dbg !60
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5d1f4d5634dc3faa(ptr %.loc4_14.1.base), !dbg !60
// CHECK:STDOUT:   ret void, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_Cf__carbon_thunk.Z.Main(ptr noundef nonnull align 8 dereferenceable(8) %self) #4 !dbg !62 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.Z.Main(ptr %self), !dbg !64
// CHECK:STDOUT:   ret void, !dbg !64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_Cf.D.Main(ptr %self) #2 !dbg !66 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !69
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_Cf:thunk:Z.Main:D.Main"(ptr %self) #3 !dbg !71 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.D.Main(ptr %self), !dbg !74
// CHECK:STDOUT:   ret void, !dbg !74
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.D.Main"(ptr %self) #3 !dbg !76 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0ee92c77788c7639(ptr %self), !dbg !78
// CHECK:STDOUT:   ret void, !dbg !78
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.c9256c774f756227:core.SubobjectDestroy.Core"(ptr %self) #2 !dbg !80 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_9.1.base = getelementptr inbounds nuw { { [16 x i8] } }, ptr %self, i32 0, i32 0, !dbg !82
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff24853a526ad6af(ptr %.loc9_9.1.base), !dbg !82
// CHECK:STDOUT:   ret void, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a50fd899f969e609:core.SubobjectDestroy.Core"(ptr %self) #2 !dbg !84 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_9.1.base = getelementptr inbounds nuw { { [16 x i8] } }, ptr %self, i32 0, i32 0, !dbg !86
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff24853a526ad6af(ptr %.loc9_9.1.base), !dbg !86
// CHECK:STDOUT:   ret void, !dbg !86
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_Cf__carbon_thunk.D.Main(ptr noundef nonnull align 8 dereferenceable(8) %self) #4 !dbg !88 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.D.Main(ptr %self), !dbg !90
// CHECK:STDOUT:   ret void, !dbg !90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr %d) #2 !dbg !92 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc15_4.2.base = getelementptr inbounds nuw { { [16 x i8] } }, ptr %d, i32 0, i32 0, !dbg !95
// CHECK:STDOUT:   %.loc15_4.3.base = getelementptr inbounds nuw { [16 x i8] }, ptr %.loc15_4.2.base, i32 0, i32 0, !dbg !95
// CHECK:STDOUT:   call void @_ZN1Y5CallFEv(ptr %.loc15_4.3.base), !dbg !95
// CHECK:STDOUT:   ret void, !dbg !96
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN1Y5CallFEv(ptr noundef nonnull align 8 dereferenceable(12) %this) #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %x = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !120
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %x) #2
// CHECK:STDOUT:   store ptr %this1, ptr %x, align 8, !tbaa !13
// CHECK:STDOUT:   %0 = load ptr, ptr %x, align 8, !tbaa !13, !nonnull !11, !align !12
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !15
// CHECK:STDOUT:   %vfn = getelementptr inbounds ptr, ptr %vtable, i64 0
// CHECK:STDOUT:   %1 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   call void %1(ptr noundef nonnull align 8 dereferenceable(8) %0)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %x) #2
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ff24853a526ad6af(ptr %t) #2 !dbg !98 {
// CHECK:STDOUT:   call void @"_COp.680f7fa3ef86df7a:core.SubobjectDestroy.Core"(ptr %t), !dbg !102
// CHECK:STDOUT:   ret void, !dbg !103
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.5d1f4d5634dc3faa(ptr %t) #2 !dbg !105 {
// CHECK:STDOUT:   ret void, !dbg !110
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.0ee92c77788c7639(ptr %t) #2 !dbg !112 {
// CHECK:STDOUT:   call void @"_COp.a50fd899f969e609:core.SubobjectDestroy.Core"(ptr %t), !dbg !116
// CHECK:STDOUT:   ret void, !dbg !117
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4Main1Z1fEv(ptr noundef nonnull align 8 dereferenceable(12) %this) unnamed_addr #5 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !4
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_Cf__carbon_thunk.Z.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4Main1D1fEv(ptr noundef nonnull align 8 dereferenceable(16) %this) unnamed_addr #5 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !122
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_Cf__carbon_thunk.D.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZN1X1fEv, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.ff24853a526ad6af, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.5d1f4d5634dc3faa, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #2 = { nounwind }
// CHECK:STDOUT: attributes #3 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!35}
// CHECK:STDOUT: !llvm.module.flags = !{!124, !125, !126, !127, !18, !19}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!129}
// CHECK:STDOUT:
// CHECK:STDOUT: !0 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !1 = !{!"omnipotent char", !0, i64 0}
// CHECK:STDOUT: !2 = !{!"any pointer", !1, i64 0}
// CHECK:STDOUT: !3 = !{!"p1 _ZTSN6Carbon4Main1ZE", !2, i64 0}
// CHECK:STDOUT: !4 = !{!3, !3, i64 0}
// CHECK:STDOUT: !5 = !{!"p1 _ZTS1X", !2, i64 0}
// CHECK:STDOUT: !6 = !{!"int", !1, i64 0}
// CHECK:STDOUT: !11 = !{}
// CHECK:STDOUT: !12 = !{i64 8}
// CHECK:STDOUT: !13 = !{!5, !5, i64 0}
// CHECK:STDOUT: !14 = !{!"vtable pointer", !0, i64 0}
// CHECK:STDOUT: !15 = !{!14, !14, i64 0}
// CHECK:STDOUT: !18 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !19 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !26 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !34 = !DIFile(filename: "one_file.carbon", directory: "")
// CHECK:STDOUT: !35 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !34, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !37 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !38 = !{null, !37}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !40 = distinct !DISubprogram(name: "f", linkageName: "_Cf.Z.Main", scope: null, file: !34, line: 6, type: !39, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !44)
// CHECK:STDOUT: !41 = !DILocalVariable(arg: 1, scope: !40, type: !37)
// CHECK:STDOUT: !43 = !DILocation(line: 6, column: 3, scope: !40)
// CHECK:STDOUT: !44 = !{!41}
// CHECK:STDOUT: !45 = distinct !DISubprogram(name: "f", linkageName: "_Cf:thunk:X.Cpp:Z.Main", scope: null, file: !34, line: 6, type: !39, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !49)
// CHECK:STDOUT: !46 = !DILocalVariable(arg: 1, scope: !45, type: !37)
// CHECK:STDOUT: !48 = !DILocation(line: 6, column: 3, scope: !45)
// CHECK:STDOUT: !49 = !{!46}
// CHECK:STDOUT: !50 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.Z.Main", scope: null, file: !34, line: 4, type: !39, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !53)
// CHECK:STDOUT: !51 = !DILocalVariable(arg: 1, scope: !50, type: !37)
// CHECK:STDOUT: !52 = !DILocation(line: 4, column: 1, scope: !50)
// CHECK:STDOUT: !53 = !{!51}
// CHECK:STDOUT: !54 = distinct !DISubprogram(name: "Op", linkageName: "_COp.4a337be25b689bd9:core.SubobjectDestroy.Core", scope: null, file: !34, line: 4, type: !39, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !57)
// CHECK:STDOUT: !55 = !DILocalVariable(arg: 1, scope: !54, type: !37)
// CHECK:STDOUT: !56 = !DILocation(line: 4, column: 1, scope: !54)
// CHECK:STDOUT: !57 = !{!55}
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "Op", linkageName: "_COp.680f7fa3ef86df7a:core.SubobjectDestroy.Core", scope: null, file: !34, line: 4, type: !39, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !61)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 1, scope: !58, type: !37)
// CHECK:STDOUT: !60 = !DILocation(line: 4, column: 1, scope: !58)
// CHECK:STDOUT: !61 = !{!59}
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "f__carbon_thunk", linkageName: "_Cf__carbon_thunk.Z.Main", scope: null, file: !34, line: 6, type: !39, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !65)
// CHECK:STDOUT: !63 = !DILocalVariable(arg: 1, scope: !62, type: !37)
// CHECK:STDOUT: !64 = !DILocation(line: 6, column: 3, scope: !62)
// CHECK:STDOUT: !65 = !{!63}
// CHECK:STDOUT: !66 = distinct !DISubprogram(name: "f", linkageName: "_Cf.D.Main", scope: null, file: !34, line: 11, type: !39, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !70)
// CHECK:STDOUT: !67 = !DILocalVariable(arg: 1, scope: !66, type: !37)
// CHECK:STDOUT: !69 = !DILocation(line: 11, column: 3, scope: !66)
// CHECK:STDOUT: !70 = !{!67}
// CHECK:STDOUT: !71 = distinct !DISubprogram(name: "f", linkageName: "_Cf:thunk:Z.Main:D.Main", scope: null, file: !34, line: 11, type: !39, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !75)
// CHECK:STDOUT: !72 = !DILocalVariable(arg: 1, scope: !71, type: !37)
// CHECK:STDOUT: !74 = !DILocation(line: 11, column: 3, scope: !71)
// CHECK:STDOUT: !75 = !{!72}
// CHECK:STDOUT: !76 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.D.Main", scope: null, file: !34, line: 9, type: !39, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !79)
// CHECK:STDOUT: !77 = !DILocalVariable(arg: 1, scope: !76, type: !37)
// CHECK:STDOUT: !78 = !DILocation(line: 9, column: 1, scope: !76)
// CHECK:STDOUT: !79 = !{!77}
// CHECK:STDOUT: !80 = distinct !DISubprogram(name: "Op", linkageName: "_COp.c9256c774f756227:core.SubobjectDestroy.Core", scope: null, file: !34, line: 9, type: !39, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !83)
// CHECK:STDOUT: !81 = !DILocalVariable(arg: 1, scope: !80, type: !37)
// CHECK:STDOUT: !82 = !DILocation(line: 9, column: 1, scope: !80)
// CHECK:STDOUT: !83 = !{!81}
// CHECK:STDOUT: !84 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a50fd899f969e609:core.SubobjectDestroy.Core", scope: null, file: !34, line: 9, type: !39, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !87)
// CHECK:STDOUT: !85 = !DILocalVariable(arg: 1, scope: !84, type: !37)
// CHECK:STDOUT: !86 = !DILocation(line: 9, column: 1, scope: !84)
// CHECK:STDOUT: !87 = !{!85}
// CHECK:STDOUT: !88 = distinct !DISubprogram(name: "f__carbon_thunk", linkageName: "_Cf__carbon_thunk.D.Main", scope: null, file: !34, line: 11, type: !39, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !91)
// CHECK:STDOUT: !89 = !DILocalVariable(arg: 1, scope: !88, type: !37)
// CHECK:STDOUT: !90 = !DILocation(line: 11, column: 3, scope: !88)
// CHECK:STDOUT: !91 = !{!89}
// CHECK:STDOUT: !92 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !34, line: 14, type: !39, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !97)
// CHECK:STDOUT: !93 = !DILocalVariable(arg: 1, scope: !92, type: !37)
// CHECK:STDOUT: !95 = !DILocation(line: 15, column: 3, scope: !92)
// CHECK:STDOUT: !96 = !DILocation(line: 14, column: 1, scope: !92)
// CHECK:STDOUT: !97 = !{!93}
// CHECK:STDOUT: !98 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ff24853a526ad6af", scope: null, file: !26, line: 32, type: !39, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !104)
// CHECK:STDOUT: !99 = !DILocalVariable(arg: 1, scope: !98, type: !37)
// CHECK:STDOUT: !102 = !DILocation(line: 34, column: 5, scope: !98)
// CHECK:STDOUT: !103 = !DILocation(line: 32, column: 1, scope: !98)
// CHECK:STDOUT: !104 = !{!99}
// CHECK:STDOUT: !105 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.5d1f4d5634dc3faa", scope: null, file: !26, line: 32, type: !39, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !111)
// CHECK:STDOUT: !106 = !DILocalVariable(arg: 1, scope: !105, type: !37)
// CHECK:STDOUT: !110 = !DILocation(line: 32, column: 1, scope: !105)
// CHECK:STDOUT: !111 = !{!106}
// CHECK:STDOUT: !112 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.0ee92c77788c7639", scope: null, file: !26, line: 32, type: !39, spFlags: DISPFlagDefinition, unit: !35, retainedNodes: !118)
// CHECK:STDOUT: !113 = !DILocalVariable(arg: 1, scope: !112, type: !37)
// CHECK:STDOUT: !116 = !DILocation(line: 34, column: 5, scope: !112)
// CHECK:STDOUT: !117 = !DILocation(line: 32, column: 1, scope: !112)
// CHECK:STDOUT: !118 = !{!113}
// CHECK:STDOUT: !119 = !{!"p1 _ZTS1Y", !2, i64 0}
// CHECK:STDOUT: !120 = !{!119, !119, i64 0}
// CHECK:STDOUT: !121 = !{!"p1 _ZTSN6Carbon4Main1DE", !2, i64 0}
// CHECK:STDOUT: !122 = !{!121, !121, i64 0}
// CHECK:STDOUT: !124 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !125 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !126 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !127 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !128 = !{!"__libc_errno", !6, i64 0}
// CHECK:STDOUT: !129 = !{!128, !6, i64 0}
// CHECK:STDOUT:
