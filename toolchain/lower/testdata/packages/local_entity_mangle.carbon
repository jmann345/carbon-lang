// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/bool.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/packages/local_entity_mangle.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/packages/local_entity_mangle.carbon

// A class or a function that is declared in a function needs a symbol of its own,
// also if another function, or another block of this function, has one of the
// same name. A generic function can have it in each file that uses it.

// --- one_file.carbon

library "[[@TEST_NAME]]";

base class Base {
  virtual fn V(unused self) {}
}

fn CallG(template T: type) { T.G(); }

fn First(b: bool) {
  class Local {
    extend base: Base;
    override fn V(unused self) {}
    fn G() {}
  }
  var _: Local = {.base = {}};
  CallG(Local);
  if (b) {
    class Local {
      fn G() {}
    }
    CallG(Local);
  }
}

class C {
  fn Second() {
    class Local {
      extend base: Base;
      override fn V(unused self) {}
      fn G() {}
    }
    var _: Local = {.base = {}};
    CallG(Local);
  }
  fn Third() {
    fn Local() {}
    Local();
  }
}

fn Fourth() {
  fn Local() {}
  Local();
}

// --- with_impl_file.carbon

library "[[@TEST_NAME]]";

fn InImplFile();

// --- with_impl_file.impl.carbon

// Another implementation file of the library can have a private function of the
// same name, so what is declared in functions here has the name of the file and
// the ID of the declaration in its symbol, too.

impl library "[[@TEST_NAME]]";

fn Private() {
  class Local {
    fn G() {}
  }
  Local.G();
  fn Named() {}
  Named();
  let unnamed: auto = fn () {};
  unnamed();
}

fn InImplFile() { Private(); }

// --- a.carbon

library "[[@TEST_NAME]]";

fn Generic_a(unused generic T: type) {
  class Local {
    fn G() {}
  }
  Local.G();
}

// --- b.carbon

library "[[@TEST_NAME]]";

fn Generic_b(unused generic T: type) {
  class Local {
    fn G() {}
  }
  Local.G();
}

// --- use.carbon

library "[[@TEST_NAME]]";

import library "a";
import library "b";

fn Use() {
  Generic_a(());
  Generic_b(());
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'one_file.carbon'
// CHECK:STDOUT: source_filename = "one_file.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CBase.Main.$vtable" = unnamed_addr constant [4 x ptr] [ptr null, ptr null, ptr @"_CV.Base.Main:cpp_entry", ptr @_CV.Base.Main]
// CHECK:STDOUT: @"_CLocal:enclosed.e399a6cfdbb1123b.$vtable" = internal unnamed_addr constant [4 x ptr] [ptr null, ptr null, ptr @"_CV.Base.Main:cpp_entry", ptr @"_CV:thunk:Base.Main:Local:enclosed.44430f8144a2fb54"]
// CHECK:STDOUT: @"_CLocal:enclosed.28108266cf0a3d9d.$vtable" = internal unnamed_addr constant [4 x ptr] [ptr null, ptr null, ptr @"_CV.Base.Main:cpp_entry", ptr @"_CV:thunk:Base.Main:Local:enclosed.5035cd1822605387"]
// CHECK:STDOUT: @Local.val.216.loc16_29.5 = internal constant { { ptr } } zeroinitializer
// CHECK:STDOUT: @Local.val.60d.loc33_31.5 = internal constant { { ptr } } zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CV.Base.Main(ptr %self) #0 !dbg !23 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !26
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CFirst.Main(i1 %b) #0 !dbg !28 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %_.var = alloca { { ptr } }, align 8, !dbg !31
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var), !dbg !31
// CHECK:STDOUT:   %.loc16_29.2.base = getelementptr inbounds nuw i8, ptr %_.var, i64 0, !dbg !32
// CHECK:STDOUT:   %.loc16_28.2.vptr = getelementptr inbounds nuw i8, ptr %.loc16_29.2.base, i64 0, !dbg !33
// CHECK:STDOUT:   %.loc16_29.6.base = getelementptr inbounds nuw i8, ptr %_.var, i64 0, !dbg !32
// CHECK:STDOUT:   %.loc16_29.7.vptr = getelementptr inbounds nuw i8, ptr %.loc16_29.6.base, i64 0, !dbg !32
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %_.var, ptr align 8 @Local.val.216.loc16_29.5, i64 8, i1 false), !dbg !32
// CHECK:STDOUT:   store ptr getelementptr inbounds (i8, ptr @"_CLocal:enclosed.e399a6cfdbb1123b.$vtable", i64 16), ptr %.loc16_29.7.vptr, align 8, !dbg !32
// CHECK:STDOUT:   call void @_CCallG.Main.6c10542f0bb09098(), !dbg !35
// CHECK:STDOUT:   br i1 %b, label %if.then, label %if.else, !dbg !37
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CCallG.Main.e90d0c55c2a24839(), !dbg !38
// CHECK:STDOUT:   br label %if.else, !dbg !39
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %if.then, %entry
// CHECK:STDOUT:   ret void, !dbg !40
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CV.Local:enclosed.44430f8144a2fb54"(ptr %self) #0 !dbg !42 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !45
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CG.Local:enclosed.b1e36a067c1fd0e3"() #0 !dbg !47 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_CV:thunk:Base.Main:Local:enclosed.44430f8144a2fb54"(ptr %self) #1 !dbg !49 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_CV.Local:enclosed.44430f8144a2fb54"(ptr %self), !dbg !52
// CHECK:STDOUT:   ret void, !dbg !52
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CG.Local:enclosed.97aebf1e794b5cd0"() #0 !dbg !54 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !55
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CSecond.C.Main() #0 !dbg !56 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %_.var = alloca { { ptr } }, align 8, !dbg !57
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var), !dbg !57
// CHECK:STDOUT:   %.loc33_31.2.base = getelementptr inbounds nuw i8, ptr %_.var, i64 0, !dbg !58
// CHECK:STDOUT:   %.loc33_30.2.vptr = getelementptr inbounds nuw i8, ptr %.loc33_31.2.base, i64 0, !dbg !59
// CHECK:STDOUT:   %.loc33_31.6.base = getelementptr inbounds nuw i8, ptr %_.var, i64 0, !dbg !58
// CHECK:STDOUT:   %.loc33_31.7.vptr = getelementptr inbounds nuw i8, ptr %.loc33_31.6.base, i64 0, !dbg !58
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %_.var, ptr align 8 @Local.val.60d.loc33_31.5, i64 8, i1 false), !dbg !58
// CHECK:STDOUT:   store ptr getelementptr inbounds (i8, ptr @"_CLocal:enclosed.28108266cf0a3d9d.$vtable", i64 16), ptr %.loc33_31.7.vptr, align 8, !dbg !58
// CHECK:STDOUT:   call void @_CCallG.Main.83bc23528a6bebf6(), !dbg !61
// CHECK:STDOUT:   ret void, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CThird.C.Main() #0 !dbg !63 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_CLocal:enclosed.35c769df7e683896"(), !dbg !64
// CHECK:STDOUT:   ret void, !dbg !65
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CV.Local:enclosed.5035cd1822605387"(ptr %self) #0 !dbg !66 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !69
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CG.Local:enclosed.ff433d1c388cac92"() #0 !dbg !71 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_CV:thunk:Base.Main:Local:enclosed.5035cd1822605387"(ptr %self) #1 !dbg !73 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_CV.Local:enclosed.5035cd1822605387"(ptr %self), !dbg !76
// CHECK:STDOUT:   ret void, !dbg !76
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CLocal:enclosed.35c769df7e683896"() #0 !dbg !78 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !79
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CFourth.Main() #0 !dbg !80 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_CLocal:enclosed.d6aa3851bc730cea"(), !dbg !81
// CHECK:STDOUT:   ret void, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CLocal:enclosed.d6aa3851bc730cea"() #0 !dbg !83 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !84
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CV.Base.Main:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CCallG.Main.6c10542f0bb09098() #0 !dbg !85 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_CG.Local:enclosed.b1e36a067c1fd0e3"(), !dbg !86
// CHECK:STDOUT:   ret void, !dbg !87
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CCallG.Main.e90d0c55c2a24839() #0 !dbg !88 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_CG.Local:enclosed.97aebf1e794b5cd0"(), !dbg !89
// CHECK:STDOUT:   ret void, !dbg !90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CCallG.Main.83bc23528a6bebf6() #0 !dbg !91 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_CG.Local:enclosed.ff433d1c388cac92"(), !dbg !92
// CHECK:STDOUT:   ret void, !dbg !93
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @"_CV.Base.Main:cpp_entry", { 0, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!17}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !16 = !DIFile(filename: "one_file.carbon", directory: "")
// CHECK:STDOUT: !17 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !16, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !18 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !19 = !{null, !18}
// CHECK:STDOUT: !20 = !DISubroutineType(types: !19)
// CHECK:STDOUT: !21 = !{null}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !23 = distinct !DISubprogram(name: "V", linkageName: "_CV.Base.Main", scope: null, file: !16, line: 5, type: !20, spFlags: DISPFlagDefinition, unit: !17, retainedNodes: !27)
// CHECK:STDOUT: !24 = !DILocalVariable(arg: 1, scope: !23, type: !18)
// CHECK:STDOUT: !26 = !DILocation(line: 5, column: 3, scope: !23)
// CHECK:STDOUT: !27 = !{!24}
// CHECK:STDOUT: !28 = distinct !DISubprogram(name: "First", linkageName: "_CFirst.Main", scope: null, file: !16, line: 10, type: !20, spFlags: DISPFlagDefinition, unit: !17, retainedNodes: !41)
// CHECK:STDOUT: !29 = !DILocalVariable(arg: 1, scope: !28, type: !18)
// CHECK:STDOUT: !31 = !DILocation(line: 16, column: 3, scope: !28)
// CHECK:STDOUT: !32 = !DILocation(line: 16, column: 18, scope: !28)
// CHECK:STDOUT: !33 = !DILocation(line: 16, column: 27, scope: !28)
// CHECK:STDOUT: !35 = !DILocation(line: 17, column: 3, scope: !28)
// CHECK:STDOUT: !37 = !DILocation(line: 18, column: 6, scope: !28)
// CHECK:STDOUT: !38 = !DILocation(line: 22, column: 5, scope: !28)
// CHECK:STDOUT: !39 = !DILocation(line: 18, column: 3, scope: !28)
// CHECK:STDOUT: !40 = !DILocation(line: 10, column: 1, scope: !28)
// CHECK:STDOUT: !41 = !{!29}
// CHECK:STDOUT: !42 = distinct !DISubprogram(name: "V", linkageName: "_CV.Local:enclosed.44430f8144a2fb54", scope: null, file: !16, line: 13, type: !20, spFlags: DISPFlagDefinition, unit: !17, retainedNodes: !46)
// CHECK:STDOUT: !43 = !DILocalVariable(arg: 1, scope: !42, type: !18)
// CHECK:STDOUT: !45 = !DILocation(line: 13, column: 5, scope: !42)
// CHECK:STDOUT: !46 = !{!43}
// CHECK:STDOUT: !47 = distinct !DISubprogram(name: "G", linkageName: "_CG.Local:enclosed.b1e36a067c1fd0e3", scope: null, file: !16, line: 14, type: !22, spFlags: DISPFlagDefinition, unit: !17)
// CHECK:STDOUT: !48 = !DILocation(line: 14, column: 5, scope: !47)
// CHECK:STDOUT: !49 = distinct !DISubprogram(name: "V", linkageName: "_CV:thunk:Base.Main:Local:enclosed.44430f8144a2fb54", scope: null, file: !16, line: 13, type: !20, spFlags: DISPFlagDefinition, unit: !17, retainedNodes: !53)
// CHECK:STDOUT: !50 = !DILocalVariable(arg: 1, scope: !49, type: !18)
// CHECK:STDOUT: !52 = !DILocation(line: 13, column: 5, scope: !49)
// CHECK:STDOUT: !53 = !{!50}
// CHECK:STDOUT: !54 = distinct !DISubprogram(name: "G", linkageName: "_CG.Local:enclosed.97aebf1e794b5cd0", scope: null, file: !16, line: 20, type: !22, spFlags: DISPFlagDefinition, unit: !17)
// CHECK:STDOUT: !55 = !DILocation(line: 20, column: 7, scope: !54)
// CHECK:STDOUT: !56 = distinct !DISubprogram(name: "Second", linkageName: "_CSecond.C.Main", scope: null, file: !16, line: 27, type: !22, spFlags: DISPFlagDefinition, unit: !17)
// CHECK:STDOUT: !57 = !DILocation(line: 33, column: 5, scope: !56)
// CHECK:STDOUT: !58 = !DILocation(line: 33, column: 20, scope: !56)
// CHECK:STDOUT: !59 = !DILocation(line: 33, column: 29, scope: !56)
// CHECK:STDOUT: !61 = !DILocation(line: 34, column: 5, scope: !56)
// CHECK:STDOUT: !62 = !DILocation(line: 27, column: 3, scope: !56)
// CHECK:STDOUT: !63 = distinct !DISubprogram(name: "Third", linkageName: "_CThird.C.Main", scope: null, file: !16, line: 36, type: !22, spFlags: DISPFlagDefinition, unit: !17)
// CHECK:STDOUT: !64 = !DILocation(line: 38, column: 5, scope: !63)
// CHECK:STDOUT: !65 = !DILocation(line: 36, column: 3, scope: !63)
// CHECK:STDOUT: !66 = distinct !DISubprogram(name: "V", linkageName: "_CV.Local:enclosed.5035cd1822605387", scope: null, file: !16, line: 30, type: !20, spFlags: DISPFlagDefinition, unit: !17, retainedNodes: !70)
// CHECK:STDOUT: !67 = !DILocalVariable(arg: 1, scope: !66, type: !18)
// CHECK:STDOUT: !69 = !DILocation(line: 30, column: 7, scope: !66)
// CHECK:STDOUT: !70 = !{!67}
// CHECK:STDOUT: !71 = distinct !DISubprogram(name: "G", linkageName: "_CG.Local:enclosed.ff433d1c388cac92", scope: null, file: !16, line: 31, type: !22, spFlags: DISPFlagDefinition, unit: !17)
// CHECK:STDOUT: !72 = !DILocation(line: 31, column: 7, scope: !71)
// CHECK:STDOUT: !73 = distinct !DISubprogram(name: "V", linkageName: "_CV:thunk:Base.Main:Local:enclosed.5035cd1822605387", scope: null, file: !16, line: 30, type: !20, spFlags: DISPFlagDefinition, unit: !17, retainedNodes: !77)
// CHECK:STDOUT: !74 = !DILocalVariable(arg: 1, scope: !73, type: !18)
// CHECK:STDOUT: !76 = !DILocation(line: 30, column: 7, scope: !73)
// CHECK:STDOUT: !77 = !{!74}
// CHECK:STDOUT: !78 = distinct !DISubprogram(name: "Local", linkageName: "_CLocal:enclosed.35c769df7e683896", scope: null, file: !16, line: 37, type: !22, spFlags: DISPFlagDefinition, unit: !17)
// CHECK:STDOUT: !79 = !DILocation(line: 37, column: 5, scope: !78)
// CHECK:STDOUT: !80 = distinct !DISubprogram(name: "Fourth", linkageName: "_CFourth.Main", scope: null, file: !16, line: 42, type: !22, spFlags: DISPFlagDefinition, unit: !17)
// CHECK:STDOUT: !81 = !DILocation(line: 44, column: 3, scope: !80)
// CHECK:STDOUT: !82 = !DILocation(line: 42, column: 1, scope: !80)
// CHECK:STDOUT: !83 = distinct !DISubprogram(name: "Local", linkageName: "_CLocal:enclosed.d6aa3851bc730cea", scope: null, file: !16, line: 43, type: !22, spFlags: DISPFlagDefinition, unit: !17)
// CHECK:STDOUT: !84 = !DILocation(line: 43, column: 3, scope: !83)
// CHECK:STDOUT: !85 = distinct !DISubprogram(name: "CallG", linkageName: "_CCallG.Main.6c10542f0bb09098", scope: null, file: !16, line: 8, type: !22, spFlags: DISPFlagDefinition, unit: !17)
// CHECK:STDOUT: !86 = !DILocation(line: 8, column: 30, scope: !85)
// CHECK:STDOUT: !87 = !DILocation(line: 8, column: 1, scope: !85)
// CHECK:STDOUT: !88 = distinct !DISubprogram(name: "CallG", linkageName: "_CCallG.Main.e90d0c55c2a24839", scope: null, file: !16, line: 8, type: !22, spFlags: DISPFlagDefinition, unit: !17)
// CHECK:STDOUT: !89 = !DILocation(line: 8, column: 30, scope: !88)
// CHECK:STDOUT: !90 = !DILocation(line: 8, column: 1, scope: !88)
// CHECK:STDOUT: !91 = distinct !DISubprogram(name: "CallG", linkageName: "_CCallG.Main.83bc23528a6bebf6", scope: null, file: !16, line: 8, type: !22, spFlags: DISPFlagDefinition, unit: !17)
// CHECK:STDOUT: !92 = !DILocation(line: 8, column: 30, scope: !91)
// CHECK:STDOUT: !93 = !DILocation(line: 8, column: 1, scope: !91)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'with_impl_file.carbon'
// CHECK:STDOUT: source_filename = "with_impl_file.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CInImplFile.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!95}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !94 = !DIFile(filename: "with_impl_file.carbon", directory: "")
// CHECK:STDOUT: !95 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !94, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'with_impl_file.impl.carbon'
// CHECK:STDOUT: source_filename = "with_impl_file.impl.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CPrivate.Main() #0 !dbg !98 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_CG.Local:enclosed.027e25823d74fa5f"(), !dbg !99
// CHECK:STDOUT:   call void @"_CNamed:enclosed.adeb3007c4c42dcd"(), !dbg !100
// CHECK:STDOUT:   call void @"_Cfn:enclosed.f35cd512dd1789c2"(), !dbg !103
// CHECK:STDOUT:   ret void, !dbg !104
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CG.Local:enclosed.027e25823d74fa5f"() #0 !dbg !105 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !106
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CNamed:enclosed.adeb3007c4c42dcd"() #0 !dbg !107 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !108
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_Cfn:enclosed.f35cd512dd1789c2"() #0 !dbg !109 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !110
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CInImplFile.Main() #0 !dbg !111 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CPrivate.Main(), !dbg !112
// CHECK:STDOUT:   ret void, !dbg !113
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!97}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !21 = !{null}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !96 = !DIFile(filename: "with_impl_file.impl.carbon", directory: "")
// CHECK:STDOUT: !97 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !96, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !98 = distinct !DISubprogram(name: "Private", linkageName: "_CPrivate.Main", scope: null, file: !96, line: 8, type: !22, spFlags: DISPFlagDefinition, unit: !97)
// CHECK:STDOUT: !99 = !DILocation(line: 12, column: 3, scope: !98)
// CHECK:STDOUT: !100 = !DILocation(line: 14, column: 3, scope: !98)
// CHECK:STDOUT: !103 = !DILocation(line: 16, column: 3, scope: !98)
// CHECK:STDOUT: !104 = !DILocation(line: 8, column: 1, scope: !98)
// CHECK:STDOUT: !105 = distinct !DISubprogram(name: "G", linkageName: "_CG.Local:enclosed.027e25823d74fa5f", scope: null, file: !96, line: 10, type: !22, spFlags: DISPFlagDefinition, unit: !97)
// CHECK:STDOUT: !106 = !DILocation(line: 10, column: 5, scope: !105)
// CHECK:STDOUT: !107 = distinct !DISubprogram(name: "Named", linkageName: "_CNamed:enclosed.adeb3007c4c42dcd", scope: null, file: !96, line: 13, type: !22, spFlags: DISPFlagDefinition, unit: !97)
// CHECK:STDOUT: !108 = !DILocation(line: 13, column: 3, scope: !107)
// CHECK:STDOUT: !109 = distinct !DISubprogram(linkageName: "_Cfn:enclosed.f35cd512dd1789c2", scope: null, file: !96, line: 15, type: !22, spFlags: DISPFlagDefinition, unit: !97)
// CHECK:STDOUT: !110 = !DILocation(line: 15, column: 23, scope: !109)
// CHECK:STDOUT: !111 = distinct !DISubprogram(name: "InImplFile", linkageName: "_CInImplFile.Main", scope: null, file: !96, line: 19, type: !22, spFlags: DISPFlagDefinition, unit: !97)
// CHECK:STDOUT: !112 = !DILocation(line: 19, column: 19, scope: !111)
// CHECK:STDOUT: !113 = !DILocation(line: 19, column: 1, scope: !111)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'a.carbon'
// CHECK:STDOUT: source_filename = "a.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!115}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !114 = !DIFile(filename: "a.carbon", directory: "")
// CHECK:STDOUT: !115 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !114, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'b.carbon'
// CHECK:STDOUT: source_filename = "b.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!117}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !116 = !DIFile(filename: "b.carbon", directory: "")
// CHECK:STDOUT: !117 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !116, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use.carbon'
// CHECK:STDOUT: source_filename = "use.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main() #0 !dbg !120 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CGeneric_a.Main.e43630e9a6c38c3f(), !dbg !121
// CHECK:STDOUT:   call void @_CGeneric_b.Main.e43630e9a6c38c3f(), !dbg !122
// CHECK:STDOUT:   ret void, !dbg !123
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CGeneric_a.Main.e43630e9a6c38c3f() #0 !dbg !124 {
// CHECK:STDOUT:   call void @"_CG.Local:enclosed.21bc97a78b5a3a27.e43630e9a6c38c3f"(), !dbg !125
// CHECK:STDOUT:   ret void, !dbg !126
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CGeneric_b.Main.e43630e9a6c38c3f() #0 !dbg !127 {
// CHECK:STDOUT:   call void @"_CG.Local:enclosed.64353af41747c432.e43630e9a6c38c3f"(), !dbg !128
// CHECK:STDOUT:   ret void, !dbg !129
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CG.Local:enclosed.21bc97a78b5a3a27.e43630e9a6c38c3f"() #0 !dbg !130 {
// CHECK:STDOUT:   ret void, !dbg !131
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CG.Local:enclosed.64353af41747c432.e43630e9a6c38c3f"() #0 !dbg !132 {
// CHECK:STDOUT:   ret void, !dbg !133
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!119}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !21 = !{null}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !114 = !DIFile(filename: "a.carbon", directory: "")
// CHECK:STDOUT: !116 = !DIFile(filename: "b.carbon", directory: "")
// CHECK:STDOUT: !118 = !DIFile(filename: "use.carbon", directory: "")
// CHECK:STDOUT: !119 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !118, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !120 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !118, line: 7, type: !22, spFlags: DISPFlagDefinition, unit: !119)
// CHECK:STDOUT: !121 = !DILocation(line: 8, column: 3, scope: !120)
// CHECK:STDOUT: !122 = !DILocation(line: 9, column: 3, scope: !120)
// CHECK:STDOUT: !123 = !DILocation(line: 7, column: 1, scope: !120)
// CHECK:STDOUT: !124 = distinct !DISubprogram(name: "Generic_a", linkageName: "_CGeneric_a.Main.e43630e9a6c38c3f", scope: null, file: !114, line: 4, type: !22, spFlags: DISPFlagDefinition, unit: !119)
// CHECK:STDOUT: !125 = !DILocation(line: 8, column: 3, scope: !124)
// CHECK:STDOUT: !126 = !DILocation(line: 4, column: 1, scope: !124)
// CHECK:STDOUT: !127 = distinct !DISubprogram(name: "Generic_b", linkageName: "_CGeneric_b.Main.e43630e9a6c38c3f", scope: null, file: !116, line: 4, type: !22, spFlags: DISPFlagDefinition, unit: !119)
// CHECK:STDOUT: !128 = !DILocation(line: 8, column: 3, scope: !127)
// CHECK:STDOUT: !129 = !DILocation(line: 4, column: 1, scope: !127)
// CHECK:STDOUT: !130 = distinct !DISubprogram(name: "G", linkageName: "_CG.Local:enclosed.21bc97a78b5a3a27.e43630e9a6c38c3f", scope: null, file: !114, line: 6, type: !22, spFlags: DISPFlagDefinition, unit: !119)
// CHECK:STDOUT: !131 = !DILocation(line: 6, column: 5, scope: !130)
// CHECK:STDOUT: !132 = distinct !DISubprogram(name: "G", linkageName: "_CG.Local:enclosed.64353af41747c432.e43630e9a6c38c3f", scope: null, file: !116, line: 6, type: !22, spFlags: DISPFlagDefinition, unit: !119)
// CHECK:STDOUT: !133 = !DILocation(line: 6, column: 5, scope: !132)
// CHECK:STDOUT:
