// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --no-debug-info
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/function/generic/call_library_function.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/function/generic/call_library_function.carbon

// --- library.carbon

library "[[@TEST_NAME]]";

class Param { var n: i32; }
class Result { var a: i32; var b: i32; var c: i32; }

class Named {
  fn F(p: Param) -> Result;
}

interface Method {
  fn Op(self, p: Param) -> Result;
}
class Implements {
  impl as Method {
    fn Op(self, p: Param) -> Result;
  }
}

base class Base {
  virtual fn Virtual(self, p: Param) -> Result;
}

// Only this library completes the types in the signatures of these functions.
fn CallNamed[T: type](unused t: T, p: Param) { Named.F(p); }
fn CallMethod[T: Method](t: T, p: Param) { t.(Method.Op)(p); }
fn CallVirtual[T: type](unused t: T, object: Base*, p: Param) {
  object->Virtual(p);
}

fn MakeParam() -> Param*;
fn CallAll[T: Method](t: T, object: Base*) {
  CallNamed(t, *MakeParam());
  CallMethod(t, *MakeParam());
  CallVirtual(t, object, *MakeParam());
}

// --- use_library.carbon

library "[[@TEST_NAME]]";

import library "library";

fn Take[T: type](unused t: T) {}

// The table of virtual functions refers to `Base.Virtual`.
class Derived { extend base: Base; }

// The generic functions call each function with its signature, although this file
// doesn't know it.
fn Use(i: Implements, derived: Derived*) {
  Take(Named.F);
  CallAll(i, derived);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'library.carbon'
// CHECK:STDOUT: source_filename = "library.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CBase.Main.$vtable" = unnamed_addr constant [1 x i32] [i32 trunc (i64 sub (i64 ptrtoint (ptr @_CVirtual.Base.Main to i64), i64 ptrtoint (ptr @"_CBase.Main.$vtable" to i64)) to i32)]
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CF.Named.Main(ptr sret({ i32, i32, i32 }), ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.Implements.Main:Method.Main"()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CVirtual.Base.Main(ptr sret({ i32, i32, i32 }), ptr, ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @_CMakeParam.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use_library.carbon'
// CHECK:STDOUT: source_filename = "use_library.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @"_CBase.Main.$vtable" = external unnamed_addr constant [1 x i32]
// CHECK:STDOUT: @"_CDerived.Main.$vtable" = unnamed_addr constant [1 x i32] [i32 trunc (i64 sub (i64 ptrtoint (ptr @_CVirtual.Base.Main to i64), i64 ptrtoint (ptr @"_CDerived.Main.$vtable" to i64)) to i32)]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(ptr %i, ptr %derived) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CTake.Main.0cf9a1e316998dfe()
// CHECK:STDOUT:   %.loc15_14.2.base = getelementptr inbounds nuw i8, ptr %derived, i64 0
// CHECK:STDOUT:   call void @_CCallAll.Main.de57b44e42ec99ab(ptr %i, ptr %.loc15_14.2.base)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CTake.Main.0cf9a1e316998dfe() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CCallAll.Main.de57b44e42ec99ab(ptr %t, ptr %object) #0 {
// CHECK:STDOUT:   %1 = call ptr @_CMakeParam.Main()
// CHECK:STDOUT:   call void @_CCallNamed.Main.76017ca58f1ce2f0(ptr %t, ptr %1)
// CHECK:STDOUT:   %2 = call ptr @_CMakeParam.Main()
// CHECK:STDOUT:   call void @_CCallMethod.Main.de57b44e42ec99ab(ptr %t, ptr %2)
// CHECK:STDOUT:   %3 = call ptr @_CMakeParam.Main()
// CHECK:STDOUT:   call void @_CCallVirtual.Main.76017ca58f1ce2f0(ptr %t, ptr %object, ptr %3)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CF.Named.Main(ptr sret({ i32, i32, i32 }), ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CVirtual.Base.Main(ptr sret({ i32, i32, i32 }), ptr, ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @_CMakeParam.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CCallNamed.Main.76017ca58f1ce2f0(ptr %t, ptr %derived) #0 {
// CHECK:STDOUT:   %temp = alloca { i32, i32, i32 }, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp)
// CHECK:STDOUT:   call void @_CF.Named.Main(ptr %temp, ptr %derived)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CCallMethod.Main.de57b44e42ec99ab(ptr %t, ptr %derived) #0 {
// CHECK:STDOUT:   %temp = alloca { i32, i32, i32 }, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp)
// CHECK:STDOUT:   call void @"_COp.Implements.Main:Method.Main"(ptr %temp, ptr %t, ptr %derived)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CCallVirtual.Main.76017ca58f1ce2f0(ptr %t, ptr %object, ptr %derived) #0 {
// CHECK:STDOUT:   %temp = alloca { i32, i32, i32 }, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp)
// CHECK:STDOUT:   %vtable = load ptr, ptr %object, align 8
// CHECK:STDOUT:   %1 = call ptr @llvm.load.relative.i32(ptr %vtable, i32 0)
// CHECK:STDOUT:   call void %1(ptr sret({ i32, i32, i32 }) %temp, ptr %object, ptr %derived)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.Implements.Main:Method.Main"(ptr sret({ i32, i32, i32 }), ptr, ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: read)
// CHECK:STDOUT: declare ptr @llvm.load.relative.i32(ptr, i32) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CMakeParam.Main, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: read) }
// CHECK:STDOUT:
