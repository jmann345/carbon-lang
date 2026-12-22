// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/import/dynamic_forward_declared.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/import/dynamic_forward_declared.carbon

// --- forward_declared.h
#pragma once

struct Base {
  virtual auto f() -> int { return 1; }
  virtual auto g() -> int { return 2; }
};

// --- override.carbon
library "[[@TEST_NAME]]";

import Cpp library "forward_declared.h";
import Cpp inline '''
struct Override;
struct Override : Base {
  auto f() -> int override { return 3; }
  virtual auto h() -> int { return 4; }
};
''';

// The vtable has `Override::f`, `Base::g` and `Override::h`, in this order.
fn CallF(p: Cpp.Override*) -> i32 {
  return p->f();
}

// --- constructor.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''
struct Constructor;
struct Constructor {
  Constructor() {}
  virtual auto f() -> int { return 1; }
  int n = 2;
};
''';

// Clang emits the constructor, which stores the address of the vtable.
fn MakeOne() -> i32 {
  var c: Cpp.Constructor;
  return c.n;
}

// --- implicit_constructor.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''
struct Implicit;
struct Implicit {
  virtual auto f() -> int { return 1; }
};
''';

// The implicit constructor is a member of the definition as well.
fn Make() -> Cpp.Implicit {
  return Cpp.Implicit.Implicit();
}

// --- key_function.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''
struct KeyFunction;
struct KeyFunction {
  virtual auto f() -> int;
  virtual auto g() -> int { return 1; }
  int n;
};
''';

// The file that defines `KeyFunction::f` defines the vtable, not this one.
fn GetN(p: Cpp.KeyFunction*) -> i32 {
  return p->n;
}

// --- template_specialization.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''
template <typename T> struct Template;
template <> struct Template<int>;
template <> struct Template<int> {
  virtual auto f() -> int { return 1; }
  int n;
};
''';

fn GetN(p: Cpp.Template(i32)*) -> i32 {
  return p->n;
}

// --- incomplete.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''
struct Incomplete;
struct Incomplete;
''';

fn Same(p: Cpp.Incomplete*) -> Cpp.Incomplete* {
  return p;
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'override.carbon'
// CHECK:STDOUT: source_filename = "override.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN8Override1fEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN4Base1gEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN8Override1hEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN4Base1fEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV8Override = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV4Base = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI8Override = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS8Override = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI4Base = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS4Base = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV8Override = linkonce_odr dso_local constant { [5 x ptr] } { [5 x ptr] [ptr null, ptr @_ZTI8Override, ptr @_ZN8Override1fEv, ptr @_ZN4Base1gEv, ptr @_ZN8Override1hEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTV4Base = linkonce_odr dso_local constant { [4 x ptr] } { [4 x ptr] [ptr null, ptr @_ZTI4Base, ptr @_ZN4Base1fEv, ptr @_ZN4Base1gEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTI8Override = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTS8Override, ptr @_ZTI4Base }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv120__si_class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS8Override = linkonce_odr dso_local constant [10 x i8] c"8Override\00", comdat, align 1
// CHECK:STDOUT: @_ZTI4Base = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS4Base }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv117__class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS4Base = linkonce_odr dso_local constant [6 x i8] c"4Base\00", comdat, align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallF.Main(ptr %p) #0 !dbg !26 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Override.f.call.vtable = load ptr, ptr %p, align 8, !dbg !31
// CHECK:STDOUT:   %Override.f.call = getelementptr i8, ptr %Override.f.call.vtable, i64 0, !dbg !31
// CHECK:STDOUT:   %Override.f.call.memptr.virtualfn = load ptr, ptr %Override.f.call, align 8, !dbg !31
// CHECK:STDOUT:   %Override.f.call1 = call i32 %Override.f.call.memptr.virtualfn(ptr %p), !dbg !31
// CHECK:STDOUT:   ret i32 %Override.f.call1, !dbg !32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN8Override1fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #1 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !38
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 3
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN4Base1gEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #1 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !40
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 2
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN8Override1hEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #1 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !38
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 4
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN4Base1fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #1 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !40
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZN4Base1gEv, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!41, !42, !43, !44, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!47}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "override.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !24 = !{!22, !23}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !26 = distinct !DISubprogram(name: "CallF", linkageName: "_CCallF.Main", scope: null, file: !20, line: 13, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !33)
// CHECK:STDOUT: !27 = !DILocalVariable(arg: 1, scope: !26, type: !23)
// CHECK:STDOUT: !31 = !DILocation(line: 14, column: 10, scope: !26)
// CHECK:STDOUT: !32 = !DILocation(line: 14, column: 3, scope: !26)
// CHECK:STDOUT: !33 = !{!27}
// CHECK:STDOUT: !34 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !35 = !{!"omnipotent char", !34, i64 0}
// CHECK:STDOUT: !36 = !{!"any pointer", !35, i64 0}
// CHECK:STDOUT: !37 = !{!"p1 _ZTS8Override", !36, i64 0}
// CHECK:STDOUT: !38 = !{!37, !37, i64 0}
// CHECK:STDOUT: !39 = !{!"p1 _ZTS4Base", !36, i64 0}
// CHECK:STDOUT: !40 = !{!39, !39, i64 0}
// CHECK:STDOUT: !41 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !42 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !43 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !44 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !45 = !{!"int", !35, i64 0}
// CHECK:STDOUT: !46 = !{!"__libc_errno", !45, i64 0}
// CHECK:STDOUT: !47 = !{!46, !45, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'constructor.carbon'
// CHECK:STDOUT: source_filename = "constructor.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN11Constructor1fEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN11ConstructorC2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV11Constructor = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI11Constructor = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS11Constructor = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV11Constructor = linkonce_odr dso_local constant { [3 x ptr] } { [3 x ptr] [ptr null, ptr @_ZTI11Constructor, ptr @_ZN11Constructor1fEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTI11Constructor = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS11Constructor }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv117__class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS11Constructor = linkonce_odr dso_local constant [14 x i8] c"11Constructor\00", comdat, align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CMakeOne.Main() #0 !dbg !56 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %c.var = alloca [16 x i8], align 8, !dbg !59
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %c.var), !dbg !59
// CHECK:STDOUT:   call void @"_COp.0d029b32d1a7990d:DefaultOrUnformed.Core.fc6050f58d140354"(ptr %c.var), !dbg !59
// CHECK:STDOUT:   %.loc15_11.1.n = getelementptr inbounds nuw i8, ptr %c.var, i64 8, !dbg !61
// CHECK:STDOUT:   %.loc15_11.2 = load i32, ptr %.loc15_11.1.n, align 4, !dbg !61
// CHECK:STDOUT:   ret i32 %.loc15_11.2, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN11Constructor1fEv(ptr noundef nonnull align 8 dereferenceable(12) %this) unnamed_addr #1 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !72
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN11ConstructorC1Ev.carbon_thunk.(ptr noundef %return) #2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !72
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !72
// CHECK:STDOUT:   call void @_ZN11ConstructorC2Ev(ptr noundef nonnull align 8 dereferenceable(12) %0)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_COp:thunk:Default.e18481b1b3d12eac.Core:Constructor.Cpp"(ptr sret([16 x i8]) %return) #3 !dbg !63 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_ZN11ConstructorC1Ev.carbon_thunk.(ptr %return), !dbg !65
// CHECK:STDOUT:   ret void, !dbg !65
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.0d029b32d1a7990d:DefaultOrUnformed.Core.fc6050f58d140354"(ptr sret([16 x i8]) %return) #0 !dbg !66 {
// CHECK:STDOUT:   call void @"_COp:thunk:Default.e18481b1b3d12eac.Core:Constructor.Cpp"(ptr %return), !dbg !69
// CHECK:STDOUT:   ret void, !dbg !70
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN11ConstructorC2Ev(ptr noundef nonnull align 8 dereferenceable(12) %this) unnamed_addr #1 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !72
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   store ptr getelementptr inbounds inrange(-16, 8) (i8, ptr @_ZTV11Constructor, i64 16), ptr %this1, align 8, !tbaa !74
// CHECK:STDOUT:   %n = getelementptr inbounds nuw i8, ptr %this1, i64 8
// CHECK:STDOUT:   store i32 2, ptr %n, align 8, !tbaa !76
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #4 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!49}
// CHECK:STDOUT: !llvm.module.flags = !{!41, !42, !43, !44, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!47}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "min_prelude/parts/default.carbon", directory: "")
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !34 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !35 = !{!"omnipotent char", !34, i64 0}
// CHECK:STDOUT: !36 = !{!"any pointer", !35, i64 0}
// CHECK:STDOUT: !41 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !42 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !43 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !44 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !45 = !{!"int", !35, i64 0}
// CHECK:STDOUT: !46 = !{!"__libc_errno", !45, i64 0}
// CHECK:STDOUT: !47 = !{!46, !45, i64 0}
// CHECK:STDOUT: !48 = !DIFile(filename: "constructor.carbon", directory: "")
// CHECK:STDOUT: !49 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !48, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !50 = !{!22}
// CHECK:STDOUT: !51 = !DISubroutineType(types: !50)
// CHECK:STDOUT: !54 = !{!23}
// CHECK:STDOUT: !55 = !DISubroutineType(types: !54)
// CHECK:STDOUT: !56 = distinct !DISubprogram(name: "MakeOne", linkageName: "_CMakeOne.Main", scope: null, file: !48, line: 13, type: !51, spFlags: DISPFlagDefinition, unit: !49)
// CHECK:STDOUT: !59 = !DILocation(line: 14, column: 3, scope: !56)
// CHECK:STDOUT: !61 = !DILocation(line: 15, column: 10, scope: !56)
// CHECK:STDOUT: !62 = !DILocation(line: 15, column: 3, scope: !56)
// CHECK:STDOUT: !63 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:Default.e18481b1b3d12eac.Core:Constructor.Cpp", scope: null, file: !48, line: 6, type: !55, spFlags: DISPFlagDefinition, unit: !49)
// CHECK:STDOUT: !65 = !DILocation(line: 6, column: 3, scope: !63)
// CHECK:STDOUT: !66 = distinct !DISubprogram(name: "Op", linkageName: "_COp.0d029b32d1a7990d:DefaultOrUnformed.Core.fc6050f58d140354", scope: null, file: !4, line: 9, type: !55, spFlags: DISPFlagDefinition, unit: !49)
// CHECK:STDOUT: !69 = !DILocation(line: 9, column: 28, scope: !66)
// CHECK:STDOUT: !70 = !DILocation(line: 9, column: 21, scope: !66)
// CHECK:STDOUT: !71 = !{!"p1 _ZTS11Constructor", !36, i64 0}
// CHECK:STDOUT: !72 = !{!71, !71, i64 0}
// CHECK:STDOUT: !73 = !{!"vtable pointer", !34, i64 0}
// CHECK:STDOUT: !74 = !{!73, !73, i64 0}
// CHECK:STDOUT: !75 = !{!"_ZTS11Constructor", !45, i64 8}
// CHECK:STDOUT: !76 = !{!75, !45, i64 8}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'implicit_constructor.carbon'
// CHECK:STDOUT: source_filename = "implicit_constructor.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN8Implicit1fEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN8ImplicitC2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV8Implicit = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI8Implicit = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS8Implicit = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV8Implicit = linkonce_odr dso_local constant { [3 x ptr] } { [3 x ptr] [ptr null, ptr @_ZTI8Implicit, ptr @_ZN8Implicit1fEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTI8Implicit = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS8Implicit }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv117__class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS8Implicit = linkonce_odr dso_local constant [10 x i8] c"8Implicit\00", comdat, align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Main(ptr sret([8 x i8]) %return) #0 !dbg !79 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_ZN8ImplicitC1Ev.carbon_thunk.(ptr %return), !dbg !82
// CHECK:STDOUT:   ret void, !dbg !83
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN8Implicit1fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #1 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !85
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN8ImplicitC1Ev.carbon_thunk.(ptr noundef %return) #2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !85
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !85
// CHECK:STDOUT:   call void @_ZN8ImplicitC2Ev(ptr noundef nonnull align 8 dereferenceable(8) %0) #0
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN8ImplicitC2Ev(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #3 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !85
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   store ptr getelementptr inbounds inrange(-16, 8) (i8, ptr @_ZTV8Implicit, i64 16), ptr %this1, align 8, !tbaa !74
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { inlinehint mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!78}
// CHECK:STDOUT: !llvm.module.flags = !{!41, !42, !43, !44, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!47}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !34 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !35 = !{!"omnipotent char", !34, i64 0}
// CHECK:STDOUT: !36 = !{!"any pointer", !35, i64 0}
// CHECK:STDOUT: !41 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !42 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !43 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !44 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !45 = !{!"int", !35, i64 0}
// CHECK:STDOUT: !46 = !{!"__libc_errno", !45, i64 0}
// CHECK:STDOUT: !47 = !{!46, !45, i64 0}
// CHECK:STDOUT: !54 = !{!23}
// CHECK:STDOUT: !55 = !DISubroutineType(types: !54)
// CHECK:STDOUT: !73 = !{!"vtable pointer", !34, i64 0}
// CHECK:STDOUT: !74 = !{!73, !73, i64 0}
// CHECK:STDOUT: !77 = !DIFile(filename: "implicit_constructor.carbon", directory: "")
// CHECK:STDOUT: !78 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !77, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !79 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main", scope: null, file: !77, line: 11, type: !55, spFlags: DISPFlagDefinition, unit: !78)
// CHECK:STDOUT: !82 = !DILocation(line: 12, column: 10, scope: !79)
// CHECK:STDOUT: !83 = !DILocation(line: 12, column: 3, scope: !79)
// CHECK:STDOUT: !84 = !{!"p1 _ZTS8Implicit", !36, i64 0}
// CHECK:STDOUT: !85 = !{!84, !84, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'key_function.carbon'
// CHECK:STDOUT: source_filename = "key_function.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN11KeyFunction1gEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV11KeyFunction = available_externally constant { [4 x ptr] } { [4 x ptr] [ptr null, ptr @_ZTI11KeyFunction, ptr @_ZN11KeyFunction1fEv, ptr @_ZN11KeyFunction1gEv] }, align 8
// CHECK:STDOUT: @_ZTI11KeyFunction = external constant ptr
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGetN.Main(ptr %p) #0 !dbg !88 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_11.2.n = getelementptr inbounds nuw i8, ptr %p, i64 8, !dbg !93
// CHECK:STDOUT:   %.loc14_11.3 = load i32, ptr %.loc14_11.2.n, align 4, !dbg !93
// CHECK:STDOUT:   ret i32 %.loc14_11.3, !dbg !94
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare noundef i32 @_ZN11KeyFunction1fEv(ptr noundef nonnull align 8 dereferenceable(12)) unnamed_addr #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN11KeyFunction1gEv(ptr noundef nonnull align 8 dereferenceable(12) %this) unnamed_addr #2 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !97
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!87}
// CHECK:STDOUT: !llvm.module.flags = !{!41, !42, !43, !44, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!47}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !24 = !{!22, !23}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !34 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !35 = !{!"omnipotent char", !34, i64 0}
// CHECK:STDOUT: !36 = !{!"any pointer", !35, i64 0}
// CHECK:STDOUT: !41 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !42 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !43 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !44 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !45 = !{!"int", !35, i64 0}
// CHECK:STDOUT: !46 = !{!"__libc_errno", !45, i64 0}
// CHECK:STDOUT: !47 = !{!46, !45, i64 0}
// CHECK:STDOUT: !86 = !DIFile(filename: "key_function.carbon", directory: "")
// CHECK:STDOUT: !87 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !86, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !88 = distinct !DISubprogram(name: "GetN", linkageName: "_CGetN.Main", scope: null, file: !86, line: 13, type: !25, spFlags: DISPFlagDefinition, unit: !87, retainedNodes: !95)
// CHECK:STDOUT: !89 = !DILocalVariable(arg: 1, scope: !88, type: !23)
// CHECK:STDOUT: !93 = !DILocation(line: 14, column: 10, scope: !88)
// CHECK:STDOUT: !94 = !DILocation(line: 14, column: 3, scope: !88)
// CHECK:STDOUT: !95 = !{!89}
// CHECK:STDOUT: !96 = !{!"p1 _ZTS11KeyFunction", !36, i64 0}
// CHECK:STDOUT: !97 = !{!96, !96, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'template_specialization.carbon'
// CHECK:STDOUT: source_filename = "template_specialization.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN8TemplateIiE1fEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV8TemplateIiE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI8TemplateIiE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS8TemplateIiE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV8TemplateIiE = linkonce_odr dso_local constant { [3 x ptr] } { [3 x ptr] [ptr null, ptr @_ZTI8TemplateIiE, ptr @_ZN8TemplateIiE1fEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTI8TemplateIiE = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS8TemplateIiE }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv117__class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS8TemplateIiE = linkonce_odr dso_local constant [13 x i8] c"8TemplateIiE\00", comdat, align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGetN.Main(ptr %p) #0 !dbg !100 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_11.2.n = getelementptr inbounds nuw i8, ptr %p, i64 8, !dbg !105
// CHECK:STDOUT:   %.loc13_11.3 = load i32, ptr %.loc13_11.2.n, align 4, !dbg !105
// CHECK:STDOUT:   ret i32 %.loc13_11.3, !dbg !106
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN8TemplateIiE1fEv(ptr noundef nonnull align 8 dereferenceable(12) %this) unnamed_addr #1 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !109
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!99}
// CHECK:STDOUT: !llvm.module.flags = !{!41, !42, !43, !44, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!47}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !24 = !{!22, !23}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !34 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !35 = !{!"omnipotent char", !34, i64 0}
// CHECK:STDOUT: !36 = !{!"any pointer", !35, i64 0}
// CHECK:STDOUT: !41 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !42 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !43 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !44 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !45 = !{!"int", !35, i64 0}
// CHECK:STDOUT: !46 = !{!"__libc_errno", !45, i64 0}
// CHECK:STDOUT: !47 = !{!46, !45, i64 0}
// CHECK:STDOUT: !98 = !DIFile(filename: "template_specialization.carbon", directory: "")
// CHECK:STDOUT: !99 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !98, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !100 = distinct !DISubprogram(name: "GetN", linkageName: "_CGetN.Main", scope: null, file: !98, line: 12, type: !25, spFlags: DISPFlagDefinition, unit: !99, retainedNodes: !107)
// CHECK:STDOUT: !101 = !DILocalVariable(arg: 1, scope: !100, type: !23)
// CHECK:STDOUT: !105 = !DILocation(line: 13, column: 10, scope: !100)
// CHECK:STDOUT: !106 = !DILocation(line: 13, column: 3, scope: !100)
// CHECK:STDOUT: !107 = !{!101}
// CHECK:STDOUT: !108 = !{!"p1 _ZTS8TemplateIiE", !36, i64 0}
// CHECK:STDOUT: !109 = !{!108, !108, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'incomplete.carbon'
// CHECK:STDOUT: source_filename = "incomplete.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CSame.Main(ptr %p) #0 !dbg !114 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret ptr %p, !dbg !120
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!111}
// CHECK:STDOUT: !llvm.module.flags = !{!41, !42, !43, !44, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!47}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !34 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !35 = !{!"omnipotent char", !34, i64 0}
// CHECK:STDOUT: !41 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !42 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !43 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !44 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !45 = !{!"int", !35, i64 0}
// CHECK:STDOUT: !46 = !{!"__libc_errno", !45, i64 0}
// CHECK:STDOUT: !47 = !{!46, !45, i64 0}
// CHECK:STDOUT: !110 = !DIFile(filename: "incomplete.carbon", directory: "")
// CHECK:STDOUT: !111 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !110, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !112 = !{!23, !23}
// CHECK:STDOUT: !113 = !DISubroutineType(types: !112)
// CHECK:STDOUT: !114 = distinct !DISubprogram(name: "Same", linkageName: "_CSame.Main", scope: null, file: !110, line: 8, type: !113, spFlags: DISPFlagDefinition, unit: !111, retainedNodes: !121)
// CHECK:STDOUT: !115 = !DILocalVariable(arg: 1, scope: !114, type: !23)
// CHECK:STDOUT: !120 = !DILocation(line: 9, column: 3, scope: !114)
// CHECK:STDOUT: !121 = !{!115}
// CHECK:STDOUT:
