// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/operators/assign_destroys_old_value.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/operators/assign_destroys_old_value.carbon

// --- checked_generic.carbon

library "[[@TEST_NAME]]";

class ByCopy {
  adapt i32;
  impl as Core.Copy { fn Op(self) -> Self; }
  impl as Core.DestroyImpl { fn Op(ref self); }
}

class InPlace {
  var n: i32;
  var m: i32;
  impl as Core.Copy { fn Op(self) -> Self; }
  impl as Core.DestroyImpl { fn Op(ref self); }
}

fn Assign[T: Core.Copy & Core.Movable](ref a: T, b: T) {
  a = b;
}

// The specific for `ByCopy` holds the new value in a register while it destroys
// the old one, and the specific for `InPlace` holds it in a temporary.
fn Call(ref a: ByCopy, b: ByCopy, ref c: InPlace, d: InPlace) {
  Assign(ref a, b);
  Assign(ref c, d);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'checked_generic.carbon'
// CHECK:STDOUT: source_filename = "checked_generic.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @"_COp.ByCopy.Main:Copy.Core"(i32)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.ByCopy.Main:DestroyImpl.Core"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.InPlace.Main:Copy.Core"(ptr sret({ i32, i32 }), ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.InPlace.Main:DestroyImpl.Core"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr %a, i32 %b, ptr %c, ptr %d) #0 !dbg !18 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CAssign.Main.075170d94e37ef08(ptr %a, i32 %b), !dbg !30
// CHECK:STDOUT:   call void @_CAssign.Main.05dbfd7229c297b1(ptr %c, ptr %d), !dbg !36
// CHECK:STDOUT:   ret void, !dbg !39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAssign.Main.075170d94e37ef08(ptr %a, i32 %b) #0 !dbg !41 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc18_5.1.temp = alloca i32, align 4, !dbg !46
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc18_5.1.temp), !dbg !46
// CHECK:STDOUT:   %Copy.WithSelf.Op.call = call i32 @"_COp.ByCopy.Main:Copy.Core"(i32 %b), !dbg !47
// CHECK:STDOUT:   store i32 %Copy.WithSelf.Op.call, ptr %.loc18_5.1.temp, align 4, !dbg !46
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4354bda0699da040(ptr %a), !dbg !46
// CHECK:STDOUT:   call void @_CMoveIntoPlace.Core.d592c3742300285b(ptr %.loc18_5.1.temp, ptr %a), !dbg !46
// CHECK:STDOUT:   ret void, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAssign.Main.05dbfd7229c297b1(ptr %a, ptr %b) #0 !dbg !50 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc18_5.1.temp = alloca { i32, i32 }, align 4, !dbg !55
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc18_5.1.temp), !dbg !55
// CHECK:STDOUT:   call void @"_COp.InPlace.Main:Copy.Core"(ptr %.loc18_5.1.temp, ptr %b), !dbg !56
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f377efef50755ca1(ptr %a), !dbg !55
// CHECK:STDOUT:   call void @_CMoveIntoPlace.Core.d5135840d4d1951f(ptr %.loc18_5.1.temp, ptr %a), !dbg !55
// CHECK:STDOUT:   ret void, !dbg !57
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4354bda0699da040(ptr %t) #0 !dbg !60 {
// CHECK:STDOUT:   call void @"_COp.ByCopy.Main:DestroyImpl.Core"(ptr %t), !dbg !63
// CHECK:STDOUT:   ret void, !dbg !65
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMoveIntoPlace.Core.d592c3742300285b(ptr %source, ptr %dest) #0 !dbg !67 {
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %dest, ptr align 1 %source, i64 4, i1 false), !dbg !72
// CHECK:STDOUT:   ret void, !dbg !76
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f377efef50755ca1(ptr %t) #0 !dbg !78 {
// CHECK:STDOUT:   call void @"_COp.InPlace.Main:DestroyImpl.Core"(ptr %t), !dbg !81
// CHECK:STDOUT:   ret void, !dbg !83
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMoveIntoPlace.Core.d5135840d4d1951f(ptr %source, ptr %dest) #0 !dbg !85 {
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %dest, ptr align 1 %source, i64 8, i1 false), !dbg !90
// CHECK:STDOUT:   ret void, !dbg !94
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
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
// CHECK:STDOUT: !4 = !DIFile(filename: "checked_generic.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !{null, !6}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !14 = !{null, !11}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !16 = !{null, !6, !6, !11, !11}
// CHECK:STDOUT: !17 = !DISubroutineType(types: !16)
// CHECK:STDOUT: !18 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !4, line: 23, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !40)
// CHECK:STDOUT: !19 = !DILocalVariable(arg: 1, scope: !18, type: !6)
// CHECK:STDOUT: !20 = !DILocalVariable(arg: 2, scope: !18, type: !6)
// CHECK:STDOUT: !21 = !DILocalVariable(arg: 3, scope: !18, type: !11)
// CHECK:STDOUT: !22 = !DILocalVariable(arg: 4, scope: !18, type: !11)
// CHECK:STDOUT: !30 = !DILocation(line: 24, column: 3, scope: !18)
// CHECK:STDOUT: !31 = !{null, !6, !6}
// CHECK:STDOUT: !32 = !DISubroutineType(types: !31)
// CHECK:STDOUT: !36 = !DILocation(line: 25, column: 3, scope: !18)
// CHECK:STDOUT: !37 = !{null, !11, !11}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !39 = !DILocation(line: 23, column: 1, scope: !18)
// CHECK:STDOUT: !40 = !{!19, !20, !21, !22}
// CHECK:STDOUT: !41 = distinct !DISubprogram(name: "Assign", linkageName: "_CAssign.Main.075170d94e37ef08", scope: null, file: !4, line: 17, type: !32, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !49)
// CHECK:STDOUT: !42 = !DILocalVariable(arg: 1, scope: !41, type: !6)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 2, scope: !41, type: !6)
// CHECK:STDOUT: !46 = !DILocation(line: 18, column: 3, scope: !41)
// CHECK:STDOUT: !47 = !DILocation(line: 18, column: 7, scope: !41)
// CHECK:STDOUT: !48 = !DILocation(line: 17, column: 1, scope: !41)
// CHECK:STDOUT: !49 = !{!42, !43}
// CHECK:STDOUT: !50 = distinct !DISubprogram(name: "Assign", linkageName: "_CAssign.Main.05dbfd7229c297b1", scope: null, file: !4, line: 17, type: !38, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !58)
// CHECK:STDOUT: !51 = !DILocalVariable(arg: 1, scope: !50, type: !11)
// CHECK:STDOUT: !52 = !DILocalVariable(arg: 2, scope: !50, type: !11)
// CHECK:STDOUT: !55 = !DILocation(line: 18, column: 3, scope: !50)
// CHECK:STDOUT: !56 = !DILocation(line: 18, column: 7, scope: !50)
// CHECK:STDOUT: !57 = !DILocation(line: 17, column: 1, scope: !50)
// CHECK:STDOUT: !58 = !{!51, !52}
// CHECK:STDOUT: !59 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4354bda0699da040", scope: null, file: !59, line: 32, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !66)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !6)
// CHECK:STDOUT: !63 = !DILocation(line: 33, column: 5, scope: !60)
// CHECK:STDOUT: !65 = !DILocation(line: 32, column: 1, scope: !60)
// CHECK:STDOUT: !66 = !{!61}
// CHECK:STDOUT: !67 = distinct !DISubprogram(name: "MoveIntoPlace", linkageName: "_CMoveIntoPlace.Core.d592c3742300285b", scope: null, file: !59, line: 112, type: !32, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !77)
// CHECK:STDOUT: !68 = !DILocalVariable(arg: 1, scope: !67, type: !6)
// CHECK:STDOUT: !69 = !DILocalVariable(arg: 2, scope: !67, type: !6)
// CHECK:STDOUT: !72 = !DILocation(line: 113, column: 3, scope: !67)
// CHECK:STDOUT: !76 = !DILocation(line: 112, column: 1, scope: !67)
// CHECK:STDOUT: !77 = !{!68, !69}
// CHECK:STDOUT: !78 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f377efef50755ca1", scope: null, file: !59, line: 32, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !84)
// CHECK:STDOUT: !79 = !DILocalVariable(arg: 1, scope: !78, type: !11)
// CHECK:STDOUT: !81 = !DILocation(line: 33, column: 5, scope: !78)
// CHECK:STDOUT: !83 = !DILocation(line: 32, column: 1, scope: !78)
// CHECK:STDOUT: !84 = !{!79}
// CHECK:STDOUT: !85 = distinct !DISubprogram(name: "MoveIntoPlace", linkageName: "_CMoveIntoPlace.Core.d5135840d4d1951f", scope: null, file: !59, line: 112, type: !38, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !95)
// CHECK:STDOUT: !86 = !DILocalVariable(arg: 1, scope: !85, type: !11)
// CHECK:STDOUT: !87 = !DILocalVariable(arg: 2, scope: !85, type: !11)
// CHECK:STDOUT: !90 = !DILocation(line: 113, column: 3, scope: !85)
// CHECK:STDOUT: !94 = !DILocation(line: 112, column: 1, scope: !85)
// CHECK:STDOUT: !95 = !{!86, !87}
// CHECK:STDOUT:
