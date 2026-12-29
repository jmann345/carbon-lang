// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/class/adapter_as_base.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/class/adapter_as_base.carbon

// An adapter of `i32` is initialized by a copy, also if it is the base of a
// class, whose object is initialized in place.

base class Number {
  adapt i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return (self as i32) as Self; }
  }
}

class Derived {
  extend base: Number;
}

fn MakeNumber() -> Number { return (1 as i32) as Number; }

fn MakeDerived() -> Derived { return {.base = MakeNumber()}; }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'adapter_as_base.carbon'
// CHECK:STDOUT: source_filename = "adapter_as_base.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_COp.Number.Main:Copy.Core"(i32 %self) #0 !dbg !30 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Number.as.Copy.impl.Op.call = call i32 @"_COp.Number.Main:Copy.Core"(i32 %self), !dbg !36
// CHECK:STDOUT:   ret i32 %Number.as.Copy.impl.Op.call, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CMakeNumber.Main() #0 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Number.as.Copy.impl.Op.call = call i32 @"_COp.Number.Main:Copy.Core"(i32 1), !dbg !42
// CHECK:STDOUT:   ret i32 %Number.as.Copy.impl.Op.call, !dbg !43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeDerived.Main(ptr sret({ i32 }) %return) #0 !dbg !44 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %MakeNumber.call = call i32 @_CMakeNumber.Main(), !dbg !47
// CHECK:STDOUT:   %.loc29_59.4.base = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !48
// CHECK:STDOUT:   store i32 %MakeNumber.call, ptr %.loc29_59.4.base, align 4, !dbg !48
// CHECK:STDOUT:   ret void, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "adapter_as_base.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !{!22, !22}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !25 = !{!22}
// CHECK:STDOUT: !26 = !DISubroutineType(types: !25)
// CHECK:STDOUT: !27 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !28 = !{!27}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Number.Main:Copy.Core", scope: null, file: !20, line: 19, type: !24, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !38)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 1, scope: !30, type: !22)
// CHECK:STDOUT: !36 = !DILocation(line: 19, column: 34, scope: !30)
// CHECK:STDOUT: !37 = !DILocation(line: 19, column: 27, scope: !30)
// CHECK:STDOUT: !38 = !{!31}
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "MakeNumber", linkageName: "_CMakeNumber.Main", scope: null, file: !20, line: 27, type: !26, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !42 = !DILocation(line: 27, column: 36, scope: !39)
// CHECK:STDOUT: !43 = !DILocation(line: 27, column: 29, scope: !39)
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "MakeDerived", linkageName: "_CMakeDerived.Main", scope: null, file: !20, line: 29, type: !29, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !47 = !DILocation(line: 29, column: 47, scope: !44)
// CHECK:STDOUT: !48 = !DILocation(line: 29, column: 38, scope: !44)
// CHECK:STDOUT: !49 = !DILocation(line: 29, column: 31, scope: !44)
// CHECK:STDOUT:
