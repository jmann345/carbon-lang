// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/optional/destroy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/optional/destroy.carbon

// Fork (OP-2, fork/optional2/plan.md §4): destroying a `Core.Optional(T)`
// destroys its value only when it holds one (W-170), `Core.Optional(T*)` has
// no destruction work, `Get()` fails-stop on an empty value (W-173), and
// `Core.Optional(bool)`'s `Get()` loads the `bool` from its storage (W-171).

// --- destroy.carbon

library "[[@TEST_NAME]]";

class Tracked {
  var n: i32;
  impl as Core.Copy {
    fn Op(self) -> Self { return {.n = self.n}; }
  }
  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

fn Hold(t: Tracked) {
  var unused o: Core.Optional(Tracked) = Core.Optional(Tracked).Some(t);
}

fn HoldPointer(p: i32*) {
  var unused o: Core.Optional(i32*) = Core.Optional(i32*).Some(p);
}

// --- get.carbon

library "[[@TEST_NAME]]";

fn GetI32(o: Core.Optional(i32)) -> i32 { return o.Get(); }

fn GetBool(o: Core.Optional(bool)) -> bool { return o.Get(); }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'destroy.carbon'
// CHECK:STDOUT: source_filename = "destroy.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Tracked.Main:Copy.Core"(ptr sret({ i32 }) %return, ptr %self) #0 !dbg !12 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc7_44.1.n = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !17
// CHECK:STDOUT:   %.loc7_44.2 = load i32, ptr %.loc7_44.1.n, align 4, !dbg !17
// CHECK:STDOUT:   %.loc7_46.2.n = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !18
// CHECK:STDOUT:   store i32 %.loc7_44.2, ptr %.loc7_46.2.n, align 4, !dbg !18
// CHECK:STDOUT:   ret void, !dbg !19
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.Tracked.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !21 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CHold.Main(ptr %t) #0 !dbg !26 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca <{ { i32 }, i1 }>, align 4, !dbg !29
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !29
// CHECK:STDOUT:   call void @_CSome.Optional.Core.4907552a765464df(ptr %o.var, ptr %t), !dbg !31
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.58c458d7df8b27cd(ptr %o.var), !dbg !29
// CHECK:STDOUT:   ret void, !dbg !33
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.19d2d3ae5c8e4c5c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !36 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !38
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.401c6199d7185f48:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !40 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !42
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.fccbd521cbd18e30:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !44 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.has_value = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !46
// CHECK:STDOUT:   %.2.value = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !46
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3612ab556d5e2036(ptr %.2.value), !dbg !46
// CHECK:STDOUT:   ret void, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.21c8835dbc7a8338:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.has_value = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !50
// CHECK:STDOUT:   %.2.value = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !50
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3612ab556d5e2036(ptr %.2.value), !dbg !50
// CHECK:STDOUT:   ret void, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.06bd960b45893777:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !52 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c85b8df198d2f0a8(ptr %self), !dbg !54
// CHECK:STDOUT:   ret void, !dbg !54
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CHoldPointer.Main(ptr %p) #0 !dbg !56 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca ptr, align 8, !dbg !59
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !59
// CHECK:STDOUT:   %Optional.Some.call = call ptr @_CSome.Optional.Core.ffd7d1b73d8f70b3(ptr %p), !dbg !61
// CHECK:STDOUT:   store ptr %Optional.Some.call, ptr %o.var, align 8, !dbg !59
// CHECK:STDOUT:   ret void, !dbg !63
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSome.Optional.Core.4907552a765464df(ptr sret(<{ { i32 }, i1 }>) %return, ptr %value) #0 !dbg !68 {
// CHECK:STDOUT:   call void @"_CSome.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.2c4fc732292cfcac"(ptr %return, ptr %value), !dbg !73
// CHECK:STDOUT:   ret void, !dbg !74
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.58c458d7df8b27cd(ptr %t) #0 !dbg !77 {
// CHECK:STDOUT:   call void @"_COp.06bd960b45893777:core.SubobjectDestroy.Core"(ptr %t), !dbg !81
// CHECK:STDOUT:   ret void, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.3612ab556d5e2036(ptr %t) #0 !dbg !84 {
// CHECK:STDOUT:   call void @"_COp.401c6199d7185f48:core.SubobjectDestroy.Core"(ptr %t), !dbg !88
// CHECK:STDOUT:   ret void, !dbg !89
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.c85b8df198d2f0a8(ptr %t) #0 !dbg !91 {
// CHECK:STDOUT:   call void @"_COp.DefaultOptionalStorage.535cb57531807375.68f9170c4cf15aab.Core:DestroyImpl.Core.2c4fc732292cfcac"(ptr %t), !dbg !94
// CHECK:STDOUT:   call void @"_COp.21c8835dbc7a8338:core.SubobjectDestroy.Core"(ptr %t), !dbg !95
// CHECK:STDOUT:   ret void, !dbg !96
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @_CSome.Optional.Core.ffd7d1b73d8f70b3(ptr %value) #0 !dbg !98 {
// CHECK:STDOUT:   %1 = call ptr @"_CSome.e8f8f92d3d08d149:OptionalStorage.c656064457a306c5.Core.55456748a8a2eb70"(ptr %value), !dbg !103
// CHECK:STDOUT:   ret ptr %1, !dbg !104
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CSome.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.2c4fc732292cfcac"(ptr sret(<{ { i32 }, i1 }>) %return, ptr %self) #0 !dbg !106 {
// CHECK:STDOUT:   %assign.temp = alloca { i32 }, align 4, !dbg !115
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !115
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %assign.temp), !dbg !115
// CHECK:STDOUT:   call void @"_COp.Tracked.Main:Copy.Core"(ptr %assign.temp, ptr %self), !dbg !116
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %value, ptr align 4 %assign.temp, i64 4, i1 false), !dbg !115
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !117
// CHECK:STDOUT:   store i8 1, ptr %has_value, align 1, !dbg !117
// CHECK:STDOUT:   ret void, !dbg !118
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.DefaultOptionalStorage.535cb57531807375.68f9170c4cf15aab.Core:DestroyImpl.Core.2c4fc732292cfcac"(ptr %self) #0 !dbg !120 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !123
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !123
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !123
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !124
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !125
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ab54497ea8093826(ptr %value), !dbg !127
// CHECK:STDOUT:   br label %4, !dbg !128
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %3, %0
// CHECK:STDOUT:   ret void, !dbg !129
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_CSome.e8f8f92d3d08d149:OptionalStorage.c656064457a306c5.Core.55456748a8a2eb70"(ptr %self) #0 !dbg !131 {
// CHECK:STDOUT:   %1 = alloca ptr, align 8, !dbg !136
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !136
// CHECK:STDOUT:   store ptr poison, ptr %1, align 8, !dbg !136
// CHECK:STDOUT:   store ptr %self, ptr %1, align 8, !dbg !140
// CHECK:STDOUT:   %2 = load ptr, ptr %1, align 8, !dbg !138
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.540e0183a684fad7(ptr %1), !dbg !136
// CHECK:STDOUT:   ret ptr %2, !dbg !142
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ab54497ea8093826(ptr %t) #0 !dbg !144 {
// CHECK:STDOUT:   call void @"_COp.Tracked.Main:DestroyImpl.Core"(ptr %t), !dbg !147
// CHECK:STDOUT:   ret void, !dbg !149
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.540e0183a684fad7(ptr %t) #0 !dbg !151 {
// CHECK:STDOUT:   ret void, !dbg !156
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.3612ab556d5e2036, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "destroy.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{null, !7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Tracked.Main:Copy.Core", scope: null, file: !4, line: 7, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !20)
// CHECK:STDOUT: !13 = !DILocalVariable(arg: 1, scope: !12, type: !7)
// CHECK:STDOUT: !17 = !DILocation(line: 7, column: 40, scope: !12)
// CHECK:STDOUT: !18 = !DILocation(line: 7, column: 34, scope: !12)
// CHECK:STDOUT: !19 = !DILocation(line: 7, column: 27, scope: !12)
// CHECK:STDOUT: !20 = !{!13}
// CHECK:STDOUT: !21 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Tracked.Main:DestroyImpl.Core", scope: null, file: !4, line: 10, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !25)
// CHECK:STDOUT: !22 = !DILocalVariable(arg: 1, scope: !21, type: !7)
// CHECK:STDOUT: !24 = !DILocation(line: 10, column: 5, scope: !21)
// CHECK:STDOUT: !25 = !{!22}
// CHECK:STDOUT: !26 = distinct !DISubprogram(name: "Hold", linkageName: "_CHold.Main", scope: null, file: !4, line: 14, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !34)
// CHECK:STDOUT: !27 = !DILocalVariable(arg: 1, scope: !26, type: !7)
// CHECK:STDOUT: !29 = !DILocation(line: 15, column: 3, scope: !26)
// CHECK:STDOUT: !31 = !DILocation(line: 15, column: 42, scope: !26)
// CHECK:STDOUT: !33 = !DILocation(line: 14, column: 1, scope: !26)
// CHECK:STDOUT: !34 = !{!27}
// CHECK:STDOUT: !35 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !36 = distinct !DISubprogram(name: "Op", linkageName: "_COp.19d2d3ae5c8e4c5c:core.SubobjectDestroy.Core", scope: null, file: !35, line: 147, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !39)
// CHECK:STDOUT: !37 = !DILocalVariable(arg: 1, scope: !36, type: !7)
// CHECK:STDOUT: !38 = !DILocation(line: 147, column: 19, scope: !36)
// CHECK:STDOUT: !39 = !{!37}
// CHECK:STDOUT: !40 = distinct !DISubprogram(name: "Op", linkageName: "_COp.401c6199d7185f48:core.SubobjectDestroy.Core", scope: null, file: !35, line: 147, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !43)
// CHECK:STDOUT: !41 = !DILocalVariable(arg: 1, scope: !40, type: !7)
// CHECK:STDOUT: !42 = !DILocation(line: 147, column: 19, scope: !40)
// CHECK:STDOUT: !43 = !{!41}
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "Op", linkageName: "_COp.fccbd521cbd18e30:core.SubobjectDestroy.Core", scope: null, file: !35, line: 147, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !47)
// CHECK:STDOUT: !45 = !DILocalVariable(arg: 1, scope: !44, type: !7)
// CHECK:STDOUT: !46 = !DILocation(line: 147, column: 19, scope: !44)
// CHECK:STDOUT: !47 = !{!45}
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "Op", linkageName: "_COp.21c8835dbc7a8338:core.SubobjectDestroy.Core", scope: null, file: !35, line: 147, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !51)
// CHECK:STDOUT: !49 = !DILocalVariable(arg: 1, scope: !48, type: !7)
// CHECK:STDOUT: !50 = !DILocation(line: 147, column: 19, scope: !48)
// CHECK:STDOUT: !51 = !{!49}
// CHECK:STDOUT: !52 = distinct !DISubprogram(name: "Op", linkageName: "_COp.06bd960b45893777:core.SubobjectDestroy.Core", scope: null, file: !4, line: 15, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !55)
// CHECK:STDOUT: !53 = !DILocalVariable(arg: 1, scope: !52, type: !7)
// CHECK:STDOUT: !54 = !DILocation(line: 15, column: 3, scope: !52)
// CHECK:STDOUT: !55 = !{!53}
// CHECK:STDOUT: !56 = distinct !DISubprogram(name: "HoldPointer", linkageName: "_CHoldPointer.Main", scope: null, file: !4, line: 18, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !64)
// CHECK:STDOUT: !57 = !DILocalVariable(arg: 1, scope: !56, type: !7)
// CHECK:STDOUT: !59 = !DILocation(line: 19, column: 3, scope: !56)
// CHECK:STDOUT: !61 = !DILocation(line: 19, column: 39, scope: !56)
// CHECK:STDOUT: !63 = !DILocation(line: 18, column: 1, scope: !56)
// CHECK:STDOUT: !64 = !{!57}
// CHECK:STDOUT: !68 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.Optional.Core.4907552a765464df", scope: null, file: !35, line: 34, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !75)
// CHECK:STDOUT: !69 = !DILocalVariable(arg: 1, scope: !68, type: !7)
// CHECK:STDOUT: !73 = !DILocation(line: 35, column: 12, scope: !68)
// CHECK:STDOUT: !74 = !DILocation(line: 35, column: 5, scope: !68)
// CHECK:STDOUT: !75 = !{!69}
// CHECK:STDOUT: !76 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !77 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.58c458d7df8b27cd", scope: null, file: !76, line: 32, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !83)
// CHECK:STDOUT: !78 = !DILocalVariable(arg: 1, scope: !77, type: !7)
// CHECK:STDOUT: !81 = !DILocation(line: 34, column: 5, scope: !77)
// CHECK:STDOUT: !82 = !DILocation(line: 32, column: 1, scope: !77)
// CHECK:STDOUT: !83 = !{!78}
// CHECK:STDOUT: !84 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.3612ab556d5e2036", scope: null, file: !76, line: 32, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !90)
// CHECK:STDOUT: !85 = !DILocalVariable(arg: 1, scope: !84, type: !7)
// CHECK:STDOUT: !88 = !DILocation(line: 34, column: 5, scope: !84)
// CHECK:STDOUT: !89 = !DILocation(line: 32, column: 1, scope: !84)
// CHECK:STDOUT: !90 = !{!85}
// CHECK:STDOUT: !91 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.c85b8df198d2f0a8", scope: null, file: !76, line: 32, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !97)
// CHECK:STDOUT: !92 = !DILocalVariable(arg: 1, scope: !91, type: !7)
// CHECK:STDOUT: !94 = !DILocation(line: 33, column: 5, scope: !91)
// CHECK:STDOUT: !95 = !DILocation(line: 34, column: 5, scope: !91)
// CHECK:STDOUT: !96 = !DILocation(line: 32, column: 1, scope: !91)
// CHECK:STDOUT: !97 = !{!92}
// CHECK:STDOUT: !98 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.Optional.Core.ffd7d1b73d8f70b3", scope: null, file: !35, line: 34, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !105)
// CHECK:STDOUT: !99 = !DILocalVariable(arg: 1, scope: !98, type: !7)
// CHECK:STDOUT: !103 = !DILocation(line: 35, column: 12, scope: !98)
// CHECK:STDOUT: !104 = !DILocation(line: 35, column: 5, scope: !98)
// CHECK:STDOUT: !105 = !{!99}
// CHECK:STDOUT: !106 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.2c4fc732292cfcac", scope: null, file: !35, line: 154, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !119)
// CHECK:STDOUT: !107 = !DILocalVariable(arg: 1, scope: !106, type: !7)
// CHECK:STDOUT: !115 = !DILocation(line: 160, column: 5, scope: !106)
// CHECK:STDOUT: !116 = !DILocation(line: 160, column: 28, scope: !106)
// CHECK:STDOUT: !117 = !DILocation(line: 161, column: 5, scope: !106)
// CHECK:STDOUT: !118 = !DILocation(line: 162, column: 5, scope: !106)
// CHECK:STDOUT: !119 = !{!107}
// CHECK:STDOUT: !120 = distinct !DISubprogram(name: "Op", linkageName: "_COp.DefaultOptionalStorage.535cb57531807375.68f9170c4cf15aab.Core:DestroyImpl.Core.2c4fc732292cfcac", scope: null, file: !35, line: 352, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !130)
// CHECK:STDOUT: !121 = !DILocalVariable(arg: 1, scope: !120, type: !7)
// CHECK:STDOUT: !123 = !DILocation(line: 353, column: 9, scope: !120)
// CHECK:STDOUT: !124 = !DILocation(line: 353, column: 8, scope: !120)
// CHECK:STDOUT: !125 = !DILocation(line: 354, column: 25, scope: !120)
// CHECK:STDOUT: !127 = !DILocation(line: 354, column: 7, scope: !120)
// CHECK:STDOUT: !128 = !DILocation(line: 353, column: 5, scope: !120)
// CHECK:STDOUT: !129 = !DILocation(line: 352, column: 3, scope: !120)
// CHECK:STDOUT: !130 = !{!121}
// CHECK:STDOUT: !131 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.e8f8f92d3d08d149:OptionalStorage.c656064457a306c5.Core.55456748a8a2eb70", scope: null, file: !35, line: 189, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !143)
// CHECK:STDOUT: !132 = !DILocalVariable(arg: 1, scope: !131, type: !7)
// CHECK:STDOUT: !136 = !DILocation(line: 190, column: 14, scope: !131)
// CHECK:STDOUT: !138 = !DILocation(line: 190, column: 18, scope: !131)
// CHECK:STDOUT: !140 = !DILocation(line: 192, column: 5, scope: !131)
// CHECK:STDOUT: !142 = !DILocation(line: 193, column: 5, scope: !131)
// CHECK:STDOUT: !143 = !{!132}
// CHECK:STDOUT: !144 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ab54497ea8093826", scope: null, file: !76, line: 32, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !150)
// CHECK:STDOUT: !145 = !DILocalVariable(arg: 1, scope: !144, type: !7)
// CHECK:STDOUT: !147 = !DILocation(line: 33, column: 5, scope: !144)
// CHECK:STDOUT: !149 = !DILocation(line: 32, column: 1, scope: !144)
// CHECK:STDOUT: !150 = !{!145}
// CHECK:STDOUT: !151 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.540e0183a684fad7", scope: null, file: !76, line: 32, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !157)
// CHECK:STDOUT: !152 = !DILocalVariable(arg: 1, scope: !151, type: !7)
// CHECK:STDOUT: !156 = !DILocation(line: 32, column: 1, scope: !151)
// CHECK:STDOUT: !157 = !{!152}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'get.carbon'
// CHECK:STDOUT: source_filename = "get.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT: @const.anon = internal constant { ptr, i64 } { ptr @0, i64 57 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGetI32.Main(ptr %o) #0 !dbg !162 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Optional.Get.call = call i32 @_CGet.Optional.Core.660bde13de4d745e(ptr %o), !dbg !167
// CHECK:STDOUT:   ret i32 %Optional.Get.call, !dbg !168
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CGetBool.Main(ptr %o) #0 !dbg !170 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Optional.Get.call = call i1 @_CGet.Optional.Core.7d3cb72f6c4825ba(ptr %o), !dbg !175
// CHECK:STDOUT:   ret i1 %Optional.Get.call, !dbg !176
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Optional.Core.660bde13de4d745e(ptr %self) #0 !dbg !178 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.660bde13de4d745e(ptr %self), !dbg !183
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !184
// CHECK:STDOUT:   br i1 %2, label %3, label %5, !dbg !185
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !186
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !186
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !186
// CHECK:STDOUT:   %4 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !186
// CHECK:STDOUT:   call void @abort(), !dbg !186
// CHECK:STDOUT:   br label %5, !dbg !187
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %3, %0
// CHECK:STDOUT:   %6 = call i32 @"_CGet.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.495e51b98ec9aecd"(ptr %self), !dbg !189
// CHECK:STDOUT:   ret i32 %6, !dbg !190
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CGet.Optional.Core.7d3cb72f6c4825ba(ptr %self) #0 !dbg !192 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.7d3cb72f6c4825ba(ptr %self), !dbg !197
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !198
// CHECK:STDOUT:   br i1 %2, label %3, label %5, !dbg !199
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !200
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !200
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !200
// CHECK:STDOUT:   %4 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !200
// CHECK:STDOUT:   call void @abort(), !dbg !200
// CHECK:STDOUT:   br label %5, !dbg !201
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %3, %0
// CHECK:STDOUT:   %6 = call i1 @"_CGet.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.23bd1a1e974a4110"(ptr %self), !dbg !203
// CHECK:STDOUT:   ret i1 %6, !dbg !204
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CHasValue.Optional.Core.660bde13de4d745e(ptr %self) #0 !dbg !206 {
// CHECK:STDOUT:   %1 = call i1 @"_CHas.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.495e51b98ec9aecd"(ptr %self), !dbg !212
// CHECK:STDOUT:   ret i1 %1, !dbg !213
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noreturn
// CHECK:STDOUT: declare void @abort() #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CGet.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.495e51b98ec9aecd"(ptr %value) #0 !dbg !215 {
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw i8, ptr %value, i64 0, !dbg !220
// CHECK:STDOUT:   %1 = load i32, ptr %value1, align 4, !dbg !220
// CHECK:STDOUT:   ret i32 %1, !dbg !221
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CHasValue.Optional.Core.7d3cb72f6c4825ba(ptr %self) #0 !dbg !223 {
// CHECK:STDOUT:   %1 = call i1 @"_CHas.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.23bd1a1e974a4110"(ptr %self), !dbg !229
// CHECK:STDOUT:   ret i1 %1, !dbg !230
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CGet.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.23bd1a1e974a4110"(ptr %value) #0 !dbg !232 {
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw i8, ptr %value, i64 0, !dbg !237
// CHECK:STDOUT:   %1 = load i8, ptr %value1, align 1, !dbg !237
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !237
// CHECK:STDOUT:   ret i1 %2, !dbg !238
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CHas.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.495e51b98ec9aecd"(ptr %value) #0 !dbg !240 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %value, i64 4, !dbg !245
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !245
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !245
// CHECK:STDOUT:   ret i1 %2, !dbg !246
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CHas.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.23bd1a1e974a4110"(ptr %value) #0 !dbg !248 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %value, i64 1, !dbg !253
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !253
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !253
// CHECK:STDOUT:   ret i1 %2, !dbg !254
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @write, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @abort, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { noreturn }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!159}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !35 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !158 = !DIFile(filename: "get.carbon", directory: "")
// CHECK:STDOUT: !159 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !158, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !160 = !{!6, !7}
// CHECK:STDOUT: !161 = !DISubroutineType(types: !160)
// CHECK:STDOUT: !162 = distinct !DISubprogram(name: "GetI32", linkageName: "_CGetI32.Main", scope: null, file: !158, line: 4, type: !161, spFlags: DISPFlagDefinition, unit: !159, retainedNodes: !169)
// CHECK:STDOUT: !163 = !DILocalVariable(arg: 1, scope: !162, type: !7)
// CHECK:STDOUT: !167 = !DILocation(line: 4, column: 50, scope: !162)
// CHECK:STDOUT: !168 = !DILocation(line: 4, column: 43, scope: !162)
// CHECK:STDOUT: !169 = !{!163}
// CHECK:STDOUT: !170 = distinct !DISubprogram(name: "GetBool", linkageName: "_CGetBool.Main", scope: null, file: !158, line: 6, type: !9, spFlags: DISPFlagDefinition, unit: !159, retainedNodes: !177)
// CHECK:STDOUT: !171 = !DILocalVariable(arg: 1, scope: !170, type: !7)
// CHECK:STDOUT: !175 = !DILocation(line: 6, column: 53, scope: !170)
// CHECK:STDOUT: !176 = !DILocation(line: 6, column: 46, scope: !170)
// CHECK:STDOUT: !177 = !{!171}
// CHECK:STDOUT: !178 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Optional.Core.660bde13de4d745e", scope: null, file: !35, line: 40, type: !161, spFlags: DISPFlagDefinition, unit: !159, retainedNodes: !191)
// CHECK:STDOUT: !179 = !DILocalVariable(arg: 1, scope: !178, type: !7)
// CHECK:STDOUT: !183 = !DILocation(line: 370, column: 11, scope: !178)
// CHECK:STDOUT: !184 = !DILocation(line: 370, column: 7, scope: !178)
// CHECK:STDOUT: !185 = !DILocation(line: 370, column: 6, scope: !178)
// CHECK:STDOUT: !186 = !DILocation(line: 371, column: 5, scope: !178)
// CHECK:STDOUT: !187 = !DILocation(line: 370, column: 3, scope: !178)
// CHECK:STDOUT: !189 = !DILocation(line: 373, column: 10, scope: !178)
// CHECK:STDOUT: !190 = !DILocation(line: 373, column: 3, scope: !178)
// CHECK:STDOUT: !191 = !{!179}
// CHECK:STDOUT: !192 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Optional.Core.7d3cb72f6c4825ba", scope: null, file: !35, line: 40, type: !9, spFlags: DISPFlagDefinition, unit: !159, retainedNodes: !205)
// CHECK:STDOUT: !193 = !DILocalVariable(arg: 1, scope: !192, type: !7)
// CHECK:STDOUT: !197 = !DILocation(line: 370, column: 11, scope: !192)
// CHECK:STDOUT: !198 = !DILocation(line: 370, column: 7, scope: !192)
// CHECK:STDOUT: !199 = !DILocation(line: 370, column: 6, scope: !192)
// CHECK:STDOUT: !200 = !DILocation(line: 371, column: 5, scope: !192)
// CHECK:STDOUT: !201 = !DILocation(line: 370, column: 3, scope: !192)
// CHECK:STDOUT: !203 = !DILocation(line: 373, column: 10, scope: !192)
// CHECK:STDOUT: !204 = !DILocation(line: 373, column: 3, scope: !192)
// CHECK:STDOUT: !205 = !{!193}
// CHECK:STDOUT: !206 = distinct !DISubprogram(name: "HasValue", linkageName: "_CHasValue.Optional.Core.660bde13de4d745e", scope: null, file: !35, line: 37, type: !9, spFlags: DISPFlagDefinition, unit: !159, retainedNodes: !214)
// CHECK:STDOUT: !207 = !DILocalVariable(arg: 1, scope: !206, type: !7)
// CHECK:STDOUT: !212 = !DILocation(line: 38, column: 12, scope: !206)
// CHECK:STDOUT: !213 = !DILocation(line: 38, column: 5, scope: !206)
// CHECK:STDOUT: !214 = !{!207}
// CHECK:STDOUT: !215 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.495e51b98ec9aecd", scope: null, file: !35, line: 167, type: !161, spFlags: DISPFlagDefinition, unit: !159, retainedNodes: !222)
// CHECK:STDOUT: !216 = !DILocalVariable(arg: 1, scope: !215, type: !7)
// CHECK:STDOUT: !220 = !DILocation(line: 168, column: 12, scope: !215)
// CHECK:STDOUT: !221 = !DILocation(line: 168, column: 5, scope: !215)
// CHECK:STDOUT: !222 = !{!216}
// CHECK:STDOUT: !223 = distinct !DISubprogram(name: "HasValue", linkageName: "_CHasValue.Optional.Core.7d3cb72f6c4825ba", scope: null, file: !35, line: 37, type: !9, spFlags: DISPFlagDefinition, unit: !159, retainedNodes: !231)
// CHECK:STDOUT: !224 = !DILocalVariable(arg: 1, scope: !223, type: !7)
// CHECK:STDOUT: !229 = !DILocation(line: 38, column: 12, scope: !223)
// CHECK:STDOUT: !230 = !DILocation(line: 38, column: 5, scope: !223)
// CHECK:STDOUT: !231 = !{!224}
// CHECK:STDOUT: !232 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.23bd1a1e974a4110", scope: null, file: !35, line: 167, type: !9, spFlags: DISPFlagDefinition, unit: !159, retainedNodes: !239)
// CHECK:STDOUT: !233 = !DILocalVariable(arg: 1, scope: !232, type: !7)
// CHECK:STDOUT: !237 = !DILocation(line: 168, column: 12, scope: !232)
// CHECK:STDOUT: !238 = !DILocation(line: 168, column: 5, scope: !232)
// CHECK:STDOUT: !239 = !{!233}
// CHECK:STDOUT: !240 = distinct !DISubprogram(name: "Has", linkageName: "_CHas.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.495e51b98ec9aecd", scope: null, file: !35, line: 164, type: !9, spFlags: DISPFlagDefinition, unit: !159, retainedNodes: !247)
// CHECK:STDOUT: !241 = !DILocalVariable(arg: 1, scope: !240, type: !7)
// CHECK:STDOUT: !245 = !DILocation(line: 165, column: 12, scope: !240)
// CHECK:STDOUT: !246 = !DILocation(line: 165, column: 5, scope: !240)
// CHECK:STDOUT: !247 = !{!241}
// CHECK:STDOUT: !248 = distinct !DISubprogram(name: "Has", linkageName: "_CHas.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.23bd1a1e974a4110", scope: null, file: !35, line: 164, type: !9, spFlags: DISPFlagDefinition, unit: !159, retainedNodes: !255)
// CHECK:STDOUT: !249 = !DILocalVariable(arg: 1, scope: !248, type: !7)
// CHECK:STDOUT: !253 = !DILocation(line: 165, column: 12, scope: !248)
// CHECK:STDOUT: !254 = !DILocation(line: 165, column: 5, scope: !248)
// CHECK:STDOUT: !255 = !{!249}
// CHECK:STDOUT:
