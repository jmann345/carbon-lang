// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/let/global_aggregate.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/let/global_aggregate.carbon

// The value of a type with a pointer value representation is the address of an
// object or of the values of the elements. A `let` at file scope lives as long
// as the program, so what its value refers to must be in global variables, never
// in the stack frame of `__global_init`, and the global variable of the binding
// holds the address.

// --- class_in_tuple.carbon

library "[[@TEST_NAME]]";

class C {
  var id: i32;
  var other: i64;
}

fn MakeC(id: i32) -> C;

let alone: C = MakeC(1);
let pair: (C, i32) = (MakeC(2), 3);
// A tuple of one class is passed by copy, and holds the address of the class.
let one: (C,) = (MakeC(4),);

fn ReadAlone() -> i32 { return alone.id; }
fn ReadPair() -> i32 { return pair.0.id; }
fn ReadOne() -> i32 { return one.0.id; }

// --- import_class_in_tuple.carbon

library "[[@TEST_NAME]]";

import library "class_in_tuple";

fn ReadImported() -> i32 { return alone.id + pair.0.id + one.0.id; }

// --- nested_tuple.carbon

library "[[@TEST_NAME]]";

fn MakeInt() -> i32;

// No instruction in SemIR stands for the storage of the inner tuple's value.
let nested: ((i32, i32), i32) = ((MakeInt(), 1), 2);

fn ReadNested() -> i32 { return nested.0.0; }

// --- constant.carbon

library "[[@TEST_NAME]]";

class C {
  var id: i32;
  var other: i64;
}

// `__global_init` has nothing to do for these.
let nested: ((i32, i32), i32) = ((1, 2), 3);
let one: (C,) = ({.id = 4, .other = 5},);

fn ReadNested() -> i32 { return nested.0.0; }
fn ReadOne() -> i32 { return one.0.id; }

// --- element_of_var.carbon

library "[[@TEST_NAME]]";

class C {
  var id: i32;
  var other: i64;
}

fn MakePair() -> (i32, C);

var v: (i32, C) = MakePair();

// The address of a part of a variable is a constant too.
let c: C = v.1;

fn ReadC() -> i32 { return c.id; }

// --- runtime_address.carbon

library "[[@TEST_NAME]]";

class C {
  var id: i32;
  var other: i64;
}

fn GetPtr() -> C*;

// Only `__global_init` can find this address, so the global variable of the
// binding is null before that.
let c: C = *GetPtr();

fn ReadC() -> i32 { return c.id; }

// --- thread_local.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Block {
  int first;
  int rest[7];
};
extern thread_local Block block;
''';

// Each thread has a `block` of its own, so this address is not a constant.
let b: Cpp.Block = Cpp.block;

fn ReadB() -> i32 { return b.first; }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'class_in_tuple.carbon'
// CHECK:STDOUT: source_filename = "class_in_tuple.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Calone.Main = constant ptr @global_init.loc11_23.1.temp
// CHECK:STDOUT: @_Cpair.Main = constant ptr @global_init.tuple.loc12
// CHECK:STDOUT: @_Cone.Main = constant { ptr } { ptr @global_init.loc14_25.1.temp }
// CHECK:STDOUT: @global_init.loc11_23.1.temp = internal global { i32, i64 } zeroinitializer, align 8
// CHECK:STDOUT: @global_init.loc12_30.1.temp = internal global { i32, i64 } zeroinitializer, align 8
// CHECK:STDOUT: @global_init.tuple.loc12 = internal global { ptr, i32 } zeroinitializer, align 8
// CHECK:STDOUT: @global_init.loc14_25.1.temp = internal global { i32, i64 } zeroinitializer, align 8
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakeC.Main(ptr sret({ i32, i64 }), i32)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadAlone.Main() #0 !dbg !13 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %alone.global_ref = load ptr, ptr @_Calone.Main, align 8, !dbg !16
// CHECK:STDOUT:   %.loc16_37.1.id = getelementptr inbounds nuw i8, ptr %alone.global_ref, i64 0, !dbg !16
// CHECK:STDOUT:   %.loc16_37.2 = load i32, ptr %.loc16_37.1.id, align 4, !dbg !16
// CHECK:STDOUT:   ret i32 %.loc16_37.2, !dbg !17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadPair.Main() #0 !dbg !18 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %pair.global_ref = load ptr, ptr @_Cpair.Main, align 8, !dbg !21
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %pair.global_ref, i64 0, !dbg !21
// CHECK:STDOUT:   %tuple.elem0.tuple.elem.load = load ptr, ptr %tuple.elem0.tuple.elem, align 8, !dbg !21
// CHECK:STDOUT:   %.loc17_37.1.id = getelementptr inbounds nuw i8, ptr %tuple.elem0.tuple.elem.load, i64 0, !dbg !21
// CHECK:STDOUT:   %.loc17_37.2 = load i32, ptr %.loc17_37.1.id, align 4, !dbg !21
// CHECK:STDOUT:   ret i32 %.loc17_37.2, !dbg !22
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadOne.Main() #0 !dbg !23 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %one.global_ref = load { ptr }, ptr @_Cone.Main, align 8, !dbg !26
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = extractvalue { ptr } %one.global_ref, 0, !dbg !26
// CHECK:STDOUT:   %.loc18_35.1.id = getelementptr inbounds nuw i8, ptr %tuple.elem0.tuple.elem, i64 0, !dbg !26
// CHECK:STDOUT:   %.loc18_35.2 = load i32, ptr %.loc18_35.1.id, align 4, !dbg !26
// CHECK:STDOUT:   ret i32 %.loc18_35.2, !dbg !27
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !30 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMakeC.Main(ptr @global_init.loc11_23.1.temp, i32 1), !dbg !31
// CHECK:STDOUT:   call void @_CMakeC.Main(ptr @global_init.loc12_30.1.temp, i32 2), !dbg !33
// CHECK:STDOUT:   store ptr @global_init.loc12_30.1.temp, ptr @global_init.tuple.loc12, align 8, !dbg !34
// CHECK:STDOUT:   store i32 3, ptr getelementptr inbounds nuw (i8, ptr @global_init.tuple.loc12, i64 8), align 4, !dbg !34
// CHECK:STDOUT:   call void @_CMakeC.Main(ptr @global_init.loc14_25.1.temp, i32 4), !dbg !36
// CHECK:STDOUT:   ret void, !dbg !39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @global_init.loc11_23.1.temp, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @global_init.tuple.loc12, { 1, 2, 0 }
// CHECK:STDOUT: uselistorder ptr @global_init.loc14_25.1.temp, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "class_in_tuple.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !11 = !{!6}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = distinct !DISubprogram(name: "ReadAlone", linkageName: "_CReadAlone.Main", scope: null, file: !4, line: 16, type: !12, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !16 = !DILocation(line: 16, column: 32, scope: !13)
// CHECK:STDOUT: !17 = !DILocation(line: 16, column: 25, scope: !13)
// CHECK:STDOUT: !18 = distinct !DISubprogram(name: "ReadPair", linkageName: "_CReadPair.Main", scope: null, file: !4, line: 17, type: !12, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !21 = !DILocation(line: 17, column: 31, scope: !18)
// CHECK:STDOUT: !22 = !DILocation(line: 17, column: 24, scope: !18)
// CHECK:STDOUT: !23 = distinct !DISubprogram(name: "ReadOne", linkageName: "_CReadOne.Main", scope: null, file: !4, line: 18, type: !12, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !26 = !DILocation(line: 18, column: 30, scope: !23)
// CHECK:STDOUT: !27 = !DILocation(line: 18, column: 23, scope: !23)
// CHECK:STDOUT: !28 = !{null}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !4, type: !29, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !31 = !DILocation(line: 11, column: 16, scope: !30)
// CHECK:STDOUT: !33 = !DILocation(line: 12, column: 23, scope: !30)
// CHECK:STDOUT: !34 = !DILocation(line: 12, column: 22, scope: !30)
// CHECK:STDOUT: !36 = !DILocation(line: 14, column: 18, scope: !30)
// CHECK:STDOUT: !39 = !DILocation(line: 0, scope: !30)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'import_class_in_tuple.carbon'
// CHECK:STDOUT: source_filename = "import_class_in_tuple.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Calone.Main = external global ptr
// CHECK:STDOUT: @_Cpair.Main = external global ptr
// CHECK:STDOUT: @_Cone.Main = external global { ptr }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadImported.Main() #0 !dbg !42 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %alone.global_ref = load ptr, ptr @_Calone.Main, align 8, !dbg !45
// CHECK:STDOUT:   %.loc6_40.1.id = getelementptr inbounds nuw i8, ptr %alone.global_ref, i64 0, !dbg !45
// CHECK:STDOUT:   %.loc6_40.2 = load i32, ptr %.loc6_40.1.id, align 4, !dbg !45
// CHECK:STDOUT:   %pair.global_ref = load ptr, ptr @_Cpair.Main, align 8, !dbg !46
// CHECK:STDOUT:   %tuple.elem0.loc6_50.tuple.elem = getelementptr inbounds nuw i8, ptr %pair.global_ref, i64 0, !dbg !46
// CHECK:STDOUT:   %tuple.elem0.loc6_50.tuple.elem.load = load ptr, ptr %tuple.elem0.loc6_50.tuple.elem, align 8, !dbg !46
// CHECK:STDOUT:   %.loc6_52.1.id = getelementptr inbounds nuw i8, ptr %tuple.elem0.loc6_50.tuple.elem.load, i64 0, !dbg !46
// CHECK:STDOUT:   %.loc6_52.2 = load i32, ptr %.loc6_52.1.id, align 4, !dbg !46
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc6_44 = add i32 %.loc6_40.2, %.loc6_52.2, !dbg !45
// CHECK:STDOUT:   %one.global_ref = load { ptr }, ptr @_Cone.Main, align 8, !dbg !47
// CHECK:STDOUT:   %tuple.elem0.loc6_61.tuple.elem = extractvalue { ptr } %one.global_ref, 0, !dbg !47
// CHECK:STDOUT:   %.loc6_63.1.id = getelementptr inbounds nuw i8, ptr %tuple.elem0.loc6_61.tuple.elem, i64 0, !dbg !47
// CHECK:STDOUT:   %.loc6_63.2 = load i32, ptr %.loc6_63.1.id, align 4, !dbg !47
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call.loc6_56 = add i32 %Int.as.AddWith.impl.Op.call.loc6_44, %.loc6_63.2, !dbg !45
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call.loc6_56, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakeC.Main(ptr sret({ i32, i64 }), i32)
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CReadAlone.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CReadPair.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CReadOne.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!41}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !11 = !{!6}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !40 = !DIFile(filename: "import_class_in_tuple.carbon", directory: "")
// CHECK:STDOUT: !41 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !40, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "ReadImported", linkageName: "_CReadImported.Main", scope: null, file: !40, line: 6, type: !12, spFlags: DISPFlagDefinition, unit: !41)
// CHECK:STDOUT: !45 = !DILocation(line: 6, column: 35, scope: !42)
// CHECK:STDOUT: !46 = !DILocation(line: 6, column: 46, scope: !42)
// CHECK:STDOUT: !47 = !DILocation(line: 6, column: 58, scope: !42)
// CHECK:STDOUT: !48 = !DILocation(line: 6, column: 28, scope: !42)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'nested_tuple.carbon'
// CHECK:STDOUT: source_filename = "nested_tuple.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Cnested.Main = constant ptr @global_init.tuple.loc7_51
// CHECK:STDOUT: @global_init.tuple.loc7_47 = internal global { i32, i32 } zeroinitializer, align 4
// CHECK:STDOUT: @global_init.tuple.loc7_51 = internal global { ptr, i32 } zeroinitializer, align 8
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CMakeInt.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadNested.Main() #0 !dbg !51 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %nested.global_ref = load ptr, ptr @_Cnested.Main, align 8, !dbg !54
// CHECK:STDOUT:   %tuple.elem0.loc9_39.tuple.elem = getelementptr inbounds nuw i8, ptr %nested.global_ref, i64 0, !dbg !54
// CHECK:STDOUT:   %tuple.elem0.loc9_39.tuple.elem.load = load ptr, ptr %tuple.elem0.loc9_39.tuple.elem, align 8, !dbg !54
// CHECK:STDOUT:   %tuple.elem0.loc9_41.tuple.elem = getelementptr inbounds nuw i8, ptr %tuple.elem0.loc9_39.tuple.elem.load, i64 0, !dbg !54
// CHECK:STDOUT:   %tuple.elem0.loc9_41.tuple.elem.load = load i32, ptr %tuple.elem0.loc9_41.tuple.elem, align 4, !dbg !54
// CHECK:STDOUT:   ret i32 %tuple.elem0.loc9_41.tuple.elem.load, !dbg !55
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !56 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %MakeInt.call = call i32 @_CMakeInt.Main(), !dbg !57
// CHECK:STDOUT:   store i32 %MakeInt.call, ptr @global_init.tuple.loc7_47, align 4, !dbg !58
// CHECK:STDOUT:   store i32 1, ptr getelementptr inbounds nuw (i8, ptr @global_init.tuple.loc7_47, i64 4), align 4, !dbg !58
// CHECK:STDOUT:   store ptr @global_init.tuple.loc7_47, ptr @global_init.tuple.loc7_51, align 8, !dbg !59
// CHECK:STDOUT:   store i32 2, ptr getelementptr inbounds nuw (i8, ptr @global_init.tuple.loc7_51, i64 8), align 4, !dbg !59
// CHECK:STDOUT:   ret void, !dbg !61
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @global_init.tuple.loc7_51, { 1, 2, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!50}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !11 = !{!6}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !28 = !{null}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !49 = !DIFile(filename: "nested_tuple.carbon", directory: "")
// CHECK:STDOUT: !50 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !49, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !51 = distinct !DISubprogram(name: "ReadNested", linkageName: "_CReadNested.Main", scope: null, file: !49, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !50)
// CHECK:STDOUT: !54 = !DILocation(line: 9, column: 33, scope: !51)
// CHECK:STDOUT: !55 = !DILocation(line: 9, column: 26, scope: !51)
// CHECK:STDOUT: !56 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !49, type: !29, spFlags: DISPFlagDefinition, unit: !50)
// CHECK:STDOUT: !57 = !DILocation(line: 7, column: 35, scope: !56)
// CHECK:STDOUT: !58 = !DILocation(line: 7, column: 34, scope: !56)
// CHECK:STDOUT: !59 = !DILocation(line: 7, column: 33, scope: !56)
// CHECK:STDOUT: !61 = !DILocation(line: 0, scope: !56)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'constant.carbon'
// CHECK:STDOUT: source_filename = "constant.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val = internal constant { i32, i64 } { i32 4, i64 5 }
// CHECK:STDOUT: @_Cnested.Main = constant ptr @tuple.0b5.nested
// CHECK:STDOUT: @tuple.380.nested = internal constant { i32, i32 } { i32 1, i32 2 }
// CHECK:STDOUT: @tuple.0b5.nested = internal constant { ptr, i32 } { ptr @tuple.380.nested, i32 3 }
// CHECK:STDOUT: @_Cone.Main = constant { ptr } { ptr @C.val.one }
// CHECK:STDOUT: @C.val.one = internal constant { i32, i64 } { i32 4, i64 5 }
// CHECK:STDOUT: @global_init.loc11_38.3.temp = internal global { i32, i64 } zeroinitializer, align 8
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadNested.Main() #0 !dbg !64 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %nested.global_ref = load ptr, ptr @_Cnested.Main, align 8, !dbg !67
// CHECK:STDOUT:   %tuple.elem0.loc13_39.tuple.elem = getelementptr inbounds nuw i8, ptr %nested.global_ref, i64 0, !dbg !67
// CHECK:STDOUT:   %tuple.elem0.loc13_39.tuple.elem.load = load ptr, ptr %tuple.elem0.loc13_39.tuple.elem, align 8, !dbg !67
// CHECK:STDOUT:   %tuple.elem0.loc13_41.tuple.elem = getelementptr inbounds nuw i8, ptr %tuple.elem0.loc13_39.tuple.elem.load, i64 0, !dbg !67
// CHECK:STDOUT:   %tuple.elem0.loc13_41.tuple.elem.load = load i32, ptr %tuple.elem0.loc13_41.tuple.elem, align 4, !dbg !67
// CHECK:STDOUT:   ret i32 %tuple.elem0.loc13_41.tuple.elem.load, !dbg !68
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadOne.Main() #0 !dbg !69 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %one.global_ref = load { ptr }, ptr @_Cone.Main, align 8, !dbg !72
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = extractvalue { ptr } %one.global_ref, 0, !dbg !72
// CHECK:STDOUT:   %.loc14_35.1.id = getelementptr inbounds nuw i8, ptr %tuple.elem0.tuple.elem, i64 0, !dbg !72
// CHECK:STDOUT:   %.loc14_35.2 = load i32, ptr %.loc14_35.1.id, align 4, !dbg !72
// CHECK:STDOUT:   ret i32 %.loc14_35.2, !dbg !73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !74 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 @global_init.loc11_38.3.temp, ptr align 8 @C.val.one, i64 16, i1 false), !dbg !76
// CHECK:STDOUT:   ret void, !dbg !77
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!63}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !11 = !{!6}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !28 = !{null}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !62 = !DIFile(filename: "constant.carbon", directory: "")
// CHECK:STDOUT: !63 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !62, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !64 = distinct !DISubprogram(name: "ReadNested", linkageName: "_CReadNested.Main", scope: null, file: !62, line: 13, type: !12, spFlags: DISPFlagDefinition, unit: !63)
// CHECK:STDOUT: !67 = !DILocation(line: 13, column: 33, scope: !64)
// CHECK:STDOUT: !68 = !DILocation(line: 13, column: 26, scope: !64)
// CHECK:STDOUT: !69 = distinct !DISubprogram(name: "ReadOne", linkageName: "_CReadOne.Main", scope: null, file: !62, line: 14, type: !12, spFlags: DISPFlagDefinition, unit: !63)
// CHECK:STDOUT: !72 = !DILocation(line: 14, column: 30, scope: !69)
// CHECK:STDOUT: !73 = !DILocation(line: 14, column: 23, scope: !69)
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !62, type: !29, spFlags: DISPFlagDefinition, unit: !63)
// CHECK:STDOUT: !76 = !DILocation(line: 11, column: 17, scope: !74)
// CHECK:STDOUT: !77 = !DILocation(line: 0, scope: !74)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'element_of_var.carbon'
// CHECK:STDOUT: source_filename = "element_of_var.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Cv.Main = global { i32, { i32, i64 } } zeroinitializer
// CHECK:STDOUT: @_Cc.Main = constant ptr getelementptr inbounds nuw (i8, ptr @_Cv.Main, i64 8)
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakePair.Main(ptr sret({ i32, { i32, i64 } }))
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadC.Main() #0 !dbg !82 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %c.global_ref = load ptr, ptr @_Cc.Main, align 8, !dbg !85
// CHECK:STDOUT:   %.loc16_29.1.id = getelementptr inbounds nuw i8, ptr %c.global_ref, i64 0, !dbg !85
// CHECK:STDOUT:   %.loc16_29.2 = load i32, ptr %.loc16_29.1.id, align 4, !dbg !85
// CHECK:STDOUT:   ret i32 %.loc16_29.2, !dbg !86
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !87 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CMakePair.Main(ptr @_Cv.Main), !dbg !88
// CHECK:STDOUT:   ret void, !dbg !92
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!79}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !11 = !{!6}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !28 = !{null}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !78 = !DIFile(filename: "element_of_var.carbon", directory: "")
// CHECK:STDOUT: !79 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !78, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !82 = distinct !DISubprogram(name: "ReadC", linkageName: "_CReadC.Main", scope: null, file: !78, line: 16, type: !12, spFlags: DISPFlagDefinition, unit: !79)
// CHECK:STDOUT: !85 = !DILocation(line: 16, column: 28, scope: !82)
// CHECK:STDOUT: !86 = !DILocation(line: 16, column: 21, scope: !82)
// CHECK:STDOUT: !87 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !78, type: !29, spFlags: DISPFlagDefinition, unit: !79)
// CHECK:STDOUT: !88 = !DILocation(line: 11, column: 19, scope: !87)
// CHECK:STDOUT: !92 = !DILocation(line: 0, scope: !87)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'runtime_address.carbon'
// CHECK:STDOUT: source_filename = "runtime_address.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Cc.Main = global ptr null
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @_CGetPtr.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadC.Main() #0 !dbg !95 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %c.global_ref = load ptr, ptr @_Cc.Main, align 8, !dbg !98
// CHECK:STDOUT:   %.loc15_29.1.id = getelementptr inbounds nuw i8, ptr %c.global_ref, i64 0, !dbg !98
// CHECK:STDOUT:   %.loc15_29.2 = load i32, ptr %.loc15_29.1.id, align 4, !dbg !98
// CHECK:STDOUT:   ret i32 %.loc15_29.2, !dbg !99
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !100 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %GetPtr.call = call ptr @_CGetPtr.Main(), !dbg !101
// CHECK:STDOUT:   store ptr %GetPtr.call, ptr @_Cc.Main, align 8, !dbg !103
// CHECK:STDOUT:   ret void, !dbg !104
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!94}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !11 = !{!6}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !28 = !{null}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !93 = !DIFile(filename: "runtime_address.carbon", directory: "")
// CHECK:STDOUT: !94 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !93, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !95 = distinct !DISubprogram(name: "ReadC", linkageName: "_CReadC.Main", scope: null, file: !93, line: 15, type: !12, spFlags: DISPFlagDefinition, unit: !94)
// CHECK:STDOUT: !98 = !DILocation(line: 15, column: 28, scope: !95)
// CHECK:STDOUT: !99 = !DILocation(line: 15, column: 21, scope: !95)
// CHECK:STDOUT: !100 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !93, type: !29, spFlags: DISPFlagDefinition, unit: !94)
// CHECK:STDOUT: !101 = !DILocation(line: 13, column: 13, scope: !100)
// CHECK:STDOUT: !103 = !DILocation(line: 13, column: 5, scope: !100)
// CHECK:STDOUT: !104 = !DILocation(line: 0, scope: !100)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'thread_local.carbon'
// CHECK:STDOUT: source_filename = "thread_local.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.Block = type { i32, [7 x i32] }
// CHECK:STDOUT:
// CHECK:STDOUT: @block = external thread_local global %struct.Block, align 4
// CHECK:STDOUT: @_Cb.Main = global ptr null
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CReadB.Main() #0 !dbg !107 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.global_ref = load ptr, ptr @_Cb.Main, align 8, !dbg !110
// CHECK:STDOUT:   %.loc15_29.1.first = getelementptr inbounds nuw i8, ptr %b.global_ref, i64 0, !dbg !110
// CHECK:STDOUT:   %.loc15_29.2 = load i32, ptr %.loc15_29.1.first, align 4, !dbg !110
// CHECK:STDOUT:   ret i32 %.loc15_29.2, !dbg !111
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !112 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store ptr @block, ptr @_Cb.Main, align 8, !dbg !114
// CHECK:STDOUT:   ret void, !dbg !115
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!106}
// CHECK:STDOUT: !llvm.module.flags = !{!116, !117, !118, !119, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!124}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !11 = !{!6}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !28 = !{null}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !105 = !DIFile(filename: "thread_local.carbon", directory: "")
// CHECK:STDOUT: !106 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !105, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !107 = distinct !DISubprogram(name: "ReadB", linkageName: "_CReadB.Main", scope: null, file: !105, line: 15, type: !12, spFlags: DISPFlagDefinition, unit: !106)
// CHECK:STDOUT: !110 = !DILocation(line: 15, column: 28, scope: !107)
// CHECK:STDOUT: !111 = !DILocation(line: 15, column: 21, scope: !107)
// CHECK:STDOUT: !112 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !105, type: !29, spFlags: DISPFlagDefinition, unit: !106)
// CHECK:STDOUT: !114 = !DILocation(line: 13, column: 5, scope: !112)
// CHECK:STDOUT: !115 = !DILocation(line: 0, scope: !112)
// CHECK:STDOUT: !116 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !117 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !118 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !119 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !120 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !121 = !{!"omnipotent char", !120, i64 0}
// CHECK:STDOUT: !122 = !{!"int", !121, i64 0}
// CHECK:STDOUT: !123 = !{!"__libc_errno", !122, i64 0}
// CHECK:STDOUT: !124 = !{!123, !122, i64 0}
// CHECK:STDOUT:
