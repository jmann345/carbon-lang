// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/if_expr/constant_condition_generic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/if_expr/constant_condition_generic.carbon

// A short-circuit operator or an `if` expression with a constant condition
// has the value of the chosen operand. In a generic or a template, that value
// can depend on a parameter: it is a constant in each specific when it depends
// on a compile-time parameter, and a runtime value when it is the result of a
// call that only the specific resolves.

// --- checked.carbon
library "[[@TEST_NAME]]";

fn And(generic B: bool) -> i32 { return if true and B then 1 else 0; }
fn Or(generic B: bool) -> i32 { return if false or B then 3 else 2; }

fn CallChecked() -> i32 { return And(true) + Or(false); }

// --- template.carbon
library "[[@TEST_NAME]]";

fn One[T: Core.Copy](unused x: T) -> i32 { return 1; }

fn Test[template T: Core.Copy](x: T) -> bool {
  return true and One(x) == 1;
}

fn TemplateParam(template B: bool) -> i32 {
  return if true and B then 11 else 0;
}

fn CallTemplate() -> bool { return Test(1 as i32) and TemplateParam(true) == 11; }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'checked.carbon'
// CHECK:STDOUT: source_filename = "checked.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCallChecked.Main() #0 !dbg !9 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %And.call = call i32 @_CAnd.Main.76e774fdf922ffee(), !dbg !12
// CHECK:STDOUT:   %Or.call = call i32 @_COr.Main.7b19eca942ec33f0(), !dbg !13
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %And.call, %Or.call, !dbg !12
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !14
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CAnd.Main.76e774fdf922ffee() #0 !dbg !15 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   br i1 true, label %and.rhs, label %and.result, !dbg !18
// CHECK:STDOUT:
// CHECK:STDOUT: and.rhs:                                          ; preds = %entry
// CHECK:STDOUT:   br label %and.result, !dbg !18
// CHECK:STDOUT:
// CHECK:STDOUT: and.result:                                       ; preds = %and.rhs, %entry
// CHECK:STDOUT:   %0 = phi i1 [ false, %entry ], [ true, %and.rhs ]
// CHECK:STDOUT:   br i1 true, label %if.expr.then, label %if.expr.else, !dbg !19
// CHECK:STDOUT:
// CHECK:STDOUT: if.expr.then:                                     ; preds = %and.result
// CHECK:STDOUT:   br label %if.expr.result, !dbg !19
// CHECK:STDOUT:
// CHECK:STDOUT: if.expr.else:                                     ; preds = %and.result
// CHECK:STDOUT:   br label %if.expr.result, !dbg !19
// CHECK:STDOUT:
// CHECK:STDOUT: if.expr.result:                                   ; preds = %if.expr.else, %if.expr.then
// CHECK:STDOUT:   %1 = phi i32 [ 1, %if.expr.then ], [ 0, %if.expr.else ]
// CHECK:STDOUT:   ret i32 %1, !dbg !20
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_COr.Main.7b19eca942ec33f0() #0 !dbg !21 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   br i1 true, label %or.rhs, label %or.result, !dbg !24
// CHECK:STDOUT:
// CHECK:STDOUT: or.rhs:                                           ; preds = %entry
// CHECK:STDOUT:   br label %or.result, !dbg !24
// CHECK:STDOUT:
// CHECK:STDOUT: or.result:                                        ; preds = %or.rhs, %entry
// CHECK:STDOUT:   %0 = phi i1 [ true, %entry ], [ false, %or.rhs ]
// CHECK:STDOUT:   br i1 false, label %if.expr.then, label %if.expr.else, !dbg !25
// CHECK:STDOUT:
// CHECK:STDOUT: if.expr.then:                                     ; preds = %or.result
// CHECK:STDOUT:   br label %if.expr.result, !dbg !25
// CHECK:STDOUT:
// CHECK:STDOUT: if.expr.else:                                     ; preds = %or.result
// CHECK:STDOUT:   br label %if.expr.result, !dbg !25
// CHECK:STDOUT:
// CHECK:STDOUT: if.expr.result:                                   ; preds = %if.expr.else, %if.expr.then
// CHECK:STDOUT:   %1 = phi i32 [ 3, %if.expr.then ], [ 2, %if.expr.else ]
// CHECK:STDOUT:   ret i32 %1, !dbg !26
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "checked.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{!6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = distinct !DISubprogram(name: "CallChecked", linkageName: "_CCallChecked.Main", scope: null, file: !4, line: 6, type: !8, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !12 = !DILocation(line: 6, column: 34, scope: !9)
// CHECK:STDOUT: !13 = !DILocation(line: 6, column: 46, scope: !9)
// CHECK:STDOUT: !14 = !DILocation(line: 6, column: 27, scope: !9)
// CHECK:STDOUT: !15 = distinct !DISubprogram(name: "And", linkageName: "_CAnd.Main.76e774fdf922ffee", scope: null, file: !4, line: 3, type: !8, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !18 = !DILocation(line: 3, column: 44, scope: !15)
// CHECK:STDOUT: !19 = !DILocation(line: 3, column: 41, scope: !15)
// CHECK:STDOUT: !20 = !DILocation(line: 3, column: 34, scope: !15)
// CHECK:STDOUT: !21 = distinct !DISubprogram(name: "Or", linkageName: "_COr.Main.7b19eca942ec33f0", scope: null, file: !4, line: 4, type: !8, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !24 = !DILocation(line: 4, column: 43, scope: !21)
// CHECK:STDOUT: !25 = !DILocation(line: 4, column: 40, scope: !21)
// CHECK:STDOUT: !26 = !DILocation(line: 4, column: 33, scope: !21)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'template.carbon'
// CHECK:STDOUT: source_filename = "template.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CCallTemplate.Main() #0 !dbg !32 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Test.call = call i1 @_CTest.Main.4c62b41e2276f61e(i32 1), !dbg !35
// CHECK:STDOUT:   br i1 %Test.call, label %and.rhs, label %and.result, !dbg !35
// CHECK:STDOUT:
// CHECK:STDOUT: and.rhs:                                          ; preds = %entry
// CHECK:STDOUT:   %TemplateParam.call = call i32 @_CTemplateParam.Main.76e774fdf922ffee(), !dbg !38
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call = icmp eq i32 %TemplateParam.call, 11, !dbg !38
// CHECK:STDOUT:   br label %and.result, !dbg !35
// CHECK:STDOUT:
// CHECK:STDOUT: and.result:                                       ; preds = %and.rhs, %entry
// CHECK:STDOUT:   %0 = phi i1 [ false, %entry ], [ %Int.as.EqWith.impl.Equal.call, %and.rhs ]
// CHECK:STDOUT:   ret i1 %0, !dbg !39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CTest.Main.4c62b41e2276f61e(i32 %x) #0 !dbg !40 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_24.1.temp = alloca i1, align 1, !dbg !45
// CHECK:STDOUT:   %.loc6_26.1.temp = alloca i1, align 1, !dbg !45
// CHECK:STDOUT:   %.loc6_26.3.temp = alloca i1, align 1, !dbg !45
// CHECK:STDOUT:   %.loc6_15.1.temp = alloca i1, align 1, !dbg !46
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc6_24.1.temp), !dbg !45
// CHECK:STDOUT:   store i8 0, ptr %.loc6_24.1.temp, align 1, !dbg !45
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc6_26.1.temp), !dbg !45
// CHECK:STDOUT:   store i8 0, ptr %.loc6_26.1.temp, align 1, !dbg !45
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc6_26.3.temp), !dbg !45
// CHECK:STDOUT:   store i8 0, ptr %.loc6_26.3.temp, align 1, !dbg !45
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc6_15.1.temp), !dbg !46
// CHECK:STDOUT:   store i8 0, ptr %.loc6_15.1.temp, align 1, !dbg !46
// CHECK:STDOUT:   br i1 true, label %and.rhs, label %and.result, !dbg !46
// CHECK:STDOUT:
// CHECK:STDOUT: and.rhs:                                          ; preds = %entry
// CHECK:STDOUT:   %One.call = call i32 @_COne.Main.4c62b41e2276f61e(i32 %x), !dbg !45
// CHECK:STDOUT:   %Int.as.EqWith.impl.Equal.call = icmp eq i32 %One.call, 1, !dbg !45
// CHECK:STDOUT:   store i8 1, ptr %.loc6_24.1.temp, align 1, !dbg !45
// CHECK:STDOUT:   store i8 1, ptr %.loc6_26.1.temp, align 1, !dbg !45
// CHECK:STDOUT:   store i8 1, ptr %.loc6_26.3.temp, align 1, !dbg !45
// CHECK:STDOUT:   store i8 1, ptr %.loc6_15.1.temp, align 1, !dbg !46
// CHECK:STDOUT:   br label %and.result, !dbg !46
// CHECK:STDOUT:
// CHECK:STDOUT: and.result:                                       ; preds = %and.rhs, %entry
// CHECK:STDOUT:   %0 = phi i1 [ false, %entry ], [ %Int.as.EqWith.impl.Equal.call, %and.rhs ]
// CHECK:STDOUT:   %.loc6_15.10 = load i8, ptr %.loc6_15.1.temp, align 1, !dbg !46
// CHECK:STDOUT:   %.loc6_15.101 = trunc i8 %.loc6_15.10 to i1, !dbg !46
// CHECK:STDOUT:   br i1 %.loc6_15.101, label %.loc6_15.1, label %.loc6_15.2, !dbg !46
// CHECK:STDOUT:
// CHECK:STDOUT: .loc6_15.1:                                       ; preds = %and.result
// CHECK:STDOUT:   br label %.loc6_15.2, !dbg !46
// CHECK:STDOUT:
// CHECK:STDOUT: .loc6_15.2:                                       ; preds = %.loc6_15.1, %and.result
// CHECK:STDOUT:   %.loc6_15.12 = load i8, ptr %.loc6_26.3.temp, align 1, !dbg !46
// CHECK:STDOUT:   %.loc6_15.122 = trunc i8 %.loc6_15.12 to i1, !dbg !46
// CHECK:STDOUT:   br i1 %.loc6_15.122, label %.loc6_15.3, label %.loc6_15.4, !dbg !46
// CHECK:STDOUT:
// CHECK:STDOUT: .loc6_15.3:                                       ; preds = %.loc6_15.2
// CHECK:STDOUT:   br label %.loc6_15.4, !dbg !46
// CHECK:STDOUT:
// CHECK:STDOUT: .loc6_15.4:                                       ; preds = %.loc6_15.3, %.loc6_15.2
// CHECK:STDOUT:   %.loc6_15.14 = load i8, ptr %.loc6_26.1.temp, align 1, !dbg !46
// CHECK:STDOUT:   %.loc6_15.143 = trunc i8 %.loc6_15.14 to i1, !dbg !46
// CHECK:STDOUT:   br i1 %.loc6_15.143, label %.loc6_15.5, label %.loc6_15.6, !dbg !46
// CHECK:STDOUT:
// CHECK:STDOUT: .loc6_15.5:                                       ; preds = %.loc6_15.4
// CHECK:STDOUT:   br label %.loc6_15.6, !dbg !46
// CHECK:STDOUT:
// CHECK:STDOUT: .loc6_15.6:                                       ; preds = %.loc6_15.5, %.loc6_15.4
// CHECK:STDOUT:   %.loc6_15.16 = load i8, ptr %.loc6_24.1.temp, align 1, !dbg !46
// CHECK:STDOUT:   %.loc6_15.164 = trunc i8 %.loc6_15.16 to i1, !dbg !46
// CHECK:STDOUT:   br i1 %.loc6_15.164, label %.loc6_15.7, label %.loc6_15.8, !dbg !46
// CHECK:STDOUT:
// CHECK:STDOUT: .loc6_15.7:                                       ; preds = %.loc6_15.6
// CHECK:STDOUT:   br label %.loc6_15.8, !dbg !46
// CHECK:STDOUT:
// CHECK:STDOUT: .loc6_15.8:                                       ; preds = %.loc6_15.7, %.loc6_15.6
// CHECK:STDOUT:   ret i1 %0, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CTemplateParam.Main.76e774fdf922ffee() #0 !dbg !52 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   br i1 true, label %and.rhs, label %and.result, !dbg !55
// CHECK:STDOUT:
// CHECK:STDOUT: and.rhs:                                          ; preds = %entry
// CHECK:STDOUT:   br label %and.result, !dbg !55
// CHECK:STDOUT:
// CHECK:STDOUT: and.result:                                       ; preds = %and.rhs, %entry
// CHECK:STDOUT:   %0 = phi i1 [ false, %entry ], [ true, %and.rhs ]
// CHECK:STDOUT:   br i1 true, label %if.expr.then, label %if.expr.else, !dbg !56
// CHECK:STDOUT:
// CHECK:STDOUT: if.expr.then:                                     ; preds = %and.result
// CHECK:STDOUT:   br label %if.expr.result, !dbg !56
// CHECK:STDOUT:
// CHECK:STDOUT: if.expr.else:                                     ; preds = %and.result
// CHECK:STDOUT:   br label %if.expr.result, !dbg !56
// CHECK:STDOUT:
// CHECK:STDOUT: if.expr.result:                                   ; preds = %if.expr.else, %if.expr.then
// CHECK:STDOUT:   %1 = phi i32 [ 11, %if.expr.then ], [ 0, %if.expr.else ]
// CHECK:STDOUT:   ret i32 %1, !dbg !57
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_COne.Main.4c62b41e2276f61e(i32 %x) #0 !dbg !58 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !63
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!28}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{!6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !27 = !DIFile(filename: "template.carbon", directory: "")
// CHECK:STDOUT: !28 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !27, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !29 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !30 = !{!29}
// CHECK:STDOUT: !31 = !DISubroutineType(types: !30)
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "CallTemplate", linkageName: "_CCallTemplate.Main", scope: null, file: !27, line: 13, type: !31, spFlags: DISPFlagDefinition, unit: !28)
// CHECK:STDOUT: !35 = !DILocation(line: 13, column: 36, scope: !32)
// CHECK:STDOUT: !36 = !{!29, !6}
// CHECK:STDOUT: !37 = !DISubroutineType(types: !36)
// CHECK:STDOUT: !38 = !DILocation(line: 13, column: 55, scope: !32)
// CHECK:STDOUT: !39 = !DILocation(line: 13, column: 29, scope: !32)
// CHECK:STDOUT: !40 = distinct !DISubprogram(name: "Test", linkageName: "_CTest.Main.4c62b41e2276f61e", scope: null, file: !27, line: 5, type: !37, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !51)
// CHECK:STDOUT: !41 = !DILocalVariable(arg: 1, scope: !40, type: !6)
// CHECK:STDOUT: !45 = !DILocation(line: 6, column: 19, scope: !40)
// CHECK:STDOUT: !46 = !DILocation(line: 6, column: 10, scope: !40)
// CHECK:STDOUT: !48 = !{!6, !6}
// CHECK:STDOUT: !49 = !DISubroutineType(types: !48)
// CHECK:STDOUT: !50 = !DILocation(line: 6, column: 3, scope: !40)
// CHECK:STDOUT: !51 = !{!41}
// CHECK:STDOUT: !52 = distinct !DISubprogram(name: "TemplateParam", linkageName: "_CTemplateParam.Main.76e774fdf922ffee", scope: null, file: !27, line: 9, type: !8, spFlags: DISPFlagDefinition, unit: !28)
// CHECK:STDOUT: !55 = !DILocation(line: 10, column: 13, scope: !52)
// CHECK:STDOUT: !56 = !DILocation(line: 10, column: 10, scope: !52)
// CHECK:STDOUT: !57 = !DILocation(line: 10, column: 3, scope: !52)
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "One", linkageName: "_COne.Main.4c62b41e2276f61e", scope: null, file: !27, line: 3, type: !49, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !64)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 1, scope: !58, type: !6)
// CHECK:STDOUT: !63 = !DILocation(line: 3, column: 44, scope: !58)
// CHECK:STDOUT: !64 = !{!59}
// CHECK:STDOUT:
