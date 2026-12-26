// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/operators/shift_other_signedness.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/operators/shift_other_signedness.carbon

// The count of a shift can have the other signedness than the shifted value.
// The result has the type of the shifted value: a right shift is logical for an
// unsigned value and arithmetic for a signed one.

fn UnsignedBySigned(a: u64, n: i32) -> u64 {
  return (a << n) >> n;
}

fn SignedByUnsigned(a: i16, n: u64) -> i16 {
  return (a << n) >> n;
}

// `u32` converts to `i64`, but the result is still a `u32`.
fn NarrowUnsignedByWiderSigned(a: u32, n: i64) -> u32 {
  return a >> n;
}

fn Compound(a: u8, n: i8, b: i32, m: u16) -> i32 {
  var x: u8 = a;
  x <<= n;
  var y: i32 = b;
  y >>= m;
  return y;
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'shift_other_signedness.carbon'
// CHECK:STDOUT: source_filename = "shift_other_signedness.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CUnsignedBySigned.Main(i64 %a, i32 %n) #0 !dbg !22 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %UInt.as.LeftShiftWith.impl.Op.call.rhs = zext i32 %n to i64, !dbg !29
// CHECK:STDOUT:   %UInt.as.LeftShiftWith.impl.Op.call = shl i64 %a, %UInt.as.LeftShiftWith.impl.Op.call.rhs, !dbg !29
// CHECK:STDOUT:   %UInt.as.RightShiftWith.impl.Op.call.rhs = zext i32 %n to i64, !dbg !32
// CHECK:STDOUT:   %UInt.as.RightShiftWith.impl.Op.call = lshr i64 %UInt.as.LeftShiftWith.impl.Op.call, %UInt.as.RightShiftWith.impl.Op.call.rhs, !dbg !32
// CHECK:STDOUT:   ret i64 %UInt.as.RightShiftWith.impl.Op.call, !dbg !33
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i16 @_CSignedByUnsigned.Main(i16 %a, i64 %n) #0 !dbg !35 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Int.as.LeftShiftWith.impl.Op.call.rhs = trunc i64 %n to i16, !dbg !42
// CHECK:STDOUT:   %Int.as.LeftShiftWith.impl.Op.call = shl i16 %a, %Int.as.LeftShiftWith.impl.Op.call.rhs, !dbg !42
// CHECK:STDOUT:   %Int.as.RightShiftWith.impl.Op.call.rhs = trunc i64 %n to i16, !dbg !45
// CHECK:STDOUT:   %Int.as.RightShiftWith.impl.Op.call = ashr i16 %Int.as.LeftShiftWith.impl.Op.call, %Int.as.RightShiftWith.impl.Op.call.rhs, !dbg !45
// CHECK:STDOUT:   ret i16 %Int.as.RightShiftWith.impl.Op.call, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CNarrowUnsignedByWiderSigned.Main(i32 %a, i64 %n) #0 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %UInt.as.RightShiftWith.impl.Op.call.rhs = trunc i64 %n to i32, !dbg !55
// CHECK:STDOUT:   %UInt.as.RightShiftWith.impl.Op.call = lshr i32 %a, %UInt.as.RightShiftWith.impl.Op.call.rhs, !dbg !55
// CHECK:STDOUT:   ret i32 %UInt.as.RightShiftWith.impl.Op.call, !dbg !57
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCompound.Main(i8 %a, i8 %n, i32 %b, i16 %m) #0 !dbg !59 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %x.var = alloca i8, align 1, !dbg !70
// CHECK:STDOUT:   %y.var = alloca i32, align 4, !dbg !75
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %x.var), !dbg !70
// CHECK:STDOUT:   store i8 %a, ptr %x.var, align 1, !dbg !70
// CHECK:STDOUT:   %UInt.as.LeftShiftAssignWith.impl.Op.call = load i8, ptr %x.var, align 1, !dbg !73
// CHECK:STDOUT:   %UInt.as.LeftShiftAssignWith.impl.Op.call1 = shl i8 %UInt.as.LeftShiftAssignWith.impl.Op.call, %n, !dbg !73
// CHECK:STDOUT:   store i8 %UInt.as.LeftShiftAssignWith.impl.Op.call1, ptr %x.var, align 1, !dbg !73
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %y.var), !dbg !75
// CHECK:STDOUT:   store i32 %b, ptr %y.var, align 4, !dbg !75
// CHECK:STDOUT:   %Int.as.RightShiftAssignWith.impl.Op.call = load i32, ptr %y.var, align 4, !dbg !78
// CHECK:STDOUT:   %Int.as.RightShiftAssignWith.impl.Op.call.rhs = zext i16 %m to i32, !dbg !78
// CHECK:STDOUT:   %Int.as.RightShiftAssignWith.impl.Op.call2 = ashr i32 %Int.as.RightShiftAssignWith.impl.Op.call, %Int.as.RightShiftAssignWith.impl.Op.call.rhs, !dbg !78
// CHECK:STDOUT:   store i32 %Int.as.RightShiftAssignWith.impl.Op.call2, ptr %y.var, align 4, !dbg !78
// CHECK:STDOUT:   %.loc35 = load i32, ptr %y.var, align 4, !dbg !80
// CHECK:STDOUT:   ret i32 %.loc35, !dbg !81
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "shift_other_signedness.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIBasicType(name: "int", size: 16, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !10 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !11 = !DIBasicType(name: "int", size: 8, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !12 = !DIBasicType(name: "int", size: 8, encoding: DW_ATE_signed)
// CHECK:STDOUT: !13 = !DIBasicType(name: "int", size: 16, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !14 = !{!6, !6, !7}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !16 = !{!8, !8, !6}
// CHECK:STDOUT: !17 = !DISubroutineType(types: !16)
// CHECK:STDOUT: !18 = !{!9, !9, !10}
// CHECK:STDOUT: !19 = !DISubroutineType(types: !18)
// CHECK:STDOUT: !20 = !{!7, !11, !12, !7, !13}
// CHECK:STDOUT: !21 = !DISubroutineType(types: !20)
// CHECK:STDOUT: !22 = distinct !DISubprogram(name: "UnsignedBySigned", linkageName: "_CUnsignedBySigned.Main", scope: null, file: !4, line: 17, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !34)
// CHECK:STDOUT: !23 = !DILocalVariable(arg: 1, scope: !22, type: !6)
// CHECK:STDOUT: !24 = !DILocalVariable(arg: 2, scope: !22, type: !7)
// CHECK:STDOUT: !29 = !DILocation(line: 18, column: 11, scope: !22)
// CHECK:STDOUT: !32 = !DILocation(line: 18, column: 10, scope: !22)
// CHECK:STDOUT: !33 = !DILocation(line: 18, column: 3, scope: !22)
// CHECK:STDOUT: !34 = !{!23, !24}
// CHECK:STDOUT: !35 = distinct !DISubprogram(name: "SignedByUnsigned", linkageName: "_CSignedByUnsigned.Main", scope: null, file: !4, line: 21, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !47)
// CHECK:STDOUT: !36 = !DILocalVariable(arg: 1, scope: !35, type: !8)
// CHECK:STDOUT: !37 = !DILocalVariable(arg: 2, scope: !35, type: !6)
// CHECK:STDOUT: !42 = !DILocation(line: 22, column: 11, scope: !35)
// CHECK:STDOUT: !45 = !DILocation(line: 22, column: 10, scope: !35)
// CHECK:STDOUT: !46 = !DILocation(line: 22, column: 3, scope: !35)
// CHECK:STDOUT: !47 = !{!36, !37}
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "NarrowUnsignedByWiderSigned", linkageName: "_CNarrowUnsignedByWiderSigned.Main", scope: null, file: !4, line: 26, type: !19, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !58)
// CHECK:STDOUT: !49 = !DILocalVariable(arg: 1, scope: !48, type: !9)
// CHECK:STDOUT: !50 = !DILocalVariable(arg: 2, scope: !48, type: !10)
// CHECK:STDOUT: !55 = !DILocation(line: 27, column: 10, scope: !48)
// CHECK:STDOUT: !57 = !DILocation(line: 27, column: 3, scope: !48)
// CHECK:STDOUT: !58 = !{!49, !50}
// CHECK:STDOUT: !59 = distinct !DISubprogram(name: "Compound", linkageName: "_CCompound.Main", scope: null, file: !4, line: 30, type: !21, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !82)
// CHECK:STDOUT: !60 = !DILocalVariable(arg: 1, scope: !59, type: !11)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 2, scope: !59, type: !12)
// CHECK:STDOUT: !62 = !DILocalVariable(arg: 3, scope: !59, type: !7)
// CHECK:STDOUT: !63 = !DILocalVariable(arg: 4, scope: !59, type: !13)
// CHECK:STDOUT: !70 = !DILocation(line: 31, column: 3, scope: !59)
// CHECK:STDOUT: !73 = !DILocation(line: 32, column: 3, scope: !59)
// CHECK:STDOUT: !75 = !DILocation(line: 33, column: 3, scope: !59)
// CHECK:STDOUT: !78 = !DILocation(line: 34, column: 3, scope: !59)
// CHECK:STDOUT: !80 = !DILocation(line: 35, column: 10, scope: !59)
// CHECK:STDOUT: !81 = !DILocation(line: 35, column: 3, scope: !59)
// CHECK:STDOUT: !82 = !{!60, !61, !62, !63}
// CHECK:STDOUT:
