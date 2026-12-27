// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/builtins/maybe_unformed_value_repr.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/builtins/maybe_unformed_value_repr.carbon

// Fork (OP-2, fork/optional2/plan.md §4, W-171): converting a value between
// `MaybeUnformed(T)` and `T`, whose value representations can differ, loads
// the value when the operand is passed by pointer and the result by copy, and
// stores it to a temporary in the other direction, concretely and in each
// specific of a generic. A one-element tuple or struct of a class, whose value
// holds a pointer to the element, is acquired element by element.

// --- concrete.carbon

library "[[@TEST_NAME]]";

fn FromBool(m: Core.MaybeUnformed(bool)) -> bool { return m unsafe as bool; }

fn FromOptionalPointer(m: Core.MaybeUnformed(Core.Optional(i32*)))
    -> Core.Optional(i32*) {
  return m unsafe as Core.Optional(i32*);
}

fn RoundTrip(o: Core.Optional(i32*)) -> Core.Optional(i32*) {
  let m: Core.MaybeUnformed(Core.Optional(i32*)) =
      o unsafe as Core.MaybeUnformed(Core.Optional(i32*));
  return m unsafe as Core.Optional(i32*);
}

// --- generic.carbon

library "[[@TEST_NAME]]";

fn Unwrap[T: Core.Copy & Core.Destroy](m: Core.MaybeUnformed(T)) -> T {
  return m unsafe as T;
}

fn CallBool(m: Core.MaybeUnformed(bool)) -> bool { return Unwrap(m); }

fn CallI32(m: Core.MaybeUnformed(i32)) -> i32 { return Unwrap(m); }

fn CallOptionalPointer(m: Core.MaybeUnformed(Core.Optional(i32*)))
    -> Core.Optional(i32*) {
  return Unwrap(m);
}

// --- aggregate.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
  var m: i64;
  impl as Core.Copy {
    fn Op(self) -> C { return {.n = self.n, .m = self.m}; }
  }
}

fn FromTuple(m: Core.MaybeUnformed((C,))) -> i32 {
  let t: (C,) = m unsafe as (C,);
  return t.0.n;
}

fn FromStruct(m: Core.MaybeUnformed({.c: C})) -> i32 {
  let s: {.c: C} = m unsafe as {.c: C};
  return s.c.n;
}

fn Unwrap[T: Core.Copy & Core.Destroy](m: Core.MaybeUnformed(T)) -> T {
  return m unsafe as T;
}

fn CallTuple(m: Core.MaybeUnformed((C,))) -> i32 { return Unwrap(m).0.n; }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'concrete.carbon'
// CHECK:STDOUT: source_filename = "concrete.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CFromBool.Main(ptr %m) #0 !dbg !9 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc4_68.3 = load i8, ptr %m, align 1, !dbg !14
// CHECK:STDOUT:   %.loc4_68.31 = trunc i8 %.loc4_68.3 to i1, !dbg !14
// CHECK:STDOUT:   ret i1 %.loc4_68.31, !dbg !15
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CFromOptionalPointer.Main(ptr %m) #0 !dbg !17 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_19.1 = load ptr, ptr %m, align 8, !dbg !22
// CHECK:STDOUT:   %Optional.as.Copy.impl.Op.call = call ptr @"_COp.Optional.1b3606060c17f4d6.Core:Copy.Core.ffd7d1b73d8f70b3"(ptr %.loc8_19.1), !dbg !22
// CHECK:STDOUT:   ret ptr %Optional.as.Copy.impl.Op.call, !dbg !23
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CRoundTrip.Main(ptr %o) #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_16.1 = alloca ptr, align 8, !dbg !30
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc13_16.1), !dbg !30
// CHECK:STDOUT:   store ptr %o, ptr %.loc13_16.1, align 8, !dbg !30
// CHECK:STDOUT:   %.loc14_19.1 = load ptr, ptr %.loc13_16.1, align 8, !dbg !33
// CHECK:STDOUT:   %Optional.as.Copy.impl.Op.call = call ptr @"_COp.Optional.1b3606060c17f4d6.Core:Copy.Core.ffd7d1b73d8f70b3"(ptr %.loc14_19.1), !dbg !33
// CHECK:STDOUT:   ret ptr %Optional.as.Copy.impl.Op.call, !dbg !34
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_COp.Optional.1b3606060c17f4d6.Core:Copy.Core.ffd7d1b73d8f70b3"(ptr %self) #0 !dbg !40 {
// CHECK:STDOUT:   ret ptr %self, !dbg !47
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @"_COp.Optional.1b3606060c17f4d6.Core:Copy.Core.ffd7d1b73d8f70b3", { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "concrete.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !7 = !{!6, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = distinct !DISubprogram(name: "FromBool", linkageName: "_CFromBool.Main", scope: null, file: !4, line: 4, type: !8, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !16)
// CHECK:STDOUT: !10 = !DILocalVariable(arg: 1, scope: !9, type: !6)
// CHECK:STDOUT: !14 = !DILocation(line: 4, column: 59, scope: !9)
// CHECK:STDOUT: !15 = !DILocation(line: 4, column: 52, scope: !9)
// CHECK:STDOUT: !16 = !{!10}
// CHECK:STDOUT: !17 = distinct !DISubprogram(name: "FromOptionalPointer", linkageName: "_CFromOptionalPointer.Main", scope: null, file: !4, line: 6, type: !8, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !24)
// CHECK:STDOUT: !18 = !DILocalVariable(arg: 1, scope: !17, type: !6)
// CHECK:STDOUT: !22 = !DILocation(line: 8, column: 10, scope: !17)
// CHECK:STDOUT: !23 = !DILocation(line: 8, column: 3, scope: !17)
// CHECK:STDOUT: !24 = !{!18}
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "RoundTrip", linkageName: "_CRoundTrip.Main", scope: null, file: !4, line: 11, type: !8, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !35)
// CHECK:STDOUT: !26 = !DILocalVariable(arg: 1, scope: !25, type: !6)
// CHECK:STDOUT: !30 = !DILocation(line: 13, column: 7, scope: !25)
// CHECK:STDOUT: !33 = !DILocation(line: 14, column: 10, scope: !25)
// CHECK:STDOUT: !34 = !DILocation(line: 14, column: 3, scope: !25)
// CHECK:STDOUT: !35 = !{!26}
// CHECK:STDOUT: !39 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !40 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Optional.1b3606060c17f4d6.Core:Copy.Core.ffd7d1b73d8f70b3", scope: null, file: !39, line: 50, type: !8, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !48)
// CHECK:STDOUT: !41 = !DILocalVariable(arg: 1, scope: !40, type: !6)
// CHECK:STDOUT: !47 = !DILocation(line: 51, column: 5, scope: !40)
// CHECK:STDOUT: !48 = !{!41}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'generic.carbon'
// CHECK:STDOUT: source_filename = "generic.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CCallBool.Main(ptr %m) #0 !dbg !54 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Unwrap.call = call i1 @_CUnwrap.Main.7b31c5fd250cc38a(ptr %m), !dbg !60
// CHECK:STDOUT:   ret i1 %Unwrap.call, !dbg !61
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallI32.Main(i32 %m) #0 !dbg !63 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Unwrap.call = call i32 @_CUnwrap.Main.772bfcb3c68a801a(i32 %m), !dbg !69
// CHECK:STDOUT:   ret i32 %Unwrap.call, !dbg !70
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CCallOptionalPointer.Main(ptr %m) #0 !dbg !72 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Unwrap.call = call ptr @_CUnwrap.Main.44d9d9c7ab46f674(ptr %m), !dbg !78
// CHECK:STDOUT:   ret ptr %Unwrap.call, !dbg !79
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CUnwrap.Main.7b31c5fd250cc38a(ptr %m) #0 !dbg !81 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_19.1 = load i8, ptr %m, align 1, !dbg !86
// CHECK:STDOUT:   %.loc5_19.11 = trunc i8 %.loc5_19.1 to i1, !dbg !86
// CHECK:STDOUT:   ret i1 %.loc5_19.11, !dbg !87
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CUnwrap.Main.772bfcb3c68a801a(i32 %m) #0 !dbg !89 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 %m, !dbg !95
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @_CUnwrap.Main.44d9d9c7ab46f674(ptr %m) #0 !dbg !97 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_19.1 = load ptr, ptr %m, align 8, !dbg !102
// CHECK:STDOUT:   %Copy.WithSelf.Op.call = call ptr @"_COp.Optional.1b3606060c17f4d6.Core:Copy.Core.ffd7d1b73d8f70b3"(ptr %.loc5_19.1), !dbg !102
// CHECK:STDOUT:   ret ptr %Copy.WithSelf.Op.call, !dbg !103
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_COp.Optional.1b3606060c17f4d6.Core:Copy.Core.ffd7d1b73d8f70b3"(ptr %self) #0 !dbg !105 {
// CHECK:STDOUT:   ret ptr %self, !dbg !112
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!50}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !7 = !{!6, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !39 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !49 = !DIFile(filename: "generic.carbon", directory: "")
// CHECK:STDOUT: !50 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !49, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !51 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !52 = !{!51, !51}
// CHECK:STDOUT: !53 = !DISubroutineType(types: !52)
// CHECK:STDOUT: !54 = distinct !DISubprogram(name: "CallBool", linkageName: "_CCallBool.Main", scope: null, file: !49, line: 8, type: !8, spFlags: DISPFlagDefinition, unit: !50, retainedNodes: !62)
// CHECK:STDOUT: !55 = !DILocalVariable(arg: 1, scope: !54, type: !6)
// CHECK:STDOUT: !60 = !DILocation(line: 8, column: 59, scope: !54)
// CHECK:STDOUT: !61 = !DILocation(line: 8, column: 52, scope: !54)
// CHECK:STDOUT: !62 = !{!55}
// CHECK:STDOUT: !63 = distinct !DISubprogram(name: "CallI32", linkageName: "_CCallI32.Main", scope: null, file: !49, line: 10, type: !53, spFlags: DISPFlagDefinition, unit: !50, retainedNodes: !71)
// CHECK:STDOUT: !64 = !DILocalVariable(arg: 1, scope: !63, type: !51)
// CHECK:STDOUT: !69 = !DILocation(line: 10, column: 56, scope: !63)
// CHECK:STDOUT: !70 = !DILocation(line: 10, column: 49, scope: !63)
// CHECK:STDOUT: !71 = !{!64}
// CHECK:STDOUT: !72 = distinct !DISubprogram(name: "CallOptionalPointer", linkageName: "_CCallOptionalPointer.Main", scope: null, file: !49, line: 12, type: !8, spFlags: DISPFlagDefinition, unit: !50, retainedNodes: !80)
// CHECK:STDOUT: !73 = !DILocalVariable(arg: 1, scope: !72, type: !6)
// CHECK:STDOUT: !78 = !DILocation(line: 14, column: 10, scope: !72)
// CHECK:STDOUT: !79 = !DILocation(line: 14, column: 3, scope: !72)
// CHECK:STDOUT: !80 = !{!73}
// CHECK:STDOUT: !81 = distinct !DISubprogram(name: "Unwrap", linkageName: "_CUnwrap.Main.7b31c5fd250cc38a", scope: null, file: !49, line: 4, type: !8, spFlags: DISPFlagDefinition, unit: !50, retainedNodes: !88)
// CHECK:STDOUT: !82 = !DILocalVariable(arg: 1, scope: !81, type: !6)
// CHECK:STDOUT: !86 = !DILocation(line: 5, column: 10, scope: !81)
// CHECK:STDOUT: !87 = !DILocation(line: 5, column: 3, scope: !81)
// CHECK:STDOUT: !88 = !{!82}
// CHECK:STDOUT: !89 = distinct !DISubprogram(name: "Unwrap", linkageName: "_CUnwrap.Main.772bfcb3c68a801a", scope: null, file: !49, line: 4, type: !53, spFlags: DISPFlagDefinition, unit: !50, retainedNodes: !96)
// CHECK:STDOUT: !90 = !DILocalVariable(arg: 1, scope: !89, type: !51)
// CHECK:STDOUT: !95 = !DILocation(line: 5, column: 3, scope: !89)
// CHECK:STDOUT: !96 = !{!90}
// CHECK:STDOUT: !97 = distinct !DISubprogram(name: "Unwrap", linkageName: "_CUnwrap.Main.44d9d9c7ab46f674", scope: null, file: !49, line: 4, type: !8, spFlags: DISPFlagDefinition, unit: !50, retainedNodes: !104)
// CHECK:STDOUT: !98 = !DILocalVariable(arg: 1, scope: !97, type: !6)
// CHECK:STDOUT: !102 = !DILocation(line: 5, column: 10, scope: !97)
// CHECK:STDOUT: !103 = !DILocation(line: 5, column: 3, scope: !97)
// CHECK:STDOUT: !104 = !{!98}
// CHECK:STDOUT: !105 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Optional.1b3606060c17f4d6.Core:Copy.Core.ffd7d1b73d8f70b3", scope: null, file: !39, line: 50, type: !8, spFlags: DISPFlagDefinition, unit: !50, retainedNodes: !113)
// CHECK:STDOUT: !106 = !DILocalVariable(arg: 1, scope: !105, type: !6)
// CHECK:STDOUT: !112 = !DILocation(line: 51, column: 5, scope: !105)
// CHECK:STDOUT: !113 = !{!106}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'aggregate.carbon'
// CHECK:STDOUT: source_filename = "aggregate.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.C.Main:Copy.Core"(ptr sret({ i32, i64 }) %return, ptr %self) #0 !dbg !118 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_41.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !123
// CHECK:STDOUT:   %.loc8_41.2 = load i32, ptr %.loc8_41.1.n, align 4, !dbg !123
// CHECK:STDOUT:   %.loc8_54.1.m = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !124
// CHECK:STDOUT:   %.loc8_54.2 = load i64, ptr %.loc8_54.1.m, align 8, !dbg !124
// CHECK:STDOUT:   %.loc8_56.2.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !125
// CHECK:STDOUT:   store i32 %.loc8_41.2, ptr %.loc8_56.2.n, align 4, !dbg !125
// CHECK:STDOUT:   %.loc8_56.4.m = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !125
// CHECK:STDOUT:   store i64 %.loc8_54.2, ptr %.loc8_56.4.m, align 8, !dbg !125
// CHECK:STDOUT:   ret void, !dbg !126
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CFromTuple.Main(ptr %m) #0 !dbg !128 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_26.3.value = alloca { ptr }, align 8, !dbg !133
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc13_26.3.value), !dbg !133
// CHECK:STDOUT:   %.loc13_26.3 = getelementptr inbounds nuw i8, ptr %m, i64 0, !dbg !133
// CHECK:STDOUT:   %.loc13_26.31 = getelementptr inbounds nuw i8, ptr %.loc13_26.3.value, i64 0, !dbg !133
// CHECK:STDOUT:   store ptr %.loc13_26.3, ptr %.loc13_26.31, align 8, !dbg !133
// CHECK:STDOUT:   %.loc13_26.32 = load { ptr }, ptr %.loc13_26.3.value, align 8, !dbg !133
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = extractvalue { ptr } %.loc13_26.32, 0, !dbg !136
// CHECK:STDOUT:   %.loc14_13.1.n = getelementptr inbounds nuw i8, ptr %tuple.elem0.tuple.elem, i64 0, !dbg !136
// CHECK:STDOUT:   %.loc14_13.2 = load i32, ptr %.loc14_13.1.n, align 4, !dbg !136
// CHECK:STDOUT:   ret i32 %.loc14_13.2, !dbg !137
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CFromStruct.Main(ptr %m) #0 !dbg !139 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc18_29.3.value = alloca { ptr }, align 8, !dbg !144
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc18_29.3.value), !dbg !144
// CHECK:STDOUT:   %.loc18_29.3 = getelementptr inbounds nuw i8, ptr %m, i64 0, !dbg !144
// CHECK:STDOUT:   %.loc18_29.31 = getelementptr inbounds nuw i8, ptr %.loc18_29.3.value, i64 0, !dbg !144
// CHECK:STDOUT:   store ptr %.loc18_29.3, ptr %.loc18_29.31, align 8, !dbg !144
// CHECK:STDOUT:   %.loc18_29.32 = load { ptr }, ptr %.loc18_29.3.value, align 8, !dbg !144
// CHECK:STDOUT:   %.loc19_11.c = extractvalue { ptr } %.loc18_29.32, 0, !dbg !147
// CHECK:STDOUT:   %.loc19_13.1.n = getelementptr inbounds nuw i8, ptr %.loc19_11.c, i64 0, !dbg !147
// CHECK:STDOUT:   %.loc19_13.2 = load i32, ptr %.loc19_13.1.n, align 4, !dbg !147
// CHECK:STDOUT:   ret i32 %.loc19_13.2, !dbg !148
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallTuple.Main(ptr %m) #0 !dbg !150 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc26_67.3.temp = alloca { { i32, i64 } }, align 8, !dbg !156
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc26_67.3.temp), !dbg !156
// CHECK:STDOUT:   call void @_CUnwrap.Main.0a55da8e297f08d5(ptr %.loc26_67.3.temp, ptr %m), !dbg !156
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc26_67.3.temp, i64 0, !dbg !156
// CHECK:STDOUT:   %.loc26_70.1.n = getelementptr inbounds nuw i8, ptr %tuple.elem0.tuple.elem, i64 0, !dbg !156
// CHECK:STDOUT:   %.loc26_70.2 = load i32, ptr %.loc26_70.1.n, align 4, !dbg !156
// CHECK:STDOUT:   ret i32 %.loc26_70.2, !dbg !157
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CUnwrap.Main.0a55da8e297f08d5(ptr sret({ { i32, i64 } }) %return, ptr %m) #0 !dbg !159 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc23_19.1.value = alloca { ptr }, align 8, !dbg !164
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc23_19.1.value), !dbg !164
// CHECK:STDOUT:   %.loc23_19.1 = getelementptr inbounds nuw i8, ptr %m, i64 0, !dbg !164
// CHECK:STDOUT:   %.loc23_19.11 = getelementptr inbounds nuw i8, ptr %.loc23_19.1.value, i64 0, !dbg !164
// CHECK:STDOUT:   store ptr %.loc23_19.1, ptr %.loc23_19.11, align 8, !dbg !164
// CHECK:STDOUT:   %.loc23_19.12 = load { ptr }, ptr %.loc23_19.1.value, align 8, !dbg !164
// CHECK:STDOUT:   call void @"_COp.e95eea6de6dc681a:Copy.Core.34905616c5ddcb24"(ptr %return, { ptr } %.loc23_19.12), !dbg !164
// CHECK:STDOUT:   ret void, !dbg !165
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.e95eea6de6dc681a:Copy.Core.34905616c5ddcb24"(ptr sret({ { i32, i64 } }) %return, { ptr } %self) #0 !dbg !168 {
// CHECK:STDOUT:   %pack = alloca { ptr }, align 8, !dbg !174
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %pack), !dbg !174
// CHECK:STDOUT:   %tuple.elem = extractvalue { ptr } %self, 0, !dbg !174
// CHECK:STDOUT:   %pack.elem = getelementptr inbounds i8, ptr %pack, i64 0
// CHECK:STDOUT:   store ptr %tuple.elem, ptr %pack.elem, align 8
// CHECK:STDOUT:   %pack.elem1 = getelementptr inbounds i8, ptr %pack, i64 0, !dbg !178
// CHECK:STDOUT:   %pack.elem.load = load ptr, ptr %pack.elem1, align 8, !dbg !178
// CHECK:STDOUT:   %tuple.elem2 = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !178
// CHECK:STDOUT:   call void @"_COp.C.Main:Copy.Core"(ptr %tuple.elem2, ptr %pack.elem.load), !dbg !178
// CHECK:STDOUT:   ret void, !dbg !179
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 4, 3, 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!115}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !7 = !{!6, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !51 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !114 = !DIFile(filename: "aggregate.carbon", directory: "")
// CHECK:STDOUT: !115 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !114, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !116 = !{!51, !6}
// CHECK:STDOUT: !117 = !DISubroutineType(types: !116)
// CHECK:STDOUT: !118 = distinct !DISubprogram(name: "Op", linkageName: "_COp.C.Main:Copy.Core", scope: null, file: !114, line: 8, type: !8, spFlags: DISPFlagDefinition, unit: !115, retainedNodes: !127)
// CHECK:STDOUT: !119 = !DILocalVariable(arg: 1, scope: !118, type: !6)
// CHECK:STDOUT: !123 = !DILocation(line: 8, column: 37, scope: !118)
// CHECK:STDOUT: !124 = !DILocation(line: 8, column: 50, scope: !118)
// CHECK:STDOUT: !125 = !DILocation(line: 8, column: 31, scope: !118)
// CHECK:STDOUT: !126 = !DILocation(line: 8, column: 24, scope: !118)
// CHECK:STDOUT: !127 = !{!119}
// CHECK:STDOUT: !128 = distinct !DISubprogram(name: "FromTuple", linkageName: "_CFromTuple.Main", scope: null, file: !114, line: 12, type: !117, spFlags: DISPFlagDefinition, unit: !115, retainedNodes: !138)
// CHECK:STDOUT: !129 = !DILocalVariable(arg: 1, scope: !128, type: !6)
// CHECK:STDOUT: !133 = !DILocation(line: 13, column: 17, scope: !128)
// CHECK:STDOUT: !136 = !DILocation(line: 14, column: 10, scope: !128)
// CHECK:STDOUT: !137 = !DILocation(line: 14, column: 3, scope: !128)
// CHECK:STDOUT: !138 = !{!129}
// CHECK:STDOUT: !139 = distinct !DISubprogram(name: "FromStruct", linkageName: "_CFromStruct.Main", scope: null, file: !114, line: 17, type: !117, spFlags: DISPFlagDefinition, unit: !115, retainedNodes: !149)
// CHECK:STDOUT: !140 = !DILocalVariable(arg: 1, scope: !139, type: !6)
// CHECK:STDOUT: !144 = !DILocation(line: 18, column: 20, scope: !139)
// CHECK:STDOUT: !147 = !DILocation(line: 19, column: 10, scope: !139)
// CHECK:STDOUT: !148 = !DILocation(line: 19, column: 3, scope: !139)
// CHECK:STDOUT: !149 = !{!140}
// CHECK:STDOUT: !150 = distinct !DISubprogram(name: "CallTuple", linkageName: "_CCallTuple.Main", scope: null, file: !114, line: 26, type: !117, spFlags: DISPFlagDefinition, unit: !115, retainedNodes: !158)
// CHECK:STDOUT: !151 = !DILocalVariable(arg: 1, scope: !150, type: !6)
// CHECK:STDOUT: !156 = !DILocation(line: 26, column: 59, scope: !150)
// CHECK:STDOUT: !157 = !DILocation(line: 26, column: 52, scope: !150)
// CHECK:STDOUT: !158 = !{!151}
// CHECK:STDOUT: !159 = distinct !DISubprogram(name: "Unwrap", linkageName: "_CUnwrap.Main.0a55da8e297f08d5", scope: null, file: !114, line: 22, type: !8, spFlags: DISPFlagDefinition, unit: !115, retainedNodes: !166)
// CHECK:STDOUT: !160 = !DILocalVariable(arg: 1, scope: !159, type: !6)
// CHECK:STDOUT: !164 = !DILocation(line: 23, column: 10, scope: !159)
// CHECK:STDOUT: !165 = !DILocation(line: 23, column: 3, scope: !159)
// CHECK:STDOUT: !166 = !{!160}
// CHECK:STDOUT: !167 = !DIFile(filename: "{{.*}}/prelude/copy.carbon", directory: "")
// CHECK:STDOUT: !168 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e95eea6de6dc681a:Copy.Core.34905616c5ddcb24", scope: null, file: !167, line: 51, type: !8, spFlags: DISPFlagDefinition, unit: !115, retainedNodes: !180)
// CHECK:STDOUT: !169 = !DILocalVariable(arg: 1, scope: !168, type: !6)
// CHECK:STDOUT: !174 = !DILocation(line: 52, column: 10, scope: !168)
// CHECK:STDOUT: !178 = !DILocation(line: 53, column: 12, scope: !168)
// CHECK:STDOUT: !179 = !DILocation(line: 53, column: 5, scope: !168)
// CHECK:STDOUT: !180 = !{!169}
// CHECK:STDOUT:
