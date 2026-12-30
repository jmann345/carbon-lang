// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// ARGS: compile --optimize=speed foo.carbon --target=x86_64-unknown-linux-gnu --phase=optimize --dump-llvm-ir --exclude-dump-file-prefix=%{core}
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/driver/testdata/compile/optimize/optimize_speed.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/driver/testdata/compile/optimize/optimize_speed.carbon

// --- foo.carbon
fn Rand() -> i32;

fn NoInlineWithOz() -> i32 {
  return Rand() + Rand();
}

fn CallNoInlineWithOptSize() -> i32 {
  // Should not be inlined with --optimize=size, because the body is larger than the call.
  return NoInlineWithOz();
}

fn VectorizedWithOptSpeed(a: array(i32, 65536)*) {
  // Should be vectorized with --optimize=speed, but not in other modes.
  var n: i32 = 0;
  while (n < 65536) {
    (*a)[n] *= 2;
    ++n;
  }
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'foo.carbon'
// CHECK:STDOUT: source_filename = "foo.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CRand.Main() local_unnamed_addr
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CNoInlineWithOz.Main() local_unnamed_addr #0 !dbg !8 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Rand.call.loc4_15 = tail call i32 @_CRand.Main() #0, !dbg !11
// CHECK:STDOUT:   %Rand.call.loc4_24 = tail call i32 @_CRand.Main() #0, !dbg !12
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %Rand.call.loc4_24, %Rand.call.loc4_15, !dbg !11
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !13
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallNoInlineWithOptSize.Main() local_unnamed_addr #0 !dbg !14 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Rand.call.loc4_15.i = tail call i32 @_CRand.Main() #0, !dbg !85
// CHECK:STDOUT:   %Rand.call.loc4_24.i = tail call i32 @_CRand.Main() #0, !dbg !86
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.i = add i32 %Rand.call.loc4_24.i, %Rand.call.loc4_15.i, !dbg !85
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call.i, !dbg !18
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nofree norecurse nosync nounwind memory(argmem: readwrite)
// CHECK:STDOUT: define void @_CVectorizedWithOptSpeed.Main(ptr nofree captures(none) %a) local_unnamed_addr #1 !dbg !19 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   br label %vector.body, !dbg !24
// CHECK:STDOUT:
// CHECK:STDOUT: vector.body:                                      ; preds = %vector.body, %entry
// CHECK:STDOUT:   %index = phi i64 [ 0, %entry ], [ %index.next.1, %vector.body ], !dbg !100
// CHECK:STDOUT:   %0 = getelementptr inbounds nuw [4 x i8], ptr %a, i64 %index, !dbg !29
// CHECK:STDOUT:   %1 = getelementptr inbounds nuw i8, ptr %0, i64 16, !dbg !29
// CHECK:STDOUT:   %wide.load = load <4 x i32>, ptr %0, align 4, !dbg !29
// CHECK:STDOUT:   %wide.load5 = load <4 x i32>, ptr %1, align 4, !dbg !29
// CHECK:STDOUT:   %2 = shl <4 x i32> %wide.load, splat (i32 1), !dbg !29
// CHECK:STDOUT:   %3 = shl <4 x i32> %wide.load5, splat (i32 1), !dbg !29
// CHECK:STDOUT:   store <4 x i32> %2, ptr %0, align 4, !dbg !29
// CHECK:STDOUT:   store <4 x i32> %3, ptr %1, align 4, !dbg !29
// CHECK:STDOUT:   %4 = getelementptr inbounds nuw [4 x i8], ptr %a, i64 %index, !dbg !29
// CHECK:STDOUT:   %5 = getelementptr inbounds nuw i8, ptr %4, i64 32, !dbg !29
// CHECK:STDOUT:   %6 = getelementptr inbounds nuw i8, ptr %4, i64 48, !dbg !29
// CHECK:STDOUT:   %wide.load.1 = load <4 x i32>, ptr %5, align 4, !dbg !29
// CHECK:STDOUT:   %wide.load5.1 = load <4 x i32>, ptr %6, align 4, !dbg !29
// CHECK:STDOUT:   %7 = shl <4 x i32> %wide.load.1, splat (i32 1), !dbg !29
// CHECK:STDOUT:   %8 = shl <4 x i32> %wide.load5.1, splat (i32 1), !dbg !29
// CHECK:STDOUT:   store <4 x i32> %7, ptr %5, align 4, !dbg !29
// CHECK:STDOUT:   store <4 x i32> %8, ptr %6, align 4, !dbg !29
// CHECK:STDOUT:   %index.next.1 = add nuw nsw i64 %index, 16, !dbg !100
// CHECK:STDOUT:   %9 = icmp eq i64 %index.next.1, 65536, !dbg !24
// CHECK:STDOUT:   br i1 %9, label %while.done, label %vector.body, !dbg !24, !llvm.loop !106
// CHECK:STDOUT:
// CHECK:STDOUT: while.done:                                       ; preds = %vector.body
// CHECK:STDOUT:   ret void, !dbg !35
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT:   uselistorder i64 %index, { 1, 0, 2 }
// CHECK:STDOUT:   uselistorder ptr %5, { 1, 0 }
// CHECK:STDOUT:   uselistorder ptr %6, { 1, 0 }
// CHECK:STDOUT:   uselistorder i64 %index.next.1, { 1, 0 }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nofree norecurse nosync nounwind memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1}
// CHECK:STDOUT: !llvm.module.flags = !{!80, !81}
// CHECK:STDOUT:
// CHECK:STDOUT: !0 = !DIFile(filename: "foo.carbon", directory: "")
// CHECK:STDOUT: !1 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !0, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !2 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !3 = !{!2}
// CHECK:STDOUT: !4 = !DISubroutineType(types: !3)
// CHECK:STDOUT: !5 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !6 = !{null, !5}
// CHECK:STDOUT: !7 = !DISubroutineType(types: !6)
// CHECK:STDOUT: !8 = distinct !DISubprogram(name: "NoInlineWithOz", linkageName: "_CNoInlineWithOz.Main", scope: null, file: !0, line: 3, type: !4, spFlags: DISPFlagDefinition, unit: !1)
// CHECK:STDOUT: !11 = !DILocation(line: 4, column: 10, scope: !8)
// CHECK:STDOUT: !12 = !DILocation(line: 4, column: 19, scope: !8)
// CHECK:STDOUT: !13 = !DILocation(line: 4, column: 3, scope: !8)
// CHECK:STDOUT: !14 = distinct !DISubprogram(name: "CallNoInlineWithOptSize", linkageName: "_CCallNoInlineWithOptSize.Main", scope: null, file: !0, line: 7, type: !4, spFlags: DISPFlagDefinition, unit: !1)
// CHECK:STDOUT: !18 = !DILocation(line: 9, column: 3, scope: !14)
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "VectorizedWithOptSpeed", linkageName: "_CVectorizedWithOptSpeed.Main", scope: null, file: !0, line: 12, type: !7, spFlags: DISPFlagDefinition, unit: !1, retainedNodes: !36)
// CHECK:STDOUT: !20 = !DILocalVariable(arg: 1, scope: !19, type: !5)
// CHECK:STDOUT: !24 = !DILocation(line: 15, column: 9, scope: !19)
// CHECK:STDOUT: !29 = !DILocation(line: 16, column: 5, scope: !19)
// CHECK:STDOUT: !32 = !{null, !2}
// CHECK:STDOUT: !33 = !DISubroutineType(types: !32)
// CHECK:STDOUT: !35 = !DILocation(line: 12, column: 1, scope: !19)
// CHECK:STDOUT: !36 = !{!20}
// CHECK:STDOUT: !37 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !38 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Int.e1be0ef58f3b95bf.Core:Inc.Core.be1e879c1ad406d8", scope: null, file: !37, line: 396, type: !33, spFlags: DISPFlagDefinition, unit: !1, retainedNodes: !46)
// CHECK:STDOUT: !39 = !DILocalVariable(arg: 1, scope: !38, type: !2)
// CHECK:STDOUT: !43 = !{null, !2, !2}
// CHECK:STDOUT: !44 = !DISubroutineType(types: !43)
// CHECK:STDOUT: !46 = !{!39}
// CHECK:STDOUT: !47 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:AddAssignWith.be8923d8bf94dd2c.Core:Int.e1be0ef58f3b95bf.Core:AddAssignWith.c0162510fe42c563.Core.0c3b49f69866960a", scope: null, file: !37, line: 331, type: !44, spFlags: DISPFlagDefinition, unit: !1, retainedNodes: !54)
// CHECK:STDOUT: !48 = !DILocalVariable(arg: 1, scope: !47, type: !2)
// CHECK:STDOUT: !49 = !DILocalVariable(arg: 2, scope: !47, type: !2)
// CHECK:STDOUT: !54 = !{!48, !49}
// CHECK:STDOUT: !80 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !81 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !84 = distinct !DILocation(line: 9, column: 10, scope: !14)
// CHECK:STDOUT: !85 = distinct !DILocation(line: 4, column: 10, scope: !8, inlinedAt: !84)
// CHECK:STDOUT: !86 = distinct !DILocation(line: 4, column: 19, scope: !8, inlinedAt: !84)
// CHECK:STDOUT: !98 = distinct !DILocation(line: 17, column: 5, scope: !19)
// CHECK:STDOUT: !99 = distinct !DILocation(line: 398, column: 5, scope: !38, inlinedAt: !98)
// CHECK:STDOUT: !100 = distinct !DILocation(line: 331, column: 3, scope: !47, inlinedAt: !99)
// CHECK:STDOUT: !103 = !{!"llvm.loop.isvectorized", i32 1}
// CHECK:STDOUT: !105 = !{!"llvm.loop.unroll.runtime.disable"}
// CHECK:STDOUT: !106 = distinct !{!106, !103, !105}
// CHECK:STDOUT:
