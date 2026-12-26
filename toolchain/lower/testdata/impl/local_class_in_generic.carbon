// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/impl/local_class_in_generic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/impl/local_class_in_generic.carbon

// A generic function declares a class and an `impl` for it. The functions of
// the `impl` name constants of the enclosing generic, which are not lowered in
// their own specifics.

interface HasId {
  fn Id() -> i32;
}

fn IdOfLocal(unused generic T: type) -> i32 {
  class Local {}
  impl Local as HasId {
    fn Id() -> i32 { return 3; }
  }
  return Local.(HasId.Id)();
}

fn Use() -> i32 {
  return IdOfLocal(bool);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'local_class_in_generic.carbon'
// CHECK:STDOUT: source_filename = "local_class_in_generic.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main() #0 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %IdOfLocal.call = call i32 @_CIdOfLocal.Main.a4c7fafe8a72cac4(), !dbg !42
// CHECK:STDOUT:   ret i32 %IdOfLocal.call, !dbg !43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CIdOfLocal.Main.a4c7fafe8a72cac4() #0 !dbg !44 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %HasId.WithSelf.Id.call = call i32 @"_CId.Local.eb057aa32837c84e:enclosed:HasId.Main.a4c7fafe8a72cac4"(), !dbg !47
// CHECK:STDOUT:   ret i32 %HasId.WithSelf.Id.call, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CId.Local.eb057aa32837c84e:enclosed:HasId.Main.a4c7fafe8a72cac4"() #0 !dbg !49 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 3, !dbg !52
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!36}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !35 = !DIFile(filename: "local_class_in_generic.carbon", directory: "")
// CHECK:STDOUT: !36 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !35, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !37 = !{!6}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !35, line: 29, type: !38, spFlags: DISPFlagDefinition, unit: !36)
// CHECK:STDOUT: !42 = !DILocation(line: 30, column: 10, scope: !39)
// CHECK:STDOUT: !43 = !DILocation(line: 30, column: 3, scope: !39)
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "IdOfLocal", linkageName: "_CIdOfLocal.Main.a4c7fafe8a72cac4", scope: null, file: !35, line: 21, type: !38, spFlags: DISPFlagDefinition, unit: !36)
// CHECK:STDOUT: !47 = !DILocation(line: 26, column: 10, scope: !44)
// CHECK:STDOUT: !48 = !DILocation(line: 26, column: 3, scope: !44)
// CHECK:STDOUT: !49 = distinct !DISubprogram(name: "Id", linkageName: "_CId.Local.eb057aa32837c84e:enclosed:HasId.Main.a4c7fafe8a72cac4", scope: null, file: !35, line: 24, type: !38, spFlags: DISPFlagDefinition, unit: !36)
// CHECK:STDOUT: !52 = !DILocation(line: 24, column: 22, scope: !49)
// CHECK:STDOUT:
