// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// ARGS: compile --optimize=size foo.carbon --target=x86_64-unknown-linux-gnu --phase=lower --dump-llvm-ir --exclude-dump-file-prefix=%{core}
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/driver/testdata/compile/optimize/optimize_size.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/driver/testdata/compile/optimize/optimize_size.carbon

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
// CHECK:STDOUT: @int_1.68a = internal constant i32 1
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CRand.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: minsize nounwind optsize
// CHECK:STDOUT: define i32 @_CNoInlineWithOz.Main() #0 !dbg !8 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Rand.call.loc4_15 = call i32 @_CRand.Main(), !dbg !11
// CHECK:STDOUT:   %Rand.call.loc4_24 = call i32 @_CRand.Main(), !dbg !12
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %Rand.call.loc4_15, %Rand.call.loc4_24, !dbg !11
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !13
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: minsize nounwind optsize
// CHECK:STDOUT: define i32 @_CCallNoInlineWithOptSize.Main() #0 !dbg !14 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %NoInlineWithOz.call = call i32 @_CNoInlineWithOz.Main(), !dbg !17
// CHECK:STDOUT:   ret i32 %NoInlineWithOz.call, !dbg !18
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: minsize nounwind optsize
// CHECK:STDOUT: define void @_CVectorizedWithOptSpeed.Main(ptr %a) #0 !dbg !19 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %n.var = alloca i32, align 4, !dbg !22
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %n.var), !dbg !22
// CHECK:STDOUT:   store i32 0, ptr %n.var, align 4, !dbg !22
// CHECK:STDOUT:   br label %while.cond, !dbg !24
// CHECK:STDOUT:
// CHECK:STDOUT: while.cond:                                       ; preds = %while.body, %entry
// CHECK:STDOUT:   %.loc15_10 = load i32, ptr %n.var, align 4, !dbg !25
// CHECK:STDOUT:   %Int.as.OrderedWith.impl.Less.call = icmp slt i32 %.loc15_10, 65536, !dbg !25
// CHECK:STDOUT:   br i1 %Int.as.OrderedWith.impl.Less.call, label %while.body, label %while.done, !dbg !24
// CHECK:STDOUT:
// CHECK:STDOUT: while.body:                                       ; preds = %while.cond
// CHECK:STDOUT:   %.loc16_10 = load i32, ptr %n.var, align 4, !dbg !28
// CHECK:STDOUT:   %.loc16_11 = sext i32 %.loc16_10 to i64, !dbg !29
// CHECK:STDOUT:   %.loc16_11.array.index = getelementptr inbounds [4 x i8], ptr %a, i64 %.loc16_11, !dbg !29
// CHECK:STDOUT:   %Int.as.MulAssignWith.impl.Op.call = load i32, ptr %.loc16_11.array.index, align 4, !dbg !29
// CHECK:STDOUT:   %Int.as.MulAssignWith.impl.Op.call1 = mul i32 %Int.as.MulAssignWith.impl.Op.call, 2, !dbg !29
// CHECK:STDOUT:   store i32 %Int.as.MulAssignWith.impl.Op.call1, ptr %.loc16_11.array.index, align 4, !dbg !29
// CHECK:STDOUT:   call void @"_COp.Int.e1be0ef58f3b95bf.Core:Inc.Core.be1e879c1ad406d8"(ptr %n.var), !dbg !31
// CHECK:STDOUT:   br label %while.cond, !dbg !34
// CHECK:STDOUT:
// CHECK:STDOUT: while.done:                                       ; preds = %while.cond
// CHECK:STDOUT:   ret void, !dbg !35
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: minsize nounwind optsize
// CHECK:STDOUT: define linkonce_odr void @"_COp.Int.e1be0ef58f3b95bf.Core:Inc.Core.be1e879c1ad406d8"(ptr %self) #0 !dbg !38 {
// CHECK:STDOUT:   %temp = alloca i32, align 4, !dbg !42
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !42
// CHECK:STDOUT:   store i32 1, ptr %temp, align 4, !dbg !42
// CHECK:STDOUT:   call void @"_COp:thunk:AddAssignWith.be8923d8bf94dd2c.Core:Int.e1be0ef58f3b95bf.Core:AddAssignWith.c0162510fe42c563.Core.0c3b49f69866960a"(ptr %self, i32 1), !dbg !41
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %temp), !dbg !42
// CHECK:STDOUT:   ret void, !dbg !45
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline minsize nounwind optsize
// CHECK:STDOUT: define linkonce_odr void @"_COp:thunk:AddAssignWith.be8923d8bf94dd2c.Core:Int.e1be0ef58f3b95bf.Core:AddAssignWith.c0162510fe42c563.Core.0c3b49f69866960a"(ptr %self, i32 %other) #2 !dbg !47 {
// CHECK:STDOUT:   %temp = alloca i32, align 4, !dbg !51
// CHECK:STDOUT:   %1 = call i32 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.63bd6fc28158f701"(i32 %other), !dbg !51
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !51
// CHECK:STDOUT:   store i32 %1, ptr %temp, align 4, !dbg !51
// CHECK:STDOUT:   %2 = load i32, ptr %temp, align 4, !dbg !51
// CHECK:STDOUT:   %3 = load i32, ptr %self, align 4, !dbg !51
// CHECK:STDOUT:   %4 = add i32 %3, %2, !dbg !51
// CHECK:STDOUT:   store i32 %4, ptr %self, align 4, !dbg !51
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %temp), !dbg !51
// CHECK:STDOUT:   ret void, !dbg !51
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: minsize nounwind optsize
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %t) #0 !dbg !56 {
// CHECK:STDOUT:   ret void, !dbg !61
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: minsize nounwind optsize
// CHECK:STDOUT: define linkonce_odr i32 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.63bd6fc28158f701"(i32 %self) #0 !dbg !63 {
// CHECK:STDOUT:   %temp = alloca i32, align 4, !dbg !68
// CHECK:STDOUT:   %1 = call i32 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self), !dbg !68
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !68
// CHECK:STDOUT:   store i32 %1, ptr %temp, align 4, !dbg !68
// CHECK:STDOUT:   %2 = load i32, ptr %temp, align 4, !dbg !68
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ff96e1fc24ffe9c2(ptr %temp), !dbg !68
// CHECK:STDOUT:   ret i32 %2, !dbg !70
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: minsize nounwind optsize
// CHECK:STDOUT: define linkonce_odr i32 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self) #0 !dbg !72 {
// CHECK:STDOUT:   ret i32 %self, !dbg !78
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.ff96e1fc24ffe9c2, { 0, 2, 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { minsize nounwind optsize }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #2 = { alwaysinline minsize nounwind optsize }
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
// CHECK:STDOUT: !17 = !DILocation(line: 9, column: 10, scope: !14)
// CHECK:STDOUT: !18 = !DILocation(line: 9, column: 3, scope: !14)
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "VectorizedWithOptSpeed", linkageName: "_CVectorizedWithOptSpeed.Main", scope: null, file: !0, line: 12, type: !7, spFlags: DISPFlagDefinition, unit: !1, retainedNodes: !36)
// CHECK:STDOUT: !20 = !DILocalVariable(arg: 1, scope: !19, type: !5)
// CHECK:STDOUT: !22 = !DILocation(line: 14, column: 3, scope: !19)
// CHECK:STDOUT: !24 = !DILocation(line: 15, column: 9, scope: !19)
// CHECK:STDOUT: !25 = !DILocation(line: 15, column: 10, scope: !19)
// CHECK:STDOUT: !28 = !DILocation(line: 16, column: 10, scope: !19)
// CHECK:STDOUT: !29 = !DILocation(line: 16, column: 5, scope: !19)
// CHECK:STDOUT: !31 = !DILocation(line: 17, column: 5, scope: !19)
// CHECK:STDOUT: !32 = !{null, !2}
// CHECK:STDOUT: !33 = !DISubroutineType(types: !32)
// CHECK:STDOUT: !34 = !DILocation(line: 15, column: 3, scope: !19)
// CHECK:STDOUT: !35 = !DILocation(line: 12, column: 1, scope: !19)
// CHECK:STDOUT: !36 = !{!20}
// CHECK:STDOUT: !37 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !38 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Int.e1be0ef58f3b95bf.Core:Inc.Core.be1e879c1ad406d8", scope: null, file: !37, line: 396, type: !33, spFlags: DISPFlagDefinition, unit: !1, retainedNodes: !46)
// CHECK:STDOUT: !39 = !DILocalVariable(arg: 1, scope: !38, type: !2)
// CHECK:STDOUT: !41 = !DILocation(line: 398, column: 5, scope: !38)
// CHECK:STDOUT: !42 = !DILocation(line: 398, column: 13, scope: !38)
// CHECK:STDOUT: !43 = !{null, !2, !2}
// CHECK:STDOUT: !44 = !DISubroutineType(types: !43)
// CHECK:STDOUT: !45 = !DILocation(line: 396, column: 3, scope: !38)
// CHECK:STDOUT: !46 = !{!39}
// CHECK:STDOUT: !47 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:AddAssignWith.be8923d8bf94dd2c.Core:Int.e1be0ef58f3b95bf.Core:AddAssignWith.c0162510fe42c563.Core.0c3b49f69866960a", scope: null, file: !37, line: 331, type: !44, spFlags: DISPFlagDefinition, unit: !1, retainedNodes: !54)
// CHECK:STDOUT: !48 = !DILocalVariable(arg: 1, scope: !47, type: !2)
// CHECK:STDOUT: !49 = !DILocalVariable(arg: 2, scope: !47, type: !2)
// CHECK:STDOUT: !51 = !DILocation(line: 331, column: 3, scope: !47)
// CHECK:STDOUT: !52 = !{!2, !2}
// CHECK:STDOUT: !53 = !DISubroutineType(types: !52)
// CHECK:STDOUT: !54 = !{!48, !49}
// CHECK:STDOUT: !55 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !56 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ff96e1fc24ffe9c2", scope: null, file: !55, line: 32, type: !33, spFlags: DISPFlagDefinition, unit: !1, retainedNodes: !62)
// CHECK:STDOUT: !57 = !DILocalVariable(arg: 1, scope: !56, type: !2)
// CHECK:STDOUT: !61 = !DILocation(line: 32, column: 1, scope: !56)
// CHECK:STDOUT: !62 = !{!57}
// CHECK:STDOUT: !63 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.63bd6fc28158f701", scope: null, file: !37, line: 64, type: !53, spFlags: DISPFlagDefinition, unit: !1, retainedNodes: !71)
// CHECK:STDOUT: !64 = !DILocalVariable(arg: 1, scope: !63, type: !2)
// CHECK:STDOUT: !68 = !DILocation(line: 66, column: 17, scope: !63)
// CHECK:STDOUT: !70 = !DILocation(line: 66, column: 5, scope: !63)
// CHECK:STDOUT: !71 = !{!64}
// CHECK:STDOUT: !72 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8", scope: null, file: !37, line: 59, type: !53, spFlags: DISPFlagDefinition, unit: !1, retainedNodes: !79)
// CHECK:STDOUT: !73 = !DILocalVariable(arg: 1, scope: !72, type: !2)
// CHECK:STDOUT: !78 = !DILocation(line: 59, column: 28, scope: !72)
// CHECK:STDOUT: !79 = !{!73}
// CHECK:STDOUT: !80 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !81 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT:
