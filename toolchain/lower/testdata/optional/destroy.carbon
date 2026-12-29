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
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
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
// CHECK:STDOUT:   %o.var = alloca { { i32 }, i1 }, align 4, !dbg !29
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !29
// CHECK:STDOUT:   call void @_CSome.Optional.Core.398768f69be271cb(ptr %o.var, ptr %t), !dbg !31
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ca958a556446896e(ptr %o.var), !dbg !29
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
// CHECK:STDOUT: define weak_odr void @"_COp.21c8835dbc7a8338:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !44 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.has_value = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !46
// CHECK:STDOUT:   %.2.value = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !46
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a90433edb7b049a9(ptr %.2.value), !dbg !46
// CHECK:STDOUT:   ret void, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f37374912763b2ce:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0302865f53988255(ptr %self), !dbg !50
// CHECK:STDOUT:   ret void, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CHoldPointer.Main(ptr %p) #0 !dbg !52 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca ptr, align 8, !dbg !55
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !55
// CHECK:STDOUT:   %Optional.Some.call = call ptr @_CSome.Optional.Core.c76827adb901ec56(ptr %p), !dbg !57
// CHECK:STDOUT:   store ptr %Optional.Some.call, ptr %o.var, align 8, !dbg !55
// CHECK:STDOUT:   ret void, !dbg !59
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSome.Optional.Core.398768f69be271cb(ptr sret({ { i32 }, i1 }) %return, ptr %value) #0 !dbg !64 {
// CHECK:STDOUT:   call void @"_CSome.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.2c4fc732292cfcac"(ptr %return, ptr %value), !dbg !69
// CHECK:STDOUT:   ret void, !dbg !70
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ca958a556446896e(ptr %t) #0 !dbg !73 {
// CHECK:STDOUT:   call void @"_COp.f37374912763b2ce:core.SubobjectDestroy.Core"(ptr %t), !dbg !77
// CHECK:STDOUT:   ret void, !dbg !78
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.a90433edb7b049a9(ptr %t) #0 !dbg !80 {
// CHECK:STDOUT:   call void @"_COp.401c6199d7185f48:core.SubobjectDestroy.Core"(ptr %t), !dbg !84
// CHECK:STDOUT:   ret void, !dbg !85
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.0302865f53988255(ptr %t) #0 !dbg !87 {
// CHECK:STDOUT:   call void @"_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.2c4fc732292cfcac"(ptr %t), !dbg !90
// CHECK:STDOUT:   call void @"_COp.21c8835dbc7a8338:core.SubobjectDestroy.Core"(ptr %t), !dbg !91
// CHECK:STDOUT:   ret void, !dbg !92
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @_CSome.Optional.Core.c76827adb901ec56(ptr %value) #0 !dbg !94 {
// CHECK:STDOUT:   %1 = call ptr @"_CSome.4f0b5cc38af595d2:OptionalStorage.c656064457a306c5.Core.55456748a8a2eb70"(ptr %value), !dbg !99
// CHECK:STDOUT:   ret ptr %1, !dbg !100
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CSome.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.2c4fc732292cfcac"(ptr sret({ { i32 }, i1 }) %return, ptr %self) #0 !dbg !102 {
// CHECK:STDOUT:   %assign.temp = alloca { i32 }, align 4, !dbg !111
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !111
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %assign.temp), !dbg !111
// CHECK:STDOUT:   call void @"_COp.Tracked.Main:Copy.Core"(ptr %assign.temp, ptr %self), !dbg !112
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %value, ptr align 4 %assign.temp, i64 4, i1 false), !dbg !111
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !113
// CHECK:STDOUT:   store i8 1, ptr %has_value, align 1, !dbg !113
// CHECK:STDOUT:   ret void, !dbg !114
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.2c4fc732292cfcac"(ptr %self) #0 !dbg !116 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !119
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !119
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !119
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !120
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !121
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ab54497ea8093826(ptr %value), !dbg !123
// CHECK:STDOUT:   br label %4, !dbg !124
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %3, %0
// CHECK:STDOUT:   ret void, !dbg !125
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_CSome.4f0b5cc38af595d2:OptionalStorage.c656064457a306c5.Core.55456748a8a2eb70"(ptr %self) #0 !dbg !127 {
// CHECK:STDOUT:   %1 = alloca ptr, align 8, !dbg !132
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !132
// CHECK:STDOUT:   store ptr poison, ptr %1, align 8, !dbg !132
// CHECK:STDOUT:   store ptr %self, ptr %1, align 8, !dbg !136
// CHECK:STDOUT:   %2 = load ptr, ptr %1, align 8, !dbg !134
// CHECK:STDOUT:   ret ptr %2, !dbg !138
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ab54497ea8093826(ptr %t) #0 !dbg !140 {
// CHECK:STDOUT:   call void @"_COp.Tracked.Main:DestroyImpl.Core"(ptr %t), !dbg !143
// CHECK:STDOUT:   ret void, !dbg !145
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 3, 2 }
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
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "Op", linkageName: "_COp.21c8835dbc7a8338:core.SubobjectDestroy.Core", scope: null, file: !35, line: 147, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !47)
// CHECK:STDOUT: !45 = !DILocalVariable(arg: 1, scope: !44, type: !7)
// CHECK:STDOUT: !46 = !DILocation(line: 147, column: 19, scope: !44)
// CHECK:STDOUT: !47 = !{!45}
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f37374912763b2ce:core.SubobjectDestroy.Core", scope: null, file: !4, line: 15, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !51)
// CHECK:STDOUT: !49 = !DILocalVariable(arg: 1, scope: !48, type: !7)
// CHECK:STDOUT: !50 = !DILocation(line: 15, column: 3, scope: !48)
// CHECK:STDOUT: !51 = !{!49}
// CHECK:STDOUT: !52 = distinct !DISubprogram(name: "HoldPointer", linkageName: "_CHoldPointer.Main", scope: null, file: !4, line: 18, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !60)
// CHECK:STDOUT: !53 = !DILocalVariable(arg: 1, scope: !52, type: !7)
// CHECK:STDOUT: !55 = !DILocation(line: 19, column: 3, scope: !52)
// CHECK:STDOUT: !57 = !DILocation(line: 19, column: 39, scope: !52)
// CHECK:STDOUT: !59 = !DILocation(line: 18, column: 1, scope: !52)
// CHECK:STDOUT: !60 = !{!53}
// CHECK:STDOUT: !64 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.Optional.Core.398768f69be271cb", scope: null, file: !35, line: 34, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !71)
// CHECK:STDOUT: !65 = !DILocalVariable(arg: 1, scope: !64, type: !7)
// CHECK:STDOUT: !69 = !DILocation(line: 35, column: 12, scope: !64)
// CHECK:STDOUT: !70 = !DILocation(line: 35, column: 5, scope: !64)
// CHECK:STDOUT: !71 = !{!65}
// CHECK:STDOUT: !72 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !73 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ca958a556446896e", scope: null, file: !72, line: 32, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !79)
// CHECK:STDOUT: !74 = !DILocalVariable(arg: 1, scope: !73, type: !7)
// CHECK:STDOUT: !77 = !DILocation(line: 34, column: 5, scope: !73)
// CHECK:STDOUT: !78 = !DILocation(line: 32, column: 1, scope: !73)
// CHECK:STDOUT: !79 = !{!74}
// CHECK:STDOUT: !80 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.a90433edb7b049a9", scope: null, file: !72, line: 32, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !86)
// CHECK:STDOUT: !81 = !DILocalVariable(arg: 1, scope: !80, type: !7)
// CHECK:STDOUT: !84 = !DILocation(line: 34, column: 5, scope: !80)
// CHECK:STDOUT: !85 = !DILocation(line: 32, column: 1, scope: !80)
// CHECK:STDOUT: !86 = !{!81}
// CHECK:STDOUT: !87 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.0302865f53988255", scope: null, file: !72, line: 32, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !93)
// CHECK:STDOUT: !88 = !DILocalVariable(arg: 1, scope: !87, type: !7)
// CHECK:STDOUT: !90 = !DILocation(line: 33, column: 5, scope: !87)
// CHECK:STDOUT: !91 = !DILocation(line: 34, column: 5, scope: !87)
// CHECK:STDOUT: !92 = !DILocation(line: 32, column: 1, scope: !87)
// CHECK:STDOUT: !93 = !{!88}
// CHECK:STDOUT: !94 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.Optional.Core.c76827adb901ec56", scope: null, file: !35, line: 34, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !101)
// CHECK:STDOUT: !95 = !DILocalVariable(arg: 1, scope: !94, type: !7)
// CHECK:STDOUT: !99 = !DILocation(line: 35, column: 12, scope: !94)
// CHECK:STDOUT: !100 = !DILocation(line: 35, column: 5, scope: !94)
// CHECK:STDOUT: !101 = !{!95}
// CHECK:STDOUT: !102 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.2c4fc732292cfcac", scope: null, file: !35, line: 154, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !115)
// CHECK:STDOUT: !103 = !DILocalVariable(arg: 1, scope: !102, type: !7)
// CHECK:STDOUT: !111 = !DILocation(line: 160, column: 5, scope: !102)
// CHECK:STDOUT: !112 = !DILocation(line: 160, column: 28, scope: !102)
// CHECK:STDOUT: !113 = !DILocation(line: 161, column: 5, scope: !102)
// CHECK:STDOUT: !114 = !DILocation(line: 162, column: 5, scope: !102)
// CHECK:STDOUT: !115 = !{!103}
// CHECK:STDOUT: !116 = distinct !DISubprogram(name: "Op", linkageName: "_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.2c4fc732292cfcac", scope: null, file: !35, line: 352, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !126)
// CHECK:STDOUT: !117 = !DILocalVariable(arg: 1, scope: !116, type: !7)
// CHECK:STDOUT: !119 = !DILocation(line: 353, column: 9, scope: !116)
// CHECK:STDOUT: !120 = !DILocation(line: 353, column: 8, scope: !116)
// CHECK:STDOUT: !121 = !DILocation(line: 354, column: 25, scope: !116)
// CHECK:STDOUT: !123 = !DILocation(line: 354, column: 7, scope: !116)
// CHECK:STDOUT: !124 = !DILocation(line: 353, column: 5, scope: !116)
// CHECK:STDOUT: !125 = !DILocation(line: 352, column: 3, scope: !116)
// CHECK:STDOUT: !126 = !{!117}
// CHECK:STDOUT: !127 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.4f0b5cc38af595d2:OptionalStorage.c656064457a306c5.Core.55456748a8a2eb70", scope: null, file: !35, line: 189, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !139)
// CHECK:STDOUT: !128 = !DILocalVariable(arg: 1, scope: !127, type: !7)
// CHECK:STDOUT: !132 = !DILocation(line: 190, column: 14, scope: !127)
// CHECK:STDOUT: !134 = !DILocation(line: 190, column: 18, scope: !127)
// CHECK:STDOUT: !136 = !DILocation(line: 192, column: 5, scope: !127)
// CHECK:STDOUT: !138 = !DILocation(line: 193, column: 5, scope: !127)
// CHECK:STDOUT: !139 = !{!128}
// CHECK:STDOUT: !140 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ab54497ea8093826", scope: null, file: !72, line: 32, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !146)
// CHECK:STDOUT: !141 = !DILocalVariable(arg: 1, scope: !140, type: !7)
// CHECK:STDOUT: !143 = !DILocation(line: 33, column: 5, scope: !140)
// CHECK:STDOUT: !145 = !DILocation(line: 32, column: 1, scope: !140)
// CHECK:STDOUT: !146 = !{!141}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'get.carbon'
// CHECK:STDOUT: source_filename = "get.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT: @const.anon = internal constant { ptr, i64 } { ptr @0, i64 57 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGetI32.Main(ptr %o) #0 !dbg !151 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Optional.Get.call = call i32 @_CGet.Optional.Core.411349b5e666600c(ptr %o), !dbg !156
// CHECK:STDOUT:   ret i32 %Optional.Get.call, !dbg !157
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CGetBool.Main(ptr %o) #0 !dbg !159 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Optional.Get.call = call i1 @_CGet.Optional.Core.63ef7db67d67fb02(ptr %o), !dbg !164
// CHECK:STDOUT:   ret i1 %Optional.Get.call, !dbg !165
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Optional.Core.411349b5e666600c(ptr %self) #0 !dbg !167 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.411349b5e666600c(ptr %self), !dbg !172
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !173
// CHECK:STDOUT:   br i1 %2, label %3, label %5, !dbg !174
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !175
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !175
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !175
// CHECK:STDOUT:   %4 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !175
// CHECK:STDOUT:   call void @abort(), !dbg !175
// CHECK:STDOUT:   br label %5, !dbg !176
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %3, %0
// CHECK:STDOUT:   %6 = call i32 @"_CGet.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e"(ptr %self), !dbg !178
// CHECK:STDOUT:   ret i32 %6, !dbg !179
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CGet.Optional.Core.63ef7db67d67fb02(ptr %self) #0 !dbg !181 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.63ef7db67d67fb02(ptr %self), !dbg !186
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !187
// CHECK:STDOUT:   br i1 %2, label %3, label %5, !dbg !188
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !189
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !189
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !189
// CHECK:STDOUT:   %4 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !189
// CHECK:STDOUT:   call void @abort(), !dbg !189
// CHECK:STDOUT:   br label %5, !dbg !190
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %3, %0
// CHECK:STDOUT:   %6 = call i1 @"_CGet.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.1dcd7822d123e0d3"(ptr %self), !dbg !192
// CHECK:STDOUT:   ret i1 %6, !dbg !193
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CHasValue.Optional.Core.411349b5e666600c(ptr %self) #0 !dbg !195 {
// CHECK:STDOUT:   %1 = call i1 @"_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e"(ptr %self), !dbg !201
// CHECK:STDOUT:   ret i1 %1, !dbg !202
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noreturn
// CHECK:STDOUT: declare void @abort() #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CGet.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e"(ptr %value) #0 !dbg !204 {
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw i8, ptr %value, i64 0, !dbg !209
// CHECK:STDOUT:   %1 = load i32, ptr %value1, align 4, !dbg !209
// CHECK:STDOUT:   ret i32 %1, !dbg !210
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CHasValue.Optional.Core.63ef7db67d67fb02(ptr %self) #0 !dbg !212 {
// CHECK:STDOUT:   %1 = call i1 @"_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.1dcd7822d123e0d3"(ptr %self), !dbg !218
// CHECK:STDOUT:   ret i1 %1, !dbg !219
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CGet.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.1dcd7822d123e0d3"(ptr %value) #0 !dbg !221 {
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw i8, ptr %value, i64 0, !dbg !226
// CHECK:STDOUT:   %1 = load i8, ptr %value1, align 1, !dbg !226
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !226
// CHECK:STDOUT:   ret i1 %2, !dbg !227
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e"(ptr %value) #0 !dbg !229 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %value, i64 4, !dbg !234
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !234
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !234
// CHECK:STDOUT:   ret i1 %2, !dbg !235
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.1dcd7822d123e0d3"(ptr %value) #0 !dbg !237 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %value, i64 1, !dbg !242
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !242
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !242
// CHECK:STDOUT:   ret i1 %2, !dbg !243
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @write, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @abort, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { noreturn }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!148}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !35 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !147 = !DIFile(filename: "get.carbon", directory: "")
// CHECK:STDOUT: !148 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !147, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !149 = !{!6, !7}
// CHECK:STDOUT: !150 = !DISubroutineType(types: !149)
// CHECK:STDOUT: !151 = distinct !DISubprogram(name: "GetI32", linkageName: "_CGetI32.Main", scope: null, file: !147, line: 4, type: !150, spFlags: DISPFlagDefinition, unit: !148, retainedNodes: !158)
// CHECK:STDOUT: !152 = !DILocalVariable(arg: 1, scope: !151, type: !7)
// CHECK:STDOUT: !156 = !DILocation(line: 4, column: 50, scope: !151)
// CHECK:STDOUT: !157 = !DILocation(line: 4, column: 43, scope: !151)
// CHECK:STDOUT: !158 = !{!152}
// CHECK:STDOUT: !159 = distinct !DISubprogram(name: "GetBool", linkageName: "_CGetBool.Main", scope: null, file: !147, line: 6, type: !9, spFlags: DISPFlagDefinition, unit: !148, retainedNodes: !166)
// CHECK:STDOUT: !160 = !DILocalVariable(arg: 1, scope: !159, type: !7)
// CHECK:STDOUT: !164 = !DILocation(line: 6, column: 53, scope: !159)
// CHECK:STDOUT: !165 = !DILocation(line: 6, column: 46, scope: !159)
// CHECK:STDOUT: !166 = !{!160}
// CHECK:STDOUT: !167 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Optional.Core.411349b5e666600c", scope: null, file: !35, line: 40, type: !150, spFlags: DISPFlagDefinition, unit: !148, retainedNodes: !180)
// CHECK:STDOUT: !168 = !DILocalVariable(arg: 1, scope: !167, type: !7)
// CHECK:STDOUT: !172 = !DILocation(line: 370, column: 11, scope: !167)
// CHECK:STDOUT: !173 = !DILocation(line: 370, column: 7, scope: !167)
// CHECK:STDOUT: !174 = !DILocation(line: 370, column: 6, scope: !167)
// CHECK:STDOUT: !175 = !DILocation(line: 371, column: 5, scope: !167)
// CHECK:STDOUT: !176 = !DILocation(line: 370, column: 3, scope: !167)
// CHECK:STDOUT: !178 = !DILocation(line: 373, column: 10, scope: !167)
// CHECK:STDOUT: !179 = !DILocation(line: 373, column: 3, scope: !167)
// CHECK:STDOUT: !180 = !{!168}
// CHECK:STDOUT: !181 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Optional.Core.63ef7db67d67fb02", scope: null, file: !35, line: 40, type: !9, spFlags: DISPFlagDefinition, unit: !148, retainedNodes: !194)
// CHECK:STDOUT: !182 = !DILocalVariable(arg: 1, scope: !181, type: !7)
// CHECK:STDOUT: !186 = !DILocation(line: 370, column: 11, scope: !181)
// CHECK:STDOUT: !187 = !DILocation(line: 370, column: 7, scope: !181)
// CHECK:STDOUT: !188 = !DILocation(line: 370, column: 6, scope: !181)
// CHECK:STDOUT: !189 = !DILocation(line: 371, column: 5, scope: !181)
// CHECK:STDOUT: !190 = !DILocation(line: 370, column: 3, scope: !181)
// CHECK:STDOUT: !192 = !DILocation(line: 373, column: 10, scope: !181)
// CHECK:STDOUT: !193 = !DILocation(line: 373, column: 3, scope: !181)
// CHECK:STDOUT: !194 = !{!182}
// CHECK:STDOUT: !195 = distinct !DISubprogram(name: "HasValue", linkageName: "_CHasValue.Optional.Core.411349b5e666600c", scope: null, file: !35, line: 37, type: !9, spFlags: DISPFlagDefinition, unit: !148, retainedNodes: !203)
// CHECK:STDOUT: !196 = !DILocalVariable(arg: 1, scope: !195, type: !7)
// CHECK:STDOUT: !201 = !DILocation(line: 38, column: 12, scope: !195)
// CHECK:STDOUT: !202 = !DILocation(line: 38, column: 5, scope: !195)
// CHECK:STDOUT: !203 = !{!196}
// CHECK:STDOUT: !204 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e", scope: null, file: !35, line: 167, type: !150, spFlags: DISPFlagDefinition, unit: !148, retainedNodes: !211)
// CHECK:STDOUT: !205 = !DILocalVariable(arg: 1, scope: !204, type: !7)
// CHECK:STDOUT: !209 = !DILocation(line: 168, column: 12, scope: !204)
// CHECK:STDOUT: !210 = !DILocation(line: 168, column: 5, scope: !204)
// CHECK:STDOUT: !211 = !{!205}
// CHECK:STDOUT: !212 = distinct !DISubprogram(name: "HasValue", linkageName: "_CHasValue.Optional.Core.63ef7db67d67fb02", scope: null, file: !35, line: 37, type: !9, spFlags: DISPFlagDefinition, unit: !148, retainedNodes: !220)
// CHECK:STDOUT: !213 = !DILocalVariable(arg: 1, scope: !212, type: !7)
// CHECK:STDOUT: !218 = !DILocation(line: 38, column: 12, scope: !212)
// CHECK:STDOUT: !219 = !DILocation(line: 38, column: 5, scope: !212)
// CHECK:STDOUT: !220 = !{!213}
// CHECK:STDOUT: !221 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.1dcd7822d123e0d3", scope: null, file: !35, line: 167, type: !9, spFlags: DISPFlagDefinition, unit: !148, retainedNodes: !228)
// CHECK:STDOUT: !222 = !DILocalVariable(arg: 1, scope: !221, type: !7)
// CHECK:STDOUT: !226 = !DILocation(line: 168, column: 12, scope: !221)
// CHECK:STDOUT: !227 = !DILocation(line: 168, column: 5, scope: !221)
// CHECK:STDOUT: !228 = !{!222}
// CHECK:STDOUT: !229 = distinct !DISubprogram(name: "Has", linkageName: "_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.3fa9c6de9f27f94e", scope: null, file: !35, line: 164, type: !9, spFlags: DISPFlagDefinition, unit: !148, retainedNodes: !236)
// CHECK:STDOUT: !230 = !DILocalVariable(arg: 1, scope: !229, type: !7)
// CHECK:STDOUT: !234 = !DILocation(line: 165, column: 12, scope: !229)
// CHECK:STDOUT: !235 = !DILocation(line: 165, column: 5, scope: !229)
// CHECK:STDOUT: !236 = !{!230}
// CHECK:STDOUT: !237 = distinct !DISubprogram(name: "Has", linkageName: "_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.1dcd7822d123e0d3", scope: null, file: !35, line: 164, type: !9, spFlags: DISPFlagDefinition, unit: !148, retainedNodes: !244)
// CHECK:STDOUT: !238 = !DILocalVariable(arg: 1, scope: !237, type: !7)
// CHECK:STDOUT: !242 = !DILocation(line: 165, column: 12, scope: !237)
// CHECK:STDOUT: !243 = !DILocation(line: 165, column: 5, scope: !237)
// CHECK:STDOUT: !244 = !{!238}
// CHECK:STDOUT:
