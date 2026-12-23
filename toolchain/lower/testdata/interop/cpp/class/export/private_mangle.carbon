// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/private_mangle.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/private_mangle.carbon

// Two libraries can have a private class of the same name. A C++ template that
// uses one of them needs another symbol than the one that uses the other, and
// the same symbol in each file that uses the same class.

// --- first.h

template <typename T> int First(T* p) { return p->x; }

// --- a.carbon

library "[[@TEST_NAME]]";

import Cpp library "first.h";

private class C {
  var x: i32;
}
fn Make_a() -> C { return {.x = 1}; }

inline Cpp '''
void UseInLibraryA(Carbon::C c) { First(&c); }
''';

// --- b.carbon

library "[[@TEST_NAME]]";

private class C {
  var y: i32;
  var x: i32;
}
fn Make_b() -> C { return {.y = 1, .x = 2}; }

// --- use.carbon

library "[[@TEST_NAME]]";

import Cpp library "first.h";
import library "a";
import library "b";

inline Cpp '''
void UseA() { auto c = Carbon::Make_a(); First(&c); }
void UseB() { auto c = Carbon::Make_b(); First(&c); }
''';

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'a.carbon'
// CHECK:STDOUT: source_filename = "a.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %"class.Carbon::Main::C" = type { i32 }
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z5FirstIN6Carbon4Main1CB23private0b5270af047cc1d2EEiPT_ = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val.loc9_35 = internal constant { i32 } { i32 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress uwtable
// CHECK:STDOUT: define dso_local void @_Z13UseInLibraryAN6Carbon4Main1CB23private0b5270af047cc1d2E(i32 %c.coerce) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %c = alloca %"class.Carbon::Main::C", align 4
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %c, i64 0
// CHECK:STDOUT:   store i32 %c.coerce, ptr %coerce.dive, align 4
// CHECK:STDOUT:   %call = call noundef i32 @_Z5FirstIN6Carbon4Main1CB23private0b5270af047cc1d2EEiPT_(ptr noundef %c)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z5FirstIN6Carbon4Main1CB23private0b5270af047cc1d2EEiPT_(ptr noundef %p) #1 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %p.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %p, ptr %p.addr, align 8, !tbaa !38
// CHECK:STDOUT:   %0 = load ptr, ptr %p.addr, align 8, !tbaa !38
// CHECK:STDOUT:   %x = getelementptr inbounds nuw i8, ptr %0, i64 0
// CHECK:STDOUT:   %1 = load i32, ptr %x, align 4, !tbaa !39
// CHECK:STDOUT:   ret i32 %1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake_a.Main(ptr sret({ i32 }) %return) #2 !dbg !31 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_34.3.x = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !34
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @C.val.loc9_35, i64 4, i1 false), !dbg !35
// CHECK:STDOUT:   ret void, !dbg !35
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #3
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nounwind }
// CHECK:STDOUT: attributes #3 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!26}
// CHECK:STDOUT: !llvm.module.flags = !{!40, !41, !42, !43, !7, !8}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!45}
// CHECK:STDOUT:
// CHECK:STDOUT: !0 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !1 = !{!"omnipotent char", !0, i64 0}
// CHECK:STDOUT: !2 = !{!"int", !1, i64 0}
// CHECK:STDOUT: !3 = !{!"_ZTSN6Carbon4Main1CB23private0b5270af047cc1d2E", !2, i64 0}
// CHECK:STDOUT: !7 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !8 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !25 = !DIFile(filename: "a.carbon", directory: "")
// CHECK:STDOUT: !26 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !25, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !28 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !29 = !{!28}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !31 = distinct !DISubprogram(name: "Make_a", linkageName: "_CMake_a.Main", scope: null, file: !25, line: 9, type: !30, spFlags: DISPFlagDefinition, unit: !26)
// CHECK:STDOUT: !34 = !DILocation(line: 9, column: 27, scope: !31)
// CHECK:STDOUT: !35 = !DILocation(line: 9, column: 20, scope: !31)
// CHECK:STDOUT: !36 = !{!"any pointer", !1, i64 0}
// CHECK:STDOUT: !37 = !{!"p1 _ZTSN6Carbon4Main1CB23private0b5270af047cc1d2E", !36, i64 0}
// CHECK:STDOUT: !38 = !{!37, !37, i64 0}
// CHECK:STDOUT: !39 = !{!3, !2, i64 0}
// CHECK:STDOUT: !40 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !41 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !42 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !43 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !44 = !{!"__libc_errno", !2, i64 0}
// CHECK:STDOUT: !45 = !{!44, !2, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'b.carbon'
// CHECK:STDOUT: source_filename = "b.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val.loc8_43 = internal constant { i32, i32 } { i32 1, i32 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake_b.Main(ptr sret({ i32, i32 }) %return) #0 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_42.3.y = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !51
// CHECK:STDOUT:   %.loc8_42.6.x = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !51
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @C.val.loc8_43, i64 8, i1 false), !dbg !52
// CHECK:STDOUT:   ret void, !dbg !52
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!47}
// CHECK:STDOUT: !llvm.module.flags = !{!7, !8}
// CHECK:STDOUT:
// CHECK:STDOUT: !7 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !8 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !28 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !29 = !{!28}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !46 = !DIFile(filename: "b.carbon", directory: "")
// CHECK:STDOUT: !47 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !46, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "Make_b", linkageName: "_CMake_b.Main", scope: null, file: !46, line: 8, type: !30, spFlags: DISPFlagDefinition, unit: !47)
// CHECK:STDOUT: !51 = !DILocation(line: 8, column: 27, scope: !48)
// CHECK:STDOUT: !52 = !DILocation(line: 8, column: 20, scope: !48)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use.carbon'
// CHECK:STDOUT: source_filename = "use.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %"class.Carbon::Main::C.0" = type { i32 }
// CHECK:STDOUT: %"class.Carbon::Main::C.1" = type { i32, i32 }
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z5FirstIN6Carbon4Main1CB23private0b5270af047cc1d2EEiPT_ = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z5FirstIN6Carbon4Main1CB23private8207e57d9f1f33ebEEiPT_ = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress uwtable
// CHECK:STDOUT: define dso_local void @_Z4UseAv() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %c = alloca %"class.Carbon::Main::C.0", align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %c)
// CHECK:STDOUT:   %call = call i32 @_ZN6Carbon4MainL6Make_aB23private0b5270af047cc1d2Ev()
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %c, i64 0
// CHECK:STDOUT:   store i32 %call, ptr %coerce.dive, align 4
// CHECK:STDOUT:   %call1 = call noundef i32 @_Z5FirstIN6Carbon4Main1CB23private0b5270af047cc1d2EEiPT_(ptr noundef %c)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %c)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal i32 @_ZN6Carbon4MainL6Make_aB23private0b5270af047cc1d2Ev() #2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %"class.Carbon::Main::C.0", align 4
// CHECK:STDOUT:   call void @"_CMake_a:cpp_thunk.Main"(ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %retval, i64 0
// CHECK:STDOUT:   %0 = load i32, ptr %coerce.dive, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z5FirstIN6Carbon4Main1CB23private0b5270af047cc1d2EEiPT_(ptr noundef %p) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %p.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %p, ptr %p.addr, align 8, !tbaa !38
// CHECK:STDOUT:   %0 = load ptr, ptr %p.addr, align 8, !tbaa !38
// CHECK:STDOUT:   %x = getelementptr inbounds nuw i8, ptr %0, i64 0
// CHECK:STDOUT:   %1 = load i32, ptr %x, align 4, !tbaa !39
// CHECK:STDOUT:   ret i32 %1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.end.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress uwtable
// CHECK:STDOUT: define dso_local void @_Z4UseBv() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %c = alloca %"class.Carbon::Main::C.1", align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %c)
// CHECK:STDOUT:   %call = call i64 @_ZN6Carbon4MainL6Make_bB23private8207e57d9f1f33ebEv()
// CHECK:STDOUT:   store i64 %call, ptr %c, align 4
// CHECK:STDOUT:   %call1 = call noundef i32 @_Z5FirstIN6Carbon4Main1CB23private8207e57d9f1f33ebEEiPT_(ptr noundef %c)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %c)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal i64 @_ZN6Carbon4MainL6Make_bB23private8207e57d9f1f33ebEv() #2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %"class.Carbon::Main::C.1", align 4
// CHECK:STDOUT:   call void @"_CMake_b:cpp_thunk.Main"(ptr noundef nonnull align 4 dereferenceable(8) %retval)
// CHECK:STDOUT:   %0 = load i64, ptr %retval, align 4
// CHECK:STDOUT:   ret i64 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z5FirstIN6Carbon4Main1CB23private8207e57d9f1f33ebEEiPT_(ptr noundef %p) #3 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %p.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %p, ptr %p.addr, align 8, !tbaa !66
// CHECK:STDOUT:   %0 = load ptr, ptr %p.addr, align 8, !tbaa !66
// CHECK:STDOUT:   %x = getelementptr inbounds nuw i8, ptr %0, i64 4
// CHECK:STDOUT:   %1 = load i32, ptr %x, align 4, !tbaa !67
// CHECK:STDOUT:   ret i32 %1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMake_a.Main(ptr sret({ i32 }))
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CMake_a:cpp_thunk.Main"(ptr noundef nonnull align 4 dereferenceable(4) %_) #4 !dbg !57 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMake_a.Main(ptr %_), !dbg !59
// CHECK:STDOUT:   ret void, !dbg !59
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMake_b.Main(ptr sret({ i32, i32 }))
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CMake_b:cpp_thunk.Main"(ptr noundef nonnull align 4 dereferenceable(8) %_) #4 !dbg !61 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMake_b.Main(ptr %_), !dbg !63
// CHECK:STDOUT:   ret void, !dbg !63
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #2 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!54}
// CHECK:STDOUT: !llvm.module.flags = !{!40, !41, !42, !43, !7, !8}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!45}
// CHECK:STDOUT:
// CHECK:STDOUT: !0 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !1 = !{!"omnipotent char", !0, i64 0}
// CHECK:STDOUT: !2 = !{!"int", !1, i64 0}
// CHECK:STDOUT: !3 = !{!"_ZTSN6Carbon4Main1CB23private0b5270af047cc1d2E", !2, i64 0}
// CHECK:STDOUT: !4 = !{!"_ZTSN6Carbon4Main1CB23private8207e57d9f1f33ebE", !2, i64 0, !2, i64 4}
// CHECK:STDOUT: !7 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !8 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !25 = !DIFile(filename: "a.carbon", directory: "")
// CHECK:STDOUT: !28 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !36 = !{!"any pointer", !1, i64 0}
// CHECK:STDOUT: !37 = !{!"p1 _ZTSN6Carbon4Main1CB23private0b5270af047cc1d2E", !36, i64 0}
// CHECK:STDOUT: !38 = !{!37, !37, i64 0}
// CHECK:STDOUT: !39 = !{!3, !2, i64 0}
// CHECK:STDOUT: !40 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !41 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !42 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !43 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !44 = !{!"__libc_errno", !2, i64 0}
// CHECK:STDOUT: !45 = !{!44, !2, i64 0}
// CHECK:STDOUT: !46 = !DIFile(filename: "b.carbon", directory: "")
// CHECK:STDOUT: !53 = !DIFile(filename: "use.carbon", directory: "")
// CHECK:STDOUT: !54 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !53, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !55 = !{null, !28}
// CHECK:STDOUT: !56 = !DISubroutineType(types: !55)
// CHECK:STDOUT: !57 = distinct !DISubprogram(name: "Make_a", linkageName: "_CMake_a:cpp_thunk.Main", scope: null, file: !25, line: 9, type: !56, spFlags: DISPFlagDefinition, unit: !54, retainedNodes: !60)
// CHECK:STDOUT: !58 = !DILocalVariable(arg: 1, scope: !57, type: !28)
// CHECK:STDOUT: !59 = !DILocation(line: 9, column: 1, scope: !57)
// CHECK:STDOUT: !60 = !{!58}
// CHECK:STDOUT: !61 = distinct !DISubprogram(name: "Make_b", linkageName: "_CMake_b:cpp_thunk.Main", scope: null, file: !46, line: 8, type: !56, spFlags: DISPFlagDefinition, unit: !54, retainedNodes: !64)
// CHECK:STDOUT: !62 = !DILocalVariable(arg: 1, scope: !61, type: !28)
// CHECK:STDOUT: !63 = !DILocation(line: 8, column: 1, scope: !61)
// CHECK:STDOUT: !64 = !{!62}
// CHECK:STDOUT: !65 = !{!"p1 _ZTSN6Carbon4Main1CB23private8207e57d9f1f33ebE", !36, i64 0}
// CHECK:STDOUT: !66 = !{!65, !65, i64 0}
// CHECK:STDOUT: !67 = !{!4, !2, i64 4}
// CHECK:STDOUT:
