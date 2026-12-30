// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/union/basic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/union/basic.carbon

// Lowering of native unions needs no union-specific code: the
// `custom_layout_type` representation lowers to `[N x i8]`, every field
// access is a byte-offset GEP at offset 0, the designated initializer is a
// plain store, and the synthesized copy witness is a memcpy of all `size(U)`
// bytes (docs/design/unions.md, "Layout"; fork/unions/plan.md §4.A).

// --- unformed_local.carbon
library "[[@TEST_NAME]]";

union IntOrBytes {
  var word: i32;
  var bytes: array(i8, 4);
}

fn UnformedLocal() -> i32 {
  var u: IntOrBytes;
  u.word = 5;
  return u.word;
}

// --- designated_init.carbon
library "[[@TEST_NAME]]";

union IntOrBytes {
  var word: i32;
  var bytes: array(i8, 4);
}

fn DesignatedInit() -> i32 {
  var v: IntOrBytes = {.word = 5};
  var b: IntOrBytes = {.bytes = (1, 2, 3, 4)};
  return v.word + (b.bytes[3] as i32);
}

// --- copy.carbon
library "[[@TEST_NAME]]";

union IntOrBytes {
  var word: i32;
  var bytes: array(i8, 4);
}

fn Copy(v: IntOrBytes) -> i32 {
  var w: IntOrBytes = v;
  w = v;
  return w.word;
}

// --- user_copy_impl_shadowed.carbon
library "[[@TEST_NAME]]";

union Shadowed {
  var a: i32;
  impl as Core.Copy {
    // CHECK:STDERR:        ╭─┤ user_copy_impl_shadowed.carbon:[[@LINE+6]]:11
    // CHECK:STDERR: ->     │     fn Op(self) -> Self { return {.a = 0}; }
    // CHECK:STDERR:        ·           ━━┳━
    // CHECK:STDERR:        ·             ┗━━┫ warning: binding `self` unused [UnusedBinding]
    // CHECK:STDERR:        ╰────
    // CHECK:STDERR:
    fn Op(self) -> Self { return {.a = 0}; }
  }
}

fn CopyShadowed(x: Shadowed) -> i32 {
  var y: Shadowed = x;
  return y.a;
}

// --- optional_pointer_field.carbon
library "[[@TEST_NAME]]";

union OptPtr {
  var o: Core.Optional(i32*);
  var n: i64;
}

fn CopyOptPtr(p: OptPtr) -> i64 {
  var q: OptPtr = p;
  return q.n;
}

// --- method.carbon
library "[[@TEST_NAME]]";

union IntOrBytes {
  var word: i32;
  var bytes: array(i8, 4);

  fn LowHalf(self) -> i32 { return self.bytes[0] as i32; }
  fn Set(ref self, x: i32) { self.word = x; }
}

fn UseMethods(u: IntOrBytes) -> i32 {
  var v: IntOrBytes = u;
  v.Set(3);
  return v.LowHalf();
}

// --- by_pointer.carbon
library "[[@TEST_NAME]]";

union IntOrBytes {
  var word: i32;
  var bytes: array(i8, 4);
}

fn Read(u: IntOrBytes) -> i32 { return u.word; }

fn Write(p: IntOrBytes*) { p->word = 1; }

// --- file_scope_union.carbon
library "[[@TEST_NAME]]";

union IntOrBytes {
  var word: i32;
  var bytes: array(i8, 4);
}

var g: IntOrBytes = {.word = 5};

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'unformed_local.carbon'
// CHECK:STDOUT: source_filename = "unformed_local.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUnformedLocal.Main() #0 !dbg !10 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %u.var = alloca [4 x i8], align 4, !dbg !13
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %u.var), !dbg !13
// CHECK:STDOUT:   %.loc10_4.word = getelementptr inbounds nuw i8, ptr %u.var, i64 0, !dbg !15
// CHECK:STDOUT:   store i32 5, ptr %.loc10_4.word, align 4, !dbg !15
// CHECK:STDOUT:   %.loc11_11.1.word = getelementptr inbounds nuw i8, ptr %u.var, i64 0, !dbg !16
// CHECK:STDOUT:   %.loc11_11.2 = load i32, ptr %.loc11_11.1.word, align 4, !dbg !16
// CHECK:STDOUT:   ret i32 %.loc11_11.2, !dbg !17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "unformed_local.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !{!6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = distinct !DISubprogram(name: "UnformedLocal", linkageName: "_CUnformedLocal.Main", scope: null, file: !4, line: 8, type: !9, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !13 = !DILocation(line: 9, column: 3, scope: !10)
// CHECK:STDOUT: !15 = !DILocation(line: 10, column: 3, scope: !10)
// CHECK:STDOUT: !16 = !DILocation(line: 11, column: 10, scope: !10)
// CHECK:STDOUT: !17 = !DILocation(line: 11, column: 3, scope: !10)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'designated_init.carbon'
// CHECK:STDOUT: source_filename = "designated_init.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @array.loc10_45.3 = internal constant [4 x i8] c"\01\02\03\04"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CDesignatedInit.Main() #0 !dbg !20 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.var = alloca [4 x i8], align 4, !dbg !23
// CHECK:STDOUT:   %b.var = alloca [4 x i8], align 4, !dbg !26
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %v.var), !dbg !23
// CHECK:STDOUT:   %.loc9_33.3.word = getelementptr inbounds nuw i8, ptr %v.var, i64 0, !dbg !24
// CHECK:STDOUT:   store i32 5, ptr %.loc9_33.3.word, align 4, !dbg !24
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !26
// CHECK:STDOUT:   %.loc10_45.1.bytes = getelementptr inbounds nuw i8, ptr %b.var, i64 0, !dbg !27
// CHECK:STDOUT:   %.loc10_44.2.array.index = getelementptr inbounds i8, ptr %.loc10_45.1.bytes, i64 0, !dbg !28
// CHECK:STDOUT:   %.loc10_44.5.array.index = getelementptr inbounds i8, ptr %.loc10_45.1.bytes, i64 1, !dbg !28
// CHECK:STDOUT:   %.loc10_44.8.array.index = getelementptr inbounds i8, ptr %.loc10_45.1.bytes, i64 2, !dbg !28
// CHECK:STDOUT:   %.loc10_44.12.array.index = getelementptr inbounds i8, ptr %.loc10_45.1.bytes, i64 3, !dbg !28
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %.loc10_45.1.bytes, ptr align 1 @array.loc10_45.3, i64 4, i1 false), !dbg !27
// CHECK:STDOUT:   %.loc11_11.1.word = getelementptr inbounds nuw i8, ptr %v.var, i64 0, !dbg !30
// CHECK:STDOUT:   %.loc11_21.bytes = getelementptr inbounds nuw i8, ptr %b.var, i64 0, !dbg !31
// CHECK:STDOUT:   %.loc11_29.1.array.index = getelementptr inbounds i8, ptr %.loc11_21.bytes, i64 3, !dbg !31
// CHECK:STDOUT:   %.loc11_29.2 = load i8, ptr %.loc11_29.1.array.index, align 1, !dbg !31
// CHECK:STDOUT:   %Int.as.As.impl.Convert.call = sext i8 %.loc11_29.2 to i32, !dbg !31
// CHECK:STDOUT:   %.loc11_11.2 = load i32, ptr %.loc11_11.1.word, align 4, !dbg !30
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc11_11.2, %Int.as.As.impl.Convert.call, !dbg !30
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!19}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !{!6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !18 = !DIFile(filename: "designated_init.carbon", directory: "")
// CHECK:STDOUT: !19 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !18, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !20 = distinct !DISubprogram(name: "DesignatedInit", linkageName: "_CDesignatedInit.Main", scope: null, file: !18, line: 8, type: !9, spFlags: DISPFlagDefinition, unit: !19)
// CHECK:STDOUT: !23 = !DILocation(line: 9, column: 3, scope: !20)
// CHECK:STDOUT: !24 = !DILocation(line: 9, column: 23, scope: !20)
// CHECK:STDOUT: !26 = !DILocation(line: 10, column: 3, scope: !20)
// CHECK:STDOUT: !27 = !DILocation(line: 10, column: 23, scope: !20)
// CHECK:STDOUT: !28 = !DILocation(line: 10, column: 33, scope: !20)
// CHECK:STDOUT: !30 = !DILocation(line: 11, column: 10, scope: !20)
// CHECK:STDOUT: !31 = !DILocation(line: 11, column: 20, scope: !20)
// CHECK:STDOUT: !32 = !DILocation(line: 11, column: 3, scope: !20)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'copy.carbon'
// CHECK:STDOUT: source_filename = "copy.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCopy.Main(ptr %v) #0 !dbg !38 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %w.var = alloca [4 x i8], align 4, !dbg !43
// CHECK:STDOUT:   %.loc10.assign.temp = alloca [4 x i8], align 4, !dbg !46
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %w.var), !dbg !43
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %w.var, ptr align 1 %v, i64 4, i1 false), !dbg !44
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc10.assign.temp), !dbg !46
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc10.assign.temp, ptr align 1 %v, i64 4, i1 false), !dbg !47
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %w.var, ptr align 4 %.loc10.assign.temp, i64 4, i1 false), !dbg !46
// CHECK:STDOUT:   %.loc11_11.1.word = getelementptr inbounds nuw i8, ptr %w.var, i64 0, !dbg !48
// CHECK:STDOUT:   %.loc11_11.2 = load i32, ptr %.loc11_11.1.word, align 4, !dbg !48
// CHECK:STDOUT:   ret i32 %.loc11_11.2, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!34}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !33 = !DIFile(filename: "copy.carbon", directory: "")
// CHECK:STDOUT: !34 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !33, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !35 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !36 = !{!6, !35}
// CHECK:STDOUT: !37 = !DISubroutineType(types: !36)
// CHECK:STDOUT: !38 = distinct !DISubprogram(name: "Copy", linkageName: "_CCopy.Main", scope: null, file: !33, line: 8, type: !37, spFlags: DISPFlagDefinition, unit: !34, retainedNodes: !50)
// CHECK:STDOUT: !39 = !DILocalVariable(arg: 1, scope: !38, type: !35)
// CHECK:STDOUT: !43 = !DILocation(line: 9, column: 3, scope: !38)
// CHECK:STDOUT: !44 = !DILocation(line: 9, column: 23, scope: !38)
// CHECK:STDOUT: !46 = !DILocation(line: 10, column: 3, scope: !38)
// CHECK:STDOUT: !47 = !DILocation(line: 10, column: 7, scope: !38)
// CHECK:STDOUT: !48 = !DILocation(line: 11, column: 10, scope: !38)
// CHECK:STDOUT: !49 = !DILocation(line: 11, column: 3, scope: !38)
// CHECK:STDOUT: !50 = !{!39}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'user_copy_impl_shadowed.carbon'
// CHECK:STDOUT: source_filename = "user_copy_impl_shadowed.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Shadowed.Main:Copy.Core"(ptr sret([4 x i8]) %return, ptr %self) #0 !dbg !55 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_41.3.a = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !60
// CHECK:STDOUT:   store i32 0, ptr %.loc12_41.3.a, align 4, !dbg !60
// CHECK:STDOUT:   ret void, !dbg !61
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCopyShadowed.Main(ptr %x) #0 !dbg !63 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %y.var = alloca [4 x i8], align 4, !dbg !68
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %y.var), !dbg !68
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %y.var, ptr align 1 %x, i64 4, i1 false), !dbg !69
// CHECK:STDOUT:   %.loc18_11.1.a = getelementptr inbounds nuw i8, ptr %y.var, i64 0, !dbg !71
// CHECK:STDOUT:   %.loc18_11.2 = load i32, ptr %.loc18_11.1.a, align 4, !dbg !71
// CHECK:STDOUT:   ret i32 %.loc18_11.2, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!52}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !35 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !36 = !{!6, !35}
// CHECK:STDOUT: !37 = !DISubroutineType(types: !36)
// CHECK:STDOUT: !51 = !DIFile(filename: "user_copy_impl_shadowed.carbon", directory: "")
// CHECK:STDOUT: !52 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !51, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !53 = !{!35, !35}
// CHECK:STDOUT: !54 = !DISubroutineType(types: !53)
// CHECK:STDOUT: !55 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Shadowed.Main:Copy.Core", scope: null, file: !51, line: 12, type: !54, spFlags: DISPFlagDefinition, unit: !52, retainedNodes: !62)
// CHECK:STDOUT: !56 = !DILocalVariable(arg: 1, scope: !55, type: !35)
// CHECK:STDOUT: !60 = !DILocation(line: 12, column: 34, scope: !55)
// CHECK:STDOUT: !61 = !DILocation(line: 12, column: 27, scope: !55)
// CHECK:STDOUT: !62 = !{!56}
// CHECK:STDOUT: !63 = distinct !DISubprogram(name: "CopyShadowed", linkageName: "_CCopyShadowed.Main", scope: null, file: !51, line: 16, type: !37, spFlags: DISPFlagDefinition, unit: !52, retainedNodes: !73)
// CHECK:STDOUT: !64 = !DILocalVariable(arg: 1, scope: !63, type: !35)
// CHECK:STDOUT: !68 = !DILocation(line: 17, column: 3, scope: !63)
// CHECK:STDOUT: !69 = !DILocation(line: 17, column: 21, scope: !63)
// CHECK:STDOUT: !71 = !DILocation(line: 18, column: 10, scope: !63)
// CHECK:STDOUT: !72 = !DILocation(line: 18, column: 3, scope: !63)
// CHECK:STDOUT: !73 = !{!64}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'optional_pointer_field.carbon'
// CHECK:STDOUT: source_filename = "optional_pointer_field.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCopyOptPtr.Main(ptr %p) #0 !dbg !79 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %q.var = alloca [8 x i8], align 8, !dbg !84
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %q.var), !dbg !84
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %q.var, ptr align 1 %p, i64 8, i1 false), !dbg !85
// CHECK:STDOUT:   %.loc10_11.1.n = getelementptr inbounds nuw i8, ptr %q.var, i64 0, !dbg !87
// CHECK:STDOUT:   %.loc10_11.2 = load i64, ptr %.loc10_11.1.n, align 8, !dbg !87
// CHECK:STDOUT:   ret i64 %.loc10_11.2, !dbg !88
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!75}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !35 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !74 = !DIFile(filename: "optional_pointer_field.carbon", directory: "")
// CHECK:STDOUT: !75 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !74, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !76 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !77 = !{!76, !35}
// CHECK:STDOUT: !78 = !DISubroutineType(types: !77)
// CHECK:STDOUT: !79 = distinct !DISubprogram(name: "CopyOptPtr", linkageName: "_CCopyOptPtr.Main", scope: null, file: !74, line: 8, type: !78, spFlags: DISPFlagDefinition, unit: !75, retainedNodes: !89)
// CHECK:STDOUT: !80 = !DILocalVariable(arg: 1, scope: !79, type: !35)
// CHECK:STDOUT: !84 = !DILocation(line: 9, column: 3, scope: !79)
// CHECK:STDOUT: !85 = !DILocation(line: 9, column: 19, scope: !79)
// CHECK:STDOUT: !87 = !DILocation(line: 10, column: 10, scope: !79)
// CHECK:STDOUT: !88 = !DILocation(line: 10, column: 3, scope: !79)
// CHECK:STDOUT: !89 = !{!80}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'method.carbon'
// CHECK:STDOUT: source_filename = "method.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CLowHalf.IntOrBytes.Main(ptr %self) #0 !dbg !94 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_40.1.bytes = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !99
// CHECK:STDOUT:   %.loc7_48.2.array.index = getelementptr inbounds i8, ptr %.loc7_40.1.bytes, i64 0, !dbg !99
// CHECK:STDOUT:   %.loc7_48.3 = load i8, ptr %.loc7_48.2.array.index, align 1, !dbg !99
// CHECK:STDOUT:   %Int.as.As.impl.Convert.call = sext i8 %.loc7_48.3 to i32, !dbg !99
// CHECK:STDOUT:   ret i32 %Int.as.As.impl.Convert.call, !dbg !100
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CSet.IntOrBytes.Main(ptr %self, i32 %x) #0 !dbg !102 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8.word = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !107
// CHECK:STDOUT:   store i32 %x, ptr %.loc8.word, align 4, !dbg !107
// CHECK:STDOUT:   ret void, !dbg !109
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseMethods.Main(ptr %u) #0 !dbg !111 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.var = alloca [4 x i8], align 4, !dbg !116
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %v.var), !dbg !116
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %v.var, ptr align 1 %u, i64 4, i1 false), !dbg !117
// CHECK:STDOUT:   call void @_CSet.IntOrBytes.Main(ptr %v.var, i32 3), !dbg !119
// CHECK:STDOUT:   %IntOrBytes.LowHalf.call = call i32 @_CLowHalf.IntOrBytes.Main(ptr %v.var), !dbg !120
// CHECK:STDOUT:   ret i32 %IntOrBytes.LowHalf.call, !dbg !121
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!91}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !35 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !36 = !{!6, !35}
// CHECK:STDOUT: !37 = !DISubroutineType(types: !36)
// CHECK:STDOUT: !90 = !DIFile(filename: "method.carbon", directory: "")
// CHECK:STDOUT: !91 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !90, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !92 = !{null, !35, !6}
// CHECK:STDOUT: !93 = !DISubroutineType(types: !92)
// CHECK:STDOUT: !94 = distinct !DISubprogram(name: "LowHalf", linkageName: "_CLowHalf.IntOrBytes.Main", scope: null, file: !90, line: 7, type: !37, spFlags: DISPFlagDefinition, unit: !91, retainedNodes: !101)
// CHECK:STDOUT: !95 = !DILocalVariable(arg: 1, scope: !94, type: !35)
// CHECK:STDOUT: !99 = !DILocation(line: 7, column: 36, scope: !94)
// CHECK:STDOUT: !100 = !DILocation(line: 7, column: 29, scope: !94)
// CHECK:STDOUT: !101 = !{!95}
// CHECK:STDOUT: !102 = distinct !DISubprogram(name: "Set", linkageName: "_CSet.IntOrBytes.Main", scope: null, file: !90, line: 8, type: !93, spFlags: DISPFlagDefinition, unit: !91, retainedNodes: !110)
// CHECK:STDOUT: !103 = !DILocalVariable(arg: 1, scope: !102, type: !35)
// CHECK:STDOUT: !104 = !DILocalVariable(arg: 2, scope: !102, type: !6)
// CHECK:STDOUT: !107 = !DILocation(line: 8, column: 30, scope: !102)
// CHECK:STDOUT: !109 = !DILocation(line: 8, column: 3, scope: !102)
// CHECK:STDOUT: !110 = !{!103, !104}
// CHECK:STDOUT: !111 = distinct !DISubprogram(name: "UseMethods", linkageName: "_CUseMethods.Main", scope: null, file: !90, line: 11, type: !37, spFlags: DISPFlagDefinition, unit: !91, retainedNodes: !122)
// CHECK:STDOUT: !112 = !DILocalVariable(arg: 1, scope: !111, type: !35)
// CHECK:STDOUT: !116 = !DILocation(line: 12, column: 3, scope: !111)
// CHECK:STDOUT: !117 = !DILocation(line: 12, column: 23, scope: !111)
// CHECK:STDOUT: !119 = !DILocation(line: 13, column: 3, scope: !111)
// CHECK:STDOUT: !120 = !DILocation(line: 14, column: 10, scope: !111)
// CHECK:STDOUT: !121 = !DILocation(line: 14, column: 3, scope: !111)
// CHECK:STDOUT: !122 = !{!112}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'by_pointer.carbon'
// CHECK:STDOUT: source_filename = "by_pointer.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CRead.Main(ptr %u) #0 !dbg !127 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_41.1.word = getelementptr inbounds nuw i8, ptr %u, i64 0, !dbg !132
// CHECK:STDOUT:   %.loc8_41.2 = load i32, ptr %.loc8_41.1.word, align 4, !dbg !132
// CHECK:STDOUT:   ret i32 %.loc8_41.2, !dbg !133
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CWrite.Main(ptr %p) #0 !dbg !135 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_29.2.word = getelementptr inbounds nuw i8, ptr %p, i64 0, !dbg !138
// CHECK:STDOUT:   store i32 1, ptr %.loc10_29.2.word, align 4, !dbg !138
// CHECK:STDOUT:   ret void, !dbg !139
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!124}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !35 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !36 = !{!6, !35}
// CHECK:STDOUT: !37 = !DISubroutineType(types: !36)
// CHECK:STDOUT: !123 = !DIFile(filename: "by_pointer.carbon", directory: "")
// CHECK:STDOUT: !124 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !123, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !125 = !{null, !35}
// CHECK:STDOUT: !126 = !DISubroutineType(types: !125)
// CHECK:STDOUT: !127 = distinct !DISubprogram(name: "Read", linkageName: "_CRead.Main", scope: null, file: !123, line: 8, type: !37, spFlags: DISPFlagDefinition, unit: !124, retainedNodes: !134)
// CHECK:STDOUT: !128 = !DILocalVariable(arg: 1, scope: !127, type: !35)
// CHECK:STDOUT: !132 = !DILocation(line: 8, column: 40, scope: !127)
// CHECK:STDOUT: !133 = !DILocation(line: 8, column: 33, scope: !127)
// CHECK:STDOUT: !134 = !{!128}
// CHECK:STDOUT: !135 = distinct !DISubprogram(name: "Write", linkageName: "_CWrite.Main", scope: null, file: !123, line: 10, type: !126, spFlags: DISPFlagDefinition, unit: !124, retainedNodes: !140)
// CHECK:STDOUT: !136 = !DILocalVariable(arg: 1, scope: !135, type: !35)
// CHECK:STDOUT: !138 = !DILocation(line: 10, column: 28, scope: !135)
// CHECK:STDOUT: !139 = !DILocation(line: 10, column: 1, scope: !135)
// CHECK:STDOUT: !140 = !{!136}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'file_scope_union.carbon'
// CHECK:STDOUT: source_filename = "file_scope_union.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Cg.Main = global [4 x i8] zeroinitializer, align 4
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 65535, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !145 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store i32 5, ptr @_Cg.Main, align 4, !dbg !146
// CHECK:STDOUT:   ret void, !dbg !148
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!142}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !141 = !DIFile(filename: "file_scope_union.carbon", directory: "")
// CHECK:STDOUT: !142 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !141, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !143 = !{null}
// CHECK:STDOUT: !144 = !DISubroutineType(types: !143)
// CHECK:STDOUT: !145 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !141, type: !144, spFlags: DISPFlagDefinition, unit: !142)
// CHECK:STDOUT: !146 = !DILocation(line: 8, column: 21, scope: !145)
// CHECK:STDOUT: !148 = !DILocation(line: 0, scope: !145)
// CHECK:STDOUT:
