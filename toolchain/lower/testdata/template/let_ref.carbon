// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/let_ref.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/let_ref.carbon

// --- let_ref_of_pointee.carbon

library "[[@TEST_NAME]]";

class Counter { var n: i32; }

// The category of `counter` depends on `T`, so each specific finds it from the
// binding's initializer: a reference to `*p`.
fn Increment[template T: type](p: T*) {
  let ref counter: Counter = *p;
  counter.n += 1;
}

fn Assign[template T: type](p: T*) {
  let ref counter: Counter = *p;
  let ref other: Counter = counter;
  other = {.n = 5};
}

fn Test(p: Counter*) {
  Increment(p);
  Assign(p);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_ref_of_pointee.carbon'
// CHECK:STDOUT: source_filename = "let_ref_of_pointee.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Counter.val.fd6 = internal constant { i32 } { i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CTest.Main(ptr %p) #0 !dbg !10 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CIncrement.Main.c5b2f1608a26f4c6(ptr %p), !dbg !14
// CHECK:STDOUT:   call void @_CAssign.Main.c5b2f1608a26f4c6(ptr %p), !dbg !16
// CHECK:STDOUT:   ret void, !dbg !17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CIncrement.Main.c5b2f1608a26f4c6(ptr %p) #0 !dbg !19 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_10.2.n = getelementptr inbounds nuw i8, ptr %p, i64 0, !dbg !26
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.call = load i32, ptr %.loc10_10.2.n, align 4, !dbg !26
// CHECK:STDOUT:   %Int.as.AddAssignWith.impl.Op.call1 = add i32 %Int.as.AddAssignWith.impl.Op.call, 1, !dbg !26
// CHECK:STDOUT:   store i32 %Int.as.AddAssignWith.impl.Op.call1, ptr %.loc10_10.2.n, align 4, !dbg !26
// CHECK:STDOUT:   ret void, !dbg !27
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAssign.Main.c5b2f1608a26f4c6(ptr %p) #0 !dbg !29 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.617.assign.temp = alloca { i32 }, align 4, !dbg !39
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.617.assign.temp), !dbg !39
// CHECK:STDOUT:   %.5fe.n = getelementptr inbounds nuw i8, ptr %.617.assign.temp, i64 0, !dbg !40
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.617.assign.temp, ptr align 4 @Counter.val.fd6, i64 4, i1 false), !dbg !39
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %p, ptr align 4 %.617.assign.temp, i64 4, i1 false), !dbg !39
// CHECK:STDOUT:   ret void, !dbg !41
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "let_ref_of_pointee.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{null, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = distinct !DISubprogram(name: "Test", linkageName: "_CTest.Main", scope: null, file: !4, line: 19, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !18)
// CHECK:STDOUT: !11 = !DILocalVariable(arg: 1, scope: !10, type: !7)
// CHECK:STDOUT: !14 = !DILocation(line: 20, column: 3, scope: !10)
// CHECK:STDOUT: !16 = !DILocation(line: 21, column: 3, scope: !10)
// CHECK:STDOUT: !17 = !DILocation(line: 19, column: 1, scope: !10)
// CHECK:STDOUT: !18 = !{!11}
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "Increment", linkageName: "_CIncrement.Main.c5b2f1608a26f4c6", scope: null, file: !4, line: 8, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !28)
// CHECK:STDOUT: !20 = !DILocalVariable(arg: 1, scope: !19, type: !7)
// CHECK:STDOUT: !26 = !DILocation(line: 10, column: 3, scope: !19)
// CHECK:STDOUT: !27 = !DILocation(line: 8, column: 1, scope: !19)
// CHECK:STDOUT: !28 = !{!20}
// CHECK:STDOUT: !29 = distinct !DISubprogram(name: "Assign", linkageName: "_CAssign.Main.c5b2f1608a26f4c6", scope: null, file: !4, line: 13, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !42)
// CHECK:STDOUT: !30 = !DILocalVariable(arg: 1, scope: !29, type: !7)
// CHECK:STDOUT: !39 = !DILocation(line: 16, column: 3, scope: !29)
// CHECK:STDOUT: !40 = !DILocation(line: 16, column: 11, scope: !29)
// CHECK:STDOUT: !41 = !DILocation(line: 13, column: 1, scope: !29)
// CHECK:STDOUT: !42 = !{!30}
// CHECK:STDOUT:
