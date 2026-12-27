// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions --share-cpp-ast
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/override_across_three_libraries.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/override_across_three_libraries.carbon

// --- hierarchy.h
#ifndef HIERARCHY_H
#define HIERARCHY_H
struct X {
  virtual void f() {}
  virtual int g() { return 1; }
  void CallF() { f(); }
  int CallG() { return g(); }
};
#endif

// --- base.carbon
library "base";
import Cpp library "hierarchy.h";

base class Z {
  extend base: Cpp.X;
  override fn f(unused self) {}
  virtual fn K(unused self) -> i32 { return 3; }
}

// --- middle.carbon
library "middle";
import Cpp library "hierarchy.h";
import library "base";

// Declares no function of its own: C++ lookup of `f`, `g` and `K` in `W`
// finds nothing in `W` and continues into `Z` and `X`.
base class W {
  extend base: Z;
}

// Overrides `f` once more over `Z`.
base class W2 {
  extend base: Z;
  override fn f(unused self) {}
}

// --- top.carbon
library "top";
import Cpp library "hierarchy.h";
import library "base";
import library "middle";

class V {
  extend base: W;
  override fn f(unused self) {}
  override fn g(unused self) -> i32 { return 2; }
  override fn K(unused self) -> i32 { return 4; }
}

class V2 {
  extend base: W2;
  override fn f(unused self) {}
}

fn CallV(v: V*) -> i32 {
  v->CallF();
  return v->CallG();
}

fn CallKThroughW(w: W*) -> i32 {
  return w->K();
}

fn CallV2(v: V2*) {
  v->CallF();
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'base.carbon'
// CHECK:STDOUT: source_filename = "base.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN1X1fEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN1X1gEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV1X = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTVN6Carbon4Main1ZE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI1X = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS1X = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTIN6Carbon4Main1ZE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTSN6Carbon4Main1ZE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV1X = linkonce_odr dso_local constant { [4 x ptr] } { [4 x ptr] [ptr null, ptr @_ZTI1X, ptr @_ZN1X1fEv, ptr @_ZN1X1gEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main1ZE = linkonce_odr dso_local constant { [6 x ptr] } { [6 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main1ZE, ptr @_ZN6Carbon4Main1Z1fEv, ptr @_ZN1X1gEv, ptr @_ZNK6Carbon4Main1Z1KEv, ptr @"_CK.Z.Main:carbon_entry"] }, comdat, align 8
// CHECK:STDOUT: @_ZTI1X = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS1X }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv117__class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS1X = linkonce_odr dso_local constant [3 x i8] c"1X\00", comdat, align 1
// CHECK:STDOUT: @_ZTIN6Carbon4Main1ZE = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTSN6Carbon4Main1ZE, ptr @_ZTI1X }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv120__si_class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTSN6Carbon4Main1ZE = linkonce_odr dso_local constant [17 x i8] c"N6Carbon4Main1ZE\00", comdat, align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN1X1fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !76
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN1X1gEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !76
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_Cf.Z.Main(ptr %self) #1 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !42
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CK.Z.Main(ptr %self) #1 !dbg !44 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 3, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_Cf:thunk:X.Cpp:Z.Main"(ptr %self) #2 !dbg !51 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.Z.Main(ptr %self), !dbg !54
// CHECK:STDOUT:   ret void, !dbg !54
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Z.Main"(ptr %self) #2 !dbg !56 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !58
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_Cf:cpp_thunk.Z.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self) #3 !dbg !60 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.Z.Main(ptr %self), !dbg !62
// CHECK:STDOUT:   ret void, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CK:cpp_thunk.Z.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !64 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Z.K.call = call i32 @_CK.Z.Main(ptr %self), !dbg !67
// CHECK:STDOUT:   store i32 %Z.K.call, ptr %_, align 4, !dbg !67
// CHECK:STDOUT:   ret void, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main1Z1KEv.carbon_thunk.r(ptr noundef nonnull align 8 dereferenceable(8) %this) #4 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !78
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !78, !nonnull !81, !align !82
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !84
// CHECK:STDOUT:   %vfn = getelementptr inbounds i8, ptr %vtable, i64 16
// CHECK:STDOUT:   %1 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   %call = call noundef i32 %1(ptr noundef nonnull align 8 dereferenceable(8) %0)
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CK.Z.Main:carbon_entry"(ptr %self) #1 !dbg !69 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %K__carbon_thunk.call = call i32 @_ZNK6Carbon4Main1Z1KEv.carbon_thunk.r(ptr %self), !dbg !71
// CHECK:STDOUT:   ret i32 %K__carbon_thunk.call, !dbg !71
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4Main1Z1fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !78
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_Cf:cpp_thunk.Z.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main1Z1KEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !78
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CK:cpp_thunk.Z.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZN1X1gEv, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nounwind }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!30}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3, !4, !5, !11, !12}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!10}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !3 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !4 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !5 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !6 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !7 = !{!"omnipotent char", !6, i64 0}
// CHECK:STDOUT: !8 = !{!"int", !7, i64 0}
// CHECK:STDOUT: !9 = !{!"__libc_errno", !8, i64 0}
// CHECK:STDOUT: !10 = !{!9, !8, i64 0}
// CHECK:STDOUT: !11 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !12 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !29 = !DIFile(filename: "base.carbon", directory: "")
// CHECK:STDOUT: !30 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !29, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !31 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !32 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !33 = !{null, !32}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !35 = !{!31, !32}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !37 = !{null, !32, !31}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "f", linkageName: "_Cf.Z.Main", scope: null, file: !29, line: 6, type: !34, spFlags: DISPFlagDefinition, unit: !30, retainedNodes: !43)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !32)
// CHECK:STDOUT: !42 = !DILocation(line: 6, column: 3, scope: !39)
// CHECK:STDOUT: !43 = !{!40}
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "K", linkageName: "_CK.Z.Main", scope: null, file: !29, line: 7, type: !36, spFlags: DISPFlagDefinition, unit: !30, retainedNodes: !50)
// CHECK:STDOUT: !45 = !DILocalVariable(arg: 1, scope: !44, type: !32)
// CHECK:STDOUT: !49 = !DILocation(line: 7, column: 38, scope: !44)
// CHECK:STDOUT: !50 = !{!45}
// CHECK:STDOUT: !51 = distinct !DISubprogram(name: "f", linkageName: "_Cf:thunk:X.Cpp:Z.Main", scope: null, file: !29, line: 6, type: !34, spFlags: DISPFlagDefinition, unit: !30, retainedNodes: !55)
// CHECK:STDOUT: !52 = !DILocalVariable(arg: 1, scope: !51, type: !32)
// CHECK:STDOUT: !54 = !DILocation(line: 6, column: 3, scope: !51)
// CHECK:STDOUT: !55 = !{!52}
// CHECK:STDOUT: !56 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.Z.Main", scope: null, file: !29, line: 4, type: !34, spFlags: DISPFlagDefinition, unit: !30, retainedNodes: !59)
// CHECK:STDOUT: !57 = !DILocalVariable(arg: 1, scope: !56, type: !32)
// CHECK:STDOUT: !58 = !DILocation(line: 4, column: 1, scope: !56)
// CHECK:STDOUT: !59 = !{!57}
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "f", linkageName: "_Cf:cpp_thunk.Z.Main", scope: null, file: !29, line: 6, type: !34, spFlags: DISPFlagDefinition, unit: !30, retainedNodes: !63)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !32)
// CHECK:STDOUT: !62 = !DILocation(line: 6, column: 3, scope: !60)
// CHECK:STDOUT: !63 = !{!61}
// CHECK:STDOUT: !64 = distinct !DISubprogram(name: "K", linkageName: "_CK:cpp_thunk.Z.Main", scope: null, file: !29, line: 7, type: !38, spFlags: DISPFlagDefinition, unit: !30, retainedNodes: !68)
// CHECK:STDOUT: !65 = !DILocalVariable(arg: 1, scope: !64, type: !32)
// CHECK:STDOUT: !66 = !DILocalVariable(arg: 2, scope: !64, type: !31)
// CHECK:STDOUT: !67 = !DILocation(line: 7, column: 3, scope: !64)
// CHECK:STDOUT: !68 = !{!65, !66}
// CHECK:STDOUT: !69 = distinct !DISubprogram(name: "K", scope: null, file: !29, line: 7, type: !36, spFlags: DISPFlagDefinition, unit: !30, retainedNodes: !73)
// CHECK:STDOUT: !70 = !DILocalVariable(arg: 1, scope: !69, type: !32)
// CHECK:STDOUT: !71 = !DILocation(line: 7, column: 3, scope: !69)
// CHECK:STDOUT: !73 = !{!70}
// CHECK:STDOUT: !74 = !{!"any pointer", !7, i64 0}
// CHECK:STDOUT: !75 = !{!"p1 _ZTS1X", !74, i64 0}
// CHECK:STDOUT: !76 = !{!75, !75, i64 0}
// CHECK:STDOUT: !77 = !{!"p1 _ZTSN6Carbon4Main1ZE", !74, i64 0}
// CHECK:STDOUT: !78 = !{!77, !77, i64 0}
// CHECK:STDOUT: !81 = !{}
// CHECK:STDOUT: !82 = !{i64 8}
// CHECK:STDOUT: !83 = !{!"vtable pointer", !6, i64 0}
// CHECK:STDOUT: !84 = !{!83, !83, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'middle.carbon'
// CHECK:STDOUT: source_filename = "middle.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN1X1fEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN1X1gEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV1X = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTVN6Carbon4Main1ZE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTVN6Carbon4Main1WE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTVN6Carbon4Main2W2E = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI1X = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS1X = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTIN6Carbon4Main1ZE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTSN6Carbon4Main1ZE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTIN6Carbon4Main1WE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTSN6Carbon4Main1WE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTIN6Carbon4Main2W2E = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTSN6Carbon4Main2W2E = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV1X = linkonce_odr dso_local constant { [4 x ptr] } { [4 x ptr] [ptr null, ptr @_ZTI1X, ptr @_ZN1X1fEv, ptr @_ZN1X1gEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main1ZE = linkonce_odr dso_local constant { [6 x ptr] } { [6 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main1ZE, ptr @_ZN6Carbon4Main1Z1fEv, ptr @_ZN1X1gEv, ptr @_ZNK6Carbon4Main1Z1KEv, ptr @"_CK.Z.Main:carbon_entry"] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main1WE = linkonce_odr dso_local constant { [6 x ptr] } { [6 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main1WE, ptr @_ZN6Carbon4Main1Z1fEv, ptr @_ZN1X1gEv, ptr @_ZNK6Carbon4Main1Z1KEv, ptr @"_CK.Z.Main:carbon_entry"] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main2W2E = linkonce_odr dso_local constant { [6 x ptr] } { [6 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main2W2E, ptr @_ZN6Carbon4Main2W21fEv, ptr @_ZN1X1gEv, ptr @_ZNK6Carbon4Main1Z1KEv, ptr @"_CK.Z.Main:carbon_entry"] }, comdat, align 8
// CHECK:STDOUT: @_ZTI1X = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS1X }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv117__class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS1X = linkonce_odr dso_local constant [3 x i8] c"1X\00", comdat, align 1
// CHECK:STDOUT: @_ZTIN6Carbon4Main1ZE = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTSN6Carbon4Main1ZE, ptr @_ZTI1X }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv120__si_class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTSN6Carbon4Main1ZE = linkonce_odr dso_local constant [17 x i8] c"N6Carbon4Main1ZE\00", comdat, align 1
// CHECK:STDOUT: @_ZTIN6Carbon4Main1WE = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTSN6Carbon4Main1WE, ptr @_ZTIN6Carbon4Main1ZE }, comdat, align 8
// CHECK:STDOUT: @_ZTSN6Carbon4Main1WE = linkonce_odr dso_local constant [17 x i8] c"N6Carbon4Main1WE\00", comdat, align 1
// CHECK:STDOUT: @_ZTIN6Carbon4Main2W2E = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTSN6Carbon4Main2W2E, ptr @_ZTIN6Carbon4Main1ZE }, comdat, align 8
// CHECK:STDOUT: @_ZTSN6Carbon4Main2W2E = linkonce_odr dso_local constant [18 x i8] c"N6Carbon4Main2W2E\00", comdat, align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN1X1fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !76
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN1X1gEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !76
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CK.Z.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_Cf:thunk:X.Cpp:Z.Main"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Z.Main"(ptr %self) #1 !dbg !87 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !89
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_Cf:cpp_thunk.Z.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self) #2 !dbg !91 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.Z.Main(ptr %self), !dbg !94
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_Cf.Z.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CK:cpp_thunk.Z.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #2 !dbg !96 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Z.K.call = call i32 @_CK.Z.Main(ptr %self), !dbg !100
// CHECK:STDOUT:   store i32 %Z.K.call, ptr %_, align 4, !dbg !99
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main1Z1KEv.carbon_thunk.r(ptr noundef nonnull align 8 dereferenceable(8) %this) #3 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !78
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !78, !nonnull !81, !align !82
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !84
// CHECK:STDOUT:   %vfn = getelementptr inbounds i8, ptr %vtable, i64 16
// CHECK:STDOUT:   %1 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   %call = call noundef i32 %1(ptr noundef nonnull align 8 dereferenceable(8) %0)
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CK.Z.Main:carbon_entry"(ptr %self) #4 !dbg !102 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %K__carbon_thunk.call = call i32 @_ZNK6Carbon4Main1Z1KEv.carbon_thunk.r(ptr %self), !dbg !104
// CHECK:STDOUT:   ret i32 %K__carbon_thunk.call, !dbg !104
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.W.Main"(ptr %self) #1 !dbg !106 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !108
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_Cf.W2.Main(ptr %self) #4 !dbg !110 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !113
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_Cf:thunk:Z.Main:W2.Main"(ptr %self) #1 !dbg !115 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.W2.Main(ptr %self), !dbg !118
// CHECK:STDOUT:   ret void, !dbg !118
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.W2.Main"(ptr %self) #1 !dbg !120 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !122
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_Cf:cpp_thunk.W2.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self) #2 !dbg !124 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.W2.Main(ptr %self), !dbg !126
// CHECK:STDOUT:   ret void, !dbg !126
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4Main1Z1fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #3 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !78
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_Cf:cpp_thunk.Z.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main1Z1KEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #3 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !78
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CK:cpp_thunk.Z.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4Main2W21fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #3 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !129
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_Cf:cpp_thunk.W2.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZN1X1gEv, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZN6Carbon4Main1Z1fEv, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZNK6Carbon4Main1Z1KEv, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!86}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3, !4, !5, !11, !12}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!10}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !3 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !4 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !5 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !6 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !7 = !{!"omnipotent char", !6, i64 0}
// CHECK:STDOUT: !8 = !{!"int", !7, i64 0}
// CHECK:STDOUT: !9 = !{!"__libc_errno", !8, i64 0}
// CHECK:STDOUT: !10 = !{!9, !8, i64 0}
// CHECK:STDOUT: !11 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !12 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !29 = !DIFile(filename: "base.carbon", directory: "")
// CHECK:STDOUT: !31 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !32 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !33 = !{null, !32}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !35 = !{!31, !32}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !37 = !{null, !32, !31}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !74 = !{!"any pointer", !7, i64 0}
// CHECK:STDOUT: !75 = !{!"p1 _ZTS1X", !74, i64 0}
// CHECK:STDOUT: !76 = !{!75, !75, i64 0}
// CHECK:STDOUT: !77 = !{!"p1 _ZTSN6Carbon4Main1ZE", !74, i64 0}
// CHECK:STDOUT: !78 = !{!77, !77, i64 0}
// CHECK:STDOUT: !81 = !{}
// CHECK:STDOUT: !82 = !{i64 8}
// CHECK:STDOUT: !83 = !{!"vtable pointer", !6, i64 0}
// CHECK:STDOUT: !84 = !{!83, !83, i64 0}
// CHECK:STDOUT: !85 = !DIFile(filename: "middle.carbon", directory: "")
// CHECK:STDOUT: !86 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !85, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !87 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.Z.Main", scope: null, file: !29, line: 4, type: !34, spFlags: DISPFlagDefinition, unit: !86, retainedNodes: !90)
// CHECK:STDOUT: !88 = !DILocalVariable(arg: 1, scope: !87, type: !32)
// CHECK:STDOUT: !89 = !DILocation(line: 4, column: 1, scope: !87)
// CHECK:STDOUT: !90 = !{!88}
// CHECK:STDOUT: !91 = distinct !DISubprogram(name: "f", linkageName: "_Cf:cpp_thunk.Z.Main", scope: null, file: !85, type: !34, spFlags: DISPFlagDefinition, unit: !86, retainedNodes: !95)
// CHECK:STDOUT: !92 = !DILocalVariable(arg: 1, scope: !91, type: !32)
// CHECK:STDOUT: !94 = !DILocation(line: 4294967295, scope: !91)
// CHECK:STDOUT: !95 = !{!92}
// CHECK:STDOUT: !96 = distinct !DISubprogram(name: "K", linkageName: "_CK:cpp_thunk.Z.Main", scope: null, file: !85, type: !38, spFlags: DISPFlagDefinition, unit: !86, retainedNodes: !101)
// CHECK:STDOUT: !97 = !DILocalVariable(arg: 1, scope: !96, type: !32)
// CHECK:STDOUT: !98 = !DILocalVariable(arg: 2, scope: !96, type: !31)
// CHECK:STDOUT: !99 = !DILocation(line: 0, scope: !96)
// CHECK:STDOUT: !100 = !DILocation(line: 4294967295, scope: !96)
// CHECK:STDOUT: !101 = !{!97, !98}
// CHECK:STDOUT: !102 = distinct !DISubprogram(name: "K", scope: null, file: !85, type: !36, spFlags: DISPFlagDefinition, unit: !86, retainedNodes: !105)
// CHECK:STDOUT: !103 = !DILocalVariable(arg: 1, scope: !102, type: !32)
// CHECK:STDOUT: !104 = !DILocation(line: 0, scope: !102)
// CHECK:STDOUT: !105 = !{!103}
// CHECK:STDOUT: !106 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.W.Main", scope: null, file: !85, line: 7, type: !34, spFlags: DISPFlagDefinition, unit: !86, retainedNodes: !109)
// CHECK:STDOUT: !107 = !DILocalVariable(arg: 1, scope: !106, type: !32)
// CHECK:STDOUT: !108 = !DILocation(line: 7, column: 1, scope: !106)
// CHECK:STDOUT: !109 = !{!107}
// CHECK:STDOUT: !110 = distinct !DISubprogram(name: "f", linkageName: "_Cf.W2.Main", scope: null, file: !85, line: 14, type: !34, spFlags: DISPFlagDefinition, unit: !86, retainedNodes: !114)
// CHECK:STDOUT: !111 = !DILocalVariable(arg: 1, scope: !110, type: !32)
// CHECK:STDOUT: !113 = !DILocation(line: 14, column: 3, scope: !110)
// CHECK:STDOUT: !114 = !{!111}
// CHECK:STDOUT: !115 = distinct !DISubprogram(name: "f", linkageName: "_Cf:thunk:Z.Main:W2.Main", scope: null, file: !85, line: 14, type: !34, spFlags: DISPFlagDefinition, unit: !86, retainedNodes: !119)
// CHECK:STDOUT: !116 = !DILocalVariable(arg: 1, scope: !115, type: !32)
// CHECK:STDOUT: !118 = !DILocation(line: 14, column: 3, scope: !115)
// CHECK:STDOUT: !119 = !{!116}
// CHECK:STDOUT: !120 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.W2.Main", scope: null, file: !85, line: 12, type: !34, spFlags: DISPFlagDefinition, unit: !86, retainedNodes: !123)
// CHECK:STDOUT: !121 = !DILocalVariable(arg: 1, scope: !120, type: !32)
// CHECK:STDOUT: !122 = !DILocation(line: 12, column: 1, scope: !120)
// CHECK:STDOUT: !123 = !{!121}
// CHECK:STDOUT: !124 = distinct !DISubprogram(name: "f", linkageName: "_Cf:cpp_thunk.W2.Main", scope: null, file: !85, line: 14, type: !34, spFlags: DISPFlagDefinition, unit: !86, retainedNodes: !127)
// CHECK:STDOUT: !125 = !DILocalVariable(arg: 1, scope: !124, type: !32)
// CHECK:STDOUT: !126 = !DILocation(line: 14, column: 3, scope: !124)
// CHECK:STDOUT: !127 = !{!125}
// CHECK:STDOUT: !128 = !{!"p1 _ZTSN6Carbon4Main2W2E", !74, i64 0}
// CHECK:STDOUT: !129 = !{!128, !128, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'top.carbon'
// CHECK:STDOUT: source_filename = "top.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN1X1fEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN1X1gEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN1X5CallFEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN1X5CallGEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV1X = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTVN6Carbon4Main1WE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTVN6Carbon4Main1VE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTVN6Carbon4Main1ZE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTVN6Carbon4Main2W2E = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTVN6Carbon4Main2V2E = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI1X = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS1X = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTIN6Carbon4Main1WE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTSN6Carbon4Main1WE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTIN6Carbon4Main1ZE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTSN6Carbon4Main1ZE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTIN6Carbon4Main1VE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTSN6Carbon4Main1VE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTIN6Carbon4Main2W2E = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTSN6Carbon4Main2W2E = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTIN6Carbon4Main2V2E = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTSN6Carbon4Main2V2E = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV1X = linkonce_odr dso_local constant { [4 x ptr] } { [4 x ptr] [ptr null, ptr @_ZTI1X, ptr @_ZN1X1fEv, ptr @_ZN1X1gEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main1WE = linkonce_odr dso_local constant { [6 x ptr] } { [6 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main1WE, ptr @_ZN6Carbon4Main1Z1fEv, ptr @_ZN1X1gEv, ptr @_ZNK6Carbon4Main1Z1KEv, ptr @"_CK.Z.Main:carbon_entry"] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main1VE = linkonce_odr dso_local constant { [6 x ptr] } { [6 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main1VE, ptr @_ZN6Carbon4Main1V1fEv, ptr @_ZN6Carbon4Main1V1gEv, ptr @_ZNK6Carbon4Main1V1KEv, ptr @"_CK.Z.Main:carbon_entry"] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main1ZE = linkonce_odr dso_local constant { [6 x ptr] } { [6 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main1ZE, ptr @_ZN6Carbon4Main1Z1fEv, ptr @_ZN1X1gEv, ptr @_ZNK6Carbon4Main1Z1KEv, ptr @"_CK.Z.Main:carbon_entry"] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main2W2E = linkonce_odr dso_local constant { [6 x ptr] } { [6 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main2W2E, ptr @_ZN6Carbon4Main2W21fEv, ptr @_ZN1X1gEv, ptr @_ZNK6Carbon4Main1Z1KEv, ptr @"_CK.Z.Main:carbon_entry"] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main2V2E = linkonce_odr dso_local constant { [6 x ptr] } { [6 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main2V2E, ptr @_ZN6Carbon4Main2V21fEv, ptr @_ZN1X1gEv, ptr @_ZNK6Carbon4Main1Z1KEv, ptr @"_CK.Z.Main:carbon_entry"] }, comdat, align 8
// CHECK:STDOUT: @_ZTI1X = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS1X }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv117__class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS1X = linkonce_odr dso_local constant [3 x i8] c"1X\00", comdat, align 1
// CHECK:STDOUT: @_ZTIN6Carbon4Main1WE = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTSN6Carbon4Main1WE, ptr @_ZTIN6Carbon4Main1ZE }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv120__si_class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTSN6Carbon4Main1WE = linkonce_odr dso_local constant [17 x i8] c"N6Carbon4Main1WE\00", comdat, align 1
// CHECK:STDOUT: @_ZTIN6Carbon4Main1ZE = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTSN6Carbon4Main1ZE, ptr @_ZTI1X }, comdat, align 8
// CHECK:STDOUT: @_ZTSN6Carbon4Main1ZE = linkonce_odr dso_local constant [17 x i8] c"N6Carbon4Main1ZE\00", comdat, align 1
// CHECK:STDOUT: @_ZTIN6Carbon4Main1VE = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTSN6Carbon4Main1VE, ptr @_ZTIN6Carbon4Main1WE }, comdat, align 8
// CHECK:STDOUT: @_ZTSN6Carbon4Main1VE = linkonce_odr dso_local constant [17 x i8] c"N6Carbon4Main1VE\00", comdat, align 1
// CHECK:STDOUT: @_ZTIN6Carbon4Main2W2E = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTSN6Carbon4Main2W2E, ptr @_ZTIN6Carbon4Main1ZE }, comdat, align 8
// CHECK:STDOUT: @_ZTSN6Carbon4Main2W2E = linkonce_odr dso_local constant [18 x i8] c"N6Carbon4Main2W2E\00", comdat, align 1
// CHECK:STDOUT: @_ZTIN6Carbon4Main2V2E = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTSN6Carbon4Main2V2E, ptr @_ZTIN6Carbon4Main2W2E }, comdat, align 8
// CHECK:STDOUT: @_ZTSN6Carbon4Main2V2E = linkonce_odr dso_local constant [18 x i8] c"N6Carbon4Main2V2E\00", comdat, align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN1X1fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !76
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN1X1gEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !76
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_Cf.V.Main(ptr %self) #1 !dbg !133 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !136
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_Cg.V.Main(ptr %self) #1 !dbg !138 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !143
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CK.V.Main(ptr %self) #1 !dbg !145 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 4, !dbg !150
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CK.Z.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_Cf:thunk:X.Cpp:Z.Main"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_Cf:thunk:Z.Main:V.Main"(ptr %self) #2 !dbg !152 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.V.Main(ptr %self), !dbg !155
// CHECK:STDOUT:   ret void, !dbg !155
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr i32 @"_Cg:thunk:X.Cpp:V.Main"(ptr %self) #2 !dbg !157 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %V.g.call = call i32 @_Cg.V.Main(ptr %self), !dbg !160
// CHECK:STDOUT:   ret i32 %V.g.call, !dbg !160
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr i32 @"_CK:thunk:Z.Main:V.Main"(ptr %self) #2 !dbg !162 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %V.K.call = call i32 @_CK.V.Main(ptr %self), !dbg !165
// CHECK:STDOUT:   ret i32 %V.K.call, !dbg !165
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Z.Main"(ptr %self) #2 !dbg !167 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !169
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_Cf:cpp_thunk.Z.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self) #3 !dbg !171 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.Z.Main(ptr %self), !dbg !174
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_Cf.Z.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CK:cpp_thunk.Z.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !176 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Z.K.call = call i32 @_CK.Z.Main(ptr %self), !dbg !180
// CHECK:STDOUT:   store i32 %Z.K.call, ptr %_, align 4, !dbg !179
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main1Z1KEv.carbon_thunk.r(ptr noundef nonnull align 8 dereferenceable(8) %this) #4 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !78
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !78, !nonnull !81, !align !82
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !84
// CHECK:STDOUT:   %vfn = getelementptr inbounds i8, ptr %vtable, i64 16
// CHECK:STDOUT:   %1 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   %call = call noundef i32 %1(ptr noundef nonnull align 8 dereferenceable(8) %0)
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CK.Z.Main:carbon_entry"(ptr %self) #1 !dbg !182 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %K__carbon_thunk.call = call i32 @_ZNK6Carbon4Main1Z1KEv.carbon_thunk.r(ptr %self), !dbg !184
// CHECK:STDOUT:   ret i32 %K__carbon_thunk.call, !dbg !184
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.W.Main"(ptr %self) #2 !dbg !186 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !188
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.V.Main"(ptr %self) #2 !dbg !190 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !192
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_Cf:cpp_thunk.V.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self) #3 !dbg !194 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.V.Main(ptr %self), !dbg !196
// CHECK:STDOUT:   ret void, !dbg !196
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_Cg:cpp_thunk.V.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !198 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %V.g.call = call i32 @_Cg.V.Main(ptr %self), !dbg !201
// CHECK:STDOUT:   store i32 %V.g.call, ptr %_, align 4, !dbg !201
// CHECK:STDOUT:   ret void, !dbg !201
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CK:cpp_thunk.V.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !203 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %V.K.call = call i32 @_CK.V.Main(ptr %self), !dbg !206
// CHECK:STDOUT:   store i32 %V.K.call, ptr %_, align 4, !dbg !206
// CHECK:STDOUT:   ret void, !dbg !206
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_Cf.V2.Main(ptr %self) #1 !dbg !208 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !211
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_Cf:thunk:Z.Main:W2.Main"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_Cf:thunk:W2.Main:V2.Main"(ptr %self) #2 !dbg !213 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.V2.Main(ptr %self), !dbg !216
// CHECK:STDOUT:   ret void, !dbg !216
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.W2.Main"(ptr %self) #2 !dbg !218 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !220
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_Cf:cpp_thunk.W2.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self) #3 !dbg !222 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.W2.Main(ptr %self), !dbg !225
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_Cf.W2.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.V2.Main"(ptr %self) #2 !dbg !227 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !229
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_Cf:cpp_thunk.V2.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self) #3 !dbg !231 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.V2.Main(ptr %self), !dbg !233
// CHECK:STDOUT:   ret void, !dbg !233
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallV.Main(ptr %v) #1 !dbg !235 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_4.2.base = getelementptr inbounds nuw i8, ptr %v, i64 0, !dbg !240
// CHECK:STDOUT:   %.loc19_4.3.base = getelementptr inbounds nuw i8, ptr %.loc19_4.2.base, i64 0, !dbg !240
// CHECK:STDOUT:   %.loc19_4.4.base = getelementptr inbounds nuw i8, ptr %.loc19_4.3.base, i64 0, !dbg !240
// CHECK:STDOUT:   call void @_ZN1X5CallFEv(ptr %.loc19_4.4.base), !dbg !240
// CHECK:STDOUT:   %.loc20_11.2.base = getelementptr inbounds nuw i8, ptr %v, i64 0, !dbg !241
// CHECK:STDOUT:   %.loc20_11.3.base = getelementptr inbounds nuw i8, ptr %.loc20_11.2.base, i64 0, !dbg !241
// CHECK:STDOUT:   %.loc20_11.4.base = getelementptr inbounds nuw i8, ptr %.loc20_11.3.base, i64 0, !dbg !241
// CHECK:STDOUT:   %X.CallG.call = call i32 @_ZN1X5CallGEv(ptr %.loc20_11.4.base), !dbg !241
// CHECK:STDOUT:   ret i32 %X.CallG.call, !dbg !242
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN1X5CallFEv(ptr noundef nonnull align 8 dereferenceable(8) %this) #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !76
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %vtable = load ptr, ptr %this1, align 8, !tbaa !84
// CHECK:STDOUT:   %vfn = getelementptr inbounds i8, ptr %vtable, i64 0
// CHECK:STDOUT:   %0 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   call void %0(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN1X5CallGEv(ptr noundef nonnull align 8 dereferenceable(8) %this) #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !76
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %vtable = load ptr, ptr %this1, align 8, !tbaa !84
// CHECK:STDOUT:   %vfn = getelementptr inbounds i8, ptr %vtable, i64 8
// CHECK:STDOUT:   %0 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   %call = call noundef i32 %0(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallKThroughW.Main(ptr %w) #1 !dbg !244 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_11.2.base = getelementptr inbounds nuw i8, ptr %w, i64 0, !dbg !249
// CHECK:STDOUT:   %Z.K.call.vtable = load ptr, ptr %.loc24_11.2.base, align 8, !dbg !249
// CHECK:STDOUT:   %Z.K.call = getelementptr i8, ptr %Z.K.call.vtable, i64 24, !dbg !249
// CHECK:STDOUT:   %Z.K.call.memptr.virtualfn = load ptr, ptr %Z.K.call, align 8, !dbg !249
// CHECK:STDOUT:   %Z.K.call1 = call i32 %Z.K.call.memptr.virtualfn(ptr %.loc24_11.2.base), !dbg !249
// CHECK:STDOUT:   ret i32 %Z.K.call1, !dbg !250
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallV2.Main(ptr %v) #1 !dbg !252 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc28_4.2.base = getelementptr inbounds nuw i8, ptr %v, i64 0, !dbg !255
// CHECK:STDOUT:   %.loc28_4.3.base = getelementptr inbounds nuw i8, ptr %.loc28_4.2.base, i64 0, !dbg !255
// CHECK:STDOUT:   %.loc28_4.4.base = getelementptr inbounds nuw i8, ptr %.loc28_4.3.base, i64 0, !dbg !255
// CHECK:STDOUT:   call void @_ZN1X5CallFEv(ptr %.loc28_4.4.base), !dbg !255
// CHECK:STDOUT:   ret void, !dbg !256
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4Main1Z1fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !78
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_Cf:cpp_thunk.Z.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main1Z1KEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !78
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CK:cpp_thunk.Z.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4Main1V1fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !259
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_Cf:cpp_thunk.V.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZN6Carbon4Main1V1gEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !259
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_Cg:cpp_thunk.V.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main1V1KEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !259
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CK:cpp_thunk.V.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4Main2W21fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !129
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_Cf:cpp_thunk.W2.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4Main2V21fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !263
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_Cf:cpp_thunk.V2.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), { 0, 1, 2, 4, 3 }
// CHECK:STDOUT: uselistorder ptr @_ZN1X1gEv, { 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZN6Carbon4Main1Z1fEv, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZNK6Carbon4Main1Z1KEv, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nounwind }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!132}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3, !4, !5, !11, !12}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!10}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !3 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !4 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !5 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !6 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !7 = !{!"omnipotent char", !6, i64 0}
// CHECK:STDOUT: !8 = !{!"int", !7, i64 0}
// CHECK:STDOUT: !9 = !{!"__libc_errno", !8, i64 0}
// CHECK:STDOUT: !10 = !{!9, !8, i64 0}
// CHECK:STDOUT: !11 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !12 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !29 = !DIFile(filename: "base.carbon", directory: "")
// CHECK:STDOUT: !31 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !32 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !33 = !{null, !32}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !35 = !{!31, !32}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !37 = !{null, !32, !31}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !74 = !{!"any pointer", !7, i64 0}
// CHECK:STDOUT: !75 = !{!"p1 _ZTS1X", !74, i64 0}
// CHECK:STDOUT: !76 = !{!75, !75, i64 0}
// CHECK:STDOUT: !77 = !{!"p1 _ZTSN6Carbon4Main1ZE", !74, i64 0}
// CHECK:STDOUT: !78 = !{!77, !77, i64 0}
// CHECK:STDOUT: !81 = !{}
// CHECK:STDOUT: !82 = !{i64 8}
// CHECK:STDOUT: !83 = !{!"vtable pointer", !6, i64 0}
// CHECK:STDOUT: !84 = !{!83, !83, i64 0}
// CHECK:STDOUT: !85 = !DIFile(filename: "middle.carbon", directory: "")
// CHECK:STDOUT: !128 = !{!"p1 _ZTSN6Carbon4Main2W2E", !74, i64 0}
// CHECK:STDOUT: !129 = !{!128, !128, i64 0}
// CHECK:STDOUT: !131 = !DIFile(filename: "top.carbon", directory: "")
// CHECK:STDOUT: !132 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !131, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !133 = distinct !DISubprogram(name: "f", linkageName: "_Cf.V.Main", scope: null, file: !131, line: 8, type: !34, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !137)
// CHECK:STDOUT: !134 = !DILocalVariable(arg: 1, scope: !133, type: !32)
// CHECK:STDOUT: !136 = !DILocation(line: 8, column: 3, scope: !133)
// CHECK:STDOUT: !137 = !{!134}
// CHECK:STDOUT: !138 = distinct !DISubprogram(name: "g", linkageName: "_Cg.V.Main", scope: null, file: !131, line: 9, type: !36, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !144)
// CHECK:STDOUT: !139 = !DILocalVariable(arg: 1, scope: !138, type: !32)
// CHECK:STDOUT: !143 = !DILocation(line: 9, column: 39, scope: !138)
// CHECK:STDOUT: !144 = !{!139}
// CHECK:STDOUT: !145 = distinct !DISubprogram(name: "K", linkageName: "_CK.V.Main", scope: null, file: !131, line: 10, type: !36, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !151)
// CHECK:STDOUT: !146 = !DILocalVariable(arg: 1, scope: !145, type: !32)
// CHECK:STDOUT: !150 = !DILocation(line: 10, column: 39, scope: !145)
// CHECK:STDOUT: !151 = !{!146}
// CHECK:STDOUT: !152 = distinct !DISubprogram(name: "f", linkageName: "_Cf:thunk:Z.Main:V.Main", scope: null, file: !131, line: 8, type: !34, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !156)
// CHECK:STDOUT: !153 = !DILocalVariable(arg: 1, scope: !152, type: !32)
// CHECK:STDOUT: !155 = !DILocation(line: 8, column: 3, scope: !152)
// CHECK:STDOUT: !156 = !{!153}
// CHECK:STDOUT: !157 = distinct !DISubprogram(name: "g", linkageName: "_Cg:thunk:X.Cpp:V.Main", scope: null, file: !131, line: 9, type: !36, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !161)
// CHECK:STDOUT: !158 = !DILocalVariable(arg: 1, scope: !157, type: !32)
// CHECK:STDOUT: !160 = !DILocation(line: 9, column: 3, scope: !157)
// CHECK:STDOUT: !161 = !{!158}
// CHECK:STDOUT: !162 = distinct !DISubprogram(name: "K", linkageName: "_CK:thunk:Z.Main:V.Main", scope: null, file: !131, line: 10, type: !36, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !166)
// CHECK:STDOUT: !163 = !DILocalVariable(arg: 1, scope: !162, type: !32)
// CHECK:STDOUT: !165 = !DILocation(line: 10, column: 3, scope: !162)
// CHECK:STDOUT: !166 = !{!163}
// CHECK:STDOUT: !167 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.Z.Main", scope: null, file: !29, line: 4, type: !34, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !170)
// CHECK:STDOUT: !168 = !DILocalVariable(arg: 1, scope: !167, type: !32)
// CHECK:STDOUT: !169 = !DILocation(line: 4, column: 1, scope: !167)
// CHECK:STDOUT: !170 = !{!168}
// CHECK:STDOUT: !171 = distinct !DISubprogram(name: "f", linkageName: "_Cf:cpp_thunk.Z.Main", scope: null, file: !131, type: !34, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !175)
// CHECK:STDOUT: !172 = !DILocalVariable(arg: 1, scope: !171, type: !32)
// CHECK:STDOUT: !174 = !DILocation(line: 4294967295, scope: !171)
// CHECK:STDOUT: !175 = !{!172}
// CHECK:STDOUT: !176 = distinct !DISubprogram(name: "K", linkageName: "_CK:cpp_thunk.Z.Main", scope: null, file: !131, type: !38, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !181)
// CHECK:STDOUT: !177 = !DILocalVariable(arg: 1, scope: !176, type: !32)
// CHECK:STDOUT: !178 = !DILocalVariable(arg: 2, scope: !176, type: !31)
// CHECK:STDOUT: !179 = !DILocation(line: 0, scope: !176)
// CHECK:STDOUT: !180 = !DILocation(line: 4294967295, scope: !176)
// CHECK:STDOUT: !181 = !{!177, !178}
// CHECK:STDOUT: !182 = distinct !DISubprogram(name: "K", scope: null, file: !131, type: !36, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !185)
// CHECK:STDOUT: !183 = !DILocalVariable(arg: 1, scope: !182, type: !32)
// CHECK:STDOUT: !184 = !DILocation(line: 0, scope: !182)
// CHECK:STDOUT: !185 = !{!183}
// CHECK:STDOUT: !186 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.W.Main", scope: null, file: !85, line: 7, type: !34, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !189)
// CHECK:STDOUT: !187 = !DILocalVariable(arg: 1, scope: !186, type: !32)
// CHECK:STDOUT: !188 = !DILocation(line: 7, column: 1, scope: !186)
// CHECK:STDOUT: !189 = !{!187}
// CHECK:STDOUT: !190 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.V.Main", scope: null, file: !131, line: 6, type: !34, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !193)
// CHECK:STDOUT: !191 = !DILocalVariable(arg: 1, scope: !190, type: !32)
// CHECK:STDOUT: !192 = !DILocation(line: 6, column: 1, scope: !190)
// CHECK:STDOUT: !193 = !{!191}
// CHECK:STDOUT: !194 = distinct !DISubprogram(name: "f", linkageName: "_Cf:cpp_thunk.V.Main", scope: null, file: !131, line: 8, type: !34, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !197)
// CHECK:STDOUT: !195 = !DILocalVariable(arg: 1, scope: !194, type: !32)
// CHECK:STDOUT: !196 = !DILocation(line: 8, column: 3, scope: !194)
// CHECK:STDOUT: !197 = !{!195}
// CHECK:STDOUT: !198 = distinct !DISubprogram(name: "g", linkageName: "_Cg:cpp_thunk.V.Main", scope: null, file: !131, line: 9, type: !38, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !202)
// CHECK:STDOUT: !199 = !DILocalVariable(arg: 1, scope: !198, type: !32)
// CHECK:STDOUT: !200 = !DILocalVariable(arg: 2, scope: !198, type: !31)
// CHECK:STDOUT: !201 = !DILocation(line: 9, column: 3, scope: !198)
// CHECK:STDOUT: !202 = !{!199, !200}
// CHECK:STDOUT: !203 = distinct !DISubprogram(name: "K", linkageName: "_CK:cpp_thunk.V.Main", scope: null, file: !131, line: 10, type: !38, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !207)
// CHECK:STDOUT: !204 = !DILocalVariable(arg: 1, scope: !203, type: !32)
// CHECK:STDOUT: !205 = !DILocalVariable(arg: 2, scope: !203, type: !31)
// CHECK:STDOUT: !206 = !DILocation(line: 10, column: 3, scope: !203)
// CHECK:STDOUT: !207 = !{!204, !205}
// CHECK:STDOUT: !208 = distinct !DISubprogram(name: "f", linkageName: "_Cf.V2.Main", scope: null, file: !131, line: 15, type: !34, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !212)
// CHECK:STDOUT: !209 = !DILocalVariable(arg: 1, scope: !208, type: !32)
// CHECK:STDOUT: !211 = !DILocation(line: 15, column: 3, scope: !208)
// CHECK:STDOUT: !212 = !{!209}
// CHECK:STDOUT: !213 = distinct !DISubprogram(name: "f", linkageName: "_Cf:thunk:W2.Main:V2.Main", scope: null, file: !131, line: 15, type: !34, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !217)
// CHECK:STDOUT: !214 = !DILocalVariable(arg: 1, scope: !213, type: !32)
// CHECK:STDOUT: !216 = !DILocation(line: 15, column: 3, scope: !213)
// CHECK:STDOUT: !217 = !{!214}
// CHECK:STDOUT: !218 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.W2.Main", scope: null, file: !85, line: 12, type: !34, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !221)
// CHECK:STDOUT: !219 = !DILocalVariable(arg: 1, scope: !218, type: !32)
// CHECK:STDOUT: !220 = !DILocation(line: 12, column: 1, scope: !218)
// CHECK:STDOUT: !221 = !{!219}
// CHECK:STDOUT: !222 = distinct !DISubprogram(name: "f", linkageName: "_Cf:cpp_thunk.W2.Main", scope: null, file: !131, type: !34, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !226)
// CHECK:STDOUT: !223 = !DILocalVariable(arg: 1, scope: !222, type: !32)
// CHECK:STDOUT: !225 = !DILocation(line: 4294967295, scope: !222)
// CHECK:STDOUT: !226 = !{!223}
// CHECK:STDOUT: !227 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.V2.Main", scope: null, file: !131, line: 13, type: !34, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !230)
// CHECK:STDOUT: !228 = !DILocalVariable(arg: 1, scope: !227, type: !32)
// CHECK:STDOUT: !229 = !DILocation(line: 13, column: 1, scope: !227)
// CHECK:STDOUT: !230 = !{!228}
// CHECK:STDOUT: !231 = distinct !DISubprogram(name: "f", linkageName: "_Cf:cpp_thunk.V2.Main", scope: null, file: !131, line: 15, type: !34, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !234)
// CHECK:STDOUT: !232 = !DILocalVariable(arg: 1, scope: !231, type: !32)
// CHECK:STDOUT: !233 = !DILocation(line: 15, column: 3, scope: !231)
// CHECK:STDOUT: !234 = !{!232}
// CHECK:STDOUT: !235 = distinct !DISubprogram(name: "CallV", linkageName: "_CCallV.Main", scope: null, file: !131, line: 18, type: !36, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !243)
// CHECK:STDOUT: !236 = !DILocalVariable(arg: 1, scope: !235, type: !32)
// CHECK:STDOUT: !240 = !DILocation(line: 19, column: 3, scope: !235)
// CHECK:STDOUT: !241 = !DILocation(line: 20, column: 10, scope: !235)
// CHECK:STDOUT: !242 = !DILocation(line: 20, column: 3, scope: !235)
// CHECK:STDOUT: !243 = !{!236}
// CHECK:STDOUT: !244 = distinct !DISubprogram(name: "CallKThroughW", linkageName: "_CCallKThroughW.Main", scope: null, file: !131, line: 23, type: !36, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !251)
// CHECK:STDOUT: !245 = !DILocalVariable(arg: 1, scope: !244, type: !32)
// CHECK:STDOUT: !249 = !DILocation(line: 24, column: 10, scope: !244)
// CHECK:STDOUT: !250 = !DILocation(line: 24, column: 3, scope: !244)
// CHECK:STDOUT: !251 = !{!245}
// CHECK:STDOUT: !252 = distinct !DISubprogram(name: "CallV2", linkageName: "_CCallV2.Main", scope: null, file: !131, line: 27, type: !34, spFlags: DISPFlagDefinition, unit: !132, retainedNodes: !257)
// CHECK:STDOUT: !253 = !DILocalVariable(arg: 1, scope: !252, type: !32)
// CHECK:STDOUT: !255 = !DILocation(line: 28, column: 3, scope: !252)
// CHECK:STDOUT: !256 = !DILocation(line: 27, column: 1, scope: !252)
// CHECK:STDOUT: !257 = !{!253}
// CHECK:STDOUT: !258 = !{!"p1 _ZTSN6Carbon4Main1VE", !74, i64 0}
// CHECK:STDOUT: !259 = !{!258, !258, i64 0}
// CHECK:STDOUT: !262 = !{!"p1 _ZTSN6Carbon4Main2V2E", !74, i64 0}
// CHECK:STDOUT: !263 = !{!262, !262, i64 0}
// CHECK:STDOUT:
