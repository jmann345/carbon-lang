// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/primitives.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/impl/local_class_in_generic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/impl/local_class_in_generic.carbon

// A generic function declares a class and an `impl` for it. The functions of
// the `impl` use the parameters of the enclosing generic, whose constants are
// not lowered in the functions' own specifics.

interface HasId {
  fn Id() -> i32;
}

fn IdOfLocal(generic N: i32) -> i32 {
  class Local {}
  impl Local as HasId {
    fn Id() -> i32 { return N; }
  }
  return Local.(HasId.Id)();
}

interface Getter {
  fn Get(self) -> i32;
}

fn Make[T: type](p: T*, generic M: i32) -> T* {
  class Local {
    var p: T*;
  }
  impl Local as Getter {
    fn Get(self) -> i32 {
      var q: T* = self.p;
      q = self.p;
      return M;
    }
  }
  var l: Local = {.p = p};
  l.(Getter.Get)();
  return l.p;
}

fn Use(p: bool*) -> i32 {
  Make(p, 5);
  return IdOfLocal(3);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'local_class_in_generic.carbon'
// CHECK:STDOUT: source_filename = "local_class_in_generic.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %p) #0 !dbg !40 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Make.call = call ptr @_CMake.Main.4aca1d86e0b70b15(ptr %p), !dbg !46
// CHECK:STDOUT:   %IdOfLocal.call = call i32 @_CIdOfLocal.Main.e5213e63d0e37a17(), !dbg !49
// CHECK:STDOUT:   ret i32 %IdOfLocal.call, !dbg !52
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @_CMake.Main.4aca1d86e0b70b15(ptr %p) #0 !dbg !54 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %l.var = alloca { ptr }, align 8, !dbg !59
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %l.var), !dbg !59
// CHECK:STDOUT:   %.loc44_25.2.p = getelementptr inbounds nuw i8, ptr %l.var, i64 0, !dbg !61
// CHECK:STDOUT:   store ptr %p, ptr %.loc44_25.2.p, align 8, !dbg !61
// CHECK:STDOUT:   %Getter.WithSelf.Get.call = call i32 @"_CGet.Local.7b4b631ee95c3f55.91d48af86022edce:enclosed:Getter.Main.4aca1d86e0b70b15"(ptr %l.var), !dbg !63
// CHECK:STDOUT:   %.loc46_11.1.p = getelementptr inbounds nuw i8, ptr %l.var, i64 0, !dbg !64
// CHECK:STDOUT:   %.loc46_11.2 = load ptr, ptr %.loc46_11.1.p, align 8, !dbg !64
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ce394669bee3f1bc(ptr %l.var), !dbg !59
// CHECK:STDOUT:   ret ptr %.loc46_11.2, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CIdOfLocal.Main.e5213e63d0e37a17() #0 !dbg !69 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %HasId.WithSelf.Id.call = call i32 @"_CId.Local.4108e5d92be9c39c.25ec965c3ad4e731:enclosed:HasId.Main.e5213e63d0e37a17"(), !dbg !72
// CHECK:STDOUT:   ret i32 %HasId.WithSelf.Id.call, !dbg !73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CGet.Local.7b4b631ee95c3f55.91d48af86022edce:enclosed:Getter.Main.4aca1d86e0b70b15"(ptr %self) #0 !dbg !74 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %q.var = alloca ptr, align 8, !dbg !79
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %q.var), !dbg !79
// CHECK:STDOUT:   %.loc39_23.1.p = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !80
// CHECK:STDOUT:   %.loc39_23.2 = load ptr, ptr %.loc39_23.1.p, align 8, !dbg !80
// CHECK:STDOUT:   store ptr %.loc39_23.2, ptr %q.var, align 8, !dbg !79
// CHECK:STDOUT:   %.loc40_15.1.p = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !83
// CHECK:STDOUT:   %.loc40_15.2 = load ptr, ptr %.loc40_15.1.p, align 8, !dbg !83
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b6cca22aba3afcdd(ptr %q.var), !dbg !82
// CHECK:STDOUT:   store ptr %.loc40_15.2, ptr %q.var, align 8, !dbg !82
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b6cca22aba3afcdd(ptr %q.var), !dbg !79
// CHECK:STDOUT:   ret i32 5, !dbg !84
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ce394669bee3f1bc(ptr %t) #0 !dbg !86 {
// CHECK:STDOUT:   ret void, !dbg !91
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CId.Local.4108e5d92be9c39c.25ec965c3ad4e731:enclosed:HasId.Main.e5213e63d0e37a17"() #0 !dbg !93 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 3, !dbg !96
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.b6cca22aba3afcdd(ptr %t) #0 !dbg !97 {
// CHECK:STDOUT:   ret void, !dbg !102
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.b6cca22aba3afcdd, { 1, 0 }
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
// CHECK:STDOUT: !25 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !35 = !DIFile(filename: "local_class_in_generic.carbon", directory: "")
// CHECK:STDOUT: !36 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !35, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !37 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !38 = !{!6, !37}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !40 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !35, line: 49, type: !39, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !53)
// CHECK:STDOUT: !41 = !DILocalVariable(arg: 1, scope: !40, type: !37)
// CHECK:STDOUT: !46 = !DILocation(line: 50, column: 3, scope: !40)
// CHECK:STDOUT: !47 = !{!37, !37}
// CHECK:STDOUT: !48 = !DISubroutineType(types: !47)
// CHECK:STDOUT: !49 = !DILocation(line: 51, column: 10, scope: !40)
// CHECK:STDOUT: !50 = !{!6}
// CHECK:STDOUT: !51 = !DISubroutineType(types: !50)
// CHECK:STDOUT: !52 = !DILocation(line: 51, column: 3, scope: !40)
// CHECK:STDOUT: !53 = !{!41}
// CHECK:STDOUT: !54 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main.4aca1d86e0b70b15", scope: null, file: !35, line: 33, type: !48, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !68)
// CHECK:STDOUT: !55 = !DILocalVariable(arg: 1, scope: !54, type: !37)
// CHECK:STDOUT: !59 = !DILocation(line: 44, column: 3, scope: !54)
// CHECK:STDOUT: !61 = !DILocation(line: 44, column: 18, scope: !54)
// CHECK:STDOUT: !63 = !DILocation(line: 45, column: 3, scope: !54)
// CHECK:STDOUT: !64 = !DILocation(line: 46, column: 10, scope: !54)
// CHECK:STDOUT: !65 = !{null, !37}
// CHECK:STDOUT: !66 = !DISubroutineType(types: !65)
// CHECK:STDOUT: !67 = !DILocation(line: 46, column: 3, scope: !54)
// CHECK:STDOUT: !68 = !{!55}
// CHECK:STDOUT: !69 = distinct !DISubprogram(name: "IdOfLocal", linkageName: "_CIdOfLocal.Main.e5213e63d0e37a17", scope: null, file: !35, line: 21, type: !51, spFlags: DISPFlagDefinition, unit: !36)
// CHECK:STDOUT: !72 = !DILocation(line: 26, column: 10, scope: !69)
// CHECK:STDOUT: !73 = !DILocation(line: 26, column: 3, scope: !69)
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Local.7b4b631ee95c3f55.91d48af86022edce:enclosed:Getter.Main.4aca1d86e0b70b15", scope: null, file: !35, line: 38, type: !39, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !85)
// CHECK:STDOUT: !75 = !DILocalVariable(arg: 1, scope: !74, type: !37)
// CHECK:STDOUT: !79 = !DILocation(line: 39, column: 7, scope: !74)
// CHECK:STDOUT: !80 = !DILocation(line: 39, column: 19, scope: !74)
// CHECK:STDOUT: !82 = !DILocation(line: 40, column: 7, scope: !74)
// CHECK:STDOUT: !83 = !DILocation(line: 40, column: 11, scope: !74)
// CHECK:STDOUT: !84 = !DILocation(line: 41, column: 7, scope: !74)
// CHECK:STDOUT: !85 = !{!75}
// CHECK:STDOUT: !86 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ce394669bee3f1bc", scope: null, file: !25, line: 28, type: !66, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !92)
// CHECK:STDOUT: !87 = !DILocalVariable(arg: 1, scope: !86, type: !37)
// CHECK:STDOUT: !91 = !DILocation(line: 28, column: 1, scope: !86)
// CHECK:STDOUT: !92 = !{!87}
// CHECK:STDOUT: !93 = distinct !DISubprogram(name: "Id", linkageName: "_CId.Local.4108e5d92be9c39c.25ec965c3ad4e731:enclosed:HasId.Main.e5213e63d0e37a17", scope: null, file: !35, line: 24, type: !51, spFlags: DISPFlagDefinition, unit: !36)
// CHECK:STDOUT: !96 = !DILocation(line: 24, column: 22, scope: !93)
// CHECK:STDOUT: !97 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.b6cca22aba3afcdd", scope: null, file: !25, line: 28, type: !66, spFlags: DISPFlagDefinition, unit: !36, retainedNodes: !103)
// CHECK:STDOUT: !98 = !DILocalVariable(arg: 1, scope: !97, type: !37)
// CHECK:STDOUT: !102 = !DILocation(line: 28, column: 1, scope: !97)
// CHECK:STDOUT: !103 = !{!98}
// CHECK:STDOUT:
