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
// CHECK:STDOUT: define dso_local void @_Z12CallThroughZRN6Carbon4Main1ZE(ptr noundef nonnull align 8 dereferenceable(16) %z) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %z.addr = alloca ptr, align 8
// CHECK:STDOUT:   %x = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %z, ptr %z.addr, align 8, !tbaa !4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %x)
// CHECK:STDOUT:   %0 = load ptr, ptr %z.addr, align 8, !tbaa !4, !nonnull !11, !align !12
// CHECK:STDOUT:   store ptr %0, ptr %x, align 8, !tbaa !13
// CHECK:STDOUT:   %1 = load ptr, ptr %x, align 8, !tbaa !13, !nonnull !11, !align !12
// CHECK:STDOUT:   %vtable = load ptr, ptr %1, align 8, !tbaa !15
// CHECK:STDOUT:   %vfn = getelementptr inbounds i8, ptr %vtable, i64 0
// CHECK:STDOUT:   %2 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   call void %2(ptr noundef nonnull align 8 dereferenceable(8) %1)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %x)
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
// CHECK:STDOUT: define void @_Cf.Z.Main(ptr %self) #2 !dbg !42 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !45
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_Cf:thunk:X.Cpp:Z.Main"(ptr %self) #3 !dbg !47 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.Z.Main(ptr %self), !dbg !50
// CHECK:STDOUT:   ret void, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Z.Main"(ptr %self) #3 !dbg !52 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !54
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_Cf:cpp_thunk.Z.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self) #4 !dbg !56 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.Z.Main(ptr %self), !dbg !58
// CHECK:STDOUT:   ret void, !dbg !58
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_Cf.D.Main(ptr %self) #2 !dbg !60 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !63
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_Cf:thunk:Z.Main:D.Main"(ptr %self) #3 !dbg !65 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.D.Main(ptr %self), !dbg !68
// CHECK:STDOUT:   ret void, !dbg !68
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.D.Main"(ptr %self) #3 !dbg !70 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_Cf:cpp_thunk.D.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self) #4 !dbg !74 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.D.Main(ptr %self), !dbg !76
// CHECK:STDOUT:   ret void, !dbg !76
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr %d) #2 !dbg !78 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc15_4.2.base = getelementptr inbounds nuw i8, ptr %d, i64 0, !dbg !81
// CHECK:STDOUT:   %.loc15_4.3.base = getelementptr inbounds nuw i8, ptr %.loc15_4.2.base, i64 0, !dbg !81
// CHECK:STDOUT:   call void @_ZN1Y5CallFEv(ptr %.loc15_4.3.base), !dbg !81
// CHECK:STDOUT:   ret void, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN1Y5CallFEv(ptr noundef nonnull align 8 dereferenceable(12) %this) #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %x = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !85
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %x)
// CHECK:STDOUT:   store ptr %this1, ptr %x, align 8, !tbaa !13
// CHECK:STDOUT:   %0 = load ptr, ptr %x, align 8, !tbaa !13, !nonnull !11, !align !12
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !15
// CHECK:STDOUT:   %vfn = getelementptr inbounds i8, ptr %vtable, i64 0
// CHECK:STDOUT:   %1 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   call void %1(ptr noundef nonnull align 8 dereferenceable(8) %0)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %x)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4Main1Z1fEv(ptr noundef nonnull align 8 dereferenceable(16) %this) unnamed_addr #5 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !4
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_Cf:cpp_thunk.Z.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4Main1D1fEv(ptr noundef nonnull align 8 dereferenceable(16) %this) unnamed_addr #5 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !87
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_Cf:cpp_thunk.D.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZN1X1fEv, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #2 = { nounwind }
// CHECK:STDOUT: attributes #3 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!37}
// CHECK:STDOUT: !llvm.module.flags = !{!89, !90, !91, !92, !18, !19}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!94}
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
// CHECK:STDOUT: !36 = !DIFile(filename: "one_file.carbon", directory: "")
// CHECK:STDOUT: !37 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !36, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !39 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !40 = !{null, !39}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "f", linkageName: "_Cf.Z.Main", scope: null, file: !36, line: 6, type: !41, spFlags: DISPFlagDefinition, unit: !37, retainedNodes: !46)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 1, scope: !42, type: !39)
// CHECK:STDOUT: !45 = !DILocation(line: 6, column: 3, scope: !42)
// CHECK:STDOUT: !46 = !{!43}
// CHECK:STDOUT: !47 = distinct !DISubprogram(name: "f", linkageName: "_Cf:thunk:X.Cpp:Z.Main", scope: null, file: !36, line: 6, type: !41, spFlags: DISPFlagDefinition, unit: !37, retainedNodes: !51)
// CHECK:STDOUT: !48 = !DILocalVariable(arg: 1, scope: !47, type: !39)
// CHECK:STDOUT: !50 = !DILocation(line: 6, column: 3, scope: !47)
// CHECK:STDOUT: !51 = !{!48}
// CHECK:STDOUT: !52 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.Z.Main", scope: null, file: !36, line: 4, type: !41, spFlags: DISPFlagDefinition, unit: !37, retainedNodes: !55)
// CHECK:STDOUT: !53 = !DILocalVariable(arg: 1, scope: !52, type: !39)
// CHECK:STDOUT: !54 = !DILocation(line: 4, column: 1, scope: !52)
// CHECK:STDOUT: !55 = !{!53}
// CHECK:STDOUT: !56 = distinct !DISubprogram(name: "f", linkageName: "_Cf:cpp_thunk.Z.Main", scope: null, file: !36, line: 6, type: !41, spFlags: DISPFlagDefinition, unit: !37, retainedNodes: !59)
// CHECK:STDOUT: !57 = !DILocalVariable(arg: 1, scope: !56, type: !39)
// CHECK:STDOUT: !58 = !DILocation(line: 6, column: 3, scope: !56)
// CHECK:STDOUT: !59 = !{!57}
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "f", linkageName: "_Cf.D.Main", scope: null, file: !36, line: 11, type: !41, spFlags: DISPFlagDefinition, unit: !37, retainedNodes: !64)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !39)
// CHECK:STDOUT: !63 = !DILocation(line: 11, column: 3, scope: !60)
// CHECK:STDOUT: !64 = !{!61}
// CHECK:STDOUT: !65 = distinct !DISubprogram(name: "f", linkageName: "_Cf:thunk:Z.Main:D.Main", scope: null, file: !36, line: 11, type: !41, spFlags: DISPFlagDefinition, unit: !37, retainedNodes: !69)
// CHECK:STDOUT: !66 = !DILocalVariable(arg: 1, scope: !65, type: !39)
// CHECK:STDOUT: !68 = !DILocation(line: 11, column: 3, scope: !65)
// CHECK:STDOUT: !69 = !{!66}
// CHECK:STDOUT: !70 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.D.Main", scope: null, file: !36, line: 9, type: !41, spFlags: DISPFlagDefinition, unit: !37, retainedNodes: !73)
// CHECK:STDOUT: !71 = !DILocalVariable(arg: 1, scope: !70, type: !39)
// CHECK:STDOUT: !72 = !DILocation(line: 9, column: 1, scope: !70)
// CHECK:STDOUT: !73 = !{!71}
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "f", linkageName: "_Cf:cpp_thunk.D.Main", scope: null, file: !36, line: 11, type: !41, spFlags: DISPFlagDefinition, unit: !37, retainedNodes: !77)
// CHECK:STDOUT: !75 = !DILocalVariable(arg: 1, scope: !74, type: !39)
// CHECK:STDOUT: !76 = !DILocation(line: 11, column: 3, scope: !74)
// CHECK:STDOUT: !77 = !{!75}
// CHECK:STDOUT: !78 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !36, line: 14, type: !41, spFlags: DISPFlagDefinition, unit: !37, retainedNodes: !83)
// CHECK:STDOUT: !79 = !DILocalVariable(arg: 1, scope: !78, type: !39)
// CHECK:STDOUT: !81 = !DILocation(line: 15, column: 3, scope: !78)
// CHECK:STDOUT: !82 = !DILocation(line: 14, column: 1, scope: !78)
// CHECK:STDOUT: !83 = !{!79}
// CHECK:STDOUT: !84 = !{!"p1 _ZTS1Y", !2, i64 0}
// CHECK:STDOUT: !85 = !{!84, !84, i64 0}
// CHECK:STDOUT: !86 = !{!"p1 _ZTSN6Carbon4Main1DE", !2, i64 0}
// CHECK:STDOUT: !87 = !{!86, !86, i64 0}
// CHECK:STDOUT: !89 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !90 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !91 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !92 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !93 = !{!"__libc_errno", !6, i64 0}
// CHECK:STDOUT: !94 = !{!93, !6, i64 0}
// CHECK:STDOUT:
