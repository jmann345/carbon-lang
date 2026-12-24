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
// specific of a generic.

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
// CHECK:STDOUT:   %Optional.as.Copy.impl.Op.call = call ptr @"_COp.Optional.e5acd2d275bc1675.Core:Copy.Core.41e6e6139ccc9470"(ptr %.loc8_19.1), !dbg !22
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
// CHECK:STDOUT:   %Optional.as.Copy.impl.Op.call = call ptr @"_COp.Optional.e5acd2d275bc1675.Core:Copy.Core.41e6e6139ccc9470"(ptr %.loc14_19.1), !dbg !33
// CHECK:STDOUT:   ret ptr %Optional.as.Copy.impl.Op.call, !dbg !34
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_COp.Optional.e5acd2d275bc1675.Core:Copy.Core.41e6e6139ccc9470"(ptr %self) #0 !dbg !40 {
// CHECK:STDOUT:   ret ptr %self, !dbg !47
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @"_COp.Optional.e5acd2d275bc1675.Core:Copy.Core.41e6e6139ccc9470", { 1, 0 }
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
// CHECK:STDOUT: !40 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Optional.e5acd2d275bc1675.Core:Copy.Core.41e6e6139ccc9470", scope: null, file: !39, line: 50, type: !8, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !48)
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
// CHECK:STDOUT:   %Unwrap.call = call ptr @_CUnwrap.Main.7de60d70ffb8809f(ptr %m), !dbg !78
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
// CHECK:STDOUT: define linkonce_odr ptr @_CUnwrap.Main.7de60d70ffb8809f(ptr %m) #0 !dbg !97 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_19.1 = load ptr, ptr %m, align 8, !dbg !102
// CHECK:STDOUT:   %Copy.WithSelf.Op.call = call ptr @"_COp.Optional.e5acd2d275bc1675.Core:Copy.Core.41e6e6139ccc9470"(ptr %.loc5_19.1), !dbg !102
// CHECK:STDOUT:   ret ptr %Copy.WithSelf.Op.call, !dbg !103
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_COp.Optional.e5acd2d275bc1675.Core:Copy.Core.41e6e6139ccc9470"(ptr %self) #0 !dbg !105 {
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
// CHECK:STDOUT: !97 = distinct !DISubprogram(name: "Unwrap", linkageName: "_CUnwrap.Main.7de60d70ffb8809f", scope: null, file: !49, line: 4, type: !8, spFlags: DISPFlagDefinition, unit: !50, retainedNodes: !104)
// CHECK:STDOUT: !98 = !DILocalVariable(arg: 1, scope: !97, type: !6)
// CHECK:STDOUT: !102 = !DILocation(line: 5, column: 10, scope: !97)
// CHECK:STDOUT: !103 = !DILocation(line: 5, column: 3, scope: !97)
// CHECK:STDOUT: !104 = !{!98}
// CHECK:STDOUT: !105 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Optional.e5acd2d275bc1675.Core:Copy.Core.41e6e6139ccc9470", scope: null, file: !39, line: 50, type: !8, spFlags: DISPFlagDefinition, unit: !50, retainedNodes: !113)
// CHECK:STDOUT: !106 = !DILocalVariable(arg: 1, scope: !105, type: !6)
// CHECK:STDOUT: !112 = !DILocation(line: 51, column: 5, scope: !105)
// CHECK:STDOUT: !113 = !{!106}
// CHECK:STDOUT:
