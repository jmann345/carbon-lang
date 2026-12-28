// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/class/partial_as_value.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/class/partial_as_value.carbon

// A `partial` object that a function returns, passed as a value of the class or
// of its base, gets the vtable of its own class in its temporary.

base class Base {
  var n: i32;
  fn Make() -> partial Self { return {.n = 3}; }
  virtual fn F(self) -> i32 { return self.n; }
}

base class Derived {
  extend base: Base;
  fn Make() -> partial Self { return {.base = {.n = 4}}; }
  // CHECK:STDERR:        ╭─┤ partial_as_value.carbon:[[@LINE+6]]:17
  // CHECK:STDERR: ->     │   override fn F(self) -> i32 { return 1; }
  // CHECK:STDERR:        ·                 ━━┳━
  // CHECK:STDERR:        ·                   ┗━━┫ warning: binding `self` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  override fn F(self) -> i32 { return 1; }
}

fn Use(b: Base) -> i32 { return b.F(); }

fn PassBase() -> i32 { return Use(Base.Make()); }

fn PassDerived() -> i32 { return Use(Derived.Make()); }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'partial_as_value.carbon'
// CHECK:STDOUT: source_filename = "partial_as_value.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CBase.Main.$vtable" = unnamed_addr constant [1 x i32] [i32 trunc (i64 sub (i64 ptrtoint (ptr @_CF.Base.Main to i64), i64 ptrtoint (ptr @"_CBase.Main.$vtable" to i64)) to i32)]
// CHECK:STDOUT: @"_CDerived.Main.$vtable" = unnamed_addr constant [1 x i32] [i32 trunc (i64 sub (i64 ptrtoint (ptr @"_CF:thunk:Base.Main:Derived.Main" to i64), i64 ptrtoint (ptr @"_CDerived.Main.$vtable" to i64)) to i32)]
// CHECK:STDOUT: @struct.367.loc18_46 = internal constant { ptr, i32 } { ptr null, i32 3 }
// CHECK:STDOUT: @struct.31d.loc24_56 = internal constant { { ptr, i32 } } { { ptr, i32 } { ptr null, i32 4 } }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Base.Main(ptr sret({ ptr, i32 }) %return) #0 !dbg !30 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc18_45.2.vptr = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !33
// CHECK:STDOUT:   %.loc18_45.5.n = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !33
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @struct.367.loc18_46, i64 16, i1 false), !dbg !34
// CHECK:STDOUT:   ret void, !dbg !34
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CF.Base.Main(ptr %self) #0 !dbg !35 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_42.1.n = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !40
// CHECK:STDOUT:   %.loc19_42.2 = load i32, ptr %.loc19_42.1.n, align 4, !dbg !40
// CHECK:STDOUT:   ret i32 %.loc19_42.2, !dbg !41
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Derived.Main(ptr sret({ { ptr, i32 } }) %return) #0 !dbg !43 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_55.2.base = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !46
// CHECK:STDOUT:   %.loc24_54.2.vptr = getelementptr inbounds nuw i8, ptr %.loc24_55.2.base, i64 0, !dbg !47
// CHECK:STDOUT:   %.loc24_54.5.n = getelementptr inbounds nuw i8, ptr %.loc24_55.2.base, i64 8, !dbg !47
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @struct.31d.loc24_56, i64 16, i1 false), !dbg !48
// CHECK:STDOUT:   ret void, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CF.Derived.Main(ptr %self) #0 !dbg !49 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 1, !dbg !54
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr i32 @"_CF:thunk:Base.Main:Derived.Main"(ptr %self) #1 !dbg !56 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Derived.F.call = call i32 @_CF.Derived.Main(ptr %self), !dbg !59
// CHECK:STDOUT:   ret i32 %Derived.F.call, !dbg !59
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(ptr %b) #0 !dbg !61 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Base.F.call.vtable = load ptr, ptr %b, align 8, !dbg !66
// CHECK:STDOUT:   %Base.F.call = call ptr @llvm.load.relative.i32(ptr %Base.F.call.vtable, i32 0), !dbg !66
// CHECK:STDOUT:   %Base.F.call1 = call i32 %Base.F.call(ptr %b), !dbg !66
// CHECK:STDOUT:   ret i32 %Base.F.call1, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CPassBase.Main() #0 !dbg !69 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc36_45.1.temp = alloca { ptr, i32 }, align 8, !dbg !72
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc36_45.1.temp), !dbg !72
// CHECK:STDOUT:   call void @_CMake.Base.Main(ptr %.loc36_45.1.temp), !dbg !72
// CHECK:STDOUT:   %.loc36_45.2.vptr = getelementptr inbounds nuw i8, ptr %.loc36_45.1.temp, i64 0, !dbg !72
// CHECK:STDOUT:   store ptr @"_CBase.Main.$vtable", ptr %.loc36_45.2.vptr, align 8, !dbg !72
// CHECK:STDOUT:   %Use.call = call i32 @_CUse.Main(ptr %.loc36_45.1.temp), !dbg !73
// CHECK:STDOUT:   ret i32 %Use.call, !dbg !74
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CPassDerived.Main() #0 !dbg !75 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc38_51.1.temp = alloca { { ptr, i32 } }, align 8, !dbg !78
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc38_51.1.temp), !dbg !78
// CHECK:STDOUT:   call void @_CMake.Derived.Main(ptr %.loc38_51.1.temp), !dbg !78
// CHECK:STDOUT:   %.loc38_51.2.base = getelementptr inbounds nuw i8, ptr %.loc38_51.1.temp, i64 0, !dbg !78
// CHECK:STDOUT:   %.loc38_51.3.vptr = getelementptr inbounds nuw i8, ptr %.loc38_51.2.base, i64 0, !dbg !78
// CHECK:STDOUT:   store ptr @"_CDerived.Main.$vtable", ptr %.loc38_51.3.vptr, align 8, !dbg !78
// CHECK:STDOUT:   %.loc38_51.7.base = getelementptr inbounds nuw i8, ptr %.loc38_51.1.temp, i64 0, !dbg !78
// CHECK:STDOUT:   %Use.call = call i32 @_CUse.Main(ptr %.loc38_51.7.base), !dbg !79
// CHECK:STDOUT:   ret i32 %Use.call, !dbg !80
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: read)
// CHECK:STDOUT: declare ptr @llvm.load.relative.i32(ptr, i32) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #3 = { nocallback nofree nosync nounwind willreturn memory(argmem: read) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "partial_as_value.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !24 = !{!23}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !26 = !{!22, !23}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = !{!22}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Base.Main", scope: null, file: !20, line: 18, type: !25, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !33 = !DILocation(line: 18, column: 38, scope: !30)
// CHECK:STDOUT: !34 = !DILocation(line: 18, column: 31, scope: !30)
// CHECK:STDOUT: !35 = distinct !DISubprogram(name: "F", linkageName: "_CF.Base.Main", scope: null, file: !20, line: 19, type: !27, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !42)
// CHECK:STDOUT: !36 = !DILocalVariable(arg: 1, scope: !35, type: !23)
// CHECK:STDOUT: !40 = !DILocation(line: 19, column: 38, scope: !35)
// CHECK:STDOUT: !41 = !DILocation(line: 19, column: 31, scope: !35)
// CHECK:STDOUT: !42 = !{!36}
// CHECK:STDOUT: !43 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Derived.Main", scope: null, file: !20, line: 24, type: !25, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !46 = !DILocation(line: 24, column: 38, scope: !43)
// CHECK:STDOUT: !47 = !DILocation(line: 24, column: 47, scope: !43)
// CHECK:STDOUT: !48 = !DILocation(line: 24, column: 31, scope: !43)
// CHECK:STDOUT: !49 = distinct !DISubprogram(name: "F", linkageName: "_CF.Derived.Main", scope: null, file: !20, line: 31, type: !27, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !55)
// CHECK:STDOUT: !50 = !DILocalVariable(arg: 1, scope: !49, type: !23)
// CHECK:STDOUT: !54 = !DILocation(line: 31, column: 32, scope: !49)
// CHECK:STDOUT: !55 = !{!50}
// CHECK:STDOUT: !56 = distinct !DISubprogram(name: "F", linkageName: "_CF:thunk:Base.Main:Derived.Main", scope: null, file: !20, line: 31, type: !27, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !60)
// CHECK:STDOUT: !57 = !DILocalVariable(arg: 1, scope: !56, type: !23)
// CHECK:STDOUT: !59 = !DILocation(line: 31, column: 3, scope: !56)
// CHECK:STDOUT: !60 = !{!57}
// CHECK:STDOUT: !61 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !20, line: 34, type: !27, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !68)
// CHECK:STDOUT: !62 = !DILocalVariable(arg: 1, scope: !61, type: !23)
// CHECK:STDOUT: !66 = !DILocation(line: 34, column: 33, scope: !61)
// CHECK:STDOUT: !67 = !DILocation(line: 34, column: 26, scope: !61)
// CHECK:STDOUT: !68 = !{!62}
// CHECK:STDOUT: !69 = distinct !DISubprogram(name: "PassBase", linkageName: "_CPassBase.Main", scope: null, file: !20, line: 36, type: !29, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !72 = !DILocation(line: 36, column: 35, scope: !69)
// CHECK:STDOUT: !73 = !DILocation(line: 36, column: 31, scope: !69)
// CHECK:STDOUT: !74 = !DILocation(line: 36, column: 24, scope: !69)
// CHECK:STDOUT: !75 = distinct !DISubprogram(name: "PassDerived", linkageName: "_CPassDerived.Main", scope: null, file: !20, line: 38, type: !29, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !78 = !DILocation(line: 38, column: 38, scope: !75)
// CHECK:STDOUT: !79 = !DILocation(line: 38, column: 34, scope: !75)
// CHECK:STDOUT: !80 = !DILocation(line: 38, column: 27, scope: !75)
// CHECK:STDOUT:
