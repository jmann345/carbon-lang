// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/import/conversion_converted_result.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/import/conversion_converted_result.carbon

// --- to_int.carbon

library "[[@TEST_NAME]]";

import Cpp;
inline Cpp '''
struct A {
  operator int() const;
};
''';

fn ToSame(a: Cpp.A) -> i32 {
  return a;
}

fn ToLong(a: Cpp.A) -> i64 {
  return a;
}

fn ToBool(a: Cpp.A) -> bool {
  return a;
}

// --- to_pointer.carbon

library "[[@TEST_NAME]]";

import Cpp;
inline Cpp '''
struct First { int first; };
struct Base { int base; };
struct Derived : First, Base {};
struct A {
  operator Derived* _Nonnull() const;
};
''';

fn ToBase(a: Cpp.A) -> Cpp.Base* {
  return a;
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'to_int.carbon'
// CHECK:STDOUT: source_filename = "to_int.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CToSame.Main(ptr %a) #0 !dbg !17 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %__carbon_thunk.call = call i32 @_ZNK1AcviEv.carbon_thunk._(ptr %a), !dbg !23
// CHECK:STDOUT:   ret i32 %__carbon_thunk.call, !dbg !23
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK1AcviEv.carbon_thunk._(ptr noundef nonnull align 1 dereferenceable(1) %this) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !45
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !45, !nonnull !47
// CHECK:STDOUT:   %call = call noundef i32 @_ZNK1AcviEv(ptr noundef nonnull align 1 dereferenceable(1) %0)
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CToLong.Main(ptr %a) #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %__carbon_thunk.call = call i64 @_ZNK1AcviEv.carbon_thunk._.to._ZTSl(ptr %a), !dbg !31
// CHECK:STDOUT:   ret i64 %__carbon_thunk.call, !dbg !31
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i64 @_ZNK1AcviEv.carbon_thunk._.to._ZTSl(ptr noundef nonnull align 1 dereferenceable(1) %this) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !45
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !45, !nonnull !47
// CHECK:STDOUT:   %call = call noundef i32 @_ZNK1AcviEv(ptr noundef nonnull align 1 dereferenceable(1) %0)
// CHECK:STDOUT:   %conv = sext i32 %call to i64
// CHECK:STDOUT:   ret i64 %conv
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CToBool.Main(ptr %a) #0 !dbg !33 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_11.1.temp = alloca i1, align 1, !dbg !39
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_11.1.temp), !dbg !39
// CHECK:STDOUT:   call void @_ZNK1AcviEv.carbon_thunk._.to._ZTSb(ptr %a, ptr %.loc20_11.1.temp), !dbg !39
// CHECK:STDOUT:   %0 = load i1, ptr %.loc20_11.1.temp, align 1, !dbg !39
// CHECK:STDOUT:   ret i1 %0, !dbg !39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZNK1AcviEv.carbon_thunk._.to._ZTSb(ptr noundef nonnull align 1 dereferenceable(1) %this, ptr noundef %return) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !45
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !50
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !50
// CHECK:STDOUT:   %1 = load ptr, ptr %this.addr, align 8, !tbaa !45, !nonnull !47
// CHECK:STDOUT:   %call = call noundef i32 @_ZNK1AcviEv(ptr noundef nonnull align 1 dereferenceable(1) %1)
// CHECK:STDOUT:   %tobool = icmp ne i32 %call, 0
// CHECK:STDOUT:   %storedv = zext i1 %tobool to i8
// CHECK:STDOUT:   store i8 %storedv, ptr %0, align 1, !tbaa !51
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: declare noundef i32 @_ZNK1AcviEv(ptr noundef nonnull align 1 dereferenceable(1)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZNK1AcviEv, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #3 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!52, !53, !54, !55, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!58}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "to_int.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{!6, !8}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = !{!7, !8}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = !{!8, !8}
// CHECK:STDOUT: !14 = !DISubroutineType(types: !13)
// CHECK:STDOUT: !17 = distinct !DISubprogram(name: "ToSame", linkageName: "_CToSame.Main", scope: null, file: !4, line: 11, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !24)
// CHECK:STDOUT: !18 = !DILocalVariable(arg: 1, scope: !17, type: !8)
// CHECK:STDOUT: !23 = !DILocation(line: 12, column: 3, scope: !17)
// CHECK:STDOUT: !24 = !{!18}
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "ToLong", linkageName: "_CToLong.Main", scope: null, file: !4, line: 15, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !32)
// CHECK:STDOUT: !26 = !DILocalVariable(arg: 1, scope: !25, type: !8)
// CHECK:STDOUT: !31 = !DILocation(line: 16, column: 3, scope: !25)
// CHECK:STDOUT: !32 = !{!26}
// CHECK:STDOUT: !33 = distinct !DISubprogram(name: "ToBool", linkageName: "_CToBool.Main", scope: null, file: !4, line: 19, type: !14, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !40)
// CHECK:STDOUT: !34 = !DILocalVariable(arg: 1, scope: !33, type: !8)
// CHECK:STDOUT: !39 = !DILocation(line: 20, column: 3, scope: !33)
// CHECK:STDOUT: !40 = !{!34}
// CHECK:STDOUT: !41 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !42 = !{!"omnipotent char", !41, i64 0}
// CHECK:STDOUT: !43 = !{!"any pointer", !42, i64 0}
// CHECK:STDOUT: !44 = !{!"p1 _ZTS1A", !43, i64 0}
// CHECK:STDOUT: !45 = !{!44, !44, i64 0}
// CHECK:STDOUT: !47 = !{}
// CHECK:STDOUT: !48 = !{!"bool", !42, i64 0}
// CHECK:STDOUT: !49 = !{!"p1 bool", !43, i64 0}
// CHECK:STDOUT: !50 = !{!49, !49, i64 0}
// CHECK:STDOUT: !51 = !{!48, !48, i64 0}
// CHECK:STDOUT: !52 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !53 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !54 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !55 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !56 = !{!"int", !42, i64 0}
// CHECK:STDOUT: !57 = !{!"__libc_errno", !56, i64 0}
// CHECK:STDOUT: !58 = !{!57, !56, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'to_pointer.carbon'
// CHECK:STDOUT: source_filename = "to_pointer.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CToBase.Main(ptr %a) #0 !dbg !61 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc15_11.1.temp = alloca ptr, align 8, !dbg !67
// CHECK:STDOUT:   %__carbon_thunk.call = call ptr @_ZNK1AcvP7DerivedEv.carbon_thunk._.to._ZTSP4Base(ptr %a), !dbg !67
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc15_11.1.temp), !dbg !67
// CHECK:STDOUT:   store ptr %__carbon_thunk.call, ptr %.loc15_11.1.temp, align 8, !dbg !67
// CHECK:STDOUT:   %.loc15_11.3 = load ptr, ptr %.loc15_11.1.temp, align 8, !dbg !67
// CHECK:STDOUT:   ret ptr %.loc15_11.3, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef ptr @_ZNK1AcvP7DerivedEv.carbon_thunk._.to._ZTSP4Base(ptr noundef nonnull align 1 dereferenceable(1) %this) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !45
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !45, !nonnull !47
// CHECK:STDOUT:   %call = call noundef ptr @_ZNK1AcvP7DerivedEv(ptr noundef nonnull align 1 dereferenceable(1) %0)
// CHECK:STDOUT:   %1 = icmp eq ptr %call, null
// CHECK:STDOUT:   br i1 %1, label %cast.end, label %cast.notnull
// CHECK:STDOUT:
// CHECK:STDOUT: cast.notnull:                                     ; preds = %entry
// CHECK:STDOUT:   %add.ptr = getelementptr inbounds i8, ptr %call, i64 4
// CHECK:STDOUT:   br label %cast.end
// CHECK:STDOUT:
// CHECK:STDOUT: cast.end:                                         ; preds = %cast.notnull, %entry
// CHECK:STDOUT:   %cast.result = phi ptr [ %add.ptr, %cast.notnull ], [ null, %entry ]
// CHECK:STDOUT:   ret ptr %cast.result
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: declare noundef ptr @_ZNK1AcvP7DerivedEv(ptr noundef nonnull align 1 dereferenceable(1)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #3 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!60}
// CHECK:STDOUT: !llvm.module.flags = !{!52, !53, !54, !55, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!58}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !13 = !{!8, !8}
// CHECK:STDOUT: !14 = !DISubroutineType(types: !13)
// CHECK:STDOUT: !41 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !42 = !{!"omnipotent char", !41, i64 0}
// CHECK:STDOUT: !43 = !{!"any pointer", !42, i64 0}
// CHECK:STDOUT: !44 = !{!"p1 _ZTS1A", !43, i64 0}
// CHECK:STDOUT: !45 = !{!44, !44, i64 0}
// CHECK:STDOUT: !47 = !{}
// CHECK:STDOUT: !52 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !53 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !54 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !55 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !56 = !{!"int", !42, i64 0}
// CHECK:STDOUT: !57 = !{!"__libc_errno", !56, i64 0}
// CHECK:STDOUT: !58 = !{!57, !56, i64 0}
// CHECK:STDOUT: !59 = !DIFile(filename: "to_pointer.carbon", directory: "")
// CHECK:STDOUT: !60 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !59, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !61 = distinct !DISubprogram(name: "ToBase", linkageName: "_CToBase.Main", scope: null, file: !59, line: 14, type: !14, spFlags: DISPFlagDefinition, unit: !60, retainedNodes: !68)
// CHECK:STDOUT: !62 = !DILocalVariable(arg: 1, scope: !61, type: !8)
// CHECK:STDOUT: !67 = !DILocation(line: 15, column: 3, scope: !61)
// CHECK:STDOUT: !68 = !{!62}
// CHECK:STDOUT:
