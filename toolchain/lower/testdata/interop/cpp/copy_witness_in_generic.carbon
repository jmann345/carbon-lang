// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/copy_witness_in_generic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/copy_witness_in_generic.carbon

// The `Core.Copy` witness of a C++ class is looked up first in a generic
// function, and used again by a concrete one. Its thunk for the copy
// constructor depends on no generic parameter, so it is concrete, and both
// functions can lower the witness; each calls the copy constructor.

// --- generic_then_concrete.carbon

library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''c++
struct Y {
  Y(const Y& o);
  int v;
};
''';

fn G[T: Core.Copy & Core.Destroy](s: {.a: T, .c: Cpp.Y}) -> i32 {
  var t: {.a: T, .c: Cpp.Y} = s;
  return t.c.v;
}

fn C(s: {.a: bool, .c: Cpp.Y}) -> i32 {
  var t: {.a: bool, .c: Cpp.Y} = s;
  return t.c.v;
}

fn Use(s: {.a: bool, .c: Cpp.Y}) -> i32 {
  return G(s) + C(s);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'generic_then_concrete.carbon'
// CHECK:STDOUT: source_filename = "generic_then_concrete.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [71 x i8] c"carbon: C++ exception escaped into Carbon through `Y::Y`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN1YC1ERKS_.carbon_thunk._(ptr noundef %o, ptr noundef %return) #0 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %o, ptr %o.addr, align 8, !tbaa !70
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !70
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !70
// CHECK:STDOUT:   %1 = load ptr, ptr %o.addr, align 8, !tbaa !70
// CHECK:STDOUT:   invoke void @_ZN1YC1ERKS_(ptr noundef nonnull align 4 dereferenceable(4) %0, ptr noundef nonnull align 4 dereferenceable(4) %1)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   br label %try.cont
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %2 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %3 = extractvalue { ptr, i32 } %2, 0
// CHECK:STDOUT:   store ptr %3, ptr %exn.slot, align 8
// CHECK:STDOUT:   %4 = extractvalue { ptr, i32 } %2, 1
// CHECK:STDOUT:   store i32 %4, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %5 = call ptr @__cxa_begin_catch(ptr %exn) #2
// CHECK:STDOUT:   %call = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 70) #2
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #7
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %6 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %7 = extractvalue { ptr, i32 } %6, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %7) #8
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_COp:thunk:Copy.eac23212d33de5fb.Core:Y.Cpp"(ptr sret([4 x i8]) %return, ptr %self) #1 !dbg !14 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_ZN1YC1ERKS_.carbon_thunk._(ptr %self, ptr %return), !dbg !17
// CHECK:STDOUT:   ret void, !dbg !17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CC.Main(ptr %s) #2 !dbg !19 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %t.var = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !24
// CHECK:STDOUT:   %.loc19_34.5.temp = alloca [4 x i8], align 4, !dbg !25
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %t.var), !dbg !24
// CHECK:STDOUT:   %.loc19_34.1.a = getelementptr inbounds nuw i8, ptr %s, i64 0, !dbg !25
// CHECK:STDOUT:   %.loc19_34.1.a.load = load i8, ptr %.loc19_34.1.a, align 1, !dbg !25
// CHECK:STDOUT:   %.loc19_34.1 = trunc i8 %.loc19_34.1.a.load to i1, !dbg !25
// CHECK:STDOUT:   %.loc19_34.2.a = getelementptr inbounds nuw i8, ptr %t.var, i64 0, !dbg !25
// CHECK:STDOUT:   %.loc19_34.3 = zext i1 %.loc19_34.1 to i8, !dbg !25
// CHECK:STDOUT:   store i8 %.loc19_34.3, ptr %.loc19_34.2.a, align 1, !dbg !25
// CHECK:STDOUT:   %.loc19_34.4.c = getelementptr inbounds nuw i8, ptr %s, i64 8, !dbg !25
// CHECK:STDOUT:   %.loc19_34.4.c.load = load ptr, ptr %.loc19_34.4.c, align 8, !dbg !25
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc19_34.5.temp), !dbg !25
// CHECK:STDOUT:   %.loc19_34.6.c = getelementptr inbounds nuw i8, ptr %t.var, i64 4, !dbg !25
// CHECK:STDOUT:   call void @_ZN1YC1ERKS_.carbon_thunk._(ptr %.loc19_34.4.c.load, ptr %.loc19_34.6.c), !dbg !25
// CHECK:STDOUT:   %.loc20_11.c = getelementptr inbounds nuw i8, ptr %t.var, i64 4, !dbg !27
// CHECK:STDOUT:   %.loc20_13.1.v = getelementptr inbounds nuw i8, ptr %.loc20_11.c, i64 0, !dbg !27
// CHECK:STDOUT:   %.loc20_13.2 = load i32, ptr %.loc20_13.1.v, align 4, !dbg !27
// CHECK:STDOUT:   ret i32 %.loc20_13.2, !dbg !28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %s) #2 !dbg !30 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %G.call = call i32 @_CG.Main.7b31c5fd250cc38a(ptr %s), !dbg !36
// CHECK:STDOUT:   %C.call = call i32 @_CC.Main(ptr %s), !dbg !38
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %G.call, %C.call, !dbg !36
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.7ed09e0440e3b0dc:core.Copy.Core"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %self) #2 !dbg !41 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_31.3.temp = alloca [4 x i8], align 4, !dbg !43
// CHECK:STDOUT:   %.loc14_31.1.a = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !43
// CHECK:STDOUT:   %.loc14_31.1.a.load = load i8, ptr %.loc14_31.1.a, align 1, !dbg !43
// CHECK:STDOUT:   %.loc14_31.1 = trunc i8 %.loc14_31.1.a.load to i1, !dbg !43
// CHECK:STDOUT:   %.loc14_31.2.c = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !43
// CHECK:STDOUT:   %.loc14_31.2.c.load = load ptr, ptr %.loc14_31.2.c, align 8, !dbg !43
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc14_31.3.temp), !dbg !43
// CHECK:STDOUT:   %.loc14_31.4.c = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !43
// CHECK:STDOUT:   call void @_ZN1YC1ERKS_.carbon_thunk._(ptr %.loc14_31.2.c.load, ptr %.loc14_31.4.c), !dbg !43
// CHECK:STDOUT:   %.loc14_31.10.a = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !43
// CHECK:STDOUT:   %.loc14_31.11 = zext i1 %.loc14_31.1 to i8, !dbg !43
// CHECK:STDOUT:   store i8 %.loc14_31.11, ptr %.loc14_31.10.a, align 1, !dbg !43
// CHECK:STDOUT:   ret void, !dbg !43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CG.Main.7b31c5fd250cc38a(ptr %s) #2 !dbg !45 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %t.var = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !50
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %t.var), !dbg !50
// CHECK:STDOUT:   call void @"_COp.7ed09e0440e3b0dc:core.Copy.Core"(ptr %t.var, ptr %s), !dbg !51
// CHECK:STDOUT:   %.loc15_11.c = getelementptr inbounds nuw i8, ptr %t.var, i64 4, !dbg !53
// CHECK:STDOUT:   %.loc15_13.1.v = getelementptr inbounds nuw i8, ptr %.loc15_11.c, i64 0, !dbg !53
// CHECK:STDOUT:   %.loc15_13.2 = load i32, ptr %.loc15_13.1.v, align 4, !dbg !53
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e76922ea729e2dc9(ptr %t.var), !dbg !50
// CHECK:STDOUT:   ret i32 %.loc15_13.2, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.e76922ea729e2dc9(ptr %t) #2 !dbg !59 {
// CHECK:STDOUT:   ret void, !dbg !64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZN1YC1ERKS_(ptr noundef nonnull align 4 dereferenceable(4), ptr noundef nonnull align 4 dereferenceable(4)) unnamed_addr #4
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @__gxx_personality_v0(...)
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @__cxa_begin_catch(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare noundef i64 @write(i32 noundef, ptr noundef, i64 noundef) #5
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @__cxa_rethrow()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noinline noreturn nounwind uwtable
// CHECK:STDOUT: define linkonce_odr hidden void @__clang_call_terminate(ptr noundef %0) #6 comdat {
// CHECK:STDOUT:   %2 = call ptr @__cxa_begin_catch(ptr %0) #2
// CHECK:STDOUT:   call void @_ZSt9terminatev() #8
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZSt9terminatev()
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 3, 2, 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { nounwind }
// CHECK:STDOUT: attributes #3 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #4 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #7 = { noreturn }
// CHECK:STDOUT: attributes #8 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!73, !74, !75, !76, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!78}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "generic_then_concrete.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!7, !7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!6, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:Copy.eac23212d33de5fb.Core:Y.Cpp", scope: null, file: !4, line: 8, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !18)
// CHECK:STDOUT: !15 = !DILocalVariable(arg: 1, scope: !14, type: !7)
// CHECK:STDOUT: !17 = !DILocation(line: 8, column: 3, scope: !14)
// CHECK:STDOUT: !18 = !{!15}
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "C", linkageName: "_CC.Main", scope: null, file: !4, line: 18, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !29)
// CHECK:STDOUT: !20 = !DILocalVariable(arg: 1, scope: !19, type: !7)
// CHECK:STDOUT: !24 = !DILocation(line: 19, column: 3, scope: !19)
// CHECK:STDOUT: !25 = !DILocation(line: 19, column: 34, scope: !19)
// CHECK:STDOUT: !27 = !DILocation(line: 20, column: 10, scope: !19)
// CHECK:STDOUT: !28 = !DILocation(line: 20, column: 3, scope: !19)
// CHECK:STDOUT: !29 = !{!20}
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !4, line: 23, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !40)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 1, scope: !30, type: !7)
// CHECK:STDOUT: !36 = !DILocation(line: 24, column: 10, scope: !30)
// CHECK:STDOUT: !38 = !DILocation(line: 24, column: 17, scope: !30)
// CHECK:STDOUT: !39 = !DILocation(line: 24, column: 3, scope: !30)
// CHECK:STDOUT: !40 = !{!31}
// CHECK:STDOUT: !41 = distinct !DISubprogram(name: "Op", linkageName: "_COp.7ed09e0440e3b0dc:core.Copy.Core", scope: null, file: !4, line: 14, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !44)
// CHECK:STDOUT: !42 = !DILocalVariable(arg: 1, scope: !41, type: !7)
// CHECK:STDOUT: !43 = !DILocation(line: 14, column: 31, scope: !41)
// CHECK:STDOUT: !44 = !{!42}
// CHECK:STDOUT: !45 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main.7b31c5fd250cc38a", scope: null, file: !4, line: 13, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !57)
// CHECK:STDOUT: !46 = !DILocalVariable(arg: 1, scope: !45, type: !7)
// CHECK:STDOUT: !50 = !DILocation(line: 14, column: 3, scope: !45)
// CHECK:STDOUT: !51 = !DILocation(line: 14, column: 31, scope: !45)
// CHECK:STDOUT: !53 = !DILocation(line: 15, column: 10, scope: !45)
// CHECK:STDOUT: !54 = !{null, !7}
// CHECK:STDOUT: !55 = !DISubroutineType(types: !54)
// CHECK:STDOUT: !56 = !DILocation(line: 15, column: 3, scope: !45)
// CHECK:STDOUT: !57 = !{!46}
// CHECK:STDOUT: !58 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !59 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.e76922ea729e2dc9", scope: null, file: !58, line: 32, type: !55, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !65)
// CHECK:STDOUT: !60 = !DILocalVariable(arg: 1, scope: !59, type: !7)
// CHECK:STDOUT: !64 = !DILocation(line: 32, column: 1, scope: !59)
// CHECK:STDOUT: !65 = !{!60}
// CHECK:STDOUT: !66 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !67 = !{!"omnipotent char", !66, i64 0}
// CHECK:STDOUT: !68 = !{!"any pointer", !67, i64 0}
// CHECK:STDOUT: !69 = !{!"p1 _ZTS1Y", !68, i64 0}
// CHECK:STDOUT: !70 = !{!69, !69, i64 0}
// CHECK:STDOUT: !71 = !{!"int", !67, i64 0}
// CHECK:STDOUT: !73 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !74 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !75 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !76 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !77 = !{!"__libc_errno", !71, i64 0}
// CHECK:STDOUT: !78 = !{!77, !71, i64 0}
// CHECK:STDOUT:
