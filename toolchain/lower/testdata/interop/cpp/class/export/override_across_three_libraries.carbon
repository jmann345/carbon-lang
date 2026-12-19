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
// CHECK:STDOUT: @_ZTVN6Carbon4Main1ZE = linkonce_odr dso_local constant { [5 x ptr] } { [5 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main1ZE, ptr @_ZN6Carbon4Main1Z1fEv, ptr @_ZN1X1gEv, ptr @_ZNK6Carbon4Main1Z1KEv] }, comdat, align 8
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !91
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN1X1gEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !91
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_Cf.Z.Main(ptr %self) #1 !dbg !37 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !40
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CK.Z.Main(ptr %self) #1 !dbg !42 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 3, !dbg !47
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_Cf:thunk:X.Cpp:Z.Main"(ptr %self) #2 !dbg !49 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.Z.Main(ptr %self), !dbg !52
// CHECK:STDOUT:   ret void, !dbg !52
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Z.Main"(ptr %self) #2 !dbg !54 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff24853a526ad6af(ptr %self), !dbg !56
// CHECK:STDOUT:   ret void, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.de73a19002e400c9:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !58 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc4_14.1.base = getelementptr inbounds nuw { [8 x i8] }, ptr %self, i32 0, i32 0, !dbg !60
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2d682b12c0c20e08(ptr %.loc4_14.1.base), !dbg !60
// CHECK:STDOUT:   ret void, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.680f7fa3ef86df7a:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !62 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc4_14.1.base = getelementptr inbounds nuw { [8 x i8] }, ptr %self, i32 0, i32 0, !dbg !64
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2d682b12c0c20e08(ptr %.loc4_14.1.base), !dbg !64
// CHECK:STDOUT:   ret void, !dbg !64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_Cf__carbon_thunk.Z.Main(ptr noundef nonnull align 8 dereferenceable(8) %self) #3 !dbg !66 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.Z.Main(ptr %self), !dbg !68
// CHECK:STDOUT:   ret void, !dbg !68
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CK__carbon_thunk.Z.Main(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !70 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Z.K.call.vtable = load ptr, ptr %self, align 8, !dbg !73
// CHECK:STDOUT:   %Z.K.call = getelementptr ptr, ptr %Z.K.call.vtable, i32 2, !dbg !73
// CHECK:STDOUT:   %Z.K.call.memptr.virtualfn = load ptr, ptr %Z.K.call, align 8, !dbg !73
// CHECK:STDOUT:   %Z.K.call1 = call i32 %Z.K.call.memptr.virtualfn(ptr %self), !dbg !73
// CHECK:STDOUT:   store i32 %Z.K.call1, ptr %_, align 4, !dbg !73
// CHECK:STDOUT:   ret void, !dbg !73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ff24853a526ad6af(ptr %t) #1 !dbg !75 {
// CHECK:STDOUT:   call void @"_COp.680f7fa3ef86df7a:core.SubobjectDestroy.Core"(ptr %t), !dbg !79
// CHECK:STDOUT:   ret void, !dbg !80
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.2d682b12c0c20e08(ptr %t) #1 !dbg !82 {
// CHECK:STDOUT:   ret void, !dbg !87
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4Main1Z1fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !93
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_Cf__carbon_thunk.Z.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main1Z1KEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !93
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_CK__carbon_thunk.Z.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZN1X1gEv, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.2d682b12c0c20e08, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nounwind }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!28}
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
// CHECK:STDOUT: !19 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !27 = !DIFile(filename: "base.carbon", directory: "")
// CHECK:STDOUT: !28 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !27, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !29 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !30 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !31 = !{null, !30}
// CHECK:STDOUT: !32 = !DISubroutineType(types: !31)
// CHECK:STDOUT: !33 = !{!29, !30}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !35 = !{null, !30, !29}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "f", linkageName: "_Cf.Z.Main", scope: null, file: !27, line: 6, type: !32, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !41)
// CHECK:STDOUT: !38 = !DILocalVariable(arg: 1, scope: !37, type: !30)
// CHECK:STDOUT: !40 = !DILocation(line: 6, column: 3, scope: !37)
// CHECK:STDOUT: !41 = !{!38}
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "K", linkageName: "_CK.Z.Main", scope: null, file: !27, line: 7, type: !34, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !48)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 1, scope: !42, type: !30)
// CHECK:STDOUT: !47 = !DILocation(line: 7, column: 38, scope: !42)
// CHECK:STDOUT: !48 = !{!43}
// CHECK:STDOUT: !49 = distinct !DISubprogram(name: "f", linkageName: "_Cf:thunk:X.Cpp:Z.Main", scope: null, file: !27, line: 6, type: !32, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !53)
// CHECK:STDOUT: !50 = !DILocalVariable(arg: 1, scope: !49, type: !30)
// CHECK:STDOUT: !52 = !DILocation(line: 6, column: 3, scope: !49)
// CHECK:STDOUT: !53 = !{!50}
// CHECK:STDOUT: !54 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.Z.Main", scope: null, file: !27, line: 4, type: !32, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !57)
// CHECK:STDOUT: !55 = !DILocalVariable(arg: 1, scope: !54, type: !30)
// CHECK:STDOUT: !56 = !DILocation(line: 4, column: 1, scope: !54)
// CHECK:STDOUT: !57 = !{!55}
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "Op", linkageName: "_COp.de73a19002e400c9:core.SubobjectDestroy.Core", scope: null, file: !27, line: 4, type: !32, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !61)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 1, scope: !58, type: !30)
// CHECK:STDOUT: !60 = !DILocation(line: 4, column: 1, scope: !58)
// CHECK:STDOUT: !61 = !{!59}
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "Op", linkageName: "_COp.680f7fa3ef86df7a:core.SubobjectDestroy.Core", scope: null, file: !27, line: 4, type: !32, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !65)
// CHECK:STDOUT: !63 = !DILocalVariable(arg: 1, scope: !62, type: !30)
// CHECK:STDOUT: !64 = !DILocation(line: 4, column: 1, scope: !62)
// CHECK:STDOUT: !65 = !{!63}
// CHECK:STDOUT: !66 = distinct !DISubprogram(name: "f__carbon_thunk", linkageName: "_Cf__carbon_thunk.Z.Main", scope: null, file: !27, line: 6, type: !32, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !69)
// CHECK:STDOUT: !67 = !DILocalVariable(arg: 1, scope: !66, type: !30)
// CHECK:STDOUT: !68 = !DILocation(line: 6, column: 3, scope: !66)
// CHECK:STDOUT: !69 = !{!67}
// CHECK:STDOUT: !70 = distinct !DISubprogram(name: "K__carbon_thunk", linkageName: "_CK__carbon_thunk.Z.Main", scope: null, file: !27, line: 7, type: !36, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !74)
// CHECK:STDOUT: !71 = !DILocalVariable(arg: 1, scope: !70, type: !30)
// CHECK:STDOUT: !72 = !DILocalVariable(arg: 2, scope: !70, type: !29)
// CHECK:STDOUT: !73 = !DILocation(line: 7, column: 3, scope: !70)
// CHECK:STDOUT: !74 = !{!71, !72}
// CHECK:STDOUT: !75 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ff24853a526ad6af", scope: null, file: !19, line: 32, type: !32, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !81)
// CHECK:STDOUT: !76 = !DILocalVariable(arg: 1, scope: !75, type: !30)
// CHECK:STDOUT: !79 = !DILocation(line: 34, column: 5, scope: !75)
// CHECK:STDOUT: !80 = !DILocation(line: 32, column: 1, scope: !75)
// CHECK:STDOUT: !81 = !{!76}
// CHECK:STDOUT: !82 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.2d682b12c0c20e08", scope: null, file: !19, line: 32, type: !32, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !88)
// CHECK:STDOUT: !83 = !DILocalVariable(arg: 1, scope: !82, type: !30)
// CHECK:STDOUT: !87 = !DILocation(line: 32, column: 1, scope: !82)
// CHECK:STDOUT: !88 = !{!83}
// CHECK:STDOUT: !89 = !{!"any pointer", !7, i64 0}
// CHECK:STDOUT: !90 = !{!"p1 _ZTS1X", !89, i64 0}
// CHECK:STDOUT: !91 = !{!90, !90, i64 0}
// CHECK:STDOUT: !92 = !{!"p1 _ZTSN6Carbon4Main1ZE", !89, i64 0}
// CHECK:STDOUT: !93 = !{!92, !92, i64 0}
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
// CHECK:STDOUT: @_ZTVN6Carbon4Main1ZE = linkonce_odr dso_local constant { [5 x ptr] } { [5 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main1ZE, ptr @_ZN6Carbon4Main1Z1fEv, ptr @_ZN1X1gEv, ptr @_ZNK6Carbon4Main1Z1KEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main1WE = linkonce_odr dso_local constant { [5 x ptr] } { [5 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main1WE, ptr @_ZN6Carbon4Main1Z1fEv, ptr @_ZN1X1gEv, ptr @_ZNK6Carbon4Main1Z1KEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main2W2E = linkonce_odr dso_local constant { [5 x ptr] } { [5 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main2W2E, ptr @_ZN6Carbon4Main2W21fEv, ptr @_ZN1X1gEv, ptr @_ZNK6Carbon4Main1Z1KEv] }, comdat, align 8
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !91
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN1X1gEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !91
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CK.Z.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_Cf:thunk:X.Cpp:Z.Main"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Z.Main"(ptr %self) #1 !dbg !98 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff24853a526ad6af(ptr %self), !dbg !100
// CHECK:STDOUT:   ret void, !dbg !100
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.de73a19002e400c9:core.SubobjectDestroy.Core"(ptr %self) #2 !dbg !102 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.base = getelementptr inbounds nuw { [8 x i8] }, ptr %self, i32 0, i32 0, !dbg !104
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2d682b12c0c20e08(ptr %.1.base), !dbg !104
// CHECK:STDOUT:   ret void, !dbg !104
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.680f7fa3ef86df7a:core.SubobjectDestroy.Core"(ptr %self) #2 !dbg !106 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.base = getelementptr inbounds nuw { [8 x i8] }, ptr %self, i32 0, i32 0, !dbg !108
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2d682b12c0c20e08(ptr %.1.base), !dbg !108
// CHECK:STDOUT:   ret void, !dbg !108
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_Cf__carbon_thunk.Z.Main(ptr noundef nonnull align 8 dereferenceable(8) %self) #3 !dbg !110 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.Z.Main(ptr %self), !dbg !113
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_Cf.Z.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CK__carbon_thunk.Z.Main(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !115 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Z.K.call.vtable = load ptr, ptr %self, align 8, !dbg !119
// CHECK:STDOUT:   %Z.K.call = getelementptr ptr, ptr %Z.K.call.vtable, i32 2, !dbg !119
// CHECK:STDOUT:   %Z.K.call.memptr.virtualfn = load ptr, ptr %Z.K.call, align 8, !dbg !119
// CHECK:STDOUT:   %Z.K.call1 = call i32 %Z.K.call.memptr.virtualfn(ptr %self), !dbg !119
// CHECK:STDOUT:   store i32 %Z.K.call1, ptr %_, align 4, !dbg !118
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.W.Main"(ptr %self) #1 !dbg !121 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.057c6ba34801ecd4(ptr %self), !dbg !123
// CHECK:STDOUT:   ret void, !dbg !123
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.c9256c774f756227:core.SubobjectDestroy.Core"(ptr %self) #2 !dbg !125 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_14.1.base = getelementptr inbounds nuw { { [8 x i8] } }, ptr %self, i32 0, i32 0, !dbg !127
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff24853a526ad6af(ptr %.loc7_14.1.base), !dbg !127
// CHECK:STDOUT:   ret void, !dbg !127
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6d881cddc537b10e:core.SubobjectDestroy.Core"(ptr %self) #2 !dbg !129 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_14.1.base = getelementptr inbounds nuw { { [8 x i8] } }, ptr %self, i32 0, i32 0, !dbg !131
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff24853a526ad6af(ptr %.loc7_14.1.base), !dbg !131
// CHECK:STDOUT:   ret void, !dbg !131
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_Cf.W2.Main(ptr %self) #2 !dbg !133 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !136
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_Cf:thunk:Z.Main:W2.Main"(ptr %self) #1 !dbg !138 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.W2.Main(ptr %self), !dbg !141
// CHECK:STDOUT:   ret void, !dbg !141
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.W2.Main"(ptr %self) #1 !dbg !143 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.231427ffc7943d59(ptr %self), !dbg !145
// CHECK:STDOUT:   ret void, !dbg !145
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.b954324baae6538d:core.SubobjectDestroy.Core"(ptr %self) #2 !dbg !147 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_15.1.base = getelementptr inbounds nuw { { [8 x i8] } }, ptr %self, i32 0, i32 0, !dbg !149
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff24853a526ad6af(ptr %.loc12_15.1.base), !dbg !149
// CHECK:STDOUT:   ret void, !dbg !149
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_Cf__carbon_thunk.W2.Main(ptr noundef nonnull align 8 dereferenceable(8) %self) #3 !dbg !151 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.W2.Main(ptr %self), !dbg !153
// CHECK:STDOUT:   ret void, !dbg !153
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ff24853a526ad6af(ptr %t) #2 !dbg !155 {
// CHECK:STDOUT:   call void @"_COp.680f7fa3ef86df7a:core.SubobjectDestroy.Core"(ptr %t), !dbg !159
// CHECK:STDOUT:   ret void, !dbg !160
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.2d682b12c0c20e08(ptr %t) #2 !dbg !162 {
// CHECK:STDOUT:   ret void, !dbg !167
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.057c6ba34801ecd4(ptr %t) #2 !dbg !169 {
// CHECK:STDOUT:   call void @"_COp.6d881cddc537b10e:core.SubobjectDestroy.Core"(ptr %t), !dbg !173
// CHECK:STDOUT:   ret void, !dbg !174
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.231427ffc7943d59(ptr %t) #2 !dbg !176 {
// CHECK:STDOUT:   call void @"_COp.b954324baae6538d:core.SubobjectDestroy.Core"(ptr %t), !dbg !180
// CHECK:STDOUT:   ret void, !dbg !181
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4Main1Z1fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !93
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_Cf__carbon_thunk.Z.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main1Z1KEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !93
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_CK__carbon_thunk.Z.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4Main2W21fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !184
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_Cf__carbon_thunk.W2.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZN1X1gEv, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.ff24853a526ad6af, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.2d682b12c0c20e08, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZN6Carbon4Main1Z1fEv, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZNK6Carbon4Main1Z1KEv, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!97}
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
// CHECK:STDOUT: !19 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !27 = !DIFile(filename: "base.carbon", directory: "")
// CHECK:STDOUT: !29 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !30 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !31 = !{null, !30}
// CHECK:STDOUT: !32 = !DISubroutineType(types: !31)
// CHECK:STDOUT: !35 = !{null, !30, !29}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !89 = !{!"any pointer", !7, i64 0}
// CHECK:STDOUT: !90 = !{!"p1 _ZTS1X", !89, i64 0}
// CHECK:STDOUT: !91 = !{!90, !90, i64 0}
// CHECK:STDOUT: !92 = !{!"p1 _ZTSN6Carbon4Main1ZE", !89, i64 0}
// CHECK:STDOUT: !93 = !{!92, !92, i64 0}
// CHECK:STDOUT: !96 = !DIFile(filename: "middle.carbon", directory: "")
// CHECK:STDOUT: !97 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !96, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !98 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.Z.Main", scope: null, file: !27, line: 4, type: !32, spFlags: DISPFlagDefinition, unit: !97, retainedNodes: !101)
// CHECK:STDOUT: !99 = !DILocalVariable(arg: 1, scope: !98, type: !30)
// CHECK:STDOUT: !100 = !DILocation(line: 4, column: 1, scope: !98)
// CHECK:STDOUT: !101 = !{!99}
// CHECK:STDOUT: !102 = distinct !DISubprogram(name: "Op", linkageName: "_COp.de73a19002e400c9:core.SubobjectDestroy.Core", scope: null, file: !27, line: 4, type: !32, spFlags: DISPFlagDefinition, unit: !97, retainedNodes: !105)
// CHECK:STDOUT: !103 = !DILocalVariable(arg: 1, scope: !102, type: !30)
// CHECK:STDOUT: !104 = !DILocation(line: 4, column: 1, scope: !102)
// CHECK:STDOUT: !105 = !{!103}
// CHECK:STDOUT: !106 = distinct !DISubprogram(name: "Op", linkageName: "_COp.680f7fa3ef86df7a:core.SubobjectDestroy.Core", scope: null, file: !27, line: 4, type: !32, spFlags: DISPFlagDefinition, unit: !97, retainedNodes: !109)
// CHECK:STDOUT: !107 = !DILocalVariable(arg: 1, scope: !106, type: !30)
// CHECK:STDOUT: !108 = !DILocation(line: 4, column: 1, scope: !106)
// CHECK:STDOUT: !109 = !{!107}
// CHECK:STDOUT: !110 = distinct !DISubprogram(name: "f__carbon_thunk", linkageName: "_Cf__carbon_thunk.Z.Main", scope: null, file: !96, type: !32, spFlags: DISPFlagDefinition, unit: !97, retainedNodes: !114)
// CHECK:STDOUT: !111 = !DILocalVariable(arg: 1, scope: !110, type: !30)
// CHECK:STDOUT: !113 = !DILocation(line: 4294967295, scope: !110)
// CHECK:STDOUT: !114 = !{!111}
// CHECK:STDOUT: !115 = distinct !DISubprogram(name: "K__carbon_thunk", linkageName: "_CK__carbon_thunk.Z.Main", scope: null, file: !96, type: !36, spFlags: DISPFlagDefinition, unit: !97, retainedNodes: !120)
// CHECK:STDOUT: !116 = !DILocalVariable(arg: 1, scope: !115, type: !30)
// CHECK:STDOUT: !117 = !DILocalVariable(arg: 2, scope: !115, type: !29)
// CHECK:STDOUT: !118 = !DILocation(line: 0, scope: !115)
// CHECK:STDOUT: !119 = !DILocation(line: 4294967295, scope: !115)
// CHECK:STDOUT: !120 = !{!116, !117}
// CHECK:STDOUT: !121 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.W.Main", scope: null, file: !96, line: 7, type: !32, spFlags: DISPFlagDefinition, unit: !97, retainedNodes: !124)
// CHECK:STDOUT: !122 = !DILocalVariable(arg: 1, scope: !121, type: !30)
// CHECK:STDOUT: !123 = !DILocation(line: 7, column: 1, scope: !121)
// CHECK:STDOUT: !124 = !{!122}
// CHECK:STDOUT: !125 = distinct !DISubprogram(name: "Op", linkageName: "_COp.c9256c774f756227:core.SubobjectDestroy.Core", scope: null, file: !96, line: 7, type: !32, spFlags: DISPFlagDefinition, unit: !97, retainedNodes: !128)
// CHECK:STDOUT: !126 = !DILocalVariable(arg: 1, scope: !125, type: !30)
// CHECK:STDOUT: !127 = !DILocation(line: 7, column: 1, scope: !125)
// CHECK:STDOUT: !128 = !{!126}
// CHECK:STDOUT: !129 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6d881cddc537b10e:core.SubobjectDestroy.Core", scope: null, file: !96, line: 7, type: !32, spFlags: DISPFlagDefinition, unit: !97, retainedNodes: !132)
// CHECK:STDOUT: !130 = !DILocalVariable(arg: 1, scope: !129, type: !30)
// CHECK:STDOUT: !131 = !DILocation(line: 7, column: 1, scope: !129)
// CHECK:STDOUT: !132 = !{!130}
// CHECK:STDOUT: !133 = distinct !DISubprogram(name: "f", linkageName: "_Cf.W2.Main", scope: null, file: !96, line: 14, type: !32, spFlags: DISPFlagDefinition, unit: !97, retainedNodes: !137)
// CHECK:STDOUT: !134 = !DILocalVariable(arg: 1, scope: !133, type: !30)
// CHECK:STDOUT: !136 = !DILocation(line: 14, column: 3, scope: !133)
// CHECK:STDOUT: !137 = !{!134}
// CHECK:STDOUT: !138 = distinct !DISubprogram(name: "f", linkageName: "_Cf:thunk:Z.Main:W2.Main", scope: null, file: !96, line: 14, type: !32, spFlags: DISPFlagDefinition, unit: !97, retainedNodes: !142)
// CHECK:STDOUT: !139 = !DILocalVariable(arg: 1, scope: !138, type: !30)
// CHECK:STDOUT: !141 = !DILocation(line: 14, column: 3, scope: !138)
// CHECK:STDOUT: !142 = !{!139}
// CHECK:STDOUT: !143 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.W2.Main", scope: null, file: !96, line: 12, type: !32, spFlags: DISPFlagDefinition, unit: !97, retainedNodes: !146)
// CHECK:STDOUT: !144 = !DILocalVariable(arg: 1, scope: !143, type: !30)
// CHECK:STDOUT: !145 = !DILocation(line: 12, column: 1, scope: !143)
// CHECK:STDOUT: !146 = !{!144}
// CHECK:STDOUT: !147 = distinct !DISubprogram(name: "Op", linkageName: "_COp.b954324baae6538d:core.SubobjectDestroy.Core", scope: null, file: !96, line: 12, type: !32, spFlags: DISPFlagDefinition, unit: !97, retainedNodes: !150)
// CHECK:STDOUT: !148 = !DILocalVariable(arg: 1, scope: !147, type: !30)
// CHECK:STDOUT: !149 = !DILocation(line: 12, column: 1, scope: !147)
// CHECK:STDOUT: !150 = !{!148}
// CHECK:STDOUT: !151 = distinct !DISubprogram(name: "f__carbon_thunk", linkageName: "_Cf__carbon_thunk.W2.Main", scope: null, file: !96, line: 14, type: !32, spFlags: DISPFlagDefinition, unit: !97, retainedNodes: !154)
// CHECK:STDOUT: !152 = !DILocalVariable(arg: 1, scope: !151, type: !30)
// CHECK:STDOUT: !153 = !DILocation(line: 14, column: 3, scope: !151)
// CHECK:STDOUT: !154 = !{!152}
// CHECK:STDOUT: !155 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ff24853a526ad6af", scope: null, file: !19, line: 32, type: !32, spFlags: DISPFlagDefinition, unit: !97, retainedNodes: !161)
// CHECK:STDOUT: !156 = !DILocalVariable(arg: 1, scope: !155, type: !30)
// CHECK:STDOUT: !159 = !DILocation(line: 34, column: 5, scope: !155)
// CHECK:STDOUT: !160 = !DILocation(line: 32, column: 1, scope: !155)
// CHECK:STDOUT: !161 = !{!156}
// CHECK:STDOUT: !162 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.2d682b12c0c20e08", scope: null, file: !19, line: 32, type: !32, spFlags: DISPFlagDefinition, unit: !97, retainedNodes: !168)
// CHECK:STDOUT: !163 = !DILocalVariable(arg: 1, scope: !162, type: !30)
// CHECK:STDOUT: !167 = !DILocation(line: 32, column: 1, scope: !162)
// CHECK:STDOUT: !168 = !{!163}
// CHECK:STDOUT: !169 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.057c6ba34801ecd4", scope: null, file: !19, line: 32, type: !32, spFlags: DISPFlagDefinition, unit: !97, retainedNodes: !175)
// CHECK:STDOUT: !170 = !DILocalVariable(arg: 1, scope: !169, type: !30)
// CHECK:STDOUT: !173 = !DILocation(line: 34, column: 5, scope: !169)
// CHECK:STDOUT: !174 = !DILocation(line: 32, column: 1, scope: !169)
// CHECK:STDOUT: !175 = !{!170}
// CHECK:STDOUT: !176 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.231427ffc7943d59", scope: null, file: !19, line: 32, type: !32, spFlags: DISPFlagDefinition, unit: !97, retainedNodes: !182)
// CHECK:STDOUT: !177 = !DILocalVariable(arg: 1, scope: !176, type: !30)
// CHECK:STDOUT: !180 = !DILocation(line: 34, column: 5, scope: !176)
// CHECK:STDOUT: !181 = !DILocation(line: 32, column: 1, scope: !176)
// CHECK:STDOUT: !182 = !{!177}
// CHECK:STDOUT: !183 = !{!"p1 _ZTSN6Carbon4Main2W2E", !89, i64 0}
// CHECK:STDOUT: !184 = !{!183, !183, i64 0}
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
// CHECK:STDOUT: @_ZTVN6Carbon4Main1WE = linkonce_odr dso_local constant { [5 x ptr] } { [5 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main1WE, ptr @_ZN6Carbon4Main1Z1fEv, ptr @_ZN1X1gEv, ptr @_ZNK6Carbon4Main1Z1KEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main1VE = linkonce_odr dso_local constant { [5 x ptr] } { [5 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main1VE, ptr @_ZN6Carbon4Main1V1fEv, ptr @_ZN6Carbon4Main1V1gEv, ptr @_ZNK6Carbon4Main1V1KEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main1ZE = linkonce_odr dso_local constant { [5 x ptr] } { [5 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main1ZE, ptr @_ZN6Carbon4Main1Z1fEv, ptr @_ZN1X1gEv, ptr @_ZNK6Carbon4Main1Z1KEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main2W2E = linkonce_odr dso_local constant { [5 x ptr] } { [5 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main2W2E, ptr @_ZN6Carbon4Main2W21fEv, ptr @_ZN1X1gEv, ptr @_ZNK6Carbon4Main1Z1KEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main2V2E = linkonce_odr dso_local constant { [5 x ptr] } { [5 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main2V2E, ptr @_ZN6Carbon4Main2V21fEv, ptr @_ZN1X1gEv, ptr @_ZNK6Carbon4Main1Z1KEv] }, comdat, align 8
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !91
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN1X1gEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !91
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_Cf.V.Main(ptr %self) #1 !dbg !188 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !191
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_Cg.V.Main(ptr %self) #1 !dbg !193 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !198
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CK.V.Main(ptr %self) #1 !dbg !200 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 4, !dbg !205
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CK.Z.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_Cf:thunk:X.Cpp:Z.Main"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_Cf:thunk:Z.Main:V.Main"(ptr %self) #2 !dbg !207 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.V.Main(ptr %self), !dbg !210
// CHECK:STDOUT:   ret void, !dbg !210
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr i32 @"_Cg:thunk:X.Cpp:V.Main"(ptr %self) #2 !dbg !212 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %V.g.call = call i32 @_Cg.V.Main(ptr %self), !dbg !215
// CHECK:STDOUT:   ret i32 %V.g.call, !dbg !215
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr i32 @"_CK:thunk:Z.Main:V.Main"(ptr %self) #2 !dbg !217 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %V.K.call = call i32 @_CK.V.Main(ptr %self), !dbg !220
// CHECK:STDOUT:   ret i32 %V.K.call, !dbg !220
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Z.Main"(ptr %self) #2 !dbg !222 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff24853a526ad6af(ptr %self), !dbg !224
// CHECK:STDOUT:   ret void, !dbg !224
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.de73a19002e400c9:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !226 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.base = getelementptr inbounds nuw { [8 x i8] }, ptr %self, i32 0, i32 0, !dbg !228
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2d682b12c0c20e08(ptr %.1.base), !dbg !228
// CHECK:STDOUT:   ret void, !dbg !228
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.680f7fa3ef86df7a:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !230 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.base = getelementptr inbounds nuw { [8 x i8] }, ptr %self, i32 0, i32 0, !dbg !232
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2d682b12c0c20e08(ptr %.1.base), !dbg !232
// CHECK:STDOUT:   ret void, !dbg !232
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_Cf__carbon_thunk.Z.Main(ptr noundef nonnull align 8 dereferenceable(8) %self) #3 !dbg !234 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.Z.Main(ptr %self), !dbg !237
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_Cf.Z.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CK__carbon_thunk.Z.Main(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !239 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Z.K.call.vtable = load ptr, ptr %self, align 8, !dbg !243
// CHECK:STDOUT:   %Z.K.call = getelementptr ptr, ptr %Z.K.call.vtable, i32 2, !dbg !243
// CHECK:STDOUT:   %Z.K.call.memptr.virtualfn = load ptr, ptr %Z.K.call, align 8, !dbg !243
// CHECK:STDOUT:   %Z.K.call1 = call i32 %Z.K.call.memptr.virtualfn(ptr %self), !dbg !243
// CHECK:STDOUT:   store i32 %Z.K.call1, ptr %_, align 4, !dbg !242
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.W.Main"(ptr %self) #2 !dbg !245 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.057c6ba34801ecd4(ptr %self), !dbg !247
// CHECK:STDOUT:   ret void, !dbg !247
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.c9256c774f756227:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !249 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.base = getelementptr inbounds nuw { { [8 x i8] } }, ptr %self, i32 0, i32 0, !dbg !251
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff24853a526ad6af(ptr %.1.base), !dbg !251
// CHECK:STDOUT:   ret void, !dbg !251
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6d881cddc537b10e:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !253 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.base = getelementptr inbounds nuw { { [8 x i8] } }, ptr %self, i32 0, i32 0, !dbg !255
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff24853a526ad6af(ptr %.1.base), !dbg !255
// CHECK:STDOUT:   ret void, !dbg !255
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.V.Main"(ptr %self) #2 !dbg !257 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ba29493887c5aafc(ptr %self), !dbg !259
// CHECK:STDOUT:   ret void, !dbg !259
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.3389f40af29894c4:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !261 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_9.1.base = getelementptr inbounds nuw { { { [8 x i8] } } }, ptr %self, i32 0, i32 0, !dbg !263
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.057c6ba34801ecd4(ptr %.loc6_9.1.base), !dbg !263
// CHECK:STDOUT:   ret void, !dbg !263
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.5544b57cacff8691:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !265 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_9.1.base = getelementptr inbounds nuw { { { [8 x i8] } } }, ptr %self, i32 0, i32 0, !dbg !267
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.057c6ba34801ecd4(ptr %.loc6_9.1.base), !dbg !267
// CHECK:STDOUT:   ret void, !dbg !267
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_Cf__carbon_thunk.V.Main(ptr noundef nonnull align 8 dereferenceable(8) %self) #3 !dbg !269 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.V.Main(ptr %self), !dbg !271
// CHECK:STDOUT:   ret void, !dbg !271
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_Cg__carbon_thunk.V.Main(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !273 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %V.g.call = call i32 @_Cg.V.Main(ptr %self), !dbg !276
// CHECK:STDOUT:   store i32 %V.g.call, ptr %_, align 4, !dbg !276
// CHECK:STDOUT:   ret void, !dbg !276
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CK__carbon_thunk.V.Main(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !278 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %V.K.call = call i32 @_CK.V.Main(ptr %self), !dbg !281
// CHECK:STDOUT:   store i32 %V.K.call, ptr %_, align 4, !dbg !281
// CHECK:STDOUT:   ret void, !dbg !281
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_Cf.V2.Main(ptr %self) #1 !dbg !283 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !286
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_Cf:thunk:Z.Main:W2.Main"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_Cf:thunk:W2.Main:V2.Main"(ptr %self) #2 !dbg !288 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.V2.Main(ptr %self), !dbg !291
// CHECK:STDOUT:   ret void, !dbg !291
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.W2.Main"(ptr %self) #2 !dbg !293 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.231427ffc7943d59(ptr %self), !dbg !295
// CHECK:STDOUT:   ret void, !dbg !295
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.b954324baae6538d:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !297 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.base = getelementptr inbounds nuw { { [8 x i8] } }, ptr %self, i32 0, i32 0, !dbg !299
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff24853a526ad6af(ptr %.1.base), !dbg !299
// CHECK:STDOUT:   ret void, !dbg !299
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_Cf__carbon_thunk.W2.Main(ptr noundef nonnull align 8 dereferenceable(8) %self) #3 !dbg !301 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.W2.Main(ptr %self), !dbg !304
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_Cf.W2.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.V2.Main"(ptr %self) #2 !dbg !306 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b212f359406fad1b(ptr %self), !dbg !308
// CHECK:STDOUT:   ret void, !dbg !308
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e5a72d49dc64ce59:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !310 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_10.1.base = getelementptr inbounds nuw { { { [8 x i8] } } }, ptr %self, i32 0, i32 0, !dbg !312
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.231427ffc7943d59(ptr %.loc13_10.1.base), !dbg !312
// CHECK:STDOUT:   ret void, !dbg !312
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.40dbd9b342c9a141:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !314 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_10.1.base = getelementptr inbounds nuw { { { [8 x i8] } } }, ptr %self, i32 0, i32 0, !dbg !316
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.231427ffc7943d59(ptr %.loc13_10.1.base), !dbg !316
// CHECK:STDOUT:   ret void, !dbg !316
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_Cf__carbon_thunk.V2.Main(ptr noundef nonnull align 8 dereferenceable(8) %self) #3 !dbg !318 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.V2.Main(ptr %self), !dbg !320
// CHECK:STDOUT:   ret void, !dbg !320
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallV.Main(ptr %v) #1 !dbg !322 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_4.2.base = getelementptr inbounds nuw { { { [8 x i8] } } }, ptr %v, i32 0, i32 0, !dbg !327
// CHECK:STDOUT:   %.loc19_4.3.base = getelementptr inbounds nuw { { [8 x i8] } }, ptr %.loc19_4.2.base, i32 0, i32 0, !dbg !327
// CHECK:STDOUT:   %.loc19_4.4.base = getelementptr inbounds nuw { [8 x i8] }, ptr %.loc19_4.3.base, i32 0, i32 0, !dbg !327
// CHECK:STDOUT:   call void @_ZN1X5CallFEv(ptr %.loc19_4.4.base), !dbg !327
// CHECK:STDOUT:   %.loc20_11.2.base = getelementptr inbounds nuw { { { [8 x i8] } } }, ptr %v, i32 0, i32 0, !dbg !328
// CHECK:STDOUT:   %.loc20_11.3.base = getelementptr inbounds nuw { { [8 x i8] } }, ptr %.loc20_11.2.base, i32 0, i32 0, !dbg !328
// CHECK:STDOUT:   %.loc20_11.4.base = getelementptr inbounds nuw { [8 x i8] }, ptr %.loc20_11.3.base, i32 0, i32 0, !dbg !328
// CHECK:STDOUT:   %X.CallG.call = call i32 @_ZN1X5CallGEv(ptr %.loc20_11.4.base), !dbg !328
// CHECK:STDOUT:   ret i32 %X.CallG.call, !dbg !329
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN1X5CallFEv(ptr noundef nonnull align 8 dereferenceable(8) %this) #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !91
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %vtable = load ptr, ptr %this1, align 8, !tbaa !388
// CHECK:STDOUT:   %vfn = getelementptr inbounds ptr, ptr %vtable, i64 0
// CHECK:STDOUT:   %0 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   call void %0(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN1X5CallGEv(ptr noundef nonnull align 8 dereferenceable(8) %this) #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !91
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %vtable = load ptr, ptr %this1, align 8, !tbaa !388
// CHECK:STDOUT:   %vfn = getelementptr inbounds ptr, ptr %vtable, i64 1
// CHECK:STDOUT:   %0 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   %call = call noundef i32 %0(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallKThroughW.Main(ptr %w) #1 !dbg !331 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_11.2.base = getelementptr inbounds nuw { { [8 x i8] } }, ptr %w, i32 0, i32 0, !dbg !336
// CHECK:STDOUT:   %Z.K.call.vtable = load ptr, ptr %.loc24_11.2.base, align 8, !dbg !336
// CHECK:STDOUT:   %Z.K.call = getelementptr ptr, ptr %Z.K.call.vtable, i32 2, !dbg !336
// CHECK:STDOUT:   %Z.K.call.memptr.virtualfn = load ptr, ptr %Z.K.call, align 8, !dbg !336
// CHECK:STDOUT:   %Z.K.call1 = call i32 %Z.K.call.memptr.virtualfn(ptr %.loc24_11.2.base), !dbg !336
// CHECK:STDOUT:   ret i32 %Z.K.call1, !dbg !337
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallV2.Main(ptr %v) #1 !dbg !339 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc28_4.2.base = getelementptr inbounds nuw { { { [8 x i8] } } }, ptr %v, i32 0, i32 0, !dbg !342
// CHECK:STDOUT:   %.loc28_4.3.base = getelementptr inbounds nuw { { [8 x i8] } }, ptr %.loc28_4.2.base, i32 0, i32 0, !dbg !342
// CHECK:STDOUT:   %.loc28_4.4.base = getelementptr inbounds nuw { [8 x i8] }, ptr %.loc28_4.3.base, i32 0, i32 0, !dbg !342
// CHECK:STDOUT:   call void @_ZN1X5CallFEv(ptr %.loc28_4.4.base), !dbg !342
// CHECK:STDOUT:   ret void, !dbg !343
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ff24853a526ad6af(ptr %t) #1 !dbg !345 {
// CHECK:STDOUT:   call void @"_COp.680f7fa3ef86df7a:core.SubobjectDestroy.Core"(ptr %t), !dbg !349
// CHECK:STDOUT:   ret void, !dbg !350
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.2d682b12c0c20e08(ptr %t) #1 !dbg !352 {
// CHECK:STDOUT:   ret void, !dbg !357
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.057c6ba34801ecd4(ptr %t) #1 !dbg !359 {
// CHECK:STDOUT:   call void @"_COp.6d881cddc537b10e:core.SubobjectDestroy.Core"(ptr %t), !dbg !363
// CHECK:STDOUT:   ret void, !dbg !364
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ba29493887c5aafc(ptr %t) #1 !dbg !366 {
// CHECK:STDOUT:   call void @"_COp.5544b57cacff8691:core.SubobjectDestroy.Core"(ptr %t), !dbg !370
// CHECK:STDOUT:   ret void, !dbg !371
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.231427ffc7943d59(ptr %t) #1 !dbg !373 {
// CHECK:STDOUT:   call void @"_COp.b954324baae6538d:core.SubobjectDestroy.Core"(ptr %t), !dbg !377
// CHECK:STDOUT:   ret void, !dbg !378
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.b212f359406fad1b(ptr %t) #1 !dbg !380 {
// CHECK:STDOUT:   call void @"_COp.40dbd9b342c9a141:core.SubobjectDestroy.Core"(ptr %t), !dbg !384
// CHECK:STDOUT:   ret void, !dbg !385
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4Main1Z1fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !93
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_Cf__carbon_thunk.Z.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main1Z1KEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !93
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_CK__carbon_thunk.Z.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4Main1V1fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !390
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_Cf__carbon_thunk.V.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZN6Carbon4Main1V1gEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !390
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_Cg__carbon_thunk.V.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main1V1KEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !390
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_CK__carbon_thunk.V.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4Main2W21fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !184
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_Cf__carbon_thunk.W2.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4Main2V21fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !394
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_Cf__carbon_thunk.V2.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), { 0, 1, 2, 4, 3 }
// CHECK:STDOUT: uselistorder ptr @_ZN1X1gEv, { 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.ff24853a526ad6af, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.2d682b12c0c20e08, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.057c6ba34801ecd4, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.231427ffc7943d59, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZN6Carbon4Main1Z1fEv, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_ZNK6Carbon4Main1Z1KEv, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nounwind }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!187}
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
// CHECK:STDOUT: !19 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !27 = !DIFile(filename: "base.carbon", directory: "")
// CHECK:STDOUT: !29 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !30 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !31 = !{null, !30}
// CHECK:STDOUT: !32 = !DISubroutineType(types: !31)
// CHECK:STDOUT: !33 = !{!29, !30}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !35 = !{null, !30, !29}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !89 = !{!"any pointer", !7, i64 0}
// CHECK:STDOUT: !90 = !{!"p1 _ZTS1X", !89, i64 0}
// CHECK:STDOUT: !91 = !{!90, !90, i64 0}
// CHECK:STDOUT: !92 = !{!"p1 _ZTSN6Carbon4Main1ZE", !89, i64 0}
// CHECK:STDOUT: !93 = !{!92, !92, i64 0}
// CHECK:STDOUT: !96 = !DIFile(filename: "middle.carbon", directory: "")
// CHECK:STDOUT: !183 = !{!"p1 _ZTSN6Carbon4Main2W2E", !89, i64 0}
// CHECK:STDOUT: !184 = !{!183, !183, i64 0}
// CHECK:STDOUT: !186 = !DIFile(filename: "top.carbon", directory: "")
// CHECK:STDOUT: !187 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !186, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !188 = distinct !DISubprogram(name: "f", linkageName: "_Cf.V.Main", scope: null, file: !186, line: 8, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !192)
// CHECK:STDOUT: !189 = !DILocalVariable(arg: 1, scope: !188, type: !30)
// CHECK:STDOUT: !191 = !DILocation(line: 8, column: 3, scope: !188)
// CHECK:STDOUT: !192 = !{!189}
// CHECK:STDOUT: !193 = distinct !DISubprogram(name: "g", linkageName: "_Cg.V.Main", scope: null, file: !186, line: 9, type: !34, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !199)
// CHECK:STDOUT: !194 = !DILocalVariable(arg: 1, scope: !193, type: !30)
// CHECK:STDOUT: !198 = !DILocation(line: 9, column: 39, scope: !193)
// CHECK:STDOUT: !199 = !{!194}
// CHECK:STDOUT: !200 = distinct !DISubprogram(name: "K", linkageName: "_CK.V.Main", scope: null, file: !186, line: 10, type: !34, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !206)
// CHECK:STDOUT: !201 = !DILocalVariable(arg: 1, scope: !200, type: !30)
// CHECK:STDOUT: !205 = !DILocation(line: 10, column: 39, scope: !200)
// CHECK:STDOUT: !206 = !{!201}
// CHECK:STDOUT: !207 = distinct !DISubprogram(name: "f", linkageName: "_Cf:thunk:Z.Main:V.Main", scope: null, file: !186, line: 8, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !211)
// CHECK:STDOUT: !208 = !DILocalVariable(arg: 1, scope: !207, type: !30)
// CHECK:STDOUT: !210 = !DILocation(line: 8, column: 3, scope: !207)
// CHECK:STDOUT: !211 = !{!208}
// CHECK:STDOUT: !212 = distinct !DISubprogram(name: "g", linkageName: "_Cg:thunk:X.Cpp:V.Main", scope: null, file: !186, line: 9, type: !34, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !216)
// CHECK:STDOUT: !213 = !DILocalVariable(arg: 1, scope: !212, type: !30)
// CHECK:STDOUT: !215 = !DILocation(line: 9, column: 3, scope: !212)
// CHECK:STDOUT: !216 = !{!213}
// CHECK:STDOUT: !217 = distinct !DISubprogram(name: "K", linkageName: "_CK:thunk:Z.Main:V.Main", scope: null, file: !186, line: 10, type: !34, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !221)
// CHECK:STDOUT: !218 = !DILocalVariable(arg: 1, scope: !217, type: !30)
// CHECK:STDOUT: !220 = !DILocation(line: 10, column: 3, scope: !217)
// CHECK:STDOUT: !221 = !{!218}
// CHECK:STDOUT: !222 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.Z.Main", scope: null, file: !27, line: 4, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !225)
// CHECK:STDOUT: !223 = !DILocalVariable(arg: 1, scope: !222, type: !30)
// CHECK:STDOUT: !224 = !DILocation(line: 4, column: 1, scope: !222)
// CHECK:STDOUT: !225 = !{!223}
// CHECK:STDOUT: !226 = distinct !DISubprogram(name: "Op", linkageName: "_COp.de73a19002e400c9:core.SubobjectDestroy.Core", scope: null, file: !27, line: 4, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !229)
// CHECK:STDOUT: !227 = !DILocalVariable(arg: 1, scope: !226, type: !30)
// CHECK:STDOUT: !228 = !DILocation(line: 4, column: 1, scope: !226)
// CHECK:STDOUT: !229 = !{!227}
// CHECK:STDOUT: !230 = distinct !DISubprogram(name: "Op", linkageName: "_COp.680f7fa3ef86df7a:core.SubobjectDestroy.Core", scope: null, file: !27, line: 4, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !233)
// CHECK:STDOUT: !231 = !DILocalVariable(arg: 1, scope: !230, type: !30)
// CHECK:STDOUT: !232 = !DILocation(line: 4, column: 1, scope: !230)
// CHECK:STDOUT: !233 = !{!231}
// CHECK:STDOUT: !234 = distinct !DISubprogram(name: "f__carbon_thunk", linkageName: "_Cf__carbon_thunk.Z.Main", scope: null, file: !186, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !238)
// CHECK:STDOUT: !235 = !DILocalVariable(arg: 1, scope: !234, type: !30)
// CHECK:STDOUT: !237 = !DILocation(line: 4294967295, scope: !234)
// CHECK:STDOUT: !238 = !{!235}
// CHECK:STDOUT: !239 = distinct !DISubprogram(name: "K__carbon_thunk", linkageName: "_CK__carbon_thunk.Z.Main", scope: null, file: !186, type: !36, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !244)
// CHECK:STDOUT: !240 = !DILocalVariable(arg: 1, scope: !239, type: !30)
// CHECK:STDOUT: !241 = !DILocalVariable(arg: 2, scope: !239, type: !29)
// CHECK:STDOUT: !242 = !DILocation(line: 0, scope: !239)
// CHECK:STDOUT: !243 = !DILocation(line: 4294967295, scope: !239)
// CHECK:STDOUT: !244 = !{!240, !241}
// CHECK:STDOUT: !245 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.W.Main", scope: null, file: !96, line: 7, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !248)
// CHECK:STDOUT: !246 = !DILocalVariable(arg: 1, scope: !245, type: !30)
// CHECK:STDOUT: !247 = !DILocation(line: 7, column: 1, scope: !245)
// CHECK:STDOUT: !248 = !{!246}
// CHECK:STDOUT: !249 = distinct !DISubprogram(name: "Op", linkageName: "_COp.c9256c774f756227:core.SubobjectDestroy.Core", scope: null, file: !96, line: 7, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !252)
// CHECK:STDOUT: !250 = !DILocalVariable(arg: 1, scope: !249, type: !30)
// CHECK:STDOUT: !251 = !DILocation(line: 7, column: 1, scope: !249)
// CHECK:STDOUT: !252 = !{!250}
// CHECK:STDOUT: !253 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6d881cddc537b10e:core.SubobjectDestroy.Core", scope: null, file: !96, line: 7, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !256)
// CHECK:STDOUT: !254 = !DILocalVariable(arg: 1, scope: !253, type: !30)
// CHECK:STDOUT: !255 = !DILocation(line: 7, column: 1, scope: !253)
// CHECK:STDOUT: !256 = !{!254}
// CHECK:STDOUT: !257 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.V.Main", scope: null, file: !186, line: 6, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !260)
// CHECK:STDOUT: !258 = !DILocalVariable(arg: 1, scope: !257, type: !30)
// CHECK:STDOUT: !259 = !DILocation(line: 6, column: 1, scope: !257)
// CHECK:STDOUT: !260 = !{!258}
// CHECK:STDOUT: !261 = distinct !DISubprogram(name: "Op", linkageName: "_COp.3389f40af29894c4:core.SubobjectDestroy.Core", scope: null, file: !186, line: 6, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !264)
// CHECK:STDOUT: !262 = !DILocalVariable(arg: 1, scope: !261, type: !30)
// CHECK:STDOUT: !263 = !DILocation(line: 6, column: 1, scope: !261)
// CHECK:STDOUT: !264 = !{!262}
// CHECK:STDOUT: !265 = distinct !DISubprogram(name: "Op", linkageName: "_COp.5544b57cacff8691:core.SubobjectDestroy.Core", scope: null, file: !186, line: 6, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !268)
// CHECK:STDOUT: !266 = !DILocalVariable(arg: 1, scope: !265, type: !30)
// CHECK:STDOUT: !267 = !DILocation(line: 6, column: 1, scope: !265)
// CHECK:STDOUT: !268 = !{!266}
// CHECK:STDOUT: !269 = distinct !DISubprogram(name: "f__carbon_thunk", linkageName: "_Cf__carbon_thunk.V.Main", scope: null, file: !186, line: 8, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !272)
// CHECK:STDOUT: !270 = !DILocalVariable(arg: 1, scope: !269, type: !30)
// CHECK:STDOUT: !271 = !DILocation(line: 8, column: 3, scope: !269)
// CHECK:STDOUT: !272 = !{!270}
// CHECK:STDOUT: !273 = distinct !DISubprogram(name: "g__carbon_thunk", linkageName: "_Cg__carbon_thunk.V.Main", scope: null, file: !186, line: 9, type: !36, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !277)
// CHECK:STDOUT: !274 = !DILocalVariable(arg: 1, scope: !273, type: !30)
// CHECK:STDOUT: !275 = !DILocalVariable(arg: 2, scope: !273, type: !29)
// CHECK:STDOUT: !276 = !DILocation(line: 9, column: 3, scope: !273)
// CHECK:STDOUT: !277 = !{!274, !275}
// CHECK:STDOUT: !278 = distinct !DISubprogram(name: "K__carbon_thunk", linkageName: "_CK__carbon_thunk.V.Main", scope: null, file: !186, line: 10, type: !36, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !282)
// CHECK:STDOUT: !279 = !DILocalVariable(arg: 1, scope: !278, type: !30)
// CHECK:STDOUT: !280 = !DILocalVariable(arg: 2, scope: !278, type: !29)
// CHECK:STDOUT: !281 = !DILocation(line: 10, column: 3, scope: !278)
// CHECK:STDOUT: !282 = !{!279, !280}
// CHECK:STDOUT: !283 = distinct !DISubprogram(name: "f", linkageName: "_Cf.V2.Main", scope: null, file: !186, line: 15, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !287)
// CHECK:STDOUT: !284 = !DILocalVariable(arg: 1, scope: !283, type: !30)
// CHECK:STDOUT: !286 = !DILocation(line: 15, column: 3, scope: !283)
// CHECK:STDOUT: !287 = !{!284}
// CHECK:STDOUT: !288 = distinct !DISubprogram(name: "f", linkageName: "_Cf:thunk:W2.Main:V2.Main", scope: null, file: !186, line: 15, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !292)
// CHECK:STDOUT: !289 = !DILocalVariable(arg: 1, scope: !288, type: !30)
// CHECK:STDOUT: !291 = !DILocation(line: 15, column: 3, scope: !288)
// CHECK:STDOUT: !292 = !{!289}
// CHECK:STDOUT: !293 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.W2.Main", scope: null, file: !96, line: 12, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !296)
// CHECK:STDOUT: !294 = !DILocalVariable(arg: 1, scope: !293, type: !30)
// CHECK:STDOUT: !295 = !DILocation(line: 12, column: 1, scope: !293)
// CHECK:STDOUT: !296 = !{!294}
// CHECK:STDOUT: !297 = distinct !DISubprogram(name: "Op", linkageName: "_COp.b954324baae6538d:core.SubobjectDestroy.Core", scope: null, file: !96, line: 12, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !300)
// CHECK:STDOUT: !298 = !DILocalVariable(arg: 1, scope: !297, type: !30)
// CHECK:STDOUT: !299 = !DILocation(line: 12, column: 1, scope: !297)
// CHECK:STDOUT: !300 = !{!298}
// CHECK:STDOUT: !301 = distinct !DISubprogram(name: "f__carbon_thunk", linkageName: "_Cf__carbon_thunk.W2.Main", scope: null, file: !186, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !305)
// CHECK:STDOUT: !302 = !DILocalVariable(arg: 1, scope: !301, type: !30)
// CHECK:STDOUT: !304 = !DILocation(line: 4294967295, scope: !301)
// CHECK:STDOUT: !305 = !{!302}
// CHECK:STDOUT: !306 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.V2.Main", scope: null, file: !186, line: 13, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !309)
// CHECK:STDOUT: !307 = !DILocalVariable(arg: 1, scope: !306, type: !30)
// CHECK:STDOUT: !308 = !DILocation(line: 13, column: 1, scope: !306)
// CHECK:STDOUT: !309 = !{!307}
// CHECK:STDOUT: !310 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e5a72d49dc64ce59:core.SubobjectDestroy.Core", scope: null, file: !186, line: 13, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !313)
// CHECK:STDOUT: !311 = !DILocalVariable(arg: 1, scope: !310, type: !30)
// CHECK:STDOUT: !312 = !DILocation(line: 13, column: 1, scope: !310)
// CHECK:STDOUT: !313 = !{!311}
// CHECK:STDOUT: !314 = distinct !DISubprogram(name: "Op", linkageName: "_COp.40dbd9b342c9a141:core.SubobjectDestroy.Core", scope: null, file: !186, line: 13, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !317)
// CHECK:STDOUT: !315 = !DILocalVariable(arg: 1, scope: !314, type: !30)
// CHECK:STDOUT: !316 = !DILocation(line: 13, column: 1, scope: !314)
// CHECK:STDOUT: !317 = !{!315}
// CHECK:STDOUT: !318 = distinct !DISubprogram(name: "f__carbon_thunk", linkageName: "_Cf__carbon_thunk.V2.Main", scope: null, file: !186, line: 15, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !321)
// CHECK:STDOUT: !319 = !DILocalVariable(arg: 1, scope: !318, type: !30)
// CHECK:STDOUT: !320 = !DILocation(line: 15, column: 3, scope: !318)
// CHECK:STDOUT: !321 = !{!319}
// CHECK:STDOUT: !322 = distinct !DISubprogram(name: "CallV", linkageName: "_CCallV.Main", scope: null, file: !186, line: 18, type: !34, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !330)
// CHECK:STDOUT: !323 = !DILocalVariable(arg: 1, scope: !322, type: !30)
// CHECK:STDOUT: !327 = !DILocation(line: 19, column: 3, scope: !322)
// CHECK:STDOUT: !328 = !DILocation(line: 20, column: 10, scope: !322)
// CHECK:STDOUT: !329 = !DILocation(line: 20, column: 3, scope: !322)
// CHECK:STDOUT: !330 = !{!323}
// CHECK:STDOUT: !331 = distinct !DISubprogram(name: "CallKThroughW", linkageName: "_CCallKThroughW.Main", scope: null, file: !186, line: 23, type: !34, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !338)
// CHECK:STDOUT: !332 = !DILocalVariable(arg: 1, scope: !331, type: !30)
// CHECK:STDOUT: !336 = !DILocation(line: 24, column: 10, scope: !331)
// CHECK:STDOUT: !337 = !DILocation(line: 24, column: 3, scope: !331)
// CHECK:STDOUT: !338 = !{!332}
// CHECK:STDOUT: !339 = distinct !DISubprogram(name: "CallV2", linkageName: "_CCallV2.Main", scope: null, file: !186, line: 27, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !344)
// CHECK:STDOUT: !340 = !DILocalVariable(arg: 1, scope: !339, type: !30)
// CHECK:STDOUT: !342 = !DILocation(line: 28, column: 3, scope: !339)
// CHECK:STDOUT: !343 = !DILocation(line: 27, column: 1, scope: !339)
// CHECK:STDOUT: !344 = !{!340}
// CHECK:STDOUT: !345 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ff24853a526ad6af", scope: null, file: !19, line: 32, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !351)
// CHECK:STDOUT: !346 = !DILocalVariable(arg: 1, scope: !345, type: !30)
// CHECK:STDOUT: !349 = !DILocation(line: 34, column: 5, scope: !345)
// CHECK:STDOUT: !350 = !DILocation(line: 32, column: 1, scope: !345)
// CHECK:STDOUT: !351 = !{!346}
// CHECK:STDOUT: !352 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.2d682b12c0c20e08", scope: null, file: !19, line: 32, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !358)
// CHECK:STDOUT: !353 = !DILocalVariable(arg: 1, scope: !352, type: !30)
// CHECK:STDOUT: !357 = !DILocation(line: 32, column: 1, scope: !352)
// CHECK:STDOUT: !358 = !{!353}
// CHECK:STDOUT: !359 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.057c6ba34801ecd4", scope: null, file: !19, line: 32, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !365)
// CHECK:STDOUT: !360 = !DILocalVariable(arg: 1, scope: !359, type: !30)
// CHECK:STDOUT: !363 = !DILocation(line: 34, column: 5, scope: !359)
// CHECK:STDOUT: !364 = !DILocation(line: 32, column: 1, scope: !359)
// CHECK:STDOUT: !365 = !{!360}
// CHECK:STDOUT: !366 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ba29493887c5aafc", scope: null, file: !19, line: 32, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !372)
// CHECK:STDOUT: !367 = !DILocalVariable(arg: 1, scope: !366, type: !30)
// CHECK:STDOUT: !370 = !DILocation(line: 34, column: 5, scope: !366)
// CHECK:STDOUT: !371 = !DILocation(line: 32, column: 1, scope: !366)
// CHECK:STDOUT: !372 = !{!367}
// CHECK:STDOUT: !373 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.231427ffc7943d59", scope: null, file: !19, line: 32, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !379)
// CHECK:STDOUT: !374 = !DILocalVariable(arg: 1, scope: !373, type: !30)
// CHECK:STDOUT: !377 = !DILocation(line: 34, column: 5, scope: !373)
// CHECK:STDOUT: !378 = !DILocation(line: 32, column: 1, scope: !373)
// CHECK:STDOUT: !379 = !{!374}
// CHECK:STDOUT: !380 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.b212f359406fad1b", scope: null, file: !19, line: 32, type: !32, spFlags: DISPFlagDefinition, unit: !187, retainedNodes: !386)
// CHECK:STDOUT: !381 = !DILocalVariable(arg: 1, scope: !380, type: !30)
// CHECK:STDOUT: !384 = !DILocation(line: 34, column: 5, scope: !380)
// CHECK:STDOUT: !385 = !DILocation(line: 32, column: 1, scope: !380)
// CHECK:STDOUT: !386 = !{!381}
// CHECK:STDOUT: !387 = !{!"vtable pointer", !6, i64 0}
// CHECK:STDOUT: !388 = !{!387, !387, i64 0}
// CHECK:STDOUT: !389 = !{!"p1 _ZTSN6Carbon4Main1VE", !89, i64 0}
// CHECK:STDOUT: !390 = !{!389, !389, i64 0}
// CHECK:STDOUT: !393 = !{!"p1 _ZTSN6Carbon4Main2V2E", !89, i64 0}
// CHECK:STDOUT: !394 = !{!393, !393, i64 0}
// CHECK:STDOUT:
