// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/class/vtable_linkage.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/class/vtable_linkage.carbon

// --- owner.carbon

library "[[@TEST_NAME]]";

base class Base {
  virtual fn F(unused self) {}
}

class Derived {
  extend base: Base;
  override fn F(unused self) {}
}

fn Call(unused generic T: type, b: Base*) {
  b->F();
}

// --- use_owner.carbon

library "[[@TEST_NAME]]";

import library "owner";

// The body of `Call` is lowered here, and `owner.carbon` with it. This file
// still only declares the vtables of its classes.
fn Use() {
  var d: Derived = {.base = {}};
  Call({}, &d);
}

// --- generic.carbon

library "[[@TEST_NAME]]";

base class Generic(T: type) {
  virtual fn F(unused self) {}
  virtual fn G(unused self, unused t: T) {}
}

fn Make() -> Generic({}) {
  return {};
}

// --- use_generic.carbon

library "[[@TEST_NAME]]";

import library "generic";

// The vtable of `Generic({})` is also defined in `generic.carbon`, and that of
// `Generic(())` only here.
fn Use() {
  var unused a: Generic({}) = {};
  var unused b: Generic(()) = {};
}

// --- extend_generic.carbon

library "[[@TEST_NAME]]";

import library "generic";

base class ExtendGeneric {
  extend base: Generic({});
  override fn G(unused self, unused t: {}) {}
}

fn Use() {
  var unused d: ExtendGeneric = {.base = {}};
}

// --- forward_declared.carbon

library "[[@TEST_NAME]]";

class ForwardDeclared;

// --- forward_declared.impl.carbon

impl library "[[@TEST_NAME]]";

base class ImplBase {
  virtual fn F(unused self) {}
}

// The API file declares this class, and this file defines it and its vtable.
class ForwardDeclared {
  extend base: ImplBase;
}

// --- in_function.carbon

library "[[@TEST_NAME]]";

// Each file that uses the vtable of a class in a function has its own, so they
// are internal.
fn InFunction() {
  base class Local {
    virtual fn F(unused self) {}
  }
  var unused a: Local = {};
}

fn InOtherFunction() {
  base class Local {
    virtual fn G(unused self) {}
  }
  var unused b: Local = {};
}

fn InGenericFunction(unused generic T: type) {
  class Outer {
    base class Local {
      virtual fn H(unused self) {}
    }
  }
  var unused c: Outer.Local = {};
}

fn CallGenericFunction() {
  InGenericFunction({});
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'owner.carbon'
// CHECK:STDOUT: source_filename = "owner.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CBase.Main.$vtable" = unnamed_addr constant [4 x ptr] [ptr null, ptr null, ptr @"_CF.Base.Main:cpp_entry", ptr @_CF.Base.Main]
// CHECK:STDOUT: @"_CDerived.Main.$vtable" = unnamed_addr constant [4 x ptr] [ptr null, ptr null, ptr @"_CF.Base.Main:cpp_entry", ptr @"_CF:thunk:Base.Main:Derived.Main"]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CF.Base.Main(ptr %self) #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CF.Derived.Main(ptr %self) #0 !dbg !30 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !33
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_CF:thunk:Base.Main:Derived.Main"(ptr %self) #1 !dbg !35 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.Derived.Main(ptr %self), !dbg !38
// CHECK:STDOUT:   ret void, !dbg !38
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CF.Base.Main:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @"_CF.Base.Main:cpp_entry", { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "owner.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !22 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !23 = !{null, !22}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "F", linkageName: "_CF.Base.Main", scope: null, file: !20, line: 5, type: !24, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !29)
// CHECK:STDOUT: !26 = !DILocalVariable(arg: 1, scope: !25, type: !22)
// CHECK:STDOUT: !28 = !DILocation(line: 5, column: 3, scope: !25)
// CHECK:STDOUT: !29 = !{!26}
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "F", linkageName: "_CF.Derived.Main", scope: null, file: !20, line: 10, type: !24, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !34)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 1, scope: !30, type: !22)
// CHECK:STDOUT: !33 = !DILocation(line: 10, column: 3, scope: !30)
// CHECK:STDOUT: !34 = !{!31}
// CHECK:STDOUT: !35 = distinct !DISubprogram(name: "F", linkageName: "_CF:thunk:Base.Main:Derived.Main", scope: null, file: !20, line: 10, type: !24, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !39)
// CHECK:STDOUT: !36 = !DILocalVariable(arg: 1, scope: !35, type: !22)
// CHECK:STDOUT: !38 = !DILocation(line: 10, column: 3, scope: !35)
// CHECK:STDOUT: !39 = !{!36}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use_owner.carbon'
// CHECK:STDOUT: source_filename = "use_owner.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CDerived.Main.$vtable" = external unnamed_addr constant [4 x ptr]
// CHECK:STDOUT: @Derived.val.loc9_31.5 = internal constant { { ptr } } zeroinitializer
// CHECK:STDOUT: @"_CBase.Main.$vtable" = external unnamed_addr constant [4 x ptr]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main() #0 !dbg !44 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %d.var = alloca { { ptr } }, align 8, !dbg !45
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %d.var), !dbg !45
// CHECK:STDOUT:   %.loc9_31.2.base = getelementptr inbounds nuw i8, ptr %d.var, i64 0, !dbg !46
// CHECK:STDOUT:   %.loc9_30.2.vptr = getelementptr inbounds nuw i8, ptr %.loc9_31.2.base, i64 0, !dbg !47
// CHECK:STDOUT:   %.loc9_31.6.base = getelementptr inbounds nuw i8, ptr %d.var, i64 0, !dbg !46
// CHECK:STDOUT:   %.loc9_31.7.vptr = getelementptr inbounds nuw i8, ptr %.loc9_31.6.base, i64 0, !dbg !46
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %d.var, ptr align 8 @Derived.val.loc9_31.5, i64 8, i1 false), !dbg !46
// CHECK:STDOUT:   store ptr getelementptr inbounds (i8, ptr @"_CDerived.Main.$vtable", i64 16), ptr %.loc9_31.7.vptr, align 8, !dbg !46
// CHECK:STDOUT:   %.loc10_12.2.base = getelementptr inbounds nuw i8, ptr %d.var, i64 0, !dbg !50
// CHECK:STDOUT:   call void @_CCall.Main.6944efcfbb6a8360(ptr %.loc10_12.2.base), !dbg !51
// CHECK:STDOUT:   ret void, !dbg !52
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CCall.Main.6944efcfbb6a8360(ptr %b) #0 !dbg !53 {
// CHECK:STDOUT:   %vtable = load ptr, ptr %b, align 8, !dbg !56
// CHECK:STDOUT:   %1 = getelementptr i8, ptr %vtable, i64 8, !dbg !56
// CHECK:STDOUT:   %memptr.virtualfn = load ptr, ptr %1, align 8, !dbg !56
// CHECK:STDOUT:   call void %memptr.virtualfn(ptr %b), !dbg !56
// CHECK:STDOUT:   ret void, !dbg !57
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CF.Base.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CF.Derived.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_CF:thunk:Base.Main:Derived.Main"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!41}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "owner.carbon", directory: "")
// CHECK:STDOUT: !22 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !23 = !{null, !22}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !40 = !DIFile(filename: "use_owner.carbon", directory: "")
// CHECK:STDOUT: !41 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !40, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !42 = !{null}
// CHECK:STDOUT: !43 = !DISubroutineType(types: !42)
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !40, line: 8, type: !43, spFlags: DISPFlagDefinition, unit: !41)
// CHECK:STDOUT: !45 = !DILocation(line: 9, column: 3, scope: !44)
// CHECK:STDOUT: !46 = !DILocation(line: 9, column: 20, scope: !44)
// CHECK:STDOUT: !47 = !DILocation(line: 9, column: 29, scope: !44)
// CHECK:STDOUT: !50 = !DILocation(line: 10, column: 12, scope: !44)
// CHECK:STDOUT: !51 = !DILocation(line: 10, column: 3, scope: !44)
// CHECK:STDOUT: !52 = !DILocation(line: 8, column: 1, scope: !44)
// CHECK:STDOUT: !53 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main.6944efcfbb6a8360", scope: null, file: !20, line: 13, type: !24, spFlags: DISPFlagDefinition, unit: !41, retainedNodes: !58)
// CHECK:STDOUT: !54 = !DILocalVariable(arg: 1, scope: !53, type: !22)
// CHECK:STDOUT: !56 = !DILocation(line: 14, column: 3, scope: !53)
// CHECK:STDOUT: !57 = !DILocation(line: 13, column: 1, scope: !53)
// CHECK:STDOUT: !58 = !{!54}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'generic.carbon'
// CHECK:STDOUT: source_filename = "generic.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CGeneric.Main.$vtable.6944efcfbb6a8360" = linkonce_odr unnamed_addr constant [6 x ptr] [ptr null, ptr null, ptr @"_CF.Generic.Main.6944efcfbb6a8360:cpp_entry", ptr @_CF.Generic.Main.6944efcfbb6a8360, ptr @"_CG.Generic.Main.6944efcfbb6a8360:cpp_entry", ptr @_CG.Generic.Main.6944efcfbb6a8360]
// CHECK:STDOUT: @Generic.val.loc10_12 = internal constant { ptr } { ptr getelementptr inbounds (i8, ptr @"_CGeneric.Main.$vtable.6944efcfbb6a8360", i64 16) }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMake.Main(ptr sret({ ptr }) %return) #0 !dbg !63 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_11.2.vptr = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !66
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @Generic.val.loc10_12, i64 8, i1 false), !dbg !67
// CHECK:STDOUT:   ret void, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CF.Generic.Main.6944efcfbb6a8360:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Generic.Main.6944efcfbb6a8360(ptr %self) #0 !dbg !68 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !71
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CG.Generic.Main.6944efcfbb6a8360:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CG.Generic.Main.6944efcfbb6a8360(ptr %self) #0 !dbg !73 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !77
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!60}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !23 = !{null, !22}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !59 = !DIFile(filename: "generic.carbon", directory: "")
// CHECK:STDOUT: !60 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !59, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !61 = !{!22}
// CHECK:STDOUT: !62 = !DISubroutineType(types: !61)
// CHECK:STDOUT: !63 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Main", scope: null, file: !59, line: 9, type: !62, spFlags: DISPFlagDefinition, unit: !60)
// CHECK:STDOUT: !66 = !DILocation(line: 10, column: 10, scope: !63)
// CHECK:STDOUT: !67 = !DILocation(line: 10, column: 3, scope: !63)
// CHECK:STDOUT: !68 = distinct !DISubprogram(name: "F", linkageName: "_CF.Generic.Main.6944efcfbb6a8360", scope: null, file: !59, line: 5, type: !24, spFlags: DISPFlagDefinition, unit: !60, retainedNodes: !72)
// CHECK:STDOUT: !69 = !DILocalVariable(arg: 1, scope: !68, type: !22)
// CHECK:STDOUT: !71 = !DILocation(line: 5, column: 3, scope: !68)
// CHECK:STDOUT: !72 = !{!69}
// CHECK:STDOUT: !73 = distinct !DISubprogram(name: "G", linkageName: "_CG.Generic.Main.6944efcfbb6a8360", scope: null, file: !59, line: 6, type: !24, spFlags: DISPFlagDefinition, unit: !60, retainedNodes: !78)
// CHECK:STDOUT: !74 = !DILocalVariable(arg: 1, scope: !73, type: !22)
// CHECK:STDOUT: !77 = !DILocation(line: 6, column: 3, scope: !73)
// CHECK:STDOUT: !78 = !{!74}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use_generic.carbon'
// CHECK:STDOUT: source_filename = "use_generic.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CGeneric.Main.$vtable.6944efcfbb6a8360" = linkonce_odr unnamed_addr constant [6 x ptr] [ptr null, ptr null, ptr @"_CF.Generic.Main.6944efcfbb6a8360:cpp_entry", ptr @_CF.Generic.Main.6944efcfbb6a8360, ptr @"_CG.Generic.Main.6944efcfbb6a8360:cpp_entry", ptr @_CG.Generic.Main.6944efcfbb6a8360]
// CHECK:STDOUT: @"_CGeneric.Main.$vtable.e43630e9a6c38c3f" = linkonce_odr unnamed_addr constant [6 x ptr] [ptr null, ptr null, ptr @"_CF.Generic.Main.e43630e9a6c38c3f:cpp_entry", ptr @_CF.Generic.Main.e43630e9a6c38c3f, ptr @"_CG.Generic.Main.e43630e9a6c38c3f:cpp_entry", ptr @_CG.Generic.Main.e43630e9a6c38c3f]
// CHECK:STDOUT: @Generic.val.30a.loc9_3 = internal constant { ptr } { ptr getelementptr inbounds (i8, ptr @"_CGeneric.Main.$vtable.6944efcfbb6a8360", i64 16) }
// CHECK:STDOUT: @Generic.val.508.loc10_3 = internal constant { ptr } { ptr getelementptr inbounds (i8, ptr @"_CGeneric.Main.$vtable.e43630e9a6c38c3f", i64 16) }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main() #0 !dbg !81 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.var = alloca { ptr }, align 8, !dbg !82
// CHECK:STDOUT:   %b.var = alloca { ptr }, align 8, !dbg !85
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %a.var), !dbg !82
// CHECK:STDOUT:   %.loc9_32.2.vptr = getelementptr inbounds nuw i8, ptr %a.var, i64 0, !dbg !83
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %a.var, ptr align 8 @Generic.val.30a.loc9_3, i64 8, i1 false), !dbg !82
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !85
// CHECK:STDOUT:   %.loc10_32.2.vptr = getelementptr inbounds nuw i8, ptr %b.var, i64 0, !dbg !86
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %b.var, ptr align 8 @Generic.val.508.loc10_3, i64 8, i1 false), !dbg !85
// CHECK:STDOUT:   ret void, !dbg !88
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CF.Generic.Main.6944efcfbb6a8360:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMake.Main(ptr sret({ ptr }))
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Generic.Main.6944efcfbb6a8360(ptr %self) #0 !dbg !89 {
// CHECK:STDOUT:   ret void, !dbg !92
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CG.Generic.Main.6944efcfbb6a8360:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CG.Generic.Main.6944efcfbb6a8360(ptr %self) #0 !dbg !94 {
// CHECK:STDOUT:   ret void, !dbg !98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CF.Generic.Main.e43630e9a6c38c3f:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Generic.Main.e43630e9a6c38c3f(ptr %self) #0 !dbg !100 {
// CHECK:STDOUT:   ret void, !dbg !103
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CG.Generic.Main.e43630e9a6c38c3f:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CG.Generic.Main.e43630e9a6c38c3f(ptr %self) #0 !dbg !105 {
// CHECK:STDOUT:   ret void, !dbg !109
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
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!80}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !23 = !{null, !22}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !42 = !{null}
// CHECK:STDOUT: !43 = !DISubroutineType(types: !42)
// CHECK:STDOUT: !59 = !DIFile(filename: "generic.carbon", directory: "")
// CHECK:STDOUT: !79 = !DIFile(filename: "use_generic.carbon", directory: "")
// CHECK:STDOUT: !80 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !79, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !81 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !79, line: 8, type: !43, spFlags: DISPFlagDefinition, unit: !80)
// CHECK:STDOUT: !82 = !DILocation(line: 9, column: 3, scope: !81)
// CHECK:STDOUT: !83 = !DILocation(line: 9, column: 31, scope: !81)
// CHECK:STDOUT: !85 = !DILocation(line: 10, column: 3, scope: !81)
// CHECK:STDOUT: !86 = !DILocation(line: 10, column: 31, scope: !81)
// CHECK:STDOUT: !88 = !DILocation(line: 8, column: 1, scope: !81)
// CHECK:STDOUT: !89 = distinct !DISubprogram(name: "F", linkageName: "_CF.Generic.Main.6944efcfbb6a8360", scope: null, file: !59, line: 5, type: !24, spFlags: DISPFlagDefinition, unit: !80, retainedNodes: !93)
// CHECK:STDOUT: !90 = !DILocalVariable(arg: 1, scope: !89, type: !22)
// CHECK:STDOUT: !92 = !DILocation(line: 5, column: 3, scope: !89)
// CHECK:STDOUT: !93 = !{!90}
// CHECK:STDOUT: !94 = distinct !DISubprogram(name: "G", linkageName: "_CG.Generic.Main.6944efcfbb6a8360", scope: null, file: !59, line: 6, type: !24, spFlags: DISPFlagDefinition, unit: !80, retainedNodes: !99)
// CHECK:STDOUT: !95 = !DILocalVariable(arg: 1, scope: !94, type: !22)
// CHECK:STDOUT: !98 = !DILocation(line: 6, column: 3, scope: !94)
// CHECK:STDOUT: !99 = !{!95}
// CHECK:STDOUT: !100 = distinct !DISubprogram(name: "F", linkageName: "_CF.Generic.Main.e43630e9a6c38c3f", scope: null, file: !59, line: 5, type: !24, spFlags: DISPFlagDefinition, unit: !80, retainedNodes: !104)
// CHECK:STDOUT: !101 = !DILocalVariable(arg: 1, scope: !100, type: !22)
// CHECK:STDOUT: !103 = !DILocation(line: 5, column: 3, scope: !100)
// CHECK:STDOUT: !104 = !{!101}
// CHECK:STDOUT: !105 = distinct !DISubprogram(name: "G", linkageName: "_CG.Generic.Main.e43630e9a6c38c3f", scope: null, file: !59, line: 6, type: !24, spFlags: DISPFlagDefinition, unit: !80, retainedNodes: !110)
// CHECK:STDOUT: !106 = !DILocalVariable(arg: 1, scope: !105, type: !22)
// CHECK:STDOUT: !109 = !DILocation(line: 6, column: 3, scope: !105)
// CHECK:STDOUT: !110 = !{!106}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'extend_generic.carbon'
// CHECK:STDOUT: source_filename = "extend_generic.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CExtendGeneric.Main.$vtable" = unnamed_addr constant [6 x ptr] [ptr null, ptr null, ptr @"_CF.Generic.Main.6944efcfbb6a8360:cpp_entry", ptr @_CF.Generic.Main.6944efcfbb6a8360, ptr @"_CG.Generic.Main.6944efcfbb6a8360:cpp_entry", ptr @"_CG:thunk:Generic.6944efcfbb6a8360.Main:ExtendGeneric.Main"]
// CHECK:STDOUT: @"_CGeneric.Main.$vtable.6944efcfbb6a8360" = linkonce_odr unnamed_addr constant [6 x ptr] [ptr null, ptr null, ptr @"_CF.Generic.Main.6944efcfbb6a8360:cpp_entry", ptr @_CF.Generic.Main.6944efcfbb6a8360, ptr @"_CG.Generic.Main.6944efcfbb6a8360:cpp_entry", ptr @_CG.Generic.Main.6944efcfbb6a8360]
// CHECK:STDOUT: @ExtendGeneric.val.loc12_44.5 = internal constant { { ptr } } zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CG.ExtendGeneric.Main(ptr %self) #0 !dbg !113 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !117
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_CG:thunk:Generic.6944efcfbb6a8360.Main:ExtendGeneric.Main"(ptr %self) #1 !dbg !119 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CG.ExtendGeneric.Main(ptr %self), !dbg !122
// CHECK:STDOUT:   ret void, !dbg !122
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main() #0 !dbg !124 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %d.var = alloca { { ptr } }, align 8, !dbg !125
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %d.var), !dbg !125
// CHECK:STDOUT:   %.loc12_44.2.base = getelementptr inbounds nuw i8, ptr %d.var, i64 0, !dbg !126
// CHECK:STDOUT:   %.loc12_43.2.vptr = getelementptr inbounds nuw i8, ptr %.loc12_44.2.base, i64 0, !dbg !127
// CHECK:STDOUT:   %.loc12_44.6.base = getelementptr inbounds nuw i8, ptr %d.var, i64 0, !dbg !126
// CHECK:STDOUT:   %.loc12_44.7.vptr = getelementptr inbounds nuw i8, ptr %.loc12_44.6.base, i64 0, !dbg !126
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %d.var, ptr align 8 @ExtendGeneric.val.loc12_44.5, i64 8, i1 false), !dbg !126
// CHECK:STDOUT:   store ptr getelementptr inbounds (i8, ptr @"_CExtendGeneric.Main.$vtable", i64 16), ptr %.loc12_44.7.vptr, align 8, !dbg !126
// CHECK:STDOUT:   ret void, !dbg !129
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CF.Generic.Main.6944efcfbb6a8360:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMake.Main(ptr sret({ ptr }))
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Generic.Main.6944efcfbb6a8360(ptr %self) #0 !dbg !130 {
// CHECK:STDOUT:   ret void, !dbg !133
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CG.Generic.Main.6944efcfbb6a8360:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CG.Generic.Main.6944efcfbb6a8360(ptr %self) #0 !dbg !135 {
// CHECK:STDOUT:   ret void, !dbg !139
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #2
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!112}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !23 = !{null, !22}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !42 = !{null}
// CHECK:STDOUT: !43 = !DISubroutineType(types: !42)
// CHECK:STDOUT: !59 = !DIFile(filename: "generic.carbon", directory: "")
// CHECK:STDOUT: !111 = !DIFile(filename: "extend_generic.carbon", directory: "")
// CHECK:STDOUT: !112 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !111, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !113 = distinct !DISubprogram(name: "G", linkageName: "_CG.ExtendGeneric.Main", scope: null, file: !111, line: 8, type: !24, spFlags: DISPFlagDefinition, unit: !112, retainedNodes: !118)
// CHECK:STDOUT: !114 = !DILocalVariable(arg: 1, scope: !113, type: !22)
// CHECK:STDOUT: !117 = !DILocation(line: 8, column: 3, scope: !113)
// CHECK:STDOUT: !118 = !{!114}
// CHECK:STDOUT: !119 = distinct !DISubprogram(name: "G", linkageName: "_CG:thunk:Generic.6944efcfbb6a8360.Main:ExtendGeneric.Main", scope: null, file: !111, line: 8, type: !24, spFlags: DISPFlagDefinition, unit: !112, retainedNodes: !123)
// CHECK:STDOUT: !120 = !DILocalVariable(arg: 1, scope: !119, type: !22)
// CHECK:STDOUT: !122 = !DILocation(line: 8, column: 3, scope: !119)
// CHECK:STDOUT: !123 = !{!120}
// CHECK:STDOUT: !124 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !111, line: 11, type: !43, spFlags: DISPFlagDefinition, unit: !112)
// CHECK:STDOUT: !125 = !DILocation(line: 12, column: 3, scope: !124)
// CHECK:STDOUT: !126 = !DILocation(line: 12, column: 33, scope: !124)
// CHECK:STDOUT: !127 = !DILocation(line: 12, column: 42, scope: !124)
// CHECK:STDOUT: !129 = !DILocation(line: 11, column: 1, scope: !124)
// CHECK:STDOUT: !130 = distinct !DISubprogram(name: "F", linkageName: "_CF.Generic.Main.6944efcfbb6a8360", scope: null, file: !59, line: 5, type: !24, spFlags: DISPFlagDefinition, unit: !112, retainedNodes: !134)
// CHECK:STDOUT: !131 = !DILocalVariable(arg: 1, scope: !130, type: !22)
// CHECK:STDOUT: !133 = !DILocation(line: 5, column: 3, scope: !130)
// CHECK:STDOUT: !134 = !{!131}
// CHECK:STDOUT: !135 = distinct !DISubprogram(name: "G", linkageName: "_CG.Generic.Main.6944efcfbb6a8360", scope: null, file: !59, line: 6, type: !24, spFlags: DISPFlagDefinition, unit: !112, retainedNodes: !140)
// CHECK:STDOUT: !136 = !DILocalVariable(arg: 1, scope: !135, type: !22)
// CHECK:STDOUT: !139 = !DILocation(line: 6, column: 3, scope: !135)
// CHECK:STDOUT: !140 = !{!136}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'forward_declared.carbon'
// CHECK:STDOUT: source_filename = "forward_declared.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!142}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !141 = !DIFile(filename: "forward_declared.carbon", directory: "")
// CHECK:STDOUT: !142 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !141, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'forward_declared.impl.carbon'
// CHECK:STDOUT: source_filename = "forward_declared.impl.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CImplBase.Main.$vtable" = unnamed_addr constant [4 x ptr] [ptr null, ptr null, ptr @"_CF.ImplBase.Main:cpp_entry", ptr @_CF.ImplBase.Main]
// CHECK:STDOUT: @"_CForwardDeclared.Main.$vtable" = unnamed_addr constant [4 x ptr] [ptr null, ptr null, ptr @"_CF.ImplBase.Main:cpp_entry", ptr @_CF.ImplBase.Main]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CF.ImplBase.Main(ptr %self) #0 !dbg !145 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !148
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CF.ImplBase.Main:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!144}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !23 = !{null, !22}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !143 = !DIFile(filename: "forward_declared.impl.carbon", directory: "")
// CHECK:STDOUT: !144 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !143, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !145 = distinct !DISubprogram(name: "F", linkageName: "_CF.ImplBase.Main", scope: null, file: !143, line: 5, type: !24, spFlags: DISPFlagDefinition, unit: !144, retainedNodes: !149)
// CHECK:STDOUT: !146 = !DILocalVariable(arg: 1, scope: !145, type: !22)
// CHECK:STDOUT: !148 = !DILocation(line: 5, column: 3, scope: !145)
// CHECK:STDOUT: !149 = !{!146}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'in_function.carbon'
// CHECK:STDOUT: source_filename = "in_function.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CLocal:enclosed.999a7e14bc330cae.$vtable" = internal unnamed_addr constant [4 x ptr] [ptr null, ptr null, ptr @"_CF.Local:enclosed.9996e1e87ee0496f:cpp_entry", ptr @"_CF.Local:enclosed.9996e1e87ee0496f"]
// CHECK:STDOUT: @"_CLocal:enclosed.d9ef7ec86d3802ab.$vtable" = internal unnamed_addr constant [4 x ptr] [ptr null, ptr null, ptr @"_CG.Local:enclosed.83e7760804bbea44:cpp_entry", ptr @"_CG.Local:enclosed.83e7760804bbea44"]
// CHECK:STDOUT: @"_CLocal.Outer:enclosed.8c77221b2110cecb.$vtable.6944efcfbb6a8360" = internal unnamed_addr constant [4 x ptr] [ptr null, ptr null, ptr @"_CH.Local.Outer:enclosed.9ae89b30087d43c6.6944efcfbb6a8360:cpp_entry", ptr @"_CH.Local.Outer:enclosed.9ae89b30087d43c6.6944efcfbb6a8360"]
// CHECK:STDOUT: @Local.val.939.loc10_3 = internal constant { ptr } { ptr getelementptr inbounds (i8, ptr @"_CLocal:enclosed.999a7e14bc330cae.$vtable", i64 16) }
// CHECK:STDOUT: @Local.val.93c.loc17_3 = internal constant { ptr } { ptr getelementptr inbounds (i8, ptr @"_CLocal:enclosed.d9ef7ec86d3802ab.$vtable", i64 16) }
// CHECK:STDOUT: @Local.val.223.loc26_3.1 = internal constant { ptr } { ptr getelementptr inbounds (i8, ptr @"_CLocal.Outer:enclosed.8c77221b2110cecb.$vtable.6944efcfbb6a8360", i64 16) }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CInFunction.Main() #0 !dbg !152 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.var = alloca { ptr }, align 8, !dbg !153
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %a.var), !dbg !153
// CHECK:STDOUT:   %.loc10_26.2.vptr = getelementptr inbounds nuw i8, ptr %a.var, i64 0, !dbg !154
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %a.var, ptr align 8 @Local.val.939.loc10_3, i64 8, i1 false), !dbg !153
// CHECK:STDOUT:   ret void, !dbg !156
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CF.Local:enclosed.9996e1e87ee0496f"(ptr %self) #0 !dbg !157 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !160
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CInOtherFunction.Main() #0 !dbg !162 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca { ptr }, align 8, !dbg !163
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !163
// CHECK:STDOUT:   %.loc17_26.2.vptr = getelementptr inbounds nuw i8, ptr %b.var, i64 0, !dbg !164
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %b.var, ptr align 8 @Local.val.93c.loc17_3, i64 8, i1 false), !dbg !163
// CHECK:STDOUT:   ret void, !dbg !166
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CG.Local:enclosed.83e7760804bbea44"(ptr %self) #0 !dbg !167 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !170
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallGenericFunction.Main() #0 !dbg !172 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CInGenericFunction.Main.6944efcfbb6a8360(), !dbg !173
// CHECK:STDOUT:   ret void, !dbg !174
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CF.Local:enclosed.9996e1e87ee0496f:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CG.Local:enclosed.83e7760804bbea44:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: declare extern_weak void @"_CH.Local.Outer:enclosed.9ae89b30087d43c6.6944efcfbb6a8360:cpp_entry"()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CH.Local.Outer:enclosed.9ae89b30087d43c6.6944efcfbb6a8360"(ptr %self) #0 !dbg !175 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !178
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CInGenericFunction.Main.6944efcfbb6a8360() #0 !dbg !180 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %c.var = alloca { ptr }, align 8, !dbg !181
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %c.var), !dbg !181
// CHECK:STDOUT:   %.loc26_32.2.vptr = getelementptr inbounds nuw i8, ptr %c.var, i64 0, !dbg !182
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %c.var, ptr align 8 @Local.val.223.loc26_3.1, i64 8, i1 false), !dbg !181
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.77af98d194d2dc72(ptr %c.var), !dbg !181
// CHECK:STDOUT:   ret void, !dbg !184
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.77af98d194d2dc72(ptr %t) #0 !dbg !185 {
// CHECK:STDOUT:   ret void, !dbg !190
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 0, 2, 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!151}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !12 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !22 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !23 = !{null, !22}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !42 = !{null}
// CHECK:STDOUT: !43 = !DISubroutineType(types: !42)
// CHECK:STDOUT: !150 = !DIFile(filename: "in_function.carbon", directory: "")
// CHECK:STDOUT: !151 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !150, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !152 = distinct !DISubprogram(name: "InFunction", linkageName: "_CInFunction.Main", scope: null, file: !150, line: 6, type: !43, spFlags: DISPFlagDefinition, unit: !151)
// CHECK:STDOUT: !153 = !DILocation(line: 10, column: 3, scope: !152)
// CHECK:STDOUT: !154 = !DILocation(line: 10, column: 25, scope: !152)
// CHECK:STDOUT: !156 = !DILocation(line: 6, column: 1, scope: !152)
// CHECK:STDOUT: !157 = distinct !DISubprogram(name: "F", linkageName: "_CF.Local:enclosed.9996e1e87ee0496f", scope: null, file: !150, line: 8, type: !24, spFlags: DISPFlagDefinition, unit: !151, retainedNodes: !161)
// CHECK:STDOUT: !158 = !DILocalVariable(arg: 1, scope: !157, type: !22)
// CHECK:STDOUT: !160 = !DILocation(line: 8, column: 5, scope: !157)
// CHECK:STDOUT: !161 = !{!158}
// CHECK:STDOUT: !162 = distinct !DISubprogram(name: "InOtherFunction", linkageName: "_CInOtherFunction.Main", scope: null, file: !150, line: 13, type: !43, spFlags: DISPFlagDefinition, unit: !151)
// CHECK:STDOUT: !163 = !DILocation(line: 17, column: 3, scope: !162)
// CHECK:STDOUT: !164 = !DILocation(line: 17, column: 25, scope: !162)
// CHECK:STDOUT: !166 = !DILocation(line: 13, column: 1, scope: !162)
// CHECK:STDOUT: !167 = distinct !DISubprogram(name: "G", linkageName: "_CG.Local:enclosed.83e7760804bbea44", scope: null, file: !150, line: 15, type: !24, spFlags: DISPFlagDefinition, unit: !151, retainedNodes: !171)
// CHECK:STDOUT: !168 = !DILocalVariable(arg: 1, scope: !167, type: !22)
// CHECK:STDOUT: !170 = !DILocation(line: 15, column: 5, scope: !167)
// CHECK:STDOUT: !171 = !{!168}
// CHECK:STDOUT: !172 = distinct !DISubprogram(name: "CallGenericFunction", linkageName: "_CCallGenericFunction.Main", scope: null, file: !150, line: 29, type: !43, spFlags: DISPFlagDefinition, unit: !151)
// CHECK:STDOUT: !173 = !DILocation(line: 30, column: 3, scope: !172)
// CHECK:STDOUT: !174 = !DILocation(line: 29, column: 1, scope: !172)
// CHECK:STDOUT: !175 = distinct !DISubprogram(name: "H", linkageName: "_CH.Local.Outer:enclosed.9ae89b30087d43c6.6944efcfbb6a8360", scope: null, file: !150, line: 23, type: !24, spFlags: DISPFlagDefinition, unit: !151, retainedNodes: !179)
// CHECK:STDOUT: !176 = !DILocalVariable(arg: 1, scope: !175, type: !22)
// CHECK:STDOUT: !178 = !DILocation(line: 23, column: 7, scope: !175)
// CHECK:STDOUT: !179 = !{!176}
// CHECK:STDOUT: !180 = distinct !DISubprogram(name: "InGenericFunction", linkageName: "_CInGenericFunction.Main.6944efcfbb6a8360", scope: null, file: !150, line: 20, type: !43, spFlags: DISPFlagDefinition, unit: !151)
// CHECK:STDOUT: !181 = !DILocation(line: 26, column: 3, scope: !180)
// CHECK:STDOUT: !182 = !DILocation(line: 26, column: 31, scope: !180)
// CHECK:STDOUT: !184 = !DILocation(line: 20, column: 1, scope: !180)
// CHECK:STDOUT: !185 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.77af98d194d2dc72", scope: null, file: !12, line: 28, type: !24, spFlags: DISPFlagDefinition, unit: !151, retainedNodes: !191)
// CHECK:STDOUT: !186 = !DILocalVariable(arg: 1, scope: !185, type: !22)
// CHECK:STDOUT: !190 = !DILocation(line: 28, column: 1, scope: !185)
// CHECK:STDOUT: !191 = !{!186}
// CHECK:STDOUT:
