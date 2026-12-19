// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/virtual_base.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/virtual_base.carbon

// --- diamond.h
struct V { int v; };
struct L : virtual V { int l; };
struct R : virtual V { int r; };
struct D : L, R { int d; };

// --- convert.carbon
library "[[@TEST_NAME]]";

import Cpp library "diamond.h";

fn DToV(d: Cpp.D*) -> Cpp.V* {
  return d;
}

fn LToV(l: Cpp.L*) -> Cpp.V* {
  return l;
}

fn DToL(d: Cpp.D*) -> Cpp.L* {
  return d;
}

fn ReadV(d: Cpp.D*) -> i32 {
  return d->v;
}

fn ReadValueV(d: Cpp.D) -> i32 {
  return d.v;
}


// --- polymorphic.h
struct PV {
  virtual auto F() -> int { return x; }
  auto G() const -> int { return x; }
  int x;
};
struct PD : virtual PV { int d; };

// --- call_through_virtual_base.carbon
library "[[@TEST_NAME]]";

import Cpp library "polymorphic.h";

fn CallVirtual(d: Cpp.PD*) -> i32 {
  return d->F();
}

fn CallNonVirtual(d: Cpp.PD*) -> i32 {
  return d->G();
}


// --- two_virtual_bases.h
struct V1 { int a; };
struct V2 { int b; };
struct Both : virtual V1, virtual V2 {};

// --- two_virtual_bases.carbon
library "[[@TEST_NAME]]";

import Cpp library "two_virtual_bases.h";

fn ToV1(p: Cpp.Both*) -> Cpp.V1* {
  return p;
}

fn ToV2(p: Cpp.Both*) -> Cpp.V2* {
  return p;
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'convert.carbon'
// CHECK:STDOUT: source_filename = "convert.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV1D = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV1R = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV1L = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTT1D = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTC1D0_1L = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI1L = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS1L = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI1V = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS1V = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTC1D16_1R = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI1R = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS1R = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI1D = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS1D = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTT1R = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTT1L = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV1D = linkonce_odr dso_local constant { [3 x ptr], [3 x ptr] } { [3 x ptr] [ptr inttoptr (i64 32 to ptr), ptr null, ptr @_ZTI1D], [3 x ptr] [ptr inttoptr (i64 16 to ptr), ptr inttoptr (i64 -16 to ptr), ptr @_ZTI1D] }, comdat, align 8
// CHECK:STDOUT: @_ZTV1R = linkonce_odr dso_local constant { [3 x ptr] } { [3 x ptr] [ptr inttoptr (i64 12 to ptr), ptr null, ptr @_ZTI1R] }, comdat, align 8
// CHECK:STDOUT: @_ZTV1L = linkonce_odr dso_local constant { [3 x ptr] } { [3 x ptr] [ptr inttoptr (i64 12 to ptr), ptr null, ptr @_ZTI1L] }, comdat, align 8
// CHECK:STDOUT: @_ZTT1D = linkonce_odr dso_local unnamed_addr constant [4 x ptr] [ptr getelementptr inbounds inrange(-24, 0) (i8, ptr @_ZTV1D, i64 24), ptr getelementptr inbounds inrange(-24, 0) (i8, ptr @_ZTC1D0_1L, i64 24), ptr getelementptr inbounds inrange(-24, 0) (i8, ptr @_ZTC1D16_1R, i64 24), ptr getelementptr inbounds inrange(-24, 0) (i8, ptr @_ZTV1D, i64 48)], comdat, align 8
// CHECK:STDOUT: @_ZTC1D0_1L = linkonce_odr dso_local constant { [3 x ptr] } { [3 x ptr] [ptr inttoptr (i64 32 to ptr), ptr null, ptr @_ZTI1L] }, comdat, align 8
// CHECK:STDOUT: @_ZTI1L = linkonce_odr dso_local constant { ptr, ptr, i32, i32, ptr, i64 } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv121__vmi_class_type_infoE, i64 16), ptr @_ZTS1L, i32 0, i32 1, ptr @_ZTI1V, i64 -6141 }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv121__vmi_class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS1L = linkonce_odr dso_local constant [3 x i8] c"1L\00", comdat, align 1
// CHECK:STDOUT: @_ZTI1V = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS1V }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv117__class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS1V = linkonce_odr dso_local constant [3 x i8] c"1V\00", comdat, align 1
// CHECK:STDOUT: @_ZTC1D16_1R = linkonce_odr dso_local constant { [3 x ptr] } { [3 x ptr] [ptr inttoptr (i64 16 to ptr), ptr null, ptr @_ZTI1R] }, comdat, align 8
// CHECK:STDOUT: @_ZTI1R = linkonce_odr dso_local constant { ptr, ptr, i32, i32, ptr, i64 } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv121__vmi_class_type_infoE, i64 16), ptr @_ZTS1R, i32 0, i32 1, ptr @_ZTI1V, i64 -6141 }, comdat, align 8
// CHECK:STDOUT: @_ZTS1R = linkonce_odr dso_local constant [3 x i8] c"1R\00", comdat, align 1
// CHECK:STDOUT: @_ZTI1D = linkonce_odr dso_local constant { ptr, ptr, i32, i32, ptr, i64, ptr, i64 } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv121__vmi_class_type_infoE, i64 16), ptr @_ZTS1D, i32 2, i32 2, ptr @_ZTI1L, i64 2, ptr @_ZTI1R, i64 4098 }, comdat, align 8
// CHECK:STDOUT: @_ZTS1D = linkonce_odr dso_local constant [3 x i8] c"1D\00", comdat, align 1
// CHECK:STDOUT: @_ZTT1R = linkonce_odr dso_local unnamed_addr constant [1 x ptr] [ptr getelementptr inbounds inrange(-24, 0) (i8, ptr @_ZTV1R, i64 24)], comdat, align 8
// CHECK:STDOUT: @_ZTT1L = linkonce_odr dso_local unnamed_addr constant [1 x ptr] [ptr getelementptr inbounds inrange(-24, 0) (i8, ptr @_ZTV1L, i64 24)], comdat, align 8
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CDToV.Main(ptr %d) #0 !dbg !26 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %__carbon_upcast.call = call ptr @_ZTS1D.to._ZTS1V.carbon_upcast(ptr %d), !dbg !32
// CHECK:STDOUT:   ret ptr %__carbon_upcast.call, !dbg !32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef ptr @_ZTS1D.to._ZTS1V.carbon_upcast(ptr noundef %p) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %p.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %p, ptr %p.addr, align 8, !tbaa !70
// CHECK:STDOUT:   %0 = load ptr, ptr %p.addr, align 8, !tbaa !70
// CHECK:STDOUT:   %1 = icmp eq ptr %0, null
// CHECK:STDOUT:   br i1 %1, label %cast.end, label %cast.notnull
// CHECK:STDOUT:
// CHECK:STDOUT: cast.notnull:                                     ; preds = %entry
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !72
// CHECK:STDOUT:   %vbase.offset.ptr = getelementptr i8, ptr %vtable, i64 -24
// CHECK:STDOUT:   %vbase.offset = load i64, ptr %vbase.offset.ptr, align 8
// CHECK:STDOUT:   %add.ptr = getelementptr inbounds i8, ptr %0, i64 %vbase.offset
// CHECK:STDOUT:   br label %cast.end
// CHECK:STDOUT:
// CHECK:STDOUT: cast.end:                                         ; preds = %cast.notnull, %entry
// CHECK:STDOUT:   %cast.result = phi ptr [ %add.ptr, %cast.notnull ], [ null, %entry ]
// CHECK:STDOUT:   ret ptr %cast.result
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CLToV.Main(ptr %l) #0 !dbg !34 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %__carbon_upcast.call = call ptr @_ZTS1L.to._ZTS1V.carbon_upcast(ptr %l), !dbg !40
// CHECK:STDOUT:   ret ptr %__carbon_upcast.call, !dbg !40
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef ptr @_ZTS1L.to._ZTS1V.carbon_upcast(ptr noundef %p) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %p.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %p, ptr %p.addr, align 8, !tbaa !74
// CHECK:STDOUT:   %0 = load ptr, ptr %p.addr, align 8, !tbaa !74
// CHECK:STDOUT:   %1 = icmp eq ptr %0, null
// CHECK:STDOUT:   br i1 %1, label %cast.end, label %cast.notnull
// CHECK:STDOUT:
// CHECK:STDOUT: cast.notnull:                                     ; preds = %entry
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !72
// CHECK:STDOUT:   %vbase.offset.ptr = getelementptr i8, ptr %vtable, i64 -24
// CHECK:STDOUT:   %vbase.offset = load i64, ptr %vbase.offset.ptr, align 8
// CHECK:STDOUT:   %add.ptr = getelementptr inbounds i8, ptr %0, i64 %vbase.offset
// CHECK:STDOUT:   br label %cast.end
// CHECK:STDOUT:
// CHECK:STDOUT: cast.end:                                         ; preds = %cast.notnull, %entry
// CHECK:STDOUT:   %cast.result = phi ptr [ %add.ptr, %cast.notnull ], [ null, %entry ]
// CHECK:STDOUT:   ret ptr %cast.result
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CDToL.Main(ptr %d) #0 !dbg !42 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_11.2.base = getelementptr inbounds nuw [40 x i8], ptr %d, i32 0, i32 0, !dbg !48
// CHECK:STDOUT:   ret ptr %.loc14_11.2.base, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadV.Main(ptr %d) #0 !dbg !50 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %__carbon_upcast.call = call ptr @_ZTS1D.to._ZTS1V.carbon_upcast(ptr %d), !dbg !55
// CHECK:STDOUT:   %.loc18_11.6.v = getelementptr inbounds nuw [4 x i8], ptr %__carbon_upcast.call, i32 0, i32 0, !dbg !55
// CHECK:STDOUT:   %.loc18_11.7 = load i32, ptr %.loc18_11.6.v, align 4, !dbg !55
// CHECK:STDOUT:   ret i32 %.loc18_11.7, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadValueV.Main(ptr %d) #0 !dbg !58 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %__carbon_upcast.call = call ptr @_ZTS1D.to._ZTS1V.carbon_upcast(ptr %d), !dbg !63
// CHECK:STDOUT:   %.loc22_11.6.v = getelementptr inbounds nuw [4 x i8], ptr %__carbon_upcast.call, i32 0, i32 0, !dbg !63
// CHECK:STDOUT:   %.loc22_11.7 = load i32, ptr %.loc22_11.6.v, align 4, !dbg !63
// CHECK:STDOUT:   ret i32 %.loc22_11.7, !dbg !64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr inttoptr (i64 32 to ptr), { 1, 0 }
// CHECK:STDOUT: uselistorder ptr inttoptr (i64 16 to ptr), { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZTI1L, { 1, 0, 2 }
// CHECK:STDOUT: uselistorder ptr @_ZTI1R, { 1, 0, 2 }
// CHECK:STDOUT: uselistorder ptr @_ZTI1D, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!19}
// CHECK:STDOUT: !llvm.module.flags = !{!75, !76, !77, !78, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!81}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !18 = !DIFile(filename: "convert.carbon", directory: "")
// CHECK:STDOUT: !19 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !18, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !20 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !21 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !22 = !{!21, !21}
// CHECK:STDOUT: !23 = !DISubroutineType(types: !22)
// CHECK:STDOUT: !24 = !{!20, !21}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !26 = distinct !DISubprogram(name: "DToV", linkageName: "_CDToV.Main", scope: null, file: !18, line: 5, type: !23, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !33)
// CHECK:STDOUT: !27 = !DILocalVariable(arg: 1, scope: !26, type: !21)
// CHECK:STDOUT: !32 = !DILocation(line: 6, column: 3, scope: !26)
// CHECK:STDOUT: !33 = !{!27}
// CHECK:STDOUT: !34 = distinct !DISubprogram(name: "LToV", linkageName: "_CLToV.Main", scope: null, file: !18, line: 9, type: !23, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !41)
// CHECK:STDOUT: !35 = !DILocalVariable(arg: 1, scope: !34, type: !21)
// CHECK:STDOUT: !40 = !DILocation(line: 10, column: 3, scope: !34)
// CHECK:STDOUT: !41 = !{!35}
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "DToL", linkageName: "_CDToL.Main", scope: null, file: !18, line: 13, type: !23, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !49)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 1, scope: !42, type: !21)
// CHECK:STDOUT: !48 = !DILocation(line: 14, column: 3, scope: !42)
// CHECK:STDOUT: !49 = !{!43}
// CHECK:STDOUT: !50 = distinct !DISubprogram(name: "ReadV", linkageName: "_CReadV.Main", scope: null, file: !18, line: 17, type: !25, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !57)
// CHECK:STDOUT: !51 = !DILocalVariable(arg: 1, scope: !50, type: !21)
// CHECK:STDOUT: !55 = !DILocation(line: 18, column: 10, scope: !50)
// CHECK:STDOUT: !56 = !DILocation(line: 18, column: 3, scope: !50)
// CHECK:STDOUT: !57 = !{!51}
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "ReadValueV", linkageName: "_CReadValueV.Main", scope: null, file: !18, line: 21, type: !25, spFlags: DISPFlagDefinition, unit: !19, retainedNodes: !65)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 1, scope: !58, type: !21)
// CHECK:STDOUT: !63 = !DILocation(line: 22, column: 10, scope: !58)
// CHECK:STDOUT: !64 = !DILocation(line: 22, column: 3, scope: !58)
// CHECK:STDOUT: !65 = !{!59}
// CHECK:STDOUT: !66 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !67 = !{!"omnipotent char", !66, i64 0}
// CHECK:STDOUT: !68 = !{!"any pointer", !67, i64 0}
// CHECK:STDOUT: !69 = !{!"p1 _ZTS1D", !68, i64 0}
// CHECK:STDOUT: !70 = !{!69, !69, i64 0}
// CHECK:STDOUT: !71 = !{!"vtable pointer", !66, i64 0}
// CHECK:STDOUT: !72 = !{!71, !71, i64 0}
// CHECK:STDOUT: !73 = !{!"p1 _ZTS1L", !68, i64 0}
// CHECK:STDOUT: !74 = !{!73, !73, i64 0}
// CHECK:STDOUT: !75 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !76 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !77 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !78 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !79 = !{!"int", !67, i64 0}
// CHECK:STDOUT: !80 = !{!"__libc_errno", !79, i64 0}
// CHECK:STDOUT: !81 = !{!80, !79, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'call_through_virtual_base.carbon'
// CHECK:STDOUT: source_filename = "call_through_virtual_base.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.PV = type <{ ptr, i32, [4 x i8] }>
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN2PV1FEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZNK2PV1GEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV2PD = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV2PV = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTT2PD = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI2PD = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS2PD = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI2PV = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS2PV = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV2PD = linkonce_odr dso_local constant { [3 x ptr], [4 x ptr] } { [3 x ptr] [ptr inttoptr (i64 16 to ptr), ptr null, ptr @_ZTI2PD], [4 x ptr] [ptr null, ptr inttoptr (i64 -16 to ptr), ptr @_ZTI2PD, ptr @_ZN2PV1FEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTV2PV = linkonce_odr dso_local constant { [3 x ptr] } { [3 x ptr] [ptr null, ptr @_ZTI2PV, ptr @_ZN2PV1FEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTT2PD = linkonce_odr dso_local unnamed_addr constant [2 x ptr] [ptr getelementptr inbounds inrange(-24, 0) (i8, ptr @_ZTV2PD, i64 24), ptr getelementptr inbounds inrange(-24, 8) (i8, ptr @_ZTV2PD, i64 48)], comdat, align 8
// CHECK:STDOUT: @_ZTI2PD = linkonce_odr dso_local constant { ptr, ptr, i32, i32, ptr, i64 } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv121__vmi_class_type_infoE, i64 16), ptr @_ZTS2PD, i32 0, i32 1, ptr @_ZTI2PV, i64 -6141 }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv121__vmi_class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS2PD = linkonce_odr dso_local constant [4 x i8] c"2PD\00", comdat, align 1
// CHECK:STDOUT: @_ZTI2PV = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS2PV }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv117__class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS2PV = linkonce_odr dso_local constant [4 x i8] c"2PV\00", comdat, align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallVirtual.Main(ptr %d) #0 !dbg !84 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %__carbon_upcast.call = call ptr @_ZTS2PD.to._ZTS2PV.carbon_upcast(ptr %d), !dbg !89
// CHECK:STDOUT:   %PV.F.call.vtable = load ptr, ptr %__carbon_upcast.call, align 8, !dbg !89
// CHECK:STDOUT:   %PV.F.call = getelementptr ptr, ptr %PV.F.call.vtable, i32 0, !dbg !89
// CHECK:STDOUT:   %PV.F.call.memptr.virtualfn = load ptr, ptr %PV.F.call, align 8, !dbg !89
// CHECK:STDOUT:   %PV.F.call1 = call i32 %PV.F.call.memptr.virtualfn(ptr %__carbon_upcast.call), !dbg !89
// CHECK:STDOUT:   ret i32 %PV.F.call1, !dbg !90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN2PV1FEv(ptr noundef nonnull align 8 dereferenceable(12) %this) unnamed_addr #1 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !101
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %x = getelementptr inbounds nuw %struct.PV, ptr %this1, i32 0, i32 1
// CHECK:STDOUT:   %0 = load i32, ptr %x, align 8, !tbaa !103
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef ptr @_ZTS2PD.to._ZTS2PV.carbon_upcast(ptr noundef %p) #2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %p.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %p, ptr %p.addr, align 8, !tbaa !105
// CHECK:STDOUT:   %0 = load ptr, ptr %p.addr, align 8, !tbaa !105
// CHECK:STDOUT:   %1 = icmp eq ptr %0, null
// CHECK:STDOUT:   br i1 %1, label %cast.end, label %cast.notnull
// CHECK:STDOUT:
// CHECK:STDOUT: cast.notnull:                                     ; preds = %entry
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !72
// CHECK:STDOUT:   %vbase.offset.ptr = getelementptr i8, ptr %vtable, i64 -24
// CHECK:STDOUT:   %vbase.offset = load i64, ptr %vbase.offset.ptr, align 8
// CHECK:STDOUT:   %add.ptr = getelementptr inbounds i8, ptr %0, i64 %vbase.offset
// CHECK:STDOUT:   br label %cast.end
// CHECK:STDOUT:
// CHECK:STDOUT: cast.end:                                         ; preds = %cast.notnull, %entry
// CHECK:STDOUT:   %cast.result = phi ptr [ %add.ptr, %cast.notnull ], [ null, %entry ]
// CHECK:STDOUT:   ret ptr %cast.result
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallNonVirtual.Main(ptr %d) #0 !dbg !92 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %__carbon_upcast.call = call ptr @_ZTS2PD.to._ZTS2PV.carbon_upcast(ptr %d), !dbg !97
// CHECK:STDOUT:   %G__carbon_thunk.call = call i32 @_ZNK2PV1GEv.carbon_thunk._(ptr %__carbon_upcast.call), !dbg !97
// CHECK:STDOUT:   ret i32 %G__carbon_thunk.call, !dbg !98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK2PV1GEv.carbon_thunk._(ptr noundef nonnull align 8 dereferenceable(12) %this) #2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !101
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !101, !nonnull !106, !align !107
// CHECK:STDOUT:   %call = call noundef i32 @_ZNK2PV1GEv(ptr noundef nonnull align 8 dereferenceable(12) %0)
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZNK2PV1GEv(ptr noundef nonnull align 8 dereferenceable(12) %this) #1 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !101
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %x = getelementptr inbounds nuw %struct.PV, ptr %this1, i32 0, i32 1
// CHECK:STDOUT:   %0 = load i32, ptr %x, align 8, !tbaa !103
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZTI2PD, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZN2PV1FEv, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!83}
// CHECK:STDOUT: !llvm.module.flags = !{!75, !76, !77, !78, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!81}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !21 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !24 = !{!20, !21}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !66 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !67 = !{!"omnipotent char", !66, i64 0}
// CHECK:STDOUT: !68 = !{!"any pointer", !67, i64 0}
// CHECK:STDOUT: !71 = !{!"vtable pointer", !66, i64 0}
// CHECK:STDOUT: !72 = !{!71, !71, i64 0}
// CHECK:STDOUT: !75 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !76 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !77 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !78 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !79 = !{!"int", !67, i64 0}
// CHECK:STDOUT: !80 = !{!"__libc_errno", !79, i64 0}
// CHECK:STDOUT: !81 = !{!80, !79, i64 0}
// CHECK:STDOUT: !82 = !DIFile(filename: "call_through_virtual_base.carbon", directory: "")
// CHECK:STDOUT: !83 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !82, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !84 = distinct !DISubprogram(name: "CallVirtual", linkageName: "_CCallVirtual.Main", scope: null, file: !82, line: 5, type: !25, spFlags: DISPFlagDefinition, unit: !83, retainedNodes: !91)
// CHECK:STDOUT: !85 = !DILocalVariable(arg: 1, scope: !84, type: !21)
// CHECK:STDOUT: !89 = !DILocation(line: 6, column: 10, scope: !84)
// CHECK:STDOUT: !90 = !DILocation(line: 6, column: 3, scope: !84)
// CHECK:STDOUT: !91 = !{!85}
// CHECK:STDOUT: !92 = distinct !DISubprogram(name: "CallNonVirtual", linkageName: "_CCallNonVirtual.Main", scope: null, file: !82, line: 9, type: !25, spFlags: DISPFlagDefinition, unit: !83, retainedNodes: !99)
// CHECK:STDOUT: !93 = !DILocalVariable(arg: 1, scope: !92, type: !21)
// CHECK:STDOUT: !97 = !DILocation(line: 10, column: 10, scope: !92)
// CHECK:STDOUT: !98 = !DILocation(line: 10, column: 3, scope: !92)
// CHECK:STDOUT: !99 = !{!93}
// CHECK:STDOUT: !100 = !{!"p1 _ZTS2PV", !68, i64 0}
// CHECK:STDOUT: !101 = !{!100, !100, i64 0}
// CHECK:STDOUT: !102 = !{!"_ZTS2PV", !79, i64 8}
// CHECK:STDOUT: !103 = !{!102, !79, i64 8}
// CHECK:STDOUT: !104 = !{!"p1 _ZTS2PD", !68, i64 0}
// CHECK:STDOUT: !105 = !{!104, !104, i64 0}
// CHECK:STDOUT: !106 = !{}
// CHECK:STDOUT: !107 = !{i64 8}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'two_virtual_bases.carbon'
// CHECK:STDOUT: source_filename = "two_virtual_bases.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV4Both = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTT4Both = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI4Both = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS4Both = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI2V1 = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS2V1 = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI2V2 = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS2V2 = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV4Both = linkonce_odr dso_local constant { [4 x ptr] } { [4 x ptr] [ptr inttoptr (i64 12 to ptr), ptr inttoptr (i64 8 to ptr), ptr null, ptr @_ZTI4Both] }, comdat, align 8
// CHECK:STDOUT: @_ZTT4Both = linkonce_odr dso_local unnamed_addr constant [1 x ptr] [ptr getelementptr inbounds inrange(-32, 0) (i8, ptr @_ZTV4Both, i64 32)], comdat, align 8
// CHECK:STDOUT: @_ZTI4Both = linkonce_odr dso_local constant { ptr, ptr, i32, i32, ptr, i64, ptr, i64 } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv121__vmi_class_type_infoE, i64 16), ptr @_ZTS4Both, i32 0, i32 2, ptr @_ZTI2V1, i64 -6141, ptr @_ZTI2V2, i64 -8189 }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv121__vmi_class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS4Both = linkonce_odr dso_local constant [6 x i8] c"4Both\00", comdat, align 1
// CHECK:STDOUT: @_ZTI2V1 = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS2V1 }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv117__class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS2V1 = linkonce_odr dso_local constant [4 x i8] c"2V1\00", comdat, align 1
// CHECK:STDOUT: @_ZTI2V2 = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS2V2 }, comdat, align 8
// CHECK:STDOUT: @_ZTS2V2 = linkonce_odr dso_local constant [4 x i8] c"2V2\00", comdat, align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CToV1.Main(ptr %p) #0 !dbg !110 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %__carbon_upcast.call = call ptr @_ZTS4Both.to._ZTS2V1.carbon_upcast(ptr %p), !dbg !116
// CHECK:STDOUT:   ret ptr %__carbon_upcast.call, !dbg !116
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef ptr @_ZTS4Both.to._ZTS2V1.carbon_upcast(ptr noundef %p) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %p.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %p, ptr %p.addr, align 8, !tbaa !127
// CHECK:STDOUT:   %0 = load ptr, ptr %p.addr, align 8, !tbaa !127
// CHECK:STDOUT:   %1 = icmp eq ptr %0, null
// CHECK:STDOUT:   br i1 %1, label %cast.end, label %cast.notnull
// CHECK:STDOUT:
// CHECK:STDOUT: cast.notnull:                                     ; preds = %entry
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !72
// CHECK:STDOUT:   %vbase.offset.ptr = getelementptr i8, ptr %vtable, i64 -24
// CHECK:STDOUT:   %vbase.offset = load i64, ptr %vbase.offset.ptr, align 8
// CHECK:STDOUT:   %add.ptr = getelementptr inbounds i8, ptr %0, i64 %vbase.offset
// CHECK:STDOUT:   br label %cast.end
// CHECK:STDOUT:
// CHECK:STDOUT: cast.end:                                         ; preds = %cast.notnull, %entry
// CHECK:STDOUT:   %cast.result = phi ptr [ %add.ptr, %cast.notnull ], [ null, %entry ]
// CHECK:STDOUT:   ret ptr %cast.result
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CToV2.Main(ptr %p) #0 !dbg !118 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %__carbon_upcast.call = call ptr @_ZTS4Both.to._ZTS2V2.carbon_upcast(ptr %p), !dbg !124
// CHECK:STDOUT:   ret ptr %__carbon_upcast.call, !dbg !124
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef ptr @_ZTS4Both.to._ZTS2V2.carbon_upcast(ptr noundef %p) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %p.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %p, ptr %p.addr, align 8, !tbaa !127
// CHECK:STDOUT:   %0 = load ptr, ptr %p.addr, align 8, !tbaa !127
// CHECK:STDOUT:   %1 = icmp eq ptr %0, null
// CHECK:STDOUT:   br i1 %1, label %cast.end, label %cast.notnull
// CHECK:STDOUT:
// CHECK:STDOUT: cast.notnull:                                     ; preds = %entry
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !72
// CHECK:STDOUT:   %vbase.offset.ptr = getelementptr i8, ptr %vtable, i64 -32
// CHECK:STDOUT:   %vbase.offset = load i64, ptr %vbase.offset.ptr, align 8
// CHECK:STDOUT:   %add.ptr = getelementptr inbounds i8, ptr %0, i64 %vbase.offset
// CHECK:STDOUT:   br label %cast.end
// CHECK:STDOUT:
// CHECK:STDOUT: cast.end:                                         ; preds = %cast.notnull, %entry
// CHECK:STDOUT:   %cast.result = phi ptr [ %add.ptr, %cast.notnull ], [ null, %entry ]
// CHECK:STDOUT:   ret ptr %cast.result
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!109}
// CHECK:STDOUT: !llvm.module.flags = !{!75, !76, !77, !78, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!81}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !21 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !22 = !{!21, !21}
// CHECK:STDOUT: !23 = !DISubroutineType(types: !22)
// CHECK:STDOUT: !66 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !67 = !{!"omnipotent char", !66, i64 0}
// CHECK:STDOUT: !68 = !{!"any pointer", !67, i64 0}
// CHECK:STDOUT: !71 = !{!"vtable pointer", !66, i64 0}
// CHECK:STDOUT: !72 = !{!71, !71, i64 0}
// CHECK:STDOUT: !75 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !76 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !77 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !78 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !79 = !{!"int", !67, i64 0}
// CHECK:STDOUT: !80 = !{!"__libc_errno", !79, i64 0}
// CHECK:STDOUT: !81 = !{!80, !79, i64 0}
// CHECK:STDOUT: !108 = !DIFile(filename: "two_virtual_bases.carbon", directory: "")
// CHECK:STDOUT: !109 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !108, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !110 = distinct !DISubprogram(name: "ToV1", linkageName: "_CToV1.Main", scope: null, file: !108, line: 5, type: !23, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !117)
// CHECK:STDOUT: !111 = !DILocalVariable(arg: 1, scope: !110, type: !21)
// CHECK:STDOUT: !116 = !DILocation(line: 6, column: 3, scope: !110)
// CHECK:STDOUT: !117 = !{!111}
// CHECK:STDOUT: !118 = distinct !DISubprogram(name: "ToV2", linkageName: "_CToV2.Main", scope: null, file: !108, line: 9, type: !23, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !125)
// CHECK:STDOUT: !119 = !DILocalVariable(arg: 1, scope: !118, type: !21)
// CHECK:STDOUT: !124 = !DILocation(line: 10, column: 3, scope: !118)
// CHECK:STDOUT: !125 = !{!119}
// CHECK:STDOUT: !126 = !{!"p1 _ZTS4Both", !68, i64 0}
// CHECK:STDOUT: !127 = !{!126, !126, i64 0}
// CHECK:STDOUT:
