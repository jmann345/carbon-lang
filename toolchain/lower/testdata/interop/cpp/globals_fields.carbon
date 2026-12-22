// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/globals_fields.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/globals_fields.carbon

// A field of a C++ global object is a constant address: the byte offset that
// Clang gave the field, from the address of the object.

// --- fields.h

struct Point {
  int x;
  int y;
};

struct Rect {
  Point lo;
  Point hi;
  int tags[2];
};

struct Weight {
  double w;
};

struct Shape : Weight, Rect {
  bool filled;
  int color;
};

union Bits {
  int whole;
  short part;
};

extern Rect rect;
extern Shape shape;
extern Bits bits;
inline constexpr Point origin = {1, 2};

struct Holder {
  static inline Point held = {3, 4};
};

struct Huge {
  char head[5000000000];
  int tail;
};

extern Huge huge;

// --- import_fields.carbon

library "[[@TEST_NAME]]";

import Cpp library "fields.h";

fn ReadField() -> i32 {
  return Cpp.rect.lo.y;
}

fn ReadNestedField() -> i32 {
  return Cpp.rect.hi.y;
}

fn WriteNestedField() {
  Cpp.rect.hi.y = 5;
}

fn AddrOfField() -> Cpp.Point* {
  return &Cpp.rect.hi;
}

fn ReadArrayField(i: i32) -> i32 {
  return Cpp.rect.tags[i];
}

fn ReadBaseField() -> i32 {
  return Cpp.shape.hi.x;
}

fn WriteDerivedField() {
  Cpp.shape.color = 6;
}

fn ReadUnionField() -> i16 {
  return Cpp.bits.part;
}

fn ReadConstexprField() -> i32 {
  return Cpp.origin.y;
}

fn ReadStaticMemberField() -> i32 {
  return Cpp.Holder.held.y;
}

// An offset that does not fit into 32 bits.
fn ReadFarField() -> i32 {
  return Cpp.huge.tail;
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'import_fields.carbon'
// CHECK:STDOUT: source_filename = "import_fields.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.Rect = type { %struct.Point, %struct.Point, [2 x i32] }
// CHECK:STDOUT: %struct.Point = type { i32, i32 }
// CHECK:STDOUT: %struct.Shape = type { %struct.Weight, %struct.Rect, i8, i32 }
// CHECK:STDOUT: %struct.Weight = type { double }
// CHECK:STDOUT: %union.Bits = type { i32 }
// CHECK:STDOUT: %struct.Huge = type { [5000000000 x i8], i32 }
// CHECK:STDOUT:
// CHECK:STDOUT: $origin = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6Holder4heldE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @rect = external global %struct.Rect, align 4
// CHECK:STDOUT: @shape = external global %struct.Shape, align 8
// CHECK:STDOUT: @bits = external global %union.Bits, align 4
// CHECK:STDOUT: @origin = linkonce_odr dso_local constant %struct.Point { i32 1, i32 2 }, comdat, align 4
// CHECK:STDOUT: @_ZN6Holder4heldE = linkonce_odr dso_local global %struct.Point { i32 3, i32 4 }, comdat, align 4
// CHECK:STDOUT: @huge = external global %struct.Huge, align 4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadField.Main() #0 !dbg !20 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_21.2 = load i32, ptr getelementptr inbounds nuw (i8, ptr @rect, i64 4), align 4, !dbg !23
// CHECK:STDOUT:   ret i32 %.loc7_21.2, !dbg !24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadNestedField.Main() #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_21.2 = load i32, ptr getelementptr inbounds nuw (i8, ptr getelementptr inbounds nuw (i8, ptr @rect, i64 8), i64 4), align 4, !dbg !28
// CHECK:STDOUT:   ret i32 %.loc11_21.2, !dbg !29
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CWriteNestedField.Main() #0 !dbg !30 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store i32 5, ptr getelementptr inbounds nuw (i8, ptr getelementptr inbounds nuw (i8, ptr @rect, i64 8), i64 4), align 4, !dbg !31
// CHECK:STDOUT:   ret void, !dbg !32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CAddrOfField.Main() #0 !dbg !33 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret ptr getelementptr inbounds nuw (i8, ptr @rect, i64 8), !dbg !36
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadArrayField.Main(i32 %i) #0 !dbg !37 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc23_25.1 = sext i32 %i to i64, !dbg !43
// CHECK:STDOUT:   %.loc23_25.1.array.index = getelementptr inbounds [4 x i8], ptr getelementptr inbounds nuw (i8, ptr @rect, i64 16), i64 %.loc23_25.1, !dbg !43
// CHECK:STDOUT:   %.loc23_25.2 = load i32, ptr %.loc23_25.1.array.index, align 4, !dbg !43
// CHECK:STDOUT:   ret i32 %.loc23_25.2, !dbg !44
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadBaseField.Main() #0 !dbg !46 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc27_22.2 = load i32, ptr getelementptr inbounds nuw (i8, ptr getelementptr inbounds nuw (i8, ptr @shape, i64 8), i64 8), align 4, !dbg !49
// CHECK:STDOUT:   ret i32 %.loc27_22.2, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CWriteDerivedField.Main() #0 !dbg !51 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store i32 6, ptr getelementptr inbounds nuw (i8, ptr @shape, i64 36), align 4, !dbg !52
// CHECK:STDOUT:   ret void, !dbg !53
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i16 @_CReadUnionField.Main() #0 !dbg !54 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc35_18.2 = load i16, ptr @bits, align 2, !dbg !57
// CHECK:STDOUT:   ret i16 %.loc35_18.2, !dbg !58
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadConstexprField.Main() #0 !dbg !59 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc39_22.3 = load i32, ptr getelementptr inbounds nuw (i8, ptr @origin, i64 4), align 4, !dbg !62
// CHECK:STDOUT:   ret i32 %.loc39_22.3, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadStaticMemberField.Main() #0 !dbg !63 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc43_25.2 = load i32, ptr getelementptr inbounds nuw (i8, ptr @_ZN6Holder4heldE, i64 4), align 4, !dbg !66
// CHECK:STDOUT:   ret i32 %.loc43_25.2, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadFarField.Main() #0 !dbg !68 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc48_18.2 = load i32, ptr getelementptr inbounds nuw (i8, ptr @huge, i64 5000000000), align 4, !dbg !71
// CHECK:STDOUT:   ret i32 %.loc48_18.2, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!73, !74, !75, !76, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!81}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "import_fields.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 16, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !{!6}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = !{null}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !14 = !{!13}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !16 = !{!6, !6}
// CHECK:STDOUT: !17 = !DISubroutineType(types: !16)
// CHECK:STDOUT: !18 = !{!7}
// CHECK:STDOUT: !19 = !DISubroutineType(types: !18)
// CHECK:STDOUT: !20 = distinct !DISubprogram(name: "ReadField", linkageName: "_CReadField.Main", scope: null, file: !4, line: 6, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !23 = !DILocation(line: 7, column: 10, scope: !20)
// CHECK:STDOUT: !24 = !DILocation(line: 7, column: 3, scope: !20)
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "ReadNestedField", linkageName: "_CReadNestedField.Main", scope: null, file: !4, line: 10, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !28 = !DILocation(line: 11, column: 10, scope: !25)
// CHECK:STDOUT: !29 = !DILocation(line: 11, column: 3, scope: !25)
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "WriteNestedField", linkageName: "_CWriteNestedField.Main", scope: null, file: !4, line: 14, type: !12, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !31 = !DILocation(line: 15, column: 3, scope: !30)
// CHECK:STDOUT: !32 = !DILocation(line: 14, column: 1, scope: !30)
// CHECK:STDOUT: !33 = distinct !DISubprogram(name: "AddrOfField", linkageName: "_CAddrOfField.Main", scope: null, file: !4, line: 18, type: !15, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !36 = !DILocation(line: 19, column: 3, scope: !33)
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "ReadArrayField", linkageName: "_CReadArrayField.Main", scope: null, file: !4, line: 22, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !45)
// CHECK:STDOUT: !38 = !DILocalVariable(arg: 1, scope: !37, type: !6)
// CHECK:STDOUT: !43 = !DILocation(line: 23, column: 10, scope: !37)
// CHECK:STDOUT: !44 = !DILocation(line: 23, column: 3, scope: !37)
// CHECK:STDOUT: !45 = !{!38}
// CHECK:STDOUT: !46 = distinct !DISubprogram(name: "ReadBaseField", linkageName: "_CReadBaseField.Main", scope: null, file: !4, line: 26, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !49 = !DILocation(line: 27, column: 10, scope: !46)
// CHECK:STDOUT: !50 = !DILocation(line: 27, column: 3, scope: !46)
// CHECK:STDOUT: !51 = distinct !DISubprogram(name: "WriteDerivedField", linkageName: "_CWriteDerivedField.Main", scope: null, file: !4, line: 30, type: !12, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !52 = !DILocation(line: 31, column: 3, scope: !51)
// CHECK:STDOUT: !53 = !DILocation(line: 30, column: 1, scope: !51)
// CHECK:STDOUT: !54 = distinct !DISubprogram(name: "ReadUnionField", linkageName: "_CReadUnionField.Main", scope: null, file: !4, line: 34, type: !19, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !57 = !DILocation(line: 35, column: 10, scope: !54)
// CHECK:STDOUT: !58 = !DILocation(line: 35, column: 3, scope: !54)
// CHECK:STDOUT: !59 = distinct !DISubprogram(name: "ReadConstexprField", linkageName: "_CReadConstexprField.Main", scope: null, file: !4, line: 38, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !62 = !DILocation(line: 39, column: 3, scope: !59)
// CHECK:STDOUT: !63 = distinct !DISubprogram(name: "ReadStaticMemberField", linkageName: "_CReadStaticMemberField.Main", scope: null, file: !4, line: 42, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !66 = !DILocation(line: 43, column: 10, scope: !63)
// CHECK:STDOUT: !67 = !DILocation(line: 43, column: 3, scope: !63)
// CHECK:STDOUT: !68 = distinct !DISubprogram(name: "ReadFarField", linkageName: "_CReadFarField.Main", scope: null, file: !4, line: 47, type: !10, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !71 = !DILocation(line: 48, column: 10, scope: !68)
// CHECK:STDOUT: !72 = !DILocation(line: 48, column: 3, scope: !68)
// CHECK:STDOUT: !73 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !74 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !75 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !76 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !77 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !78 = !{!"omnipotent char", !77, i64 0}
// CHECK:STDOUT: !79 = !{!"int", !78, i64 0}
// CHECK:STDOUT: !80 = !{!"__libc_errno", !79, i64 0}
// CHECK:STDOUT: !81 = !{!80, !79, i64 0}
// CHECK:STDOUT:
