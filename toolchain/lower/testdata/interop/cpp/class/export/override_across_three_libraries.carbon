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
// CHECK:STDOUT:   %Z.K.call = call ptr @llvm.load.relative.i32(ptr %Z.K.call.vtable, i32 8), !dbg !73
// CHECK:STDOUT:   %Z.K.call1 = call i32 %Z.K.call(ptr %self), !dbg !73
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
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: read)
// CHECK:STDOUT: declare ptr @llvm.load.relative.i32(ptr, i32) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4Main1Z1fEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #5 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !93
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_Cf__carbon_thunk.Z.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main1Z1KEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #5 align 2 {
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
// CHECK:STDOUT: attributes #4 = { nocallback nofree nosync nounwind willreturn memory(argmem: read) }
// CHECK:STDOUT: attributes #5 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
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
// CHECK:STDOUT: $_ZTI1X = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS1X = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV1X = linkonce_odr dso_local constant { [4 x ptr] } { [4 x ptr] [ptr null, ptr @_ZTI1X, ptr @_ZN1X1fEv, ptr @_ZN1X1gEv] }, comdat, align 8
// CHECK:STDOUT: @"_CZ.Main.$vtable" = external unnamed_addr constant ptr
// CHECK:STDOUT: @"_CW.Main.$vtable" = unnamed_addr constant [3 x i32] [i32 trunc (i64 sub (i64 ptrtoint (ptr @"_Cf:thunk:X.Cpp:Z.Main" to i64), i64 ptrtoint (ptr @"_CW.Main.$vtable" to i64)) to i32), i32 trunc (i64 sub (i64 ptrtoint (ptr @_ZN1X1gEv to i64), i64 ptrtoint (ptr @"_CW.Main.$vtable" to i64)) to i32), i32 trunc (i64 sub (i64 ptrtoint (ptr @_CK.Z.Main to i64), i64 ptrtoint (ptr @"_CW.Main.$vtable" to i64)) to i32)]
// CHECK:STDOUT: @"_CW2.Main.$vtable" = unnamed_addr constant [3 x i32] [i32 trunc (i64 sub (i64 ptrtoint (ptr @"_Cf:thunk:Z.Main:W2.Main" to i64), i64 ptrtoint (ptr @"_CW2.Main.$vtable" to i64)) to i32), i32 trunc (i64 sub (i64 ptrtoint (ptr @_ZN1X1gEv to i64), i64 ptrtoint (ptr @"_CW2.Main.$vtable" to i64)) to i32), i32 trunc (i64 sub (i64 ptrtoint (ptr @_CK.Z.Main to i64), i64 ptrtoint (ptr @"_CW2.Main.$vtable" to i64)) to i32)]
// CHECK:STDOUT: @_ZTI1X = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS1X }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv117__class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS1X = linkonce_odr dso_local constant [3 x i8] c"1X\00", comdat, align 1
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
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_Cf.W2.Main(ptr %self) #1 !dbg !98 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !101
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_Cf:thunk:Z.Main:W2.Main"(ptr %self) #2 !dbg !103 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.W2.Main(ptr %self), !dbg !106
// CHECK:STDOUT:   ret void, !dbg !106
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nounwind }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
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
// CHECK:STDOUT: !30 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !31 = !{null, !30}
// CHECK:STDOUT: !32 = !DISubroutineType(types: !31)
// CHECK:STDOUT: !89 = !{!"any pointer", !7, i64 0}
// CHECK:STDOUT: !90 = !{!"p1 _ZTS1X", !89, i64 0}
// CHECK:STDOUT: !91 = !{!90, !90, i64 0}
// CHECK:STDOUT: !96 = !DIFile(filename: "middle.carbon", directory: "")
// CHECK:STDOUT: !97 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !96, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !98 = distinct !DISubprogram(name: "f", linkageName: "_Cf.W2.Main", scope: null, file: !96, line: 14, type: !32, spFlags: DISPFlagDefinition, unit: !97, retainedNodes: !102)
// CHECK:STDOUT: !99 = !DILocalVariable(arg: 1, scope: !98, type: !30)
// CHECK:STDOUT: !101 = !DILocation(line: 14, column: 3, scope: !98)
// CHECK:STDOUT: !102 = !{!99}
// CHECK:STDOUT: !103 = distinct !DISubprogram(name: "f", linkageName: "_Cf:thunk:Z.Main:W2.Main", scope: null, file: !96, line: 14, type: !32, spFlags: DISPFlagDefinition, unit: !97, retainedNodes: !107)
// CHECK:STDOUT: !104 = !DILocalVariable(arg: 1, scope: !103, type: !30)
// CHECK:STDOUT: !106 = !DILocation(line: 14, column: 3, scope: !103)
// CHECK:STDOUT: !107 = !{!104}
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
// CHECK:STDOUT: $_ZTI1X = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS1X = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV1X = linkonce_odr dso_local constant { [4 x ptr] } { [4 x ptr] [ptr null, ptr @_ZTI1X, ptr @_ZN1X1fEv, ptr @_ZN1X1gEv] }, comdat, align 8
// CHECK:STDOUT: @"_CW.Main.$vtable" = external unnamed_addr constant ptr
// CHECK:STDOUT: @"_CV.Main.$vtable" = unnamed_addr constant [3 x i32] [i32 trunc (i64 sub (i64 ptrtoint (ptr @"_Cf:thunk:Z.Main:V.Main" to i64), i64 ptrtoint (ptr @"_CV.Main.$vtable" to i64)) to i32), i32 trunc (i64 sub (i64 ptrtoint (ptr @"_Cg:thunk:X.Cpp:V.Main" to i64), i64 ptrtoint (ptr @"_CV.Main.$vtable" to i64)) to i32), i32 trunc (i64 sub (i64 ptrtoint (ptr @"_CK:thunk:Z.Main:V.Main" to i64), i64 ptrtoint (ptr @"_CV.Main.$vtable" to i64)) to i32)]
// CHECK:STDOUT: @"_CW2.Main.$vtable" = external unnamed_addr constant ptr
// CHECK:STDOUT: @"_CV2.Main.$vtable" = unnamed_addr constant [3 x i32] [i32 trunc (i64 sub (i64 ptrtoint (ptr @"_Cf:thunk:W2.Main:V2.Main" to i64), i64 ptrtoint (ptr @"_CV2.Main.$vtable" to i64)) to i32), i32 trunc (i64 sub (i64 ptrtoint (ptr @_ZN1X1gEv to i64), i64 ptrtoint (ptr @"_CV2.Main.$vtable" to i64)) to i32), i32 trunc (i64 sub (i64 ptrtoint (ptr @_CK.Z.Main to i64), i64 ptrtoint (ptr @"_CV2.Main.$vtable" to i64)) to i32)]
// CHECK:STDOUT: @"_CZ.Main.$vtable" = external unnamed_addr constant ptr
// CHECK:STDOUT: @_ZTI1X = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS1X }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv117__class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS1X = linkonce_odr dso_local constant [3 x i8] c"1X\00", comdat, align 1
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
// CHECK:STDOUT: define void @_Cf.V.Main(ptr %self) #1 !dbg !110 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !113
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_Cg.V.Main(ptr %self) #1 !dbg !115 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !120
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CK.V.Main(ptr %self) #1 !dbg !122 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 4, !dbg !127
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CK.Z.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_Cf:thunk:X.Cpp:Z.Main"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_Cf:thunk:Z.Main:V.Main"(ptr %self) #2 !dbg !129 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.V.Main(ptr %self), !dbg !132
// CHECK:STDOUT:   ret void, !dbg !132
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr i32 @"_Cg:thunk:X.Cpp:V.Main"(ptr %self) #2 !dbg !134 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %V.g.call = call i32 @_Cg.V.Main(ptr %self), !dbg !137
// CHECK:STDOUT:   ret i32 %V.g.call, !dbg !137
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr i32 @"_CK:thunk:Z.Main:V.Main"(ptr %self) #2 !dbg !139 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %V.K.call = call i32 @_CK.V.Main(ptr %self), !dbg !142
// CHECK:STDOUT:   ret i32 %V.K.call, !dbg !142
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_Cf.V2.Main(ptr %self) #1 !dbg !144 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !147
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_Cf:thunk:Z.Main:W2.Main"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_Cf:thunk:W2.Main:V2.Main"(ptr %self) #2 !dbg !149 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.V2.Main(ptr %self), !dbg !152
// CHECK:STDOUT:   ret void, !dbg !152
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallV.Main(ptr %v) #1 !dbg !154 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_4.2.base = getelementptr inbounds nuw { { { [8 x i8] } } }, ptr %v, i32 0, i32 0, !dbg !159
// CHECK:STDOUT:   %.loc19_4.3.base = getelementptr inbounds nuw { { [8 x i8] } }, ptr %.loc19_4.2.base, i32 0, i32 0, !dbg !159
// CHECK:STDOUT:   %.loc19_4.4.base = getelementptr inbounds nuw { [8 x i8] }, ptr %.loc19_4.3.base, i32 0, i32 0, !dbg !159
// CHECK:STDOUT:   call void @_ZN1X5CallFEv(ptr %.loc19_4.4.base), !dbg !159
// CHECK:STDOUT:   %.loc20_11.2.base = getelementptr inbounds nuw { { { [8 x i8] } } }, ptr %v, i32 0, i32 0, !dbg !160
// CHECK:STDOUT:   %.loc20_11.3.base = getelementptr inbounds nuw { { [8 x i8] } }, ptr %.loc20_11.2.base, i32 0, i32 0, !dbg !160
// CHECK:STDOUT:   %.loc20_11.4.base = getelementptr inbounds nuw { [8 x i8] }, ptr %.loc20_11.3.base, i32 0, i32 0, !dbg !160
// CHECK:STDOUT:   %X.CallG.call = call i32 @_ZN1X5CallGEv(ptr %.loc20_11.4.base), !dbg !160
// CHECK:STDOUT:   ret i32 %X.CallG.call, !dbg !161
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Z.Main"(ptr %self) #2 !dbg !163 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff24853a526ad6af(ptr %self), !dbg !165
// CHECK:STDOUT:   ret void, !dbg !165
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.de73a19002e400c9:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !167 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.base = getelementptr inbounds nuw { [8 x i8] }, ptr %self, i32 0, i32 0, !dbg !169
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2d682b12c0c20e08(ptr %.1.base), !dbg !169
// CHECK:STDOUT:   ret void, !dbg !169
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.680f7fa3ef86df7a:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !171 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.base = getelementptr inbounds nuw { [8 x i8] }, ptr %self, i32 0, i32 0, !dbg !173
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2d682b12c0c20e08(ptr %.1.base), !dbg !173
// CHECK:STDOUT:   ret void, !dbg !173
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_Cf__carbon_thunk.Z.Main(ptr noundef nonnull align 8 dereferenceable(8) %self) #3 !dbg !175 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.Z.Main(ptr %self), !dbg !178
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_Cf.Z.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CK__carbon_thunk.Z.Main(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !180 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Z.K.call.vtable = load ptr, ptr %self, align 8, !dbg !184
// CHECK:STDOUT:   %Z.K.call = call ptr @llvm.load.relative.i32(ptr %Z.K.call.vtable, i32 8), !dbg !184
// CHECK:STDOUT:   %Z.K.call1 = call i32 %Z.K.call(ptr %self), !dbg !184
// CHECK:STDOUT:   store i32 %Z.K.call1, ptr %_, align 4, !dbg !183
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.W.Main"(ptr %self) #2 !dbg !186 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.057c6ba34801ecd4(ptr %self), !dbg !188
// CHECK:STDOUT:   ret void, !dbg !188
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.c9256c774f756227:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !190 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.base = getelementptr inbounds nuw { { [8 x i8] } }, ptr %self, i32 0, i32 0, !dbg !192
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff24853a526ad6af(ptr %.1.base), !dbg !192
// CHECK:STDOUT:   ret void, !dbg !192
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6d881cddc537b10e:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !194 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.base = getelementptr inbounds nuw { { [8 x i8] } }, ptr %self, i32 0, i32 0, !dbg !196
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff24853a526ad6af(ptr %.1.base), !dbg !196
// CHECK:STDOUT:   ret void, !dbg !196
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.V.Main"(ptr %self) #2 !dbg !198 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ba29493887c5aafc(ptr %self), !dbg !200
// CHECK:STDOUT:   ret void, !dbg !200
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.3389f40af29894c4:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !202 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_9.1.base = getelementptr inbounds nuw { { { [8 x i8] } } }, ptr %self, i32 0, i32 0, !dbg !204
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.057c6ba34801ecd4(ptr %.loc6_9.1.base), !dbg !204
// CHECK:STDOUT:   ret void, !dbg !204
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.5544b57cacff8691:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !206 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_9.1.base = getelementptr inbounds nuw { { { [8 x i8] } } }, ptr %self, i32 0, i32 0, !dbg !208
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.057c6ba34801ecd4(ptr %.loc6_9.1.base), !dbg !208
// CHECK:STDOUT:   ret void, !dbg !208
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_Cf__carbon_thunk.V.Main(ptr noundef nonnull align 8 dereferenceable(8) %self) #3 !dbg !210 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.V.Main(ptr %self), !dbg !212
// CHECK:STDOUT:   ret void, !dbg !212
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_Cg__carbon_thunk.V.Main(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !214 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %V.g.call = call i32 @_Cg.V.Main(ptr %self), !dbg !217
// CHECK:STDOUT:   store i32 %V.g.call, ptr %_, align 4, !dbg !217
// CHECK:STDOUT:   ret void, !dbg !217
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CK__carbon_thunk.V.Main(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !219 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %V.K.call = call i32 @_CK.V.Main(ptr %self), !dbg !222
// CHECK:STDOUT:   store i32 %V.K.call, ptr %_, align 4, !dbg !222
// CHECK:STDOUT:   ret void, !dbg !222
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN1X5CallFEv(ptr noundef nonnull align 8 dereferenceable(8) %this) #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !91
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   %vtable = load ptr, ptr %this1, align 8, !tbaa !310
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
// CHECK:STDOUT:   %vtable = load ptr, ptr %this1, align 8, !tbaa !310
// CHECK:STDOUT:   %vfn = getelementptr inbounds ptr, ptr %vtable, i64 1
// CHECK:STDOUT:   %0 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   %call = call noundef i32 %0(ptr noundef nonnull align 8 dereferenceable(8) %this1)
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallKThroughW.Main(ptr %w) #1 !dbg !224 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_11.2.base = getelementptr inbounds nuw { { [8 x i8] } }, ptr %w, i32 0, i32 0, !dbg !229
// CHECK:STDOUT:   %Z.K.call.vtable = load ptr, ptr %.loc24_11.2.base, align 8, !dbg !229
// CHECK:STDOUT:   %Z.K.call = call ptr @llvm.load.relative.i32(ptr %Z.K.call.vtable, i32 8), !dbg !229
// CHECK:STDOUT:   %Z.K.call1 = call i32 %Z.K.call(ptr %.loc24_11.2.base), !dbg !229
// CHECK:STDOUT:   ret i32 %Z.K.call1, !dbg !230
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallV2.Main(ptr %v) #1 !dbg !232 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc28_4.2.base = getelementptr inbounds nuw { { { [8 x i8] } } }, ptr %v, i32 0, i32 0, !dbg !235
// CHECK:STDOUT:   %.loc28_4.3.base = getelementptr inbounds nuw { { [8 x i8] } }, ptr %.loc28_4.2.base, i32 0, i32 0, !dbg !235
// CHECK:STDOUT:   %.loc28_4.4.base = getelementptr inbounds nuw { [8 x i8] }, ptr %.loc28_4.3.base, i32 0, i32 0, !dbg !235
// CHECK:STDOUT:   call void @_ZN1X5CallFEv(ptr %.loc28_4.4.base), !dbg !235
// CHECK:STDOUT:   ret void, !dbg !236
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.W2.Main"(ptr %self) #2 !dbg !238 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.231427ffc7943d59(ptr %self), !dbg !240
// CHECK:STDOUT:   ret void, !dbg !240
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.b954324baae6538d:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !242 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.base = getelementptr inbounds nuw { { [8 x i8] } }, ptr %self, i32 0, i32 0, !dbg !244
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff24853a526ad6af(ptr %.1.base), !dbg !244
// CHECK:STDOUT:   ret void, !dbg !244
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_Cf__carbon_thunk.W2.Main(ptr noundef nonnull align 8 dereferenceable(8) %self) #3 !dbg !246 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.W2.Main(ptr %self), !dbg !249
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_Cf.W2.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.V2.Main"(ptr %self) #2 !dbg !251 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b212f359406fad1b(ptr %self), !dbg !253
// CHECK:STDOUT:   ret void, !dbg !253
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e5a72d49dc64ce59:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !255 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_10.1.base = getelementptr inbounds nuw { { { [8 x i8] } } }, ptr %self, i32 0, i32 0, !dbg !257
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.231427ffc7943d59(ptr %.loc13_10.1.base), !dbg !257
// CHECK:STDOUT:   ret void, !dbg !257
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.40dbd9b342c9a141:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !259 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_10.1.base = getelementptr inbounds nuw { { { [8 x i8] } } }, ptr %self, i32 0, i32 0, !dbg !261
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.231427ffc7943d59(ptr %.loc13_10.1.base), !dbg !261
// CHECK:STDOUT:   ret void, !dbg !261
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_Cf__carbon_thunk.V2.Main(ptr noundef nonnull align 8 dereferenceable(8) %self) #3 !dbg !263 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Cf.V2.Main(ptr %self), !dbg !265
// CHECK:STDOUT:   ret void, !dbg !265
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ff24853a526ad6af(ptr %t) #1 !dbg !267 {
// CHECK:STDOUT:   call void @"_COp.680f7fa3ef86df7a:core.SubobjectDestroy.Core"(ptr %t), !dbg !271
// CHECK:STDOUT:   ret void, !dbg !272
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.2d682b12c0c20e08(ptr %t) #1 !dbg !274 {
// CHECK:STDOUT:   ret void, !dbg !279
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: read)
// CHECK:STDOUT: declare ptr @llvm.load.relative.i32(ptr, i32) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.057c6ba34801ecd4(ptr %t) #1 !dbg !281 {
// CHECK:STDOUT:   call void @"_COp.6d881cddc537b10e:core.SubobjectDestroy.Core"(ptr %t), !dbg !285
// CHECK:STDOUT:   ret void, !dbg !286
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ba29493887c5aafc(ptr %t) #1 !dbg !288 {
// CHECK:STDOUT:   call void @"_COp.5544b57cacff8691:core.SubobjectDestroy.Core"(ptr %t), !dbg !292
// CHECK:STDOUT:   ret void, !dbg !293
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.231427ffc7943d59(ptr %t) #1 !dbg !295 {
// CHECK:STDOUT:   call void @"_COp.b954324baae6538d:core.SubobjectDestroy.Core"(ptr %t), !dbg !299
// CHECK:STDOUT:   ret void, !dbg !300
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.b212f359406fad1b(ptr %t) #1 !dbg !302 {
// CHECK:STDOUT:   call void @"_COp.40dbd9b342c9a141:core.SubobjectDestroy.Core"(ptr %t), !dbg !306
// CHECK:STDOUT:   ret void, !dbg !307
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.ff24853a526ad6af, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.2d682b12c0c20e08, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.load.relative.i32, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.057c6ba34801ecd4, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.231427ffc7943d59, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nounwind }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nocallback nofree nosync nounwind willreturn memory(argmem: read) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!109}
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
// CHECK:STDOUT: !96 = !DIFile(filename: "middle.carbon", directory: "")
// CHECK:STDOUT: !108 = !DIFile(filename: "top.carbon", directory: "")
// CHECK:STDOUT: !109 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !108, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !110 = distinct !DISubprogram(name: "f", linkageName: "_Cf.V.Main", scope: null, file: !108, line: 8, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !114)
// CHECK:STDOUT: !111 = !DILocalVariable(arg: 1, scope: !110, type: !30)
// CHECK:STDOUT: !113 = !DILocation(line: 8, column: 3, scope: !110)
// CHECK:STDOUT: !114 = !{!111}
// CHECK:STDOUT: !115 = distinct !DISubprogram(name: "g", linkageName: "_Cg.V.Main", scope: null, file: !108, line: 9, type: !34, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !121)
// CHECK:STDOUT: !116 = !DILocalVariable(arg: 1, scope: !115, type: !30)
// CHECK:STDOUT: !120 = !DILocation(line: 9, column: 39, scope: !115)
// CHECK:STDOUT: !121 = !{!116}
// CHECK:STDOUT: !122 = distinct !DISubprogram(name: "K", linkageName: "_CK.V.Main", scope: null, file: !108, line: 10, type: !34, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !128)
// CHECK:STDOUT: !123 = !DILocalVariable(arg: 1, scope: !122, type: !30)
// CHECK:STDOUT: !127 = !DILocation(line: 10, column: 39, scope: !122)
// CHECK:STDOUT: !128 = !{!123}
// CHECK:STDOUT: !129 = distinct !DISubprogram(name: "f", linkageName: "_Cf:thunk:Z.Main:V.Main", scope: null, file: !108, line: 8, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !133)
// CHECK:STDOUT: !130 = !DILocalVariable(arg: 1, scope: !129, type: !30)
// CHECK:STDOUT: !132 = !DILocation(line: 8, column: 3, scope: !129)
// CHECK:STDOUT: !133 = !{!130}
// CHECK:STDOUT: !134 = distinct !DISubprogram(name: "g", linkageName: "_Cg:thunk:X.Cpp:V.Main", scope: null, file: !108, line: 9, type: !34, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !138)
// CHECK:STDOUT: !135 = !DILocalVariable(arg: 1, scope: !134, type: !30)
// CHECK:STDOUT: !137 = !DILocation(line: 9, column: 3, scope: !134)
// CHECK:STDOUT: !138 = !{!135}
// CHECK:STDOUT: !139 = distinct !DISubprogram(name: "K", linkageName: "_CK:thunk:Z.Main:V.Main", scope: null, file: !108, line: 10, type: !34, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !143)
// CHECK:STDOUT: !140 = !DILocalVariable(arg: 1, scope: !139, type: !30)
// CHECK:STDOUT: !142 = !DILocation(line: 10, column: 3, scope: !139)
// CHECK:STDOUT: !143 = !{!140}
// CHECK:STDOUT: !144 = distinct !DISubprogram(name: "f", linkageName: "_Cf.V2.Main", scope: null, file: !108, line: 15, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !148)
// CHECK:STDOUT: !145 = !DILocalVariable(arg: 1, scope: !144, type: !30)
// CHECK:STDOUT: !147 = !DILocation(line: 15, column: 3, scope: !144)
// CHECK:STDOUT: !148 = !{!145}
// CHECK:STDOUT: !149 = distinct !DISubprogram(name: "f", linkageName: "_Cf:thunk:W2.Main:V2.Main", scope: null, file: !108, line: 15, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !153)
// CHECK:STDOUT: !150 = !DILocalVariable(arg: 1, scope: !149, type: !30)
// CHECK:STDOUT: !152 = !DILocation(line: 15, column: 3, scope: !149)
// CHECK:STDOUT: !153 = !{!150}
// CHECK:STDOUT: !154 = distinct !DISubprogram(name: "CallV", linkageName: "_CCallV.Main", scope: null, file: !108, line: 18, type: !34, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !162)
// CHECK:STDOUT: !155 = !DILocalVariable(arg: 1, scope: !154, type: !30)
// CHECK:STDOUT: !159 = !DILocation(line: 19, column: 3, scope: !154)
// CHECK:STDOUT: !160 = !DILocation(line: 20, column: 10, scope: !154)
// CHECK:STDOUT: !161 = !DILocation(line: 20, column: 3, scope: !154)
// CHECK:STDOUT: !162 = !{!155}
// CHECK:STDOUT: !163 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.Z.Main", scope: null, file: !27, line: 4, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !166)
// CHECK:STDOUT: !164 = !DILocalVariable(arg: 1, scope: !163, type: !30)
// CHECK:STDOUT: !165 = !DILocation(line: 4, column: 1, scope: !163)
// CHECK:STDOUT: !166 = !{!164}
// CHECK:STDOUT: !167 = distinct !DISubprogram(name: "Op", linkageName: "_COp.de73a19002e400c9:core.SubobjectDestroy.Core", scope: null, file: !27, line: 4, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !170)
// CHECK:STDOUT: !168 = !DILocalVariable(arg: 1, scope: !167, type: !30)
// CHECK:STDOUT: !169 = !DILocation(line: 4, column: 1, scope: !167)
// CHECK:STDOUT: !170 = !{!168}
// CHECK:STDOUT: !171 = distinct !DISubprogram(name: "Op", linkageName: "_COp.680f7fa3ef86df7a:core.SubobjectDestroy.Core", scope: null, file: !27, line: 4, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !174)
// CHECK:STDOUT: !172 = !DILocalVariable(arg: 1, scope: !171, type: !30)
// CHECK:STDOUT: !173 = !DILocation(line: 4, column: 1, scope: !171)
// CHECK:STDOUT: !174 = !{!172}
// CHECK:STDOUT: !175 = distinct !DISubprogram(name: "f__carbon_thunk", linkageName: "_Cf__carbon_thunk.Z.Main", scope: null, file: !108, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !179)
// CHECK:STDOUT: !176 = !DILocalVariable(arg: 1, scope: !175, type: !30)
// CHECK:STDOUT: !178 = !DILocation(line: 4294967295, scope: !175)
// CHECK:STDOUT: !179 = !{!176}
// CHECK:STDOUT: !180 = distinct !DISubprogram(name: "K__carbon_thunk", linkageName: "_CK__carbon_thunk.Z.Main", scope: null, file: !108, type: !36, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !185)
// CHECK:STDOUT: !181 = !DILocalVariable(arg: 1, scope: !180, type: !30)
// CHECK:STDOUT: !182 = !DILocalVariable(arg: 2, scope: !180, type: !29)
// CHECK:STDOUT: !183 = !DILocation(line: 0, scope: !180)
// CHECK:STDOUT: !184 = !DILocation(line: 4294967295, scope: !180)
// CHECK:STDOUT: !185 = !{!181, !182}
// CHECK:STDOUT: !186 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.W.Main", scope: null, file: !96, line: 7, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !189)
// CHECK:STDOUT: !187 = !DILocalVariable(arg: 1, scope: !186, type: !30)
// CHECK:STDOUT: !188 = !DILocation(line: 7, column: 1, scope: !186)
// CHECK:STDOUT: !189 = !{!187}
// CHECK:STDOUT: !190 = distinct !DISubprogram(name: "Op", linkageName: "_COp.c9256c774f756227:core.SubobjectDestroy.Core", scope: null, file: !96, line: 7, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !193)
// CHECK:STDOUT: !191 = !DILocalVariable(arg: 1, scope: !190, type: !30)
// CHECK:STDOUT: !192 = !DILocation(line: 7, column: 1, scope: !190)
// CHECK:STDOUT: !193 = !{!191}
// CHECK:STDOUT: !194 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6d881cddc537b10e:core.SubobjectDestroy.Core", scope: null, file: !96, line: 7, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !197)
// CHECK:STDOUT: !195 = !DILocalVariable(arg: 1, scope: !194, type: !30)
// CHECK:STDOUT: !196 = !DILocation(line: 7, column: 1, scope: !194)
// CHECK:STDOUT: !197 = !{!195}
// CHECK:STDOUT: !198 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.V.Main", scope: null, file: !108, line: 6, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !201)
// CHECK:STDOUT: !199 = !DILocalVariable(arg: 1, scope: !198, type: !30)
// CHECK:STDOUT: !200 = !DILocation(line: 6, column: 1, scope: !198)
// CHECK:STDOUT: !201 = !{!199}
// CHECK:STDOUT: !202 = distinct !DISubprogram(name: "Op", linkageName: "_COp.3389f40af29894c4:core.SubobjectDestroy.Core", scope: null, file: !108, line: 6, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !205)
// CHECK:STDOUT: !203 = !DILocalVariable(arg: 1, scope: !202, type: !30)
// CHECK:STDOUT: !204 = !DILocation(line: 6, column: 1, scope: !202)
// CHECK:STDOUT: !205 = !{!203}
// CHECK:STDOUT: !206 = distinct !DISubprogram(name: "Op", linkageName: "_COp.5544b57cacff8691:core.SubobjectDestroy.Core", scope: null, file: !108, line: 6, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !209)
// CHECK:STDOUT: !207 = !DILocalVariable(arg: 1, scope: !206, type: !30)
// CHECK:STDOUT: !208 = !DILocation(line: 6, column: 1, scope: !206)
// CHECK:STDOUT: !209 = !{!207}
// CHECK:STDOUT: !210 = distinct !DISubprogram(name: "f__carbon_thunk", linkageName: "_Cf__carbon_thunk.V.Main", scope: null, file: !108, line: 8, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !213)
// CHECK:STDOUT: !211 = !DILocalVariable(arg: 1, scope: !210, type: !30)
// CHECK:STDOUT: !212 = !DILocation(line: 8, column: 3, scope: !210)
// CHECK:STDOUT: !213 = !{!211}
// CHECK:STDOUT: !214 = distinct !DISubprogram(name: "g__carbon_thunk", linkageName: "_Cg__carbon_thunk.V.Main", scope: null, file: !108, line: 9, type: !36, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !218)
// CHECK:STDOUT: !215 = !DILocalVariable(arg: 1, scope: !214, type: !30)
// CHECK:STDOUT: !216 = !DILocalVariable(arg: 2, scope: !214, type: !29)
// CHECK:STDOUT: !217 = !DILocation(line: 9, column: 3, scope: !214)
// CHECK:STDOUT: !218 = !{!215, !216}
// CHECK:STDOUT: !219 = distinct !DISubprogram(name: "K__carbon_thunk", linkageName: "_CK__carbon_thunk.V.Main", scope: null, file: !108, line: 10, type: !36, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !223)
// CHECK:STDOUT: !220 = !DILocalVariable(arg: 1, scope: !219, type: !30)
// CHECK:STDOUT: !221 = !DILocalVariable(arg: 2, scope: !219, type: !29)
// CHECK:STDOUT: !222 = !DILocation(line: 10, column: 3, scope: !219)
// CHECK:STDOUT: !223 = !{!220, !221}
// CHECK:STDOUT: !224 = distinct !DISubprogram(name: "CallKThroughW", linkageName: "_CCallKThroughW.Main", scope: null, file: !108, line: 23, type: !34, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !231)
// CHECK:STDOUT: !225 = !DILocalVariable(arg: 1, scope: !224, type: !30)
// CHECK:STDOUT: !229 = !DILocation(line: 24, column: 10, scope: !224)
// CHECK:STDOUT: !230 = !DILocation(line: 24, column: 3, scope: !224)
// CHECK:STDOUT: !231 = !{!225}
// CHECK:STDOUT: !232 = distinct !DISubprogram(name: "CallV2", linkageName: "_CCallV2.Main", scope: null, file: !108, line: 27, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !237)
// CHECK:STDOUT: !233 = !DILocalVariable(arg: 1, scope: !232, type: !30)
// CHECK:STDOUT: !235 = !DILocation(line: 28, column: 3, scope: !232)
// CHECK:STDOUT: !236 = !DILocation(line: 27, column: 1, scope: !232)
// CHECK:STDOUT: !237 = !{!233}
// CHECK:STDOUT: !238 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.W2.Main", scope: null, file: !96, line: 12, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !241)
// CHECK:STDOUT: !239 = !DILocalVariable(arg: 1, scope: !238, type: !30)
// CHECK:STDOUT: !240 = !DILocation(line: 12, column: 1, scope: !238)
// CHECK:STDOUT: !241 = !{!239}
// CHECK:STDOUT: !242 = distinct !DISubprogram(name: "Op", linkageName: "_COp.b954324baae6538d:core.SubobjectDestroy.Core", scope: null, file: !96, line: 12, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !245)
// CHECK:STDOUT: !243 = !DILocalVariable(arg: 1, scope: !242, type: !30)
// CHECK:STDOUT: !244 = !DILocation(line: 12, column: 1, scope: !242)
// CHECK:STDOUT: !245 = !{!243}
// CHECK:STDOUT: !246 = distinct !DISubprogram(name: "f__carbon_thunk", linkageName: "_Cf__carbon_thunk.W2.Main", scope: null, file: !108, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !250)
// CHECK:STDOUT: !247 = !DILocalVariable(arg: 1, scope: !246, type: !30)
// CHECK:STDOUT: !249 = !DILocation(line: 4294967295, scope: !246)
// CHECK:STDOUT: !250 = !{!247}
// CHECK:STDOUT: !251 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.V2.Main", scope: null, file: !108, line: 13, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !254)
// CHECK:STDOUT: !252 = !DILocalVariable(arg: 1, scope: !251, type: !30)
// CHECK:STDOUT: !253 = !DILocation(line: 13, column: 1, scope: !251)
// CHECK:STDOUT: !254 = !{!252}
// CHECK:STDOUT: !255 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e5a72d49dc64ce59:core.SubobjectDestroy.Core", scope: null, file: !108, line: 13, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !258)
// CHECK:STDOUT: !256 = !DILocalVariable(arg: 1, scope: !255, type: !30)
// CHECK:STDOUT: !257 = !DILocation(line: 13, column: 1, scope: !255)
// CHECK:STDOUT: !258 = !{!256}
// CHECK:STDOUT: !259 = distinct !DISubprogram(name: "Op", linkageName: "_COp.40dbd9b342c9a141:core.SubobjectDestroy.Core", scope: null, file: !108, line: 13, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !262)
// CHECK:STDOUT: !260 = !DILocalVariable(arg: 1, scope: !259, type: !30)
// CHECK:STDOUT: !261 = !DILocation(line: 13, column: 1, scope: !259)
// CHECK:STDOUT: !262 = !{!260}
// CHECK:STDOUT: !263 = distinct !DISubprogram(name: "f__carbon_thunk", linkageName: "_Cf__carbon_thunk.V2.Main", scope: null, file: !108, line: 15, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !266)
// CHECK:STDOUT: !264 = !DILocalVariable(arg: 1, scope: !263, type: !30)
// CHECK:STDOUT: !265 = !DILocation(line: 15, column: 3, scope: !263)
// CHECK:STDOUT: !266 = !{!264}
// CHECK:STDOUT: !267 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ff24853a526ad6af", scope: null, file: !19, line: 32, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !273)
// CHECK:STDOUT: !268 = !DILocalVariable(arg: 1, scope: !267, type: !30)
// CHECK:STDOUT: !271 = !DILocation(line: 34, column: 5, scope: !267)
// CHECK:STDOUT: !272 = !DILocation(line: 32, column: 1, scope: !267)
// CHECK:STDOUT: !273 = !{!268}
// CHECK:STDOUT: !274 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.2d682b12c0c20e08", scope: null, file: !19, line: 32, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !280)
// CHECK:STDOUT: !275 = !DILocalVariable(arg: 1, scope: !274, type: !30)
// CHECK:STDOUT: !279 = !DILocation(line: 32, column: 1, scope: !274)
// CHECK:STDOUT: !280 = !{!275}
// CHECK:STDOUT: !281 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.057c6ba34801ecd4", scope: null, file: !19, line: 32, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !287)
// CHECK:STDOUT: !282 = !DILocalVariable(arg: 1, scope: !281, type: !30)
// CHECK:STDOUT: !285 = !DILocation(line: 34, column: 5, scope: !281)
// CHECK:STDOUT: !286 = !DILocation(line: 32, column: 1, scope: !281)
// CHECK:STDOUT: !287 = !{!282}
// CHECK:STDOUT: !288 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ba29493887c5aafc", scope: null, file: !19, line: 32, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !294)
// CHECK:STDOUT: !289 = !DILocalVariable(arg: 1, scope: !288, type: !30)
// CHECK:STDOUT: !292 = !DILocation(line: 34, column: 5, scope: !288)
// CHECK:STDOUT: !293 = !DILocation(line: 32, column: 1, scope: !288)
// CHECK:STDOUT: !294 = !{!289}
// CHECK:STDOUT: !295 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.231427ffc7943d59", scope: null, file: !19, line: 32, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !301)
// CHECK:STDOUT: !296 = !DILocalVariable(arg: 1, scope: !295, type: !30)
// CHECK:STDOUT: !299 = !DILocation(line: 34, column: 5, scope: !295)
// CHECK:STDOUT: !300 = !DILocation(line: 32, column: 1, scope: !295)
// CHECK:STDOUT: !301 = !{!296}
// CHECK:STDOUT: !302 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.b212f359406fad1b", scope: null, file: !19, line: 32, type: !32, spFlags: DISPFlagDefinition, unit: !109, retainedNodes: !308)
// CHECK:STDOUT: !303 = !DILocalVariable(arg: 1, scope: !302, type: !30)
// CHECK:STDOUT: !306 = !DILocation(line: 34, column: 5, scope: !302)
// CHECK:STDOUT: !307 = !DILocation(line: 32, column: 1, scope: !302)
// CHECK:STDOUT: !308 = !{!303}
// CHECK:STDOUT: !309 = !{!"vtable pointer", !6, i64 0}
// CHECK:STDOUT: !310 = !{!309, !309, i64 0}
// CHECK:STDOUT:
