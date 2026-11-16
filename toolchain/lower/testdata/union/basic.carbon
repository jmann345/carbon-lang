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
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUnformedLocal.Main() #0 !dbg !13 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %u.var = alloca [4 x i8], align 4, !dbg !16
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %u.var), !dbg !16
// CHECK:STDOUT:   %.loc10_4.word = getelementptr inbounds nuw [4 x i8], ptr %u.var, i32 0, i32 0, !dbg !18
// CHECK:STDOUT:   store i32 5, ptr %.loc10_4.word, align 4, !dbg !18
// CHECK:STDOUT:   %.loc11_11.1.word = getelementptr inbounds nuw [4 x i8], ptr %u.var, i32 0, i32 0, !dbg !19
// CHECK:STDOUT:   %.loc11_11.2 = load i32, ptr %.loc11_11.1.word, align 4, !dbg !19
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.08957550ef16c559(ptr %u.var), !dbg !16
// CHECK:STDOUT:   ret i32 %.loc11_11.2, !dbg !20
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.8d998cd6c26a16f6:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !21 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.array.index = getelementptr inbounds [4 x i8], ptr %self, i32 0, i64 3, !dbg !23
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %.loc9_3.1.array.index), !dbg !23
// CHECK:STDOUT:   %.loc9_3.4.array.index = getelementptr inbounds [4 x i8], ptr %self, i32 0, i64 2, !dbg !23
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %.loc9_3.4.array.index), !dbg !23
// CHECK:STDOUT:   %.loc9_3.7.array.index = getelementptr inbounds [4 x i8], ptr %self, i32 0, i64 1, !dbg !23
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %.loc9_3.7.array.index), !dbg !23
// CHECK:STDOUT:   %.loc9_3.10.array.index = getelementptr inbounds [4 x i8], ptr %self, i32 0, i64 0, !dbg !23
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %.loc9_3.10.array.index), !dbg !23
// CHECK:STDOUT:   ret void, !dbg !23
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f8fc25a0d6a06912:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !27 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !29
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.c1f87a415aa3a47b:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !31 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.bytes = getelementptr inbounds nuw [4 x i8], ptr %self, i32 0, i32 0, !dbg !33
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.58da9fb110be85f0(ptr %.loc9_3.1.bytes), !dbg !33
// CHECK:STDOUT:   %.loc9_3.4.word = getelementptr inbounds nuw [4 x i8], ptr %self, i32 0, i32 0, !dbg !33
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.4.word), !dbg !33
// CHECK:STDOUT:   ret void, !dbg !33
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.08957550ef16c559(ptr %t) #0 !dbg !38 {
// CHECK:STDOUT:   call void @"_COp.c1f87a415aa3a47b:core.SubobjectDestroy.Core"(ptr %t), !dbg !42
// CHECK:STDOUT:   ret void, !dbg !43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %t) #0 !dbg !45 {
// CHECK:STDOUT:   ret void, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.58da9fb110be85f0(ptr %t) #0 !dbg !52 {
// CHECK:STDOUT:   call void @"_COp.8d998cd6c26a16f6:core.SubobjectDestroy.Core"(ptr %t), !dbg !56
// CHECK:STDOUT:   ret void, !dbg !57
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !59 {
// CHECK:STDOUT:   ret void, !dbg !64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.6fb12317fdf5c9b3, { 3, 2, 1, 0 }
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
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 8, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !{!6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !11 = !{null, !10}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = distinct !DISubprogram(name: "UnformedLocal", linkageName: "_CUnformedLocal.Main", scope: null, file: !4, line: 8, type: !9, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !16 = !DILocation(line: 9, column: 3, scope: !13)
// CHECK:STDOUT: !18 = !DILocation(line: 10, column: 3, scope: !13)
// CHECK:STDOUT: !19 = !DILocation(line: 11, column: 10, scope: !13)
// CHECK:STDOUT: !20 = !DILocation(line: 11, column: 3, scope: !13)
// CHECK:STDOUT: !21 = distinct !DISubprogram(name: "Op", linkageName: "_COp.8d998cd6c26a16f6:core.SubobjectDestroy.Core", scope: null, file: !4, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !26)
// CHECK:STDOUT: !22 = !DILocalVariable(arg: 1, scope: !21, type: !10)
// CHECK:STDOUT: !23 = !DILocation(line: 9, column: 3, scope: !21)
// CHECK:STDOUT: !24 = !{null, !7}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !26 = !{!22}
// CHECK:STDOUT: !27 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f8fc25a0d6a06912:core.SubobjectDestroy.Core", scope: null, file: !4, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !30)
// CHECK:STDOUT: !28 = !DILocalVariable(arg: 1, scope: !27, type: !10)
// CHECK:STDOUT: !29 = !DILocation(line: 9, column: 3, scope: !27)
// CHECK:STDOUT: !30 = !{!28}
// CHECK:STDOUT: !31 = distinct !DISubprogram(name: "Op", linkageName: "_COp.c1f87a415aa3a47b:core.SubobjectDestroy.Core", scope: null, file: !4, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !36)
// CHECK:STDOUT: !32 = !DILocalVariable(arg: 1, scope: !31, type: !10)
// CHECK:STDOUT: !33 = !DILocation(line: 9, column: 3, scope: !31)
// CHECK:STDOUT: !34 = !{null, !6}
// CHECK:STDOUT: !35 = !DISubroutineType(types: !34)
// CHECK:STDOUT: !36 = !{!32}
// CHECK:STDOUT: !37 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !38 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.08957550ef16c559", scope: null, file: !37, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !44)
// CHECK:STDOUT: !39 = !DILocalVariable(arg: 1, scope: !38, type: !10)
// CHECK:STDOUT: !42 = !DILocation(line: 38, column: 5, scope: !38)
// CHECK:STDOUT: !43 = !DILocation(line: 36, column: 1, scope: !38)
// CHECK:STDOUT: !44 = !{!39}
// CHECK:STDOUT: !45 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.6fb12317fdf5c9b3", scope: null, file: !37, line: 36, type: !25, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !51)
// CHECK:STDOUT: !46 = !DILocalVariable(arg: 1, scope: !45, type: !7)
// CHECK:STDOUT: !50 = !DILocation(line: 36, column: 1, scope: !45)
// CHECK:STDOUT: !51 = !{!46}
// CHECK:STDOUT: !52 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.58da9fb110be85f0", scope: null, file: !37, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !58)
// CHECK:STDOUT: !53 = !DILocalVariable(arg: 1, scope: !52, type: !10)
// CHECK:STDOUT: !56 = !DILocation(line: 38, column: 5, scope: !52)
// CHECK:STDOUT: !57 = !DILocation(line: 36, column: 1, scope: !52)
// CHECK:STDOUT: !58 = !{!53}
// CHECK:STDOUT: !59 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !37, line: 36, type: !35, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !65)
// CHECK:STDOUT: !60 = !DILocalVariable(arg: 1, scope: !59, type: !6)
// CHECK:STDOUT: !64 = !DILocation(line: 36, column: 1, scope: !59)
// CHECK:STDOUT: !65 = !{!60}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'designated_init.carbon'
// CHECK:STDOUT: source_filename = "designated_init.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @array.loc10_45.3 = internal constant [4 x i8] c"\01\02\03\04"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CDesignatedInit.Main() #0 !dbg !68 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.var = alloca [4 x i8], align 4, !dbg !71
// CHECK:STDOUT:   %b.var = alloca [4 x i8], align 4, !dbg !74
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %v.var), !dbg !71
// CHECK:STDOUT:   %.loc9_33.3.word = getelementptr inbounds nuw [4 x i8], ptr %v.var, i32 0, i32 0, !dbg !72
// CHECK:STDOUT:   store i32 5, ptr %.loc9_33.3.word, align 4, !dbg !72
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !74
// CHECK:STDOUT:   %.loc10_45.2.bytes = getelementptr inbounds nuw [4 x i8], ptr %b.var, i32 0, i32 0, !dbg !75
// CHECK:STDOUT:   %.loc10_44.3.array.index = getelementptr inbounds [4 x i8], ptr %.loc10_45.2.bytes, i32 0, i64 0, !dbg !76
// CHECK:STDOUT:   %.loc10_44.6.array.index = getelementptr inbounds [4 x i8], ptr %.loc10_45.2.bytes, i32 0, i64 1, !dbg !76
// CHECK:STDOUT:   %.loc10_44.9.array.index = getelementptr inbounds [4 x i8], ptr %.loc10_45.2.bytes, i32 0, i64 2, !dbg !76
// CHECK:STDOUT:   %.loc10_44.12.array.index = getelementptr inbounds [4 x i8], ptr %.loc10_45.2.bytes, i32 0, i64 3, !dbg !76
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %.loc10_45.2.bytes, ptr align 1 @array.loc10_45.3, i64 4, i1 false), !dbg !75
// CHECK:STDOUT:   %.loc11_11.1.word = getelementptr inbounds nuw [4 x i8], ptr %v.var, i32 0, i32 0, !dbg !78
// CHECK:STDOUT:   %.loc11_21.bytes = getelementptr inbounds nuw [4 x i8], ptr %b.var, i32 0, i32 0, !dbg !79
// CHECK:STDOUT:   %.loc11_29.1.array.index = getelementptr inbounds [4 x i8], ptr %.loc11_21.bytes, i32 0, i32 3, !dbg !79
// CHECK:STDOUT:   %.loc11_29.2 = load i8, ptr %.loc11_29.1.array.index, align 1, !dbg !79
// CHECK:STDOUT:   %Int.as.As.impl.Convert.call = sext i8 %.loc11_29.2 to i32, !dbg !79
// CHECK:STDOUT:   %.loc11_11.2 = load i32, ptr %.loc11_11.1.word, align 4, !dbg !78
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc11_11.2, %Int.as.As.impl.Convert.call, !dbg !78
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.08957550ef16c559(ptr %b.var), !dbg !74
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.08957550ef16c559(ptr %v.var), !dbg !71
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !80
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.8d998cd6c26a16f6:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !81 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_3.1.array.index = getelementptr inbounds [4 x i8], ptr %self, i32 0, i64 3, !dbg !83
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %.loc10_3.1.array.index), !dbg !83
// CHECK:STDOUT:   %.loc10_3.4.array.index = getelementptr inbounds [4 x i8], ptr %self, i32 0, i64 2, !dbg !83
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %.loc10_3.4.array.index), !dbg !83
// CHECK:STDOUT:   %.loc10_3.7.array.index = getelementptr inbounds [4 x i8], ptr %self, i32 0, i64 1, !dbg !83
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %.loc10_3.7.array.index), !dbg !83
// CHECK:STDOUT:   %.loc10_3.10.array.index = getelementptr inbounds [4 x i8], ptr %self, i32 0, i64 0, !dbg !83
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %.loc10_3.10.array.index), !dbg !83
// CHECK:STDOUT:   ret void, !dbg !83
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f8fc25a0d6a06912:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !85 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !87
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.c1f87a415aa3a47b:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !89 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_3.1.bytes = getelementptr inbounds nuw [4 x i8], ptr %self, i32 0, i32 0, !dbg !91
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.58da9fb110be85f0(ptr %.loc10_3.1.bytes), !dbg !91
// CHECK:STDOUT:   %.loc10_3.4.word = getelementptr inbounds nuw [4 x i8], ptr %self, i32 0, i32 0, !dbg !91
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc10_3.4.word), !dbg !91
// CHECK:STDOUT:   ret void, !dbg !91
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.08957550ef16c559(ptr %t) #0 !dbg !93 {
// CHECK:STDOUT:   call void @"_COp.c1f87a415aa3a47b:core.SubobjectDestroy.Core"(ptr %t), !dbg !97
// CHECK:STDOUT:   ret void, !dbg !98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %t) #0 !dbg !100 {
// CHECK:STDOUT:   ret void, !dbg !105
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.58da9fb110be85f0(ptr %t) #0 !dbg !107 {
// CHECK:STDOUT:   call void @"_COp.8d998cd6c26a16f6:core.SubobjectDestroy.Core"(ptr %t), !dbg !111
// CHECK:STDOUT:   ret void, !dbg !112
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !114 {
// CHECK:STDOUT:   ret void, !dbg !119
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.08957550ef16c559, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.6fb12317fdf5c9b3, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!67}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 8, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !{!6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !11 = !{null, !10}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !24 = !{null, !7}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !34 = !{null, !6}
// CHECK:STDOUT: !35 = !DISubroutineType(types: !34)
// CHECK:STDOUT: !37 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !66 = !DIFile(filename: "designated_init.carbon", directory: "")
// CHECK:STDOUT: !67 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !66, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !68 = distinct !DISubprogram(name: "DesignatedInit", linkageName: "_CDesignatedInit.Main", scope: null, file: !66, line: 8, type: !9, spFlags: DISPFlagDefinition, unit: !67)
// CHECK:STDOUT: !71 = !DILocation(line: 9, column: 3, scope: !68)
// CHECK:STDOUT: !72 = !DILocation(line: 9, column: 23, scope: !68)
// CHECK:STDOUT: !74 = !DILocation(line: 10, column: 3, scope: !68)
// CHECK:STDOUT: !75 = !DILocation(line: 10, column: 23, scope: !68)
// CHECK:STDOUT: !76 = !DILocation(line: 10, column: 33, scope: !68)
// CHECK:STDOUT: !78 = !DILocation(line: 11, column: 10, scope: !68)
// CHECK:STDOUT: !79 = !DILocation(line: 11, column: 20, scope: !68)
// CHECK:STDOUT: !80 = !DILocation(line: 11, column: 3, scope: !68)
// CHECK:STDOUT: !81 = distinct !DISubprogram(name: "Op", linkageName: "_COp.8d998cd6c26a16f6:core.SubobjectDestroy.Core", scope: null, file: !66, line: 10, type: !12, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !84)
// CHECK:STDOUT: !82 = !DILocalVariable(arg: 1, scope: !81, type: !10)
// CHECK:STDOUT: !83 = !DILocation(line: 10, column: 3, scope: !81)
// CHECK:STDOUT: !84 = !{!82}
// CHECK:STDOUT: !85 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f8fc25a0d6a06912:core.SubobjectDestroy.Core", scope: null, file: !66, line: 10, type: !12, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !88)
// CHECK:STDOUT: !86 = !DILocalVariable(arg: 1, scope: !85, type: !10)
// CHECK:STDOUT: !87 = !DILocation(line: 10, column: 3, scope: !85)
// CHECK:STDOUT: !88 = !{!86}
// CHECK:STDOUT: !89 = distinct !DISubprogram(name: "Op", linkageName: "_COp.c1f87a415aa3a47b:core.SubobjectDestroy.Core", scope: null, file: !66, line: 10, type: !12, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !92)
// CHECK:STDOUT: !90 = !DILocalVariable(arg: 1, scope: !89, type: !10)
// CHECK:STDOUT: !91 = !DILocation(line: 10, column: 3, scope: !89)
// CHECK:STDOUT: !92 = !{!90}
// CHECK:STDOUT: !93 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.08957550ef16c559", scope: null, file: !37, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !99)
// CHECK:STDOUT: !94 = !DILocalVariable(arg: 1, scope: !93, type: !10)
// CHECK:STDOUT: !97 = !DILocation(line: 38, column: 5, scope: !93)
// CHECK:STDOUT: !98 = !DILocation(line: 36, column: 1, scope: !93)
// CHECK:STDOUT: !99 = !{!94}
// CHECK:STDOUT: !100 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.6fb12317fdf5c9b3", scope: null, file: !37, line: 36, type: !25, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !106)
// CHECK:STDOUT: !101 = !DILocalVariable(arg: 1, scope: !100, type: !7)
// CHECK:STDOUT: !105 = !DILocation(line: 36, column: 1, scope: !100)
// CHECK:STDOUT: !106 = !{!101}
// CHECK:STDOUT: !107 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.58da9fb110be85f0", scope: null, file: !37, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !113)
// CHECK:STDOUT: !108 = !DILocalVariable(arg: 1, scope: !107, type: !10)
// CHECK:STDOUT: !111 = !DILocation(line: 38, column: 5, scope: !107)
// CHECK:STDOUT: !112 = !DILocation(line: 36, column: 1, scope: !107)
// CHECK:STDOUT: !113 = !{!108}
// CHECK:STDOUT: !114 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !37, line: 36, type: !35, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !120)
// CHECK:STDOUT: !115 = !DILocalVariable(arg: 1, scope: !114, type: !6)
// CHECK:STDOUT: !119 = !DILocation(line: 36, column: 1, scope: !114)
// CHECK:STDOUT: !120 = !{!115}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'copy.carbon'
// CHECK:STDOUT: source_filename = "copy.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCopy.Main(ptr %v) #0 !dbg !125 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %w.var = alloca [4 x i8], align 4, !dbg !130
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %w.var), !dbg !130
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %w.var, ptr align 4 %v, i64 4, i1 false), !dbg !131
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %w.var, ptr align 4 %v, i64 4, i1 false), !dbg !134
// CHECK:STDOUT:   %.loc11_11.1.word = getelementptr inbounds nuw [4 x i8], ptr %w.var, i32 0, i32 0, !dbg !135
// CHECK:STDOUT:   %.loc11_11.2 = load i32, ptr %.loc11_11.1.word, align 4, !dbg !135
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.08957550ef16c559(ptr %w.var), !dbg !130
// CHECK:STDOUT:   ret i32 %.loc11_11.2, !dbg !136
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.8d998cd6c26a16f6:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !138 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.array.index = getelementptr inbounds [4 x i8], ptr %self, i32 0, i64 3, !dbg !140
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %.loc9_3.1.array.index), !dbg !140
// CHECK:STDOUT:   %.loc9_3.4.array.index = getelementptr inbounds [4 x i8], ptr %self, i32 0, i64 2, !dbg !140
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %.loc9_3.4.array.index), !dbg !140
// CHECK:STDOUT:   %.loc9_3.7.array.index = getelementptr inbounds [4 x i8], ptr %self, i32 0, i64 1, !dbg !140
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %.loc9_3.7.array.index), !dbg !140
// CHECK:STDOUT:   %.loc9_3.10.array.index = getelementptr inbounds [4 x i8], ptr %self, i32 0, i64 0, !dbg !140
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %.loc9_3.10.array.index), !dbg !140
// CHECK:STDOUT:   ret void, !dbg !140
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f8fc25a0d6a06912:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !142 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !144
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.c1f87a415aa3a47b:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !146 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.bytes = getelementptr inbounds nuw [4 x i8], ptr %self, i32 0, i32 0, !dbg !148
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.58da9fb110be85f0(ptr %.loc9_3.1.bytes), !dbg !148
// CHECK:STDOUT:   %.loc9_3.4.word = getelementptr inbounds nuw [4 x i8], ptr %self, i32 0, i32 0, !dbg !148
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc9_3.4.word), !dbg !148
// CHECK:STDOUT:   ret void, !dbg !148
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.08957550ef16c559(ptr %t) #0 !dbg !150 {
// CHECK:STDOUT:   call void @"_COp.c1f87a415aa3a47b:core.SubobjectDestroy.Core"(ptr %t), !dbg !154
// CHECK:STDOUT:   ret void, !dbg !155
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %t) #0 !dbg !157 {
// CHECK:STDOUT:   ret void, !dbg !162
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.58da9fb110be85f0(ptr %t) #0 !dbg !164 {
// CHECK:STDOUT:   call void @"_COp.8d998cd6c26a16f6:core.SubobjectDestroy.Core"(ptr %t), !dbg !168
// CHECK:STDOUT:   ret void, !dbg !169
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !171 {
// CHECK:STDOUT:   ret void, !dbg !176
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.6fb12317fdf5c9b3, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!122}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 8, encoding: DW_ATE_signed)
// CHECK:STDOUT: !10 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !11 = !{null, !10}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !24 = !{null, !7}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !34 = !{null, !6}
// CHECK:STDOUT: !35 = !DISubroutineType(types: !34)
// CHECK:STDOUT: !37 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !121 = !DIFile(filename: "copy.carbon", directory: "")
// CHECK:STDOUT: !122 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !121, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !123 = !{!6, !10}
// CHECK:STDOUT: !124 = !DISubroutineType(types: !123)
// CHECK:STDOUT: !125 = distinct !DISubprogram(name: "Copy", linkageName: "_CCopy.Main", scope: null, file: !121, line: 8, type: !124, spFlags: DISPFlagDefinition, unit: !122, retainedNodes: !137)
// CHECK:STDOUT: !126 = !DILocalVariable(arg: 1, scope: !125, type: !10)
// CHECK:STDOUT: !130 = !DILocation(line: 9, column: 3, scope: !125)
// CHECK:STDOUT: !131 = !DILocation(line: 9, column: 23, scope: !125)
// CHECK:STDOUT: !134 = !DILocation(line: 10, column: 7, scope: !125)
// CHECK:STDOUT: !135 = !DILocation(line: 11, column: 10, scope: !125)
// CHECK:STDOUT: !136 = !DILocation(line: 11, column: 3, scope: !125)
// CHECK:STDOUT: !137 = !{!126}
// CHECK:STDOUT: !138 = distinct !DISubprogram(name: "Op", linkageName: "_COp.8d998cd6c26a16f6:core.SubobjectDestroy.Core", scope: null, file: !121, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !122, retainedNodes: !141)
// CHECK:STDOUT: !139 = !DILocalVariable(arg: 1, scope: !138, type: !10)
// CHECK:STDOUT: !140 = !DILocation(line: 9, column: 3, scope: !138)
// CHECK:STDOUT: !141 = !{!139}
// CHECK:STDOUT: !142 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f8fc25a0d6a06912:core.SubobjectDestroy.Core", scope: null, file: !121, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !122, retainedNodes: !145)
// CHECK:STDOUT: !143 = !DILocalVariable(arg: 1, scope: !142, type: !10)
// CHECK:STDOUT: !144 = !DILocation(line: 9, column: 3, scope: !142)
// CHECK:STDOUT: !145 = !{!143}
// CHECK:STDOUT: !146 = distinct !DISubprogram(name: "Op", linkageName: "_COp.c1f87a415aa3a47b:core.SubobjectDestroy.Core", scope: null, file: !121, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !122, retainedNodes: !149)
// CHECK:STDOUT: !147 = !DILocalVariable(arg: 1, scope: !146, type: !10)
// CHECK:STDOUT: !148 = !DILocation(line: 9, column: 3, scope: !146)
// CHECK:STDOUT: !149 = !{!147}
// CHECK:STDOUT: !150 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.08957550ef16c559", scope: null, file: !37, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !122, retainedNodes: !156)
// CHECK:STDOUT: !151 = !DILocalVariable(arg: 1, scope: !150, type: !10)
// CHECK:STDOUT: !154 = !DILocation(line: 38, column: 5, scope: !150)
// CHECK:STDOUT: !155 = !DILocation(line: 36, column: 1, scope: !150)
// CHECK:STDOUT: !156 = !{!151}
// CHECK:STDOUT: !157 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.6fb12317fdf5c9b3", scope: null, file: !37, line: 36, type: !25, spFlags: DISPFlagDefinition, unit: !122, retainedNodes: !163)
// CHECK:STDOUT: !158 = !DILocalVariable(arg: 1, scope: !157, type: !7)
// CHECK:STDOUT: !162 = !DILocation(line: 36, column: 1, scope: !157)
// CHECK:STDOUT: !163 = !{!158}
// CHECK:STDOUT: !164 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.58da9fb110be85f0", scope: null, file: !37, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !122, retainedNodes: !170)
// CHECK:STDOUT: !165 = !DILocalVariable(arg: 1, scope: !164, type: !10)
// CHECK:STDOUT: !168 = !DILocation(line: 38, column: 5, scope: !164)
// CHECK:STDOUT: !169 = !DILocation(line: 36, column: 1, scope: !164)
// CHECK:STDOUT: !170 = !{!165}
// CHECK:STDOUT: !171 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !37, line: 36, type: !35, spFlags: DISPFlagDefinition, unit: !122, retainedNodes: !177)
// CHECK:STDOUT: !172 = !DILocalVariable(arg: 1, scope: !171, type: !6)
// CHECK:STDOUT: !176 = !DILocation(line: 36, column: 1, scope: !171)
// CHECK:STDOUT: !177 = !{!172}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'user_copy_impl_shadowed.carbon'
// CHECK:STDOUT: source_filename = "user_copy_impl_shadowed.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Shadowed.Main:Copy.Core"(ptr sret([4 x i8]) %return, ptr %self) #0 !dbg !182 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_41.3.a = getelementptr inbounds nuw [4 x i8], ptr %return, i32 0, i32 0, !dbg !187
// CHECK:STDOUT:   store i32 0, ptr %.loc12_41.3.a, align 4, !dbg !187
// CHECK:STDOUT:   ret void, !dbg !188
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCopyShadowed.Main(ptr %x) #0 !dbg !190 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %y.var = alloca [4 x i8], align 4, !dbg !195
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %y.var), !dbg !195
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %y.var, ptr align 4 %x, i64 4, i1 false), !dbg !196
// CHECK:STDOUT:   %.loc18_11.1.a = getelementptr inbounds nuw [4 x i8], ptr %y.var, i32 0, i32 0, !dbg !198
// CHECK:STDOUT:   %.loc18_11.2 = load i32, ptr %.loc18_11.1.a, align 4, !dbg !198
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.84212459aae3675a(ptr %y.var), !dbg !195
// CHECK:STDOUT:   ret i32 %.loc18_11.2, !dbg !199
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.67b61673e31cfac2:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !201 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !203
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.5754580338d17f2c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !205 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_3.1.a = getelementptr inbounds nuw [4 x i8], ptr %self, i32 0, i32 0, !dbg !207
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc17_3.1.a), !dbg !207
// CHECK:STDOUT:   ret void, !dbg !207
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.84212459aae3675a(ptr %t) #0 !dbg !209 {
// CHECK:STDOUT:   call void @"_COp.5754580338d17f2c:core.SubobjectDestroy.Core"(ptr %t), !dbg !213
// CHECK:STDOUT:   ret void, !dbg !214
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !216 {
// CHECK:STDOUT:   ret void, !dbg !221
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!179}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !10 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !11 = !{null, !10}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !34 = !{null, !6}
// CHECK:STDOUT: !35 = !DISubroutineType(types: !34)
// CHECK:STDOUT: !37 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !123 = !{!6, !10}
// CHECK:STDOUT: !124 = !DISubroutineType(types: !123)
// CHECK:STDOUT: !178 = !DIFile(filename: "user_copy_impl_shadowed.carbon", directory: "")
// CHECK:STDOUT: !179 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !178, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !180 = !{!10, !10}
// CHECK:STDOUT: !181 = !DISubroutineType(types: !180)
// CHECK:STDOUT: !182 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Shadowed.Main:Copy.Core", scope: null, file: !178, line: 12, type: !181, spFlags: DISPFlagDefinition, unit: !179, retainedNodes: !189)
// CHECK:STDOUT: !183 = !DILocalVariable(arg: 1, scope: !182, type: !10)
// CHECK:STDOUT: !187 = !DILocation(line: 12, column: 34, scope: !182)
// CHECK:STDOUT: !188 = !DILocation(line: 12, column: 27, scope: !182)
// CHECK:STDOUT: !189 = !{!183}
// CHECK:STDOUT: !190 = distinct !DISubprogram(name: "CopyShadowed", linkageName: "_CCopyShadowed.Main", scope: null, file: !178, line: 16, type: !124, spFlags: DISPFlagDefinition, unit: !179, retainedNodes: !200)
// CHECK:STDOUT: !191 = !DILocalVariable(arg: 1, scope: !190, type: !10)
// CHECK:STDOUT: !195 = !DILocation(line: 17, column: 3, scope: !190)
// CHECK:STDOUT: !196 = !DILocation(line: 17, column: 21, scope: !190)
// CHECK:STDOUT: !198 = !DILocation(line: 18, column: 10, scope: !190)
// CHECK:STDOUT: !199 = !DILocation(line: 18, column: 3, scope: !190)
// CHECK:STDOUT: !200 = !{!191}
// CHECK:STDOUT: !201 = distinct !DISubprogram(name: "Op", linkageName: "_COp.67b61673e31cfac2:core.SubobjectDestroy.Core", scope: null, file: !178, line: 17, type: !12, spFlags: DISPFlagDefinition, unit: !179, retainedNodes: !204)
// CHECK:STDOUT: !202 = !DILocalVariable(arg: 1, scope: !201, type: !10)
// CHECK:STDOUT: !203 = !DILocation(line: 17, column: 3, scope: !201)
// CHECK:STDOUT: !204 = !{!202}
// CHECK:STDOUT: !205 = distinct !DISubprogram(name: "Op", linkageName: "_COp.5754580338d17f2c:core.SubobjectDestroy.Core", scope: null, file: !178, line: 17, type: !12, spFlags: DISPFlagDefinition, unit: !179, retainedNodes: !208)
// CHECK:STDOUT: !206 = !DILocalVariable(arg: 1, scope: !205, type: !10)
// CHECK:STDOUT: !207 = !DILocation(line: 17, column: 3, scope: !205)
// CHECK:STDOUT: !208 = !{!206}
// CHECK:STDOUT: !209 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.84212459aae3675a", scope: null, file: !37, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !179, retainedNodes: !215)
// CHECK:STDOUT: !210 = !DILocalVariable(arg: 1, scope: !209, type: !10)
// CHECK:STDOUT: !213 = !DILocation(line: 38, column: 5, scope: !209)
// CHECK:STDOUT: !214 = !DILocation(line: 36, column: 1, scope: !209)
// CHECK:STDOUT: !215 = !{!210}
// CHECK:STDOUT: !216 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !37, line: 36, type: !35, spFlags: DISPFlagDefinition, unit: !179, retainedNodes: !222)
// CHECK:STDOUT: !217 = !DILocalVariable(arg: 1, scope: !216, type: !6)
// CHECK:STDOUT: !221 = !DILocation(line: 36, column: 1, scope: !216)
// CHECK:STDOUT: !222 = !{!217}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'optional_pointer_field.carbon'
// CHECK:STDOUT: source_filename = "optional_pointer_field.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CCopyOptPtr.Main(ptr %p) #0 !dbg !228 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %q.var = alloca [8 x i8], align 8, !dbg !233
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %q.var), !dbg !233
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %q.var, ptr align 8 %p, i64 8, i1 false), !dbg !234
// CHECK:STDOUT:   %.loc10_11.1.n = getelementptr inbounds nuw [8 x i8], ptr %q.var, i32 0, i32 0, !dbg !236
// CHECK:STDOUT:   %.loc10_11.2 = load i64, ptr %.loc10_11.1.n, align 8, !dbg !236
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.638ed4f0bf942c92(ptr %q.var), !dbg !233
// CHECK:STDOUT:   ret i64 %.loc10_11.2, !dbg !237
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.c59d9cdf600e2f32:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !239 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !241
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.110489c9d47256c3:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !243 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc9_3.1.n = getelementptr inbounds nuw [8 x i8], ptr %self, i32 0, i32 0, !dbg !245
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a666593c198d3006(ptr %.loc9_3.1.n), !dbg !245
// CHECK:STDOUT:   %.loc9_3.4.o = getelementptr inbounds nuw [8 x i8], ptr %self, i32 0, i32 0, !dbg !245
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.aa2c247e167b6b68(ptr %.loc9_3.4.o), !dbg !245
// CHECK:STDOUT:   ret void, !dbg !245
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.638ed4f0bf942c92(ptr %t) #0 !dbg !249 {
// CHECK:STDOUT:   call void @"_COp.110489c9d47256c3:core.SubobjectDestroy.Core"(ptr %t), !dbg !253
// CHECK:STDOUT:   ret void, !dbg !254
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.a666593c198d3006(ptr %t) #0 !dbg !256 {
// CHECK:STDOUT:   ret void, !dbg !261
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.aa2c247e167b6b68(ptr %t) #0 !dbg !263 {
// CHECK:STDOUT:   ret void, !dbg !268
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!224}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !10 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !11 = !{null, !10}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !37 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !223 = !DIFile(filename: "optional_pointer_field.carbon", directory: "")
// CHECK:STDOUT: !224 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !223, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !225 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !226 = !{!225, !10}
// CHECK:STDOUT: !227 = !DISubroutineType(types: !226)
// CHECK:STDOUT: !228 = distinct !DISubprogram(name: "CopyOptPtr", linkageName: "_CCopyOptPtr.Main", scope: null, file: !223, line: 8, type: !227, spFlags: DISPFlagDefinition, unit: !224, retainedNodes: !238)
// CHECK:STDOUT: !229 = !DILocalVariable(arg: 1, scope: !228, type: !10)
// CHECK:STDOUT: !233 = !DILocation(line: 9, column: 3, scope: !228)
// CHECK:STDOUT: !234 = !DILocation(line: 9, column: 19, scope: !228)
// CHECK:STDOUT: !236 = !DILocation(line: 10, column: 10, scope: !228)
// CHECK:STDOUT: !237 = !DILocation(line: 10, column: 3, scope: !228)
// CHECK:STDOUT: !238 = !{!229}
// CHECK:STDOUT: !239 = distinct !DISubprogram(name: "Op", linkageName: "_COp.c59d9cdf600e2f32:core.SubobjectDestroy.Core", scope: null, file: !223, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !224, retainedNodes: !242)
// CHECK:STDOUT: !240 = !DILocalVariable(arg: 1, scope: !239, type: !10)
// CHECK:STDOUT: !241 = !DILocation(line: 9, column: 3, scope: !239)
// CHECK:STDOUT: !242 = !{!240}
// CHECK:STDOUT: !243 = distinct !DISubprogram(name: "Op", linkageName: "_COp.110489c9d47256c3:core.SubobjectDestroy.Core", scope: null, file: !223, line: 9, type: !12, spFlags: DISPFlagDefinition, unit: !224, retainedNodes: !248)
// CHECK:STDOUT: !244 = !DILocalVariable(arg: 1, scope: !243, type: !10)
// CHECK:STDOUT: !245 = !DILocation(line: 9, column: 3, scope: !243)
// CHECK:STDOUT: !246 = !{null, !225}
// CHECK:STDOUT: !247 = !DISubroutineType(types: !246)
// CHECK:STDOUT: !248 = !{!244}
// CHECK:STDOUT: !249 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.638ed4f0bf942c92", scope: null, file: !37, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !224, retainedNodes: !255)
// CHECK:STDOUT: !250 = !DILocalVariable(arg: 1, scope: !249, type: !10)
// CHECK:STDOUT: !253 = !DILocation(line: 38, column: 5, scope: !249)
// CHECK:STDOUT: !254 = !DILocation(line: 36, column: 1, scope: !249)
// CHECK:STDOUT: !255 = !{!250}
// CHECK:STDOUT: !256 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.a666593c198d3006", scope: null, file: !37, line: 36, type: !247, spFlags: DISPFlagDefinition, unit: !224, retainedNodes: !262)
// CHECK:STDOUT: !257 = !DILocalVariable(arg: 1, scope: !256, type: !225)
// CHECK:STDOUT: !261 = !DILocation(line: 36, column: 1, scope: !256)
// CHECK:STDOUT: !262 = !{!257}
// CHECK:STDOUT: !263 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.aa2c247e167b6b68", scope: null, file: !37, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !224, retainedNodes: !269)
// CHECK:STDOUT: !264 = !DILocalVariable(arg: 1, scope: !263, type: !10)
// CHECK:STDOUT: !268 = !DILocation(line: 36, column: 1, scope: !263)
// CHECK:STDOUT: !269 = !{!264}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'method.carbon'
// CHECK:STDOUT: source_filename = "method.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CLowHalf.IntOrBytes.Main(ptr %self) #0 !dbg !274 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_40.1.bytes = getelementptr inbounds nuw [4 x i8], ptr %self, i32 0, i32 0, !dbg !279
// CHECK:STDOUT:   %.loc7_48.2.array.index = getelementptr inbounds [4 x i8], ptr %.loc7_40.1.bytes, i32 0, i32 0, !dbg !279
// CHECK:STDOUT:   %.loc7_48.3 = load i8, ptr %.loc7_48.2.array.index, align 1, !dbg !279
// CHECK:STDOUT:   %Int.as.As.impl.Convert.call = sext i8 %.loc7_48.3 to i32, !dbg !279
// CHECK:STDOUT:   ret i32 %Int.as.As.impl.Convert.call, !dbg !280
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CSet.IntOrBytes.Main(ptr %self, i32 %x) #0 !dbg !282 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8.word = getelementptr inbounds nuw [4 x i8], ptr %self, i32 0, i32 0, !dbg !287
// CHECK:STDOUT:   store i32 %x, ptr %.loc8.word, align 4, !dbg !287
// CHECK:STDOUT:   ret void, !dbg !289
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseMethods.Main(ptr %u) #0 !dbg !291 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.var = alloca [4 x i8], align 4, !dbg !296
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %v.var), !dbg !296
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %v.var, ptr align 4 %u, i64 4, i1 false), !dbg !297
// CHECK:STDOUT:   call void @_CSet.IntOrBytes.Main(ptr %v.var, i32 3), !dbg !299
// CHECK:STDOUT:   %IntOrBytes.LowHalf.call = call i32 @_CLowHalf.IntOrBytes.Main(ptr %v.var), !dbg !300
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.08957550ef16c559(ptr %v.var), !dbg !296
// CHECK:STDOUT:   ret i32 %IntOrBytes.LowHalf.call, !dbg !301
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.8d998cd6c26a16f6:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !303 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_3.1.array.index = getelementptr inbounds [4 x i8], ptr %self, i32 0, i64 3, !dbg !305
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %.loc12_3.1.array.index), !dbg !305
// CHECK:STDOUT:   %.loc12_3.4.array.index = getelementptr inbounds [4 x i8], ptr %self, i32 0, i64 2, !dbg !305
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %.loc12_3.4.array.index), !dbg !305
// CHECK:STDOUT:   %.loc12_3.7.array.index = getelementptr inbounds [4 x i8], ptr %self, i32 0, i64 1, !dbg !305
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %.loc12_3.7.array.index), !dbg !305
// CHECK:STDOUT:   %.loc12_3.10.array.index = getelementptr inbounds [4 x i8], ptr %self, i32 0, i64 0, !dbg !305
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %.loc12_3.10.array.index), !dbg !305
// CHECK:STDOUT:   ret void, !dbg !305
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f8fc25a0d6a06912:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !307 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !309
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.c1f87a415aa3a47b:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !311 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_3.1.bytes = getelementptr inbounds nuw [4 x i8], ptr %self, i32 0, i32 0, !dbg !313
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.58da9fb110be85f0(ptr %.loc12_3.1.bytes), !dbg !313
// CHECK:STDOUT:   %.loc12_3.4.word = getelementptr inbounds nuw [4 x i8], ptr %self, i32 0, i32 0, !dbg !313
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc12_3.4.word), !dbg !313
// CHECK:STDOUT:   ret void, !dbg !313
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.08957550ef16c559(ptr %t) #0 !dbg !315 {
// CHECK:STDOUT:   call void @"_COp.c1f87a415aa3a47b:core.SubobjectDestroy.Core"(ptr %t), !dbg !319
// CHECK:STDOUT:   ret void, !dbg !320
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %t) #0 !dbg !322 {
// CHECK:STDOUT:   ret void, !dbg !327
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.58da9fb110be85f0(ptr %t) #0 !dbg !329 {
// CHECK:STDOUT:   call void @"_COp.8d998cd6c26a16f6:core.SubobjectDestroy.Core"(ptr %t), !dbg !333
// CHECK:STDOUT:   ret void, !dbg !334
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !336 {
// CHECK:STDOUT:   ret void, !dbg !341
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.6fb12317fdf5c9b3, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!271}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 8, encoding: DW_ATE_signed)
// CHECK:STDOUT: !10 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !11 = !{null, !10}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !24 = !{null, !7}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !34 = !{null, !6}
// CHECK:STDOUT: !35 = !DISubroutineType(types: !34)
// CHECK:STDOUT: !37 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !123 = !{!6, !10}
// CHECK:STDOUT: !124 = !DISubroutineType(types: !123)
// CHECK:STDOUT: !270 = !DIFile(filename: "method.carbon", directory: "")
// CHECK:STDOUT: !271 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !270, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !272 = !{null, !10, !6}
// CHECK:STDOUT: !273 = !DISubroutineType(types: !272)
// CHECK:STDOUT: !274 = distinct !DISubprogram(name: "LowHalf", linkageName: "_CLowHalf.IntOrBytes.Main", scope: null, file: !270, line: 7, type: !124, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !281)
// CHECK:STDOUT: !275 = !DILocalVariable(arg: 1, scope: !274, type: !10)
// CHECK:STDOUT: !279 = !DILocation(line: 7, column: 36, scope: !274)
// CHECK:STDOUT: !280 = !DILocation(line: 7, column: 29, scope: !274)
// CHECK:STDOUT: !281 = !{!275}
// CHECK:STDOUT: !282 = distinct !DISubprogram(name: "Set", linkageName: "_CSet.IntOrBytes.Main", scope: null, file: !270, line: 8, type: !273, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !290)
// CHECK:STDOUT: !283 = !DILocalVariable(arg: 1, scope: !282, type: !10)
// CHECK:STDOUT: !284 = !DILocalVariable(arg: 2, scope: !282, type: !6)
// CHECK:STDOUT: !287 = !DILocation(line: 8, column: 30, scope: !282)
// CHECK:STDOUT: !289 = !DILocation(line: 8, column: 3, scope: !282)
// CHECK:STDOUT: !290 = !{!283, !284}
// CHECK:STDOUT: !291 = distinct !DISubprogram(name: "UseMethods", linkageName: "_CUseMethods.Main", scope: null, file: !270, line: 11, type: !124, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !302)
// CHECK:STDOUT: !292 = !DILocalVariable(arg: 1, scope: !291, type: !10)
// CHECK:STDOUT: !296 = !DILocation(line: 12, column: 3, scope: !291)
// CHECK:STDOUT: !297 = !DILocation(line: 12, column: 23, scope: !291)
// CHECK:STDOUT: !299 = !DILocation(line: 13, column: 3, scope: !291)
// CHECK:STDOUT: !300 = !DILocation(line: 14, column: 10, scope: !291)
// CHECK:STDOUT: !301 = !DILocation(line: 14, column: 3, scope: !291)
// CHECK:STDOUT: !302 = !{!292}
// CHECK:STDOUT: !303 = distinct !DISubprogram(name: "Op", linkageName: "_COp.8d998cd6c26a16f6:core.SubobjectDestroy.Core", scope: null, file: !270, line: 12, type: !12, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !306)
// CHECK:STDOUT: !304 = !DILocalVariable(arg: 1, scope: !303, type: !10)
// CHECK:STDOUT: !305 = !DILocation(line: 12, column: 3, scope: !303)
// CHECK:STDOUT: !306 = !{!304}
// CHECK:STDOUT: !307 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f8fc25a0d6a06912:core.SubobjectDestroy.Core", scope: null, file: !270, line: 12, type: !12, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !310)
// CHECK:STDOUT: !308 = !DILocalVariable(arg: 1, scope: !307, type: !10)
// CHECK:STDOUT: !309 = !DILocation(line: 12, column: 3, scope: !307)
// CHECK:STDOUT: !310 = !{!308}
// CHECK:STDOUT: !311 = distinct !DISubprogram(name: "Op", linkageName: "_COp.c1f87a415aa3a47b:core.SubobjectDestroy.Core", scope: null, file: !270, line: 12, type: !12, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !314)
// CHECK:STDOUT: !312 = !DILocalVariable(arg: 1, scope: !311, type: !10)
// CHECK:STDOUT: !313 = !DILocation(line: 12, column: 3, scope: !311)
// CHECK:STDOUT: !314 = !{!312}
// CHECK:STDOUT: !315 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.08957550ef16c559", scope: null, file: !37, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !321)
// CHECK:STDOUT: !316 = !DILocalVariable(arg: 1, scope: !315, type: !10)
// CHECK:STDOUT: !319 = !DILocation(line: 38, column: 5, scope: !315)
// CHECK:STDOUT: !320 = !DILocation(line: 36, column: 1, scope: !315)
// CHECK:STDOUT: !321 = !{!316}
// CHECK:STDOUT: !322 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.6fb12317fdf5c9b3", scope: null, file: !37, line: 36, type: !25, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !328)
// CHECK:STDOUT: !323 = !DILocalVariable(arg: 1, scope: !322, type: !7)
// CHECK:STDOUT: !327 = !DILocation(line: 36, column: 1, scope: !322)
// CHECK:STDOUT: !328 = !{!323}
// CHECK:STDOUT: !329 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.58da9fb110be85f0", scope: null, file: !37, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !335)
// CHECK:STDOUT: !330 = !DILocalVariable(arg: 1, scope: !329, type: !10)
// CHECK:STDOUT: !333 = !DILocation(line: 38, column: 5, scope: !329)
// CHECK:STDOUT: !334 = !DILocation(line: 36, column: 1, scope: !329)
// CHECK:STDOUT: !335 = !{!330}
// CHECK:STDOUT: !336 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !37, line: 36, type: !35, spFlags: DISPFlagDefinition, unit: !271, retainedNodes: !342)
// CHECK:STDOUT: !337 = !DILocalVariable(arg: 1, scope: !336, type: !6)
// CHECK:STDOUT: !341 = !DILocation(line: 36, column: 1, scope: !336)
// CHECK:STDOUT: !342 = !{!337}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'by_pointer.carbon'
// CHECK:STDOUT: source_filename = "by_pointer.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CRead.Main(ptr %u) #0 !dbg !345 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc8_41.1.word = getelementptr inbounds nuw [4 x i8], ptr %u, i32 0, i32 0, !dbg !350
// CHECK:STDOUT:   %.loc8_41.2 = load i32, ptr %.loc8_41.1.word, align 4, !dbg !350
// CHECK:STDOUT:   ret i32 %.loc8_41.2, !dbg !351
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CWrite.Main(ptr %p) #0 !dbg !353 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_29.2.word = getelementptr inbounds nuw [4 x i8], ptr %p, i32 0, i32 0, !dbg !356
// CHECK:STDOUT:   store i32 1, ptr %.loc10_29.2.word, align 4, !dbg !356
// CHECK:STDOUT:   ret void, !dbg !357
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!344}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !10 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !11 = !{null, !10}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !123 = !{!6, !10}
// CHECK:STDOUT: !124 = !DISubroutineType(types: !123)
// CHECK:STDOUT: !343 = !DIFile(filename: "by_pointer.carbon", directory: "")
// CHECK:STDOUT: !344 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !343, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !345 = distinct !DISubprogram(name: "Read", linkageName: "_CRead.Main", scope: null, file: !343, line: 8, type: !124, spFlags: DISPFlagDefinition, unit: !344, retainedNodes: !352)
// CHECK:STDOUT: !346 = !DILocalVariable(arg: 1, scope: !345, type: !10)
// CHECK:STDOUT: !350 = !DILocation(line: 8, column: 40, scope: !345)
// CHECK:STDOUT: !351 = !DILocation(line: 8, column: 33, scope: !345)
// CHECK:STDOUT: !352 = !{!346}
// CHECK:STDOUT: !353 = distinct !DISubprogram(name: "Write", linkageName: "_CWrite.Main", scope: null, file: !343, line: 10, type: !12, spFlags: DISPFlagDefinition, unit: !344, retainedNodes: !358)
// CHECK:STDOUT: !354 = !DILocalVariable(arg: 1, scope: !353, type: !10)
// CHECK:STDOUT: !356 = !DILocation(line: 10, column: 28, scope: !353)
// CHECK:STDOUT: !357 = !DILocation(line: 10, column: 1, scope: !353)
// CHECK:STDOUT: !358 = !{!354}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'file_scope_union.carbon'
// CHECK:STDOUT: source_filename = "file_scope_union.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @_Cg.Main = global [4 x i8] zeroinitializer
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 0, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !363 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store i32 5, ptr @_Cg.Main, align 4, !dbg !364
// CHECK:STDOUT:   ret void, !dbg !366
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!360}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !359 = !DIFile(filename: "file_scope_union.carbon", directory: "")
// CHECK:STDOUT: !360 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !359, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !361 = !{null}
// CHECK:STDOUT: !362 = !DISubroutineType(types: !361)
// CHECK:STDOUT: !363 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !359, type: !362, spFlags: DISPFlagDefinition, unit: !360)
// CHECK:STDOUT: !364 = !DILocation(line: 8, column: 21, scope: !363)
// CHECK:STDOUT: !366 = !DILocation(line: 0, scope: !363)
// CHECK:STDOUT:
