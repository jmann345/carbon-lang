// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/convert.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/function/export/generic_class_constructor.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/function/export/generic_class_constructor.carbon

import Cpp;

class A {}
class B {}

class C(T: type) {
  fn C(p: T*) -> Self {
    return {.p = p};
  }
  var p: T*;
}

inline Cpp '''
void F() {
  Carbon::A a;
  Carbon::C<Carbon::A> ca(&a);
  Carbon::B b;
  Carbon::C<Carbon::B> cb(&b);
}
''';

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'generic_class_constructor.carbon'
// CHECK:STDOUT: source_filename = "generic_class_constructor.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %"class.Carbon::Main::A" = type { i8 }
// CHECK:STDOUT: %"class.Carbon::Main::C" = type { ptr }
// CHECK:STDOUT: %"class.Carbon::Main::B" = type { i8 }
// CHECK:STDOUT: %"class.Carbon::Main::C.0" = type { ptr }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress uwtable
// CHECK:STDOUT: define dso_local void @_Z1Fv() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a = alloca %"class.Carbon::Main::A", align 1
// CHECK:STDOUT:   %ca = alloca %"class.Carbon::Main::C", align 8
// CHECK:STDOUT:   %b = alloca %"class.Carbon::Main::B", align 1
// CHECK:STDOUT:   %cb = alloca %"class.Carbon::Main::C.0", align 8
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %a)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ca)
// CHECK:STDOUT:   call void @_ZN6Carbon4Main1CINS0_1AEEC2EPS2_(ptr noundef nonnull align 8 dereferenceable(8) %ca, ptr noundef %a)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %cb)
// CHECK:STDOUT:   call void @_ZN6Carbon4Main1CINS0_1BEEC2EPS2_(ptr noundef nonnull align 8 dereferenceable(8) %cb, ptr noundef %b)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %cb)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %b)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %ca)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %a)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4Main1CINS0_1AEEC2EPS2_(ptr noundef nonnull align 8 dereferenceable(8) %this, ptr noundef %0) unnamed_addr #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !59
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !60
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CC:cpp_thunk.C.Main.bd4fb75a414fe858"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 8 dereferenceable(8) %.addr)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6Carbon4Main1CINS0_1BEEC2EPS2_(ptr noundef nonnull align 8 dereferenceable(8) %this, ptr noundef %0) unnamed_addr #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !62
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8, !tbaa !63
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CC:cpp_thunk.C.Main.a6a60dfee2d7d273"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 8 dereferenceable(8) %.addr)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.end.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CC:cpp_thunk.C.Main.bd4fb75a414fe858"(ptr noundef nonnull align 8 dereferenceable(8) %_, ptr noundef nonnull align 8 dereferenceable(8) %_1) unnamed_addr #3 !dbg !28 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_23.3 = load ptr, ptr %_1, align 8, !dbg !31
// CHECK:STDOUT:   call void @_CC.C.Main.bd4fb75a414fe858(ptr %_, ptr %.loc19_23.3), !dbg !31
// CHECK:STDOUT:   ret void, !dbg !31
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CC:cpp_thunk.C.Main.a6a60dfee2d7d273"(ptr noundef nonnull align 8 dereferenceable(8) %_, ptr noundef nonnull align 8 dereferenceable(8) %_1) unnamed_addr #3 !dbg !35 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_23.3 = load ptr, ptr %_1, align 8, !dbg !38
// CHECK:STDOUT:   call void @_CC.C.Main.bd4fb75a414fe858(ptr %_, ptr %.loc19_23.3), !dbg !38
// CHECK:STDOUT:   ret void, !dbg !38
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CC.C.Main.bd4fb75a414fe858(ptr sret({ ptr }) %return, ptr %p) #4 !dbg !40 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_19.2.p = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !46
// CHECK:STDOUT:   store ptr %p, ptr %.loc20_19.2.p, align 8, !dbg !46
// CHECK:STDOUT:   ret void, !dbg !47
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.end.p0, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CC.C.Main.bd4fb75a414fe858, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #2 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!24}
// CHECK:STDOUT: !llvm.module.flags = !{!64, !65, !66, !67, !11, !12}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!70}
// CHECK:STDOUT:
// CHECK:STDOUT: !0 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !1 = !{!"omnipotent char", !0, i64 0}
// CHECK:STDOUT: !2 = !{!"any pointer", !1, i64 0}
// CHECK:STDOUT: !3 = !{!"p1 _ZTSN6Carbon4Main1AE", !2, i64 0}
// CHECK:STDOUT: !6 = !{!"p1 _ZTSN6Carbon4Main1BE", !2, i64 0}
// CHECK:STDOUT: !11 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !12 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !23 = !DIFile(filename: "generic_class_constructor.carbon", directory: "")
// CHECK:STDOUT: !24 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !23, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !25 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !26 = !{null, !25, !25}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = distinct !DISubprogram(name: "C", linkageName: "_CC:cpp_thunk.C.Main.bd4fb75a414fe858", scope: null, file: !23, line: 19, type: !27, spFlags: DISPFlagDefinition, unit: !24, retainedNodes: !34)
// CHECK:STDOUT: !29 = !DILocalVariable(arg: 1, scope: !28, type: !25)
// CHECK:STDOUT: !30 = !DILocalVariable(arg: 2, scope: !28, type: !25)
// CHECK:STDOUT: !31 = !DILocation(line: 19, column: 3, scope: !28)
// CHECK:STDOUT: !32 = !{!25, !25}
// CHECK:STDOUT: !33 = !DISubroutineType(types: !32)
// CHECK:STDOUT: !34 = !{!29, !30}
// CHECK:STDOUT: !35 = distinct !DISubprogram(name: "C", linkageName: "_CC:cpp_thunk.C.Main.a6a60dfee2d7d273", scope: null, file: !23, line: 19, type: !27, spFlags: DISPFlagDefinition, unit: !24, retainedNodes: !39)
// CHECK:STDOUT: !36 = !DILocalVariable(arg: 1, scope: !35, type: !25)
// CHECK:STDOUT: !37 = !DILocalVariable(arg: 2, scope: !35, type: !25)
// CHECK:STDOUT: !38 = !DILocation(line: 19, column: 3, scope: !35)
// CHECK:STDOUT: !39 = !{!36, !37}
// CHECK:STDOUT: !40 = distinct !DISubprogram(name: "C", linkageName: "_CC.C.Main.bd4fb75a414fe858", scope: null, file: !23, line: 19, type: !33, spFlags: DISPFlagDefinition, unit: !24, retainedNodes: !48)
// CHECK:STDOUT: !41 = !DILocalVariable(arg: 1, scope: !40, type: !25)
// CHECK:STDOUT: !46 = !DILocation(line: 20, column: 12, scope: !40)
// CHECK:STDOUT: !47 = !DILocation(line: 20, column: 5, scope: !40)
// CHECK:STDOUT: !48 = !{!41}
// CHECK:STDOUT: !58 = !{!"p1 _ZTSN6Carbon4Main1CINS0_1AEEE", !2, i64 0}
// CHECK:STDOUT: !59 = !{!58, !58, i64 0}
// CHECK:STDOUT: !60 = !{!3, !3, i64 0}
// CHECK:STDOUT: !61 = !{!"p1 _ZTSN6Carbon4Main1CINS0_1BEEE", !2, i64 0}
// CHECK:STDOUT: !62 = !{!61, !61, i64 0}
// CHECK:STDOUT: !63 = !{!6, !6, i64 0}
// CHECK:STDOUT: !64 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !65 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !66 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !67 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !68 = !{!"int", !1, i64 0}
// CHECK:STDOUT: !69 = !{!"__libc_errno", !68, i64 0}
// CHECK:STDOUT: !70 = !{!69, !68, i64 0}
// CHECK:STDOUT:
