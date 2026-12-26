// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/class/generic_member_out_of_line.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/class/generic_member_out_of_line.carbon

// A function of a generic class that is defined outside of the class repeats
// the parameters of the class. Those repeated parameters are constants of the
// class's generic and are not lowered in the function.

class Holder(T: type) {
  var p: T*;
  fn Get(self) -> T*;
  fn Same(p: T*) -> T*;
}

fn Holder(T: type).Get(self) -> T* { return self.p; }
fn Holder(T: type).Same(p: T*) -> T* { return p; }

class Count(N: i32) {
  fn Get() -> i32;
}

fn Count(N: i32).Get() -> i32 { return N; }

fn Use(p: i32*) -> i32* {
  var h: Holder(i32) = {.p = p};
  return Holder(i32).Same(h.Get());
}

fn UseCount() -> i32 {
  return Count(3).Get();
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'generic_member_out_of_line.carbon'
// CHECK:STDOUT: source_filename = "generic_member_out_of_line.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CUse.Main(ptr %p) #0 !dbg !42 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %h.var = alloca { ptr }, align 8, !dbg !47
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %h.var), !dbg !47
// CHECK:STDOUT:   %.loc33_31.2.p = getelementptr inbounds nuw i8, ptr %h.var, i64 0, !dbg !49
// CHECK:STDOUT:   store ptr %p, ptr %.loc33_31.2.p, align 8, !dbg !49
// CHECK:STDOUT:   %Holder.Get.call = call ptr @_CGet.Holder.Main.55456748a8a2eb70(ptr %h.var), !dbg !51
// CHECK:STDOUT:   %Holder.Same.call = call ptr @_CSame.Holder.Main.55456748a8a2eb70(ptr %Holder.Get.call), !dbg !52
// CHECK:STDOUT:   ret ptr %Holder.Same.call, !dbg !53
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUseCount.Main() #0 !dbg !55 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Count.Get.call = call i32 @_CGet.Count.Main.e5213e63d0e37a17(), !dbg !58
// CHECK:STDOUT:   ret i32 %Count.Get.call, !dbg !59
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @_CGet.Holder.Main.55456748a8a2eb70(ptr %self) #0 !dbg !60 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc23_49.1.p = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !65
// CHECK:STDOUT:   %.loc23_49.2 = load ptr, ptr %.loc23_49.1.p, align 8, !dbg !65
// CHECK:STDOUT:   ret ptr %.loc23_49.2, !dbg !66
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @_CSame.Holder.Main.55456748a8a2eb70(ptr %p) #0 !dbg !68 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret ptr %p, !dbg !74
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Count.Main.e5213e63d0e37a17() #0 !dbg !76 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 3, !dbg !79
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!36}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !35 = !DIFile(filename: "generic_member_out_of_line.carbon", directory: "")
// CHECK:STDOUT: !36 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !35, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !37 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !38 = !{!37, !37}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !40 = !{!6}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !35, line: 32, type: !39, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !54)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 1, scope: !42, type: !37)
// CHECK:STDOUT: !47 = !DILocation(line: 33, column: 3, scope: !42)
// CHECK:STDOUT: !49 = !DILocation(line: 33, column: 24, scope: !42)
// CHECK:STDOUT: !51 = !DILocation(line: 34, column: 27, scope: !42)
// CHECK:STDOUT: !52 = !DILocation(line: 34, column: 10, scope: !42)
// CHECK:STDOUT: !53 = !DILocation(line: 34, column: 3, scope: !42)
// CHECK:STDOUT: !54 = !{!43}
// CHECK:STDOUT: !55 = distinct !DISubprogram(name: "UseCount", linkageName: "_CUseCount.Main", scope: null, file: !35, line: 37, type: !41, spFlags: DISPFlagDefinition, unit: !36)
// CHECK:STDOUT: !58 = !DILocation(line: 38, column: 10, scope: !55)
// CHECK:STDOUT: !59 = !DILocation(line: 38, column: 3, scope: !55)
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Holder.Main.55456748a8a2eb70", scope: null, file: !35, line: 23, type: !39, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !67)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !37)
// CHECK:STDOUT: !65 = !DILocation(line: 23, column: 45, scope: !60)
// CHECK:STDOUT: !66 = !DILocation(line: 23, column: 38, scope: !60)
// CHECK:STDOUT: !67 = !{!61}
// CHECK:STDOUT: !68 = distinct !DISubprogram(name: "Same", linkageName: "_CSame.Holder.Main.55456748a8a2eb70", scope: null, file: !35, line: 24, type: !39, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !75)
// CHECK:STDOUT: !69 = !DILocalVariable(arg: 1, scope: !68, type: !37)
// CHECK:STDOUT: !74 = !DILocation(line: 24, column: 40, scope: !68)
// CHECK:STDOUT: !75 = !{!69}
// CHECK:STDOUT: !76 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Count.Main.e5213e63d0e37a17", scope: null, file: !35, line: 30, type: !41, spFlags: DISPFlagDefinition, unit: !36)
// CHECK:STDOUT: !79 = !DILocation(line: 30, column: 33, scope: !76)
// CHECK:STDOUT:
