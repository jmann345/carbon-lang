// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/return/returned_var_scope_end.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/return/returned_var_scope_end.carbon

class C {
  var n: i32;
  // CHECK:STDERR:        ╭─┤ returned_var_scope_end.carbon:[[@LINE+7]]:36
  // CHECK:STDERR: ->     │   impl as Core.DestroyImpl { fn Op(ref self) {} }
  // CHECK:STDERR:        ·                                    ━━━━┳━━━
  // CHECK:STDERR:        ·                                        ┗━━┫ warning: binding `self` unused
  // CHECK:STDERR:        ·                                           ┃          [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  impl as Core.DestroyImpl { fn Op(ref self) {} }
}

fn Cond() -> bool;

// Leaving the scope of the `returned var` without `return var` destroys it,
// before the result is made again in the same place. `return var` does not.
fn Make() -> C {
  if (Cond()) {
    returned var c: C = {.n = 1};
    if (Cond()) {
      return var;
    }
  }
  return {.n = 2};
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'returned_var_scope_end.carbon'
// CHECK:STDOUT: source_filename = "returned_var_scope_end.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val.881.loc31_14 = internal constant { i32 } { i32 1 }
// CHECK:STDOUT: @C.val.e59.loc36_18 = internal constant { i32 } { i32 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.C.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !12 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !15
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i1 @_CCond.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Main(ptr sret({ i32 }) %return) #0 !dbg !17 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Cond.call.loc30 = call i1 @_CCond.Main(), !dbg !20
// CHECK:STDOUT:   br i1 %Cond.call.loc30, label %if.then.loc30, label %if.else.loc30, !dbg !21
// CHECK:STDOUT:
// CHECK:STDOUT: if.then.loc30:                                    ; preds = %entry
// CHECK:STDOUT:   %.loc31_32.3.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !22
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @C.val.881.loc31_14, i64 4, i1 false), !dbg !23
// CHECK:STDOUT:   %Cond.call.loc32 = call i1 @_CCond.Main(), !dbg !26
// CHECK:STDOUT:   br i1 %Cond.call.loc32, label %if.then.loc32, label %if.else.loc32, !dbg !27
// CHECK:STDOUT:
// CHECK:STDOUT: if.then.loc32:                                    ; preds = %if.then.loc30
// CHECK:STDOUT:   ret void, !dbg !28
// CHECK:STDOUT:
// CHECK:STDOUT: if.else.loc32:                                    ; preds = %if.then.loc30
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %return), !dbg !18
// CHECK:STDOUT:   br label %if.else.loc30, !dbg !29
// CHECK:STDOUT:
// CHECK:STDOUT: if.else.loc30:                                    ; preds = %if.else.loc32, %entry
// CHECK:STDOUT:   %.loc36_17.3.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !30
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @C.val.e59.loc36_18, i64 4, i1 false), !dbg !31
// CHECK:STDOUT:   ret void, !dbg !31
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %t) #0 !dbg !33 {
// CHECK:STDOUT:   call void @"_COp.C.Main:DestroyImpl.Core"(ptr %t), !dbg !36
// CHECK:STDOUT:   ret void, !dbg !38
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "returned_var_scope_end.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{null, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = distinct !DISubprogram(name: "Op", linkageName: "_COp.C.Main:DestroyImpl.Core", scope: null, file: !4, line: 22, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !16)
// CHECK:STDOUT: !13 = !DILocalVariable(arg: 1, scope: !12, type: !7)
// CHECK:STDOUT: !15 = !DILocation(line: 22, column: 30, scope: !12)
// CHECK:STDOUT: !16 = !{!13}
// CHECK:STDOUT: !17 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main", scope: null, file: !4, line: 29, type: !11, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !18 = !DILocation(line: 29, column: 14, scope: !17)
// CHECK:STDOUT: !20 = !DILocation(line: 30, column: 7, scope: !17)
// CHECK:STDOUT: !21 = !DILocation(line: 30, column: 6, scope: !17)
// CHECK:STDOUT: !22 = !DILocation(line: 31, column: 25, scope: !17)
// CHECK:STDOUT: !23 = !DILocation(line: 31, column: 14, scope: !17)
// CHECK:STDOUT: !26 = !DILocation(line: 32, column: 9, scope: !17)
// CHECK:STDOUT: !27 = !DILocation(line: 32, column: 8, scope: !17)
// CHECK:STDOUT: !28 = !DILocation(line: 33, column: 7, scope: !17)
// CHECK:STDOUT: !29 = !DILocation(line: 30, column: 3, scope: !17)
// CHECK:STDOUT: !30 = !DILocation(line: 36, column: 10, scope: !17)
// CHECK:STDOUT: !31 = !DILocation(line: 36, column: 3, scope: !17)
// CHECK:STDOUT: !32 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !33 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ac643b3a15d2eb86", scope: null, file: !32, line: 32, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !39)
// CHECK:STDOUT: !34 = !DILocalVariable(arg: 1, scope: !33, type: !7)
// CHECK:STDOUT: !36 = !DILocation(line: 33, column: 5, scope: !33)
// CHECK:STDOUT: !38 = !DILocation(line: 32, column: 1, scope: !33)
// CHECK:STDOUT: !39 = !{!34}
// CHECK:STDOUT:
