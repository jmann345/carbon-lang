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
// CHECK:STDOUT:   %.loc7_44.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !17
// CHECK:STDOUT:   %.loc7_44.2 = load i32, ptr %.loc7_44.1.n, align 4, !dbg !17
// CHECK:STDOUT:   %.loc7_46.2.n = getelementptr inbounds nuw { i32 }, ptr %return, i32 0, i32 0, !dbg !18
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
// CHECK:STDOUT:   call void @_CSome.Optional.Core.da069c99b44fadbc(ptr %o.var, ptr %t), !dbg !31
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7edc44af4ba6b318(ptr %o.var), !dbg !29
// CHECK:STDOUT:   ret void, !dbg !33
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.4d465ab19434f81c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !35 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc15_38.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !37
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc15_38.1.n), !dbg !37
// CHECK:STDOUT:   ret void, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.ea17a766ea8963e9:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !41 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc15_38.1.n = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !43
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %.loc15_38.1.n), !dbg !43
// CHECK:STDOUT:   ret void, !dbg !43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.19d2d3ae5c8e4c5c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !46 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.7918eb6e28673d40:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !50 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.41cfe8e1b6dd0490(ptr %self), !dbg !52
// CHECK:STDOUT:   ret void, !dbg !52
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.721e4a4bd7c90b78:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !54 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.has_value = getelementptr inbounds nuw <{ { i32 }, i1 }>, ptr %self, i32 0, i32 1, !dbg !56
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.29e6aa423646b61a(ptr %.1.has_value), !dbg !56
// CHECK:STDOUT:   %.4.value = getelementptr inbounds nuw <{ { i32 }, i1 }>, ptr %self, i32 0, i32 0, !dbg !56
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c7ab0266b70d213a(ptr %.4.value), !dbg !56
// CHECK:STDOUT:   ret void, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6c7a14798e321bcf:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !58 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.has_value = getelementptr inbounds nuw <{ { i32 }, i1 }>, ptr %self, i32 0, i32 1, !dbg !60
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.29e6aa423646b61a(ptr %.1.has_value), !dbg !60
// CHECK:STDOUT:   %.4.value = getelementptr inbounds nuw <{ { i32 }, i1 }>, ptr %self, i32 0, i32 0, !dbg !60
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c7ab0266b70d213a(ptr %.4.value), !dbg !60
// CHECK:STDOUT:   ret void, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.3ee36a442fad5840:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !62 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.08c2a5c98bd7ffbb(ptr %self), !dbg !64
// CHECK:STDOUT:   ret void, !dbg !64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CHoldPointer.Main(ptr %p) #0 !dbg !66 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca ptr, align 8, !dbg !69
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !69
// CHECK:STDOUT:   %Optional.Some.call = call ptr @_CSome.Optional.Core.2313f7f09b1ddaea(ptr %p), !dbg !71
// CHECK:STDOUT:   store ptr %Optional.Some.call, ptr %o.var, align 8, !dbg !69
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.632d99dc34484dc8(ptr %o.var), !dbg !69
// CHECK:STDOUT:   ret void, !dbg !73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSome.Optional.Core.da069c99b44fadbc(ptr sret(<{ { i32 }, i1 }>) %return, ptr %value) #0 !dbg !78 {
// CHECK:STDOUT:   call void @"_CSome.c1cc3e41344c17ec:OptionalStorage.Core.93fda97c426e5bf6"(ptr %return, ptr %value), !dbg !83
// CHECK:STDOUT:   ret void, !dbg !84
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7edc44af4ba6b318(ptr %t) #0 !dbg !87 {
// CHECK:STDOUT:   call void @"_COp.3ee36a442fad5840:core.SubobjectDestroy.Core"(ptr %t), !dbg !91
// CHECK:STDOUT:   ret void, !dbg !92
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !94 {
// CHECK:STDOUT:   ret void, !dbg !99
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.41cfe8e1b6dd0490(ptr %t) #0 !dbg !101 {
// CHECK:STDOUT:   call void @"_COp.19d2d3ae5c8e4c5c:core.SubobjectDestroy.Core"(ptr %t), !dbg !105
// CHECK:STDOUT:   ret void, !dbg !106
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.29e6aa423646b61a(ptr %t) #0 !dbg !108 {
// CHECK:STDOUT:   ret void, !dbg !113
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.c7ab0266b70d213a(ptr %t) #0 !dbg !115 {
// CHECK:STDOUT:   call void @"_COp.7918eb6e28673d40:core.SubobjectDestroy.Core"(ptr %t), !dbg !119
// CHECK:STDOUT:   ret void, !dbg !120
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.08c2a5c98bd7ffbb(ptr %t) #0 !dbg !122 {
// CHECK:STDOUT:   call void @"_COp.DefaultOptionalStorage.b30481ddd22ae53e.Core:DestroyImpl.Core.93fda97c426e5bf6"(ptr %t), !dbg !125
// CHECK:STDOUT:   call void @"_COp.6c7a14798e321bcf:core.SubobjectDestroy.Core"(ptr %t), !dbg !126
// CHECK:STDOUT:   ret void, !dbg !127
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @_CSome.Optional.Core.2313f7f09b1ddaea(ptr %value) #0 !dbg !129 {
// CHECK:STDOUT:   %1 = call ptr @"_CSome.e8f8f92d3d08d149:OptionalStorage.Core.55456748a8a2eb70"(ptr %value), !dbg !134
// CHECK:STDOUT:   ret ptr %1, !dbg !135
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.632d99dc34484dc8(ptr %t) #0 !dbg !137 {
// CHECK:STDOUT:   ret void, !dbg !142
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CSome.c1cc3e41344c17ec:OptionalStorage.Core.93fda97c426e5bf6"(ptr sret(<{ { i32 }, i1 }>) %return, ptr %self) #0 !dbg !144 {
// CHECK:STDOUT:   %value = getelementptr inbounds nuw <{ { i32 }, i1 }>, ptr %return, i32 0, i32 0, !dbg !153
// CHECK:STDOUT:   call void @"_COp.Tracked.Main:Copy.Core"(ptr %value, ptr %self), !dbg !154
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw <{ { i32 }, i1 }>, ptr %return, i32 0, i32 1, !dbg !155
// CHECK:STDOUT:   store i8 1, ptr %has_value, align 1, !dbg !155
// CHECK:STDOUT:   ret void, !dbg !156
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.DefaultOptionalStorage.b30481ddd22ae53e.Core:DestroyImpl.Core.93fda97c426e5bf6"(ptr %self) #0 !dbg !158 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw <{ { i32 }, i1 }>, ptr %self, i32 0, i32 1, !dbg !161
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !161
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !161
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !162
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %value = getelementptr inbounds nuw <{ { i32 }, i1 }>, ptr %self, i32 0, i32 0, !dbg !163
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.fc6a2ea5d77a4929(ptr %value), !dbg !165
// CHECK:STDOUT:   br label %4, !dbg !166
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %3, %0
// CHECK:STDOUT:   ret void, !dbg !167
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_CSome.e8f8f92d3d08d149:OptionalStorage.Core.55456748a8a2eb70"(ptr %self) #0 !dbg !169 {
// CHECK:STDOUT:   %1 = alloca ptr, align 8, !dbg !174
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !174
// CHECK:STDOUT:   store ptr poison, ptr %1, align 8, !dbg !174
// CHECK:STDOUT:   store ptr %self, ptr %1, align 8, !dbg !178
// CHECK:STDOUT:   %2 = load ptr, ptr %1, align 8, !dbg !176
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.93b6bdd35887fe1e(ptr %1), !dbg !174
// CHECK:STDOUT:   ret ptr %2, !dbg !180
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.fc6a2ea5d77a4929(ptr %t) #0 !dbg !182 {
// CHECK:STDOUT:   call void @"_COp.Tracked.Main:DestroyImpl.Core"(ptr %t), !dbg !185
// CHECK:STDOUT:   call void @"_COp.ea17a766ea8963e9:core.SubobjectDestroy.Core"(ptr %t), !dbg !186
// CHECK:STDOUT:   ret void, !dbg !187
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.93b6bdd35887fe1e(ptr %t) #0 !dbg !189 {
// CHECK:STDOUT:   ret void, !dbg !194
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.29e6aa423646b61a, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.c7ab0266b70d213a, { 1, 0 }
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
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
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
// CHECK:STDOUT: !35 = distinct !DISubprogram(name: "Op", linkageName: "_COp.4d465ab19434f81c:core.SubobjectDestroy.Core", scope: null, file: !4, line: 15, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !40)
// CHECK:STDOUT: !36 = !DILocalVariable(arg: 1, scope: !35, type: !7)
// CHECK:STDOUT: !37 = !DILocation(line: 15, column: 17, scope: !35)
// CHECK:STDOUT: !38 = !{null, !6}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !40 = !{!36}
// CHECK:STDOUT: !41 = distinct !DISubprogram(name: "Op", linkageName: "_COp.ea17a766ea8963e9:core.SubobjectDestroy.Core", scope: null, file: !4, line: 15, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !44)
// CHECK:STDOUT: !42 = !DILocalVariable(arg: 1, scope: !41, type: !7)
// CHECK:STDOUT: !43 = !DILocation(line: 15, column: 17, scope: !41)
// CHECK:STDOUT: !44 = !{!42}
// CHECK:STDOUT: !45 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !46 = distinct !DISubprogram(name: "Op", linkageName: "_COp.19d2d3ae5c8e4c5c:core.SubobjectDestroy.Core", scope: null, file: !45, line: 149, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !49)
// CHECK:STDOUT: !47 = !DILocalVariable(arg: 1, scope: !46, type: !7)
// CHECK:STDOUT: !48 = !DILocation(line: 149, column: 19, scope: !46)
// CHECK:STDOUT: !49 = !{!47}
// CHECK:STDOUT: !50 = distinct !DISubprogram(name: "Op", linkageName: "_COp.7918eb6e28673d40:core.SubobjectDestroy.Core", scope: null, file: !45, line: 149, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !53)
// CHECK:STDOUT: !51 = !DILocalVariable(arg: 1, scope: !50, type: !7)
// CHECK:STDOUT: !52 = !DILocation(line: 149, column: 19, scope: !50)
// CHECK:STDOUT: !53 = !{!51}
// CHECK:STDOUT: !54 = distinct !DISubprogram(name: "Op", linkageName: "_COp.721e4a4bd7c90b78:core.SubobjectDestroy.Core", scope: null, file: !45, line: 149, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !57)
// CHECK:STDOUT: !55 = !DILocalVariable(arg: 1, scope: !54, type: !7)
// CHECK:STDOUT: !56 = !DILocation(line: 149, column: 19, scope: !54)
// CHECK:STDOUT: !57 = !{!55}
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6c7a14798e321bcf:core.SubobjectDestroy.Core", scope: null, file: !45, line: 149, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !61)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 1, scope: !58, type: !7)
// CHECK:STDOUT: !60 = !DILocation(line: 149, column: 19, scope: !58)
// CHECK:STDOUT: !61 = !{!59}
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "Op", linkageName: "_COp.3ee36a442fad5840:core.SubobjectDestroy.Core", scope: null, file: !4, line: 15, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !65)
// CHECK:STDOUT: !63 = !DILocalVariable(arg: 1, scope: !62, type: !7)
// CHECK:STDOUT: !64 = !DILocation(line: 15, column: 3, scope: !62)
// CHECK:STDOUT: !65 = !{!63}
// CHECK:STDOUT: !66 = distinct !DISubprogram(name: "HoldPointer", linkageName: "_CHoldPointer.Main", scope: null, file: !4, line: 18, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !74)
// CHECK:STDOUT: !67 = !DILocalVariable(arg: 1, scope: !66, type: !7)
// CHECK:STDOUT: !69 = !DILocation(line: 19, column: 3, scope: !66)
// CHECK:STDOUT: !71 = !DILocation(line: 19, column: 39, scope: !66)
// CHECK:STDOUT: !73 = !DILocation(line: 18, column: 1, scope: !66)
// CHECK:STDOUT: !74 = !{!67}
// CHECK:STDOUT: !78 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.Optional.Core.da069c99b44fadbc", scope: null, file: !45, line: 34, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !85)
// CHECK:STDOUT: !79 = !DILocalVariable(arg: 1, scope: !78, type: !7)
// CHECK:STDOUT: !83 = !DILocation(line: 35, column: 12, scope: !78)
// CHECK:STDOUT: !84 = !DILocation(line: 35, column: 5, scope: !78)
// CHECK:STDOUT: !85 = !{!79}
// CHECK:STDOUT: !86 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !87 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7edc44af4ba6b318", scope: null, file: !86, line: 36, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !93)
// CHECK:STDOUT: !88 = !DILocalVariable(arg: 1, scope: !87, type: !7)
// CHECK:STDOUT: !91 = !DILocation(line: 38, column: 5, scope: !87)
// CHECK:STDOUT: !92 = !DILocation(line: 36, column: 1, scope: !87)
// CHECK:STDOUT: !93 = !{!88}
// CHECK:STDOUT: !94 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !86, line: 36, type: !39, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !100)
// CHECK:STDOUT: !95 = !DILocalVariable(arg: 1, scope: !94, type: !6)
// CHECK:STDOUT: !99 = !DILocation(line: 36, column: 1, scope: !94)
// CHECK:STDOUT: !100 = !{!95}
// CHECK:STDOUT: !101 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.41cfe8e1b6dd0490", scope: null, file: !86, line: 36, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !107)
// CHECK:STDOUT: !102 = !DILocalVariable(arg: 1, scope: !101, type: !7)
// CHECK:STDOUT: !105 = !DILocation(line: 38, column: 5, scope: !101)
// CHECK:STDOUT: !106 = !DILocation(line: 36, column: 1, scope: !101)
// CHECK:STDOUT: !107 = !{!102}
// CHECK:STDOUT: !108 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.29e6aa423646b61a", scope: null, file: !86, line: 36, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !114)
// CHECK:STDOUT: !109 = !DILocalVariable(arg: 1, scope: !108, type: !7)
// CHECK:STDOUT: !113 = !DILocation(line: 36, column: 1, scope: !108)
// CHECK:STDOUT: !114 = !{!109}
// CHECK:STDOUT: !115 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.c7ab0266b70d213a", scope: null, file: !86, line: 36, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !121)
// CHECK:STDOUT: !116 = !DILocalVariable(arg: 1, scope: !115, type: !7)
// CHECK:STDOUT: !119 = !DILocation(line: 38, column: 5, scope: !115)
// CHECK:STDOUT: !120 = !DILocation(line: 36, column: 1, scope: !115)
// CHECK:STDOUT: !121 = !{!116}
// CHECK:STDOUT: !122 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.08c2a5c98bd7ffbb", scope: null, file: !86, line: 36, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !128)
// CHECK:STDOUT: !123 = !DILocalVariable(arg: 1, scope: !122, type: !7)
// CHECK:STDOUT: !125 = !DILocation(line: 37, column: 5, scope: !122)
// CHECK:STDOUT: !126 = !DILocation(line: 38, column: 5, scope: !122)
// CHECK:STDOUT: !127 = !DILocation(line: 36, column: 1, scope: !122)
// CHECK:STDOUT: !128 = !{!123}
// CHECK:STDOUT: !129 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.Optional.Core.2313f7f09b1ddaea", scope: null, file: !45, line: 34, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !136)
// CHECK:STDOUT: !130 = !DILocalVariable(arg: 1, scope: !129, type: !7)
// CHECK:STDOUT: !134 = !DILocation(line: 35, column: 12, scope: !129)
// CHECK:STDOUT: !135 = !DILocation(line: 35, column: 5, scope: !129)
// CHECK:STDOUT: !136 = !{!130}
// CHECK:STDOUT: !137 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.632d99dc34484dc8", scope: null, file: !86, line: 36, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !143)
// CHECK:STDOUT: !138 = !DILocalVariable(arg: 1, scope: !137, type: !7)
// CHECK:STDOUT: !142 = !DILocation(line: 36, column: 1, scope: !137)
// CHECK:STDOUT: !143 = !{!138}
// CHECK:STDOUT: !144 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.c1cc3e41344c17ec:OptionalStorage.Core.93fda97c426e5bf6", scope: null, file: !45, line: 156, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !157)
// CHECK:STDOUT: !145 = !DILocalVariable(arg: 1, scope: !144, type: !7)
// CHECK:STDOUT: !153 = !DILocation(line: 162, column: 5, scope: !144)
// CHECK:STDOUT: !154 = !DILocation(line: 162, column: 28, scope: !144)
// CHECK:STDOUT: !155 = !DILocation(line: 163, column: 5, scope: !144)
// CHECK:STDOUT: !156 = !DILocation(line: 164, column: 5, scope: !144)
// CHECK:STDOUT: !157 = !{!145}
// CHECK:STDOUT: !158 = distinct !DISubprogram(name: "Op", linkageName: "_COp.DefaultOptionalStorage.b30481ddd22ae53e.Core:DestroyImpl.Core.93fda97c426e5bf6", scope: null, file: !45, line: 355, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !168)
// CHECK:STDOUT: !159 = !DILocalVariable(arg: 1, scope: !158, type: !7)
// CHECK:STDOUT: !161 = !DILocation(line: 356, column: 9, scope: !158)
// CHECK:STDOUT: !162 = !DILocation(line: 356, column: 8, scope: !158)
// CHECK:STDOUT: !163 = !DILocation(line: 357, column: 25, scope: !158)
// CHECK:STDOUT: !165 = !DILocation(line: 357, column: 7, scope: !158)
// CHECK:STDOUT: !166 = !DILocation(line: 356, column: 5, scope: !158)
// CHECK:STDOUT: !167 = !DILocation(line: 355, column: 3, scope: !158)
// CHECK:STDOUT: !168 = !{!159}
// CHECK:STDOUT: !169 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.e8f8f92d3d08d149:OptionalStorage.Core.55456748a8a2eb70", scope: null, file: !45, line: 191, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !181)
// CHECK:STDOUT: !170 = !DILocalVariable(arg: 1, scope: !169, type: !7)
// CHECK:STDOUT: !174 = !DILocation(line: 192, column: 14, scope: !169)
// CHECK:STDOUT: !176 = !DILocation(line: 192, column: 18, scope: !169)
// CHECK:STDOUT: !178 = !DILocation(line: 194, column: 5, scope: !169)
// CHECK:STDOUT: !180 = !DILocation(line: 195, column: 5, scope: !169)
// CHECK:STDOUT: !181 = !{!170}
// CHECK:STDOUT: !182 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.fc6a2ea5d77a4929", scope: null, file: !86, line: 36, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !188)
// CHECK:STDOUT: !183 = !DILocalVariable(arg: 1, scope: !182, type: !7)
// CHECK:STDOUT: !185 = !DILocation(line: 37, column: 5, scope: !182)
// CHECK:STDOUT: !186 = !DILocation(line: 38, column: 5, scope: !182)
// CHECK:STDOUT: !187 = !DILocation(line: 36, column: 1, scope: !182)
// CHECK:STDOUT: !188 = !{!183}
// CHECK:STDOUT: !189 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.93b6bdd35887fe1e", scope: null, file: !86, line: 36, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !195)
// CHECK:STDOUT: !190 = !DILocalVariable(arg: 1, scope: !189, type: !7)
// CHECK:STDOUT: !194 = !DILocation(line: 36, column: 1, scope: !189)
// CHECK:STDOUT: !195 = !{!190}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'get.carbon'
// CHECK:STDOUT: source_filename = "get.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT: @const.anon = internal constant { ptr, i64 } { ptr @0, i64 57 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.b3126fe3b97d1b85:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !200 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !202
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6f1424a1f3fc4182:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !204 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.has_value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %self, i32 0, i32 1, !dbg !206
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8242e48f93ef210e(ptr %.1.has_value), !dbg !206
// CHECK:STDOUT:   %.4.value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %self, i32 0, i32 0, !dbg !206
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.38552a897eb918eb(ptr %.4.value), !dbg !206
// CHECK:STDOUT:   ret void, !dbg !206
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.af28a2b9e8fe42a8:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !208 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.has_value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %self, i32 0, i32 1, !dbg !210
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8242e48f93ef210e(ptr %.1.has_value), !dbg !210
// CHECK:STDOUT:   %.4.value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %self, i32 0, i32 0, !dbg !210
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.38552a897eb918eb(ptr %.4.value), !dbg !210
// CHECK:STDOUT:   ret void, !dbg !210
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGetI32.Main(ptr %o) #0 !dbg !212 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Optional.Get.call = call i32 @_CGet.Optional.Core.787b67b8b3ba12b7(ptr %o), !dbg !217
// CHECK:STDOUT:   ret i32 %Optional.Get.call, !dbg !218
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.2e445f02576a93a4:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !220 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.has_value = getelementptr inbounds nuw { i1, i1 }, ptr %self, i32 0, i32 1, !dbg !222
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8242e48f93ef210e(ptr %.1.has_value), !dbg !222
// CHECK:STDOUT:   %.4.value = getelementptr inbounds nuw { i1, i1 }, ptr %self, i32 0, i32 0, !dbg !222
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.354c56d7bde141e3(ptr %.4.value), !dbg !222
// CHECK:STDOUT:   ret void, !dbg !222
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e4641878d8c4bb37:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !224 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.has_value = getelementptr inbounds nuw { i1, i1 }, ptr %self, i32 0, i32 1, !dbg !226
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8242e48f93ef210e(ptr %.1.has_value), !dbg !226
// CHECK:STDOUT:   %.4.value = getelementptr inbounds nuw { i1, i1 }, ptr %self, i32 0, i32 0, !dbg !226
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.354c56d7bde141e3(ptr %.4.value), !dbg !226
// CHECK:STDOUT:   ret void, !dbg !226
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CGetBool.Main(ptr %o) #0 !dbg !228 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Optional.Get.call = call i1 @_CGet.Optional.Core.3ac122bb8fe09c7c(ptr %o), !dbg !233
// CHECK:STDOUT:   ret i1 %Optional.Get.call, !dbg !234
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.8242e48f93ef210e(ptr %t) #0 !dbg !236 {
// CHECK:STDOUT:   ret void, !dbg !241
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.38552a897eb918eb(ptr %t) #0 !dbg !243 {
// CHECK:STDOUT:   ret void, !dbg !248
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Optional.Core.787b67b8b3ba12b7(ptr %self) #0 !dbg !250 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.787b67b8b3ba12b7(ptr %self), !dbg !255
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !256
// CHECK:STDOUT:   br i1 %2, label %3, label %5, !dbg !257
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !258
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !258
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !258
// CHECK:STDOUT:   %4 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !258
// CHECK:STDOUT:   call void @abort(), !dbg !258
// CHECK:STDOUT:   br label %5, !dbg !259
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %3, %0
// CHECK:STDOUT:   %6 = call i32 @"_CGet.c1cc3e41344c17ec:OptionalStorage.Core.de74407914bccca6"(ptr %self), !dbg !261
// CHECK:STDOUT:   ret i32 %6, !dbg !262
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.354c56d7bde141e3(ptr %t) #0 !dbg !264 {
// CHECK:STDOUT:   ret void, !dbg !269
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CGet.Optional.Core.3ac122bb8fe09c7c(ptr %self) #0 !dbg !271 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.3ac122bb8fe09c7c(ptr %self), !dbg !276
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !277
// CHECK:STDOUT:   br i1 %2, label %3, label %5, !dbg !278
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !279
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !279
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !279
// CHECK:STDOUT:   %4 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !279
// CHECK:STDOUT:   call void @abort(), !dbg !279
// CHECK:STDOUT:   br label %5, !dbg !280
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %3, %0
// CHECK:STDOUT:   %6 = call i1 @"_CGet.c1cc3e41344c17ec:OptionalStorage.Core.43b8e618dbe4f99a"(ptr %self), !dbg !282
// CHECK:STDOUT:   ret i1 %6, !dbg !283
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CHasValue.Optional.Core.787b67b8b3ba12b7(ptr %self) #0 !dbg !285 {
// CHECK:STDOUT:   %1 = call i1 @"_CHas.c1cc3e41344c17ec:OptionalStorage.Core.de74407914bccca6"(ptr %self), !dbg !291
// CHECK:STDOUT:   ret i1 %1, !dbg !292
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noreturn
// CHECK:STDOUT: declare void @abort() #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CGet.c1cc3e41344c17ec:OptionalStorage.Core.de74407914bccca6"(ptr %value) #0 !dbg !294 {
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw <{ i32, i1 }>, ptr %value, i32 0, i32 0, !dbg !299
// CHECK:STDOUT:   %1 = load i32, ptr %value1, align 4, !dbg !299
// CHECK:STDOUT:   ret i32 %1, !dbg !300
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CHasValue.Optional.Core.3ac122bb8fe09c7c(ptr %self) #0 !dbg !302 {
// CHECK:STDOUT:   %1 = call i1 @"_CHas.c1cc3e41344c17ec:OptionalStorage.Core.43b8e618dbe4f99a"(ptr %self), !dbg !308
// CHECK:STDOUT:   ret i1 %1, !dbg !309
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CGet.c1cc3e41344c17ec:OptionalStorage.Core.43b8e618dbe4f99a"(ptr %value) #0 !dbg !311 {
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw { i1, i1 }, ptr %value, i32 0, i32 0, !dbg !316
// CHECK:STDOUT:   %1 = load i8, ptr %value1, align 1, !dbg !316
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !316
// CHECK:STDOUT:   ret i1 %2, !dbg !317
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CHas.c1cc3e41344c17ec:OptionalStorage.Core.de74407914bccca6"(ptr %value) #0 !dbg !319 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %value, i32 0, i32 1, !dbg !324
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !324
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !324
// CHECK:STDOUT:   ret i1 %2, !dbg !325
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CHas.c1cc3e41344c17ec:OptionalStorage.Core.43b8e618dbe4f99a"(ptr %value) #0 !dbg !327 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw { i1, i1 }, ptr %value, i32 0, i32 1, !dbg !332
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !332
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !332
// CHECK:STDOUT:   ret i1 %2, !dbg !333
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.8242e48f93ef210e, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.38552a897eb918eb, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.354c56d7bde141e3, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @write, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @abort, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { noreturn }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!197}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{null, !7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !38 = !{null, !6}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !45 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !86 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !196 = !DIFile(filename: "get.carbon", directory: "")
// CHECK:STDOUT: !197 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !196, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !198 = !{!6, !7}
// CHECK:STDOUT: !199 = !DISubroutineType(types: !198)
// CHECK:STDOUT: !200 = distinct !DISubprogram(name: "Op", linkageName: "_COp.b3126fe3b97d1b85:core.SubobjectDestroy.Core", scope: null, file: !45, line: 149, type: !11, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !203)
// CHECK:STDOUT: !201 = !DILocalVariable(arg: 1, scope: !200, type: !7)
// CHECK:STDOUT: !202 = !DILocation(line: 149, column: 19, scope: !200)
// CHECK:STDOUT: !203 = !{!201}
// CHECK:STDOUT: !204 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6f1424a1f3fc4182:core.SubobjectDestroy.Core", scope: null, file: !45, line: 149, type: !11, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !207)
// CHECK:STDOUT: !205 = !DILocalVariable(arg: 1, scope: !204, type: !7)
// CHECK:STDOUT: !206 = !DILocation(line: 149, column: 19, scope: !204)
// CHECK:STDOUT: !207 = !{!205}
// CHECK:STDOUT: !208 = distinct !DISubprogram(name: "Op", linkageName: "_COp.af28a2b9e8fe42a8:core.SubobjectDestroy.Core", scope: null, file: !45, line: 149, type: !11, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !211)
// CHECK:STDOUT: !209 = !DILocalVariable(arg: 1, scope: !208, type: !7)
// CHECK:STDOUT: !210 = !DILocation(line: 149, column: 19, scope: !208)
// CHECK:STDOUT: !211 = !{!209}
// CHECK:STDOUT: !212 = distinct !DISubprogram(name: "GetI32", linkageName: "_CGetI32.Main", scope: null, file: !196, line: 4, type: !199, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !219)
// CHECK:STDOUT: !213 = !DILocalVariable(arg: 1, scope: !212, type: !7)
// CHECK:STDOUT: !217 = !DILocation(line: 4, column: 50, scope: !212)
// CHECK:STDOUT: !218 = !DILocation(line: 4, column: 43, scope: !212)
// CHECK:STDOUT: !219 = !{!213}
// CHECK:STDOUT: !220 = distinct !DISubprogram(name: "Op", linkageName: "_COp.2e445f02576a93a4:core.SubobjectDestroy.Core", scope: null, file: !45, line: 149, type: !11, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !223)
// CHECK:STDOUT: !221 = !DILocalVariable(arg: 1, scope: !220, type: !7)
// CHECK:STDOUT: !222 = !DILocation(line: 149, column: 19, scope: !220)
// CHECK:STDOUT: !223 = !{!221}
// CHECK:STDOUT: !224 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e4641878d8c4bb37:core.SubobjectDestroy.Core", scope: null, file: !45, line: 149, type: !11, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !227)
// CHECK:STDOUT: !225 = !DILocalVariable(arg: 1, scope: !224, type: !7)
// CHECK:STDOUT: !226 = !DILocation(line: 149, column: 19, scope: !224)
// CHECK:STDOUT: !227 = !{!225}
// CHECK:STDOUT: !228 = distinct !DISubprogram(name: "GetBool", linkageName: "_CGetBool.Main", scope: null, file: !196, line: 6, type: !9, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !235)
// CHECK:STDOUT: !229 = !DILocalVariable(arg: 1, scope: !228, type: !7)
// CHECK:STDOUT: !233 = !DILocation(line: 6, column: 53, scope: !228)
// CHECK:STDOUT: !234 = !DILocation(line: 6, column: 46, scope: !228)
// CHECK:STDOUT: !235 = !{!229}
// CHECK:STDOUT: !236 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.8242e48f93ef210e", scope: null, file: !86, line: 36, type: !11, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !242)
// CHECK:STDOUT: !237 = !DILocalVariable(arg: 1, scope: !236, type: !7)
// CHECK:STDOUT: !241 = !DILocation(line: 36, column: 1, scope: !236)
// CHECK:STDOUT: !242 = !{!237}
// CHECK:STDOUT: !243 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.38552a897eb918eb", scope: null, file: !86, line: 36, type: !39, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !249)
// CHECK:STDOUT: !244 = !DILocalVariable(arg: 1, scope: !243, type: !6)
// CHECK:STDOUT: !248 = !DILocation(line: 36, column: 1, scope: !243)
// CHECK:STDOUT: !249 = !{!244}
// CHECK:STDOUT: !250 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Optional.Core.787b67b8b3ba12b7", scope: null, file: !45, line: 40, type: !199, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !263)
// CHECK:STDOUT: !251 = !DILocalVariable(arg: 1, scope: !250, type: !7)
// CHECK:STDOUT: !255 = !DILocation(line: 374, column: 11, scope: !250)
// CHECK:STDOUT: !256 = !DILocation(line: 374, column: 7, scope: !250)
// CHECK:STDOUT: !257 = !DILocation(line: 374, column: 6, scope: !250)
// CHECK:STDOUT: !258 = !DILocation(line: 375, column: 5, scope: !250)
// CHECK:STDOUT: !259 = !DILocation(line: 374, column: 3, scope: !250)
// CHECK:STDOUT: !261 = !DILocation(line: 377, column: 10, scope: !250)
// CHECK:STDOUT: !262 = !DILocation(line: 377, column: 3, scope: !250)
// CHECK:STDOUT: !263 = !{!251}
// CHECK:STDOUT: !264 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.354c56d7bde141e3", scope: null, file: !86, line: 36, type: !11, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !270)
// CHECK:STDOUT: !265 = !DILocalVariable(arg: 1, scope: !264, type: !7)
// CHECK:STDOUT: !269 = !DILocation(line: 36, column: 1, scope: !264)
// CHECK:STDOUT: !270 = !{!265}
// CHECK:STDOUT: !271 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Optional.Core.3ac122bb8fe09c7c", scope: null, file: !45, line: 40, type: !9, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !284)
// CHECK:STDOUT: !272 = !DILocalVariable(arg: 1, scope: !271, type: !7)
// CHECK:STDOUT: !276 = !DILocation(line: 374, column: 11, scope: !271)
// CHECK:STDOUT: !277 = !DILocation(line: 374, column: 7, scope: !271)
// CHECK:STDOUT: !278 = !DILocation(line: 374, column: 6, scope: !271)
// CHECK:STDOUT: !279 = !DILocation(line: 375, column: 5, scope: !271)
// CHECK:STDOUT: !280 = !DILocation(line: 374, column: 3, scope: !271)
// CHECK:STDOUT: !282 = !DILocation(line: 377, column: 10, scope: !271)
// CHECK:STDOUT: !283 = !DILocation(line: 377, column: 3, scope: !271)
// CHECK:STDOUT: !284 = !{!272}
// CHECK:STDOUT: !285 = distinct !DISubprogram(name: "HasValue", linkageName: "_CHasValue.Optional.Core.787b67b8b3ba12b7", scope: null, file: !45, line: 37, type: !9, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !293)
// CHECK:STDOUT: !286 = !DILocalVariable(arg: 1, scope: !285, type: !7)
// CHECK:STDOUT: !291 = !DILocation(line: 38, column: 12, scope: !285)
// CHECK:STDOUT: !292 = !DILocation(line: 38, column: 5, scope: !285)
// CHECK:STDOUT: !293 = !{!286}
// CHECK:STDOUT: !294 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.c1cc3e41344c17ec:OptionalStorage.Core.de74407914bccca6", scope: null, file: !45, line: 169, type: !199, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !301)
// CHECK:STDOUT: !295 = !DILocalVariable(arg: 1, scope: !294, type: !7)
// CHECK:STDOUT: !299 = !DILocation(line: 170, column: 12, scope: !294)
// CHECK:STDOUT: !300 = !DILocation(line: 170, column: 5, scope: !294)
// CHECK:STDOUT: !301 = !{!295}
// CHECK:STDOUT: !302 = distinct !DISubprogram(name: "HasValue", linkageName: "_CHasValue.Optional.Core.3ac122bb8fe09c7c", scope: null, file: !45, line: 37, type: !9, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !310)
// CHECK:STDOUT: !303 = !DILocalVariable(arg: 1, scope: !302, type: !7)
// CHECK:STDOUT: !308 = !DILocation(line: 38, column: 12, scope: !302)
// CHECK:STDOUT: !309 = !DILocation(line: 38, column: 5, scope: !302)
// CHECK:STDOUT: !310 = !{!303}
// CHECK:STDOUT: !311 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.c1cc3e41344c17ec:OptionalStorage.Core.43b8e618dbe4f99a", scope: null, file: !45, line: 169, type: !9, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !318)
// CHECK:STDOUT: !312 = !DILocalVariable(arg: 1, scope: !311, type: !7)
// CHECK:STDOUT: !316 = !DILocation(line: 170, column: 12, scope: !311)
// CHECK:STDOUT: !317 = !DILocation(line: 170, column: 5, scope: !311)
// CHECK:STDOUT: !318 = !{!312}
// CHECK:STDOUT: !319 = distinct !DISubprogram(name: "Has", linkageName: "_CHas.c1cc3e41344c17ec:OptionalStorage.Core.de74407914bccca6", scope: null, file: !45, line: 166, type: !9, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !326)
// CHECK:STDOUT: !320 = !DILocalVariable(arg: 1, scope: !319, type: !7)
// CHECK:STDOUT: !324 = !DILocation(line: 167, column: 12, scope: !319)
// CHECK:STDOUT: !325 = !DILocation(line: 167, column: 5, scope: !319)
// CHECK:STDOUT: !326 = !{!320}
// CHECK:STDOUT: !327 = distinct !DISubprogram(name: "Has", linkageName: "_CHas.c1cc3e41344c17ec:OptionalStorage.Core.43b8e618dbe4f99a", scope: null, file: !45, line: 166, type: !9, spFlags: DISPFlagDefinition, unit: !197, retainedNodes: !334)
// CHECK:STDOUT: !328 = !DILocalVariable(arg: 1, scope: !327, type: !7)
// CHECK:STDOUT: !332 = !DILocation(line: 167, column: 12, scope: !327)
// CHECK:STDOUT: !333 = !DILocation(line: 167, column: 5, scope: !327)
// CHECK:STDOUT: !334 = !{!328}
// CHECK:STDOUT:
