// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --no-debug-info
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/class/constant_temporary.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/class/constant_temporary.carbon

// --- method_and_destructor.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
  fn Write(ref self);
  impl as Core.DestroyImpl {
    fn Op(ref self);
  }
}

// `Write` and the destructor get the object that `as` makes.
fn CallWrite() {
  ({.n = 5} as C).Write();
}

// Each evaluation makes an object, also if the values are equal.
fn CallWriteTwice() {
  ({.n = 5} as C).Write();
  ({.n = 5} as C).Write();
}

// --- parts.carbon

library "[[@TEST_NAME]]";

base class Base {
  var n: i32;
  fn Write(ref self);
}

class Derived {
  extend base: Base;
  var t: (i32, Base);
}

fn WritePart() {
  ({.base = {.n = 1}, .t = (2, {.n = 3})} as Derived).t.1.Write();
}

fn WriteBase() {
  ({.base = {.n = 1}, .t = (2, {.n = 3})} as Derived).Write();
}

// --- address.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
  eval fn Address(ref self) -> C* { return &self; }
}

class Holder {
  var p: C*;
  var n: i32;
}

fn Compare(a: C*, b: C*) -> bool;
fn TakeHolder(h: Holder);

fn CompareAddresses() -> bool {
  return Compare(({.n = 5} as C).Address(), ({.n = 5} as C).Address());
}

// A constant that holds the address is built at run time too.
fn HoldAddress() {
  TakeHolder({.p = ({.n = 5} as C).Address(), .n = 1});
}

// --- generic.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
  fn Write(ref self);
}

fn F(generic N: i32) {
  ({.n = N} as C).Write();
}

fn CallF() {
  F(1);
  F(2);
}

// --- compile_time_parameter.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
  eval fn Address(ref self) -> C* { return &self; }
}

// `P` has a value and no object in this function, so this reads the constant.
fn Read(generic P: C*) -> i32 { return P->n; }

fn CallRead() {
  Read(({.n = 5} as C).Address());
}

// --- musteval.carbon

library "[[@TEST_NAME]]";

class C {
  var n: i32;
  musteval fn Address(ref self) -> C* { return &self; }
}

fn Take(p: C*);

// A `musteval` function is not called at run time, so its result is the address
// of a copy of the object.
fn TakeAddress() {
  Take(({.n = 6} as C).Address());
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'method_and_destructor.carbon'
// CHECK:STDOUT: source_filename = "method_and_destructor.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val = internal constant { i32 } { i32 5 }
// CHECK:STDOUT: @C.val.loc14_13.1 = internal constant { i32 } { i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CWrite.C.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.C.Main:DestroyImpl.Core"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallWrite.Main() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_11.3.temp = alloca { i32 }, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc14_11.3.temp)
// CHECK:STDOUT:   %.loc14_11.4.n = getelementptr inbounds nuw i8, ptr %.loc14_11.3.temp, i64 0
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc14_11.3.temp, ptr align 4 @C.val.loc14_13.1, i64 4, i1 false)
// CHECK:STDOUT:   call void @_CWrite.C.Main(ptr %.loc14_11.3.temp)
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %.loc14_11.3.temp)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallWriteTwice.Main() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_11.3.temp = alloca { i32 }, align 4
// CHECK:STDOUT:   %.loc20_11.3.temp = alloca { i32 }, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc19_11.3.temp)
// CHECK:STDOUT:   %.loc19_11.4.n = getelementptr inbounds nuw i8, ptr %.loc19_11.3.temp, i64 0
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc19_11.3.temp, ptr align 4 @C.val.loc14_13.1, i64 4, i1 false)
// CHECK:STDOUT:   call void @_CWrite.C.Main(ptr %.loc19_11.3.temp)
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %.loc19_11.3.temp)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_11.3.temp)
// CHECK:STDOUT:   %.loc20_11.4.n = getelementptr inbounds nuw i8, ptr %.loc20_11.3.temp, i64 0
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc20_11.3.temp, ptr align 4 @C.val.loc14_13.1, i64 4, i1 false)
// CHECK:STDOUT:   call void @_CWrite.C.Main(ptr %.loc20_11.3.temp)
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %.loc20_11.3.temp)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ac643b3a15d2eb86(ptr %t) #0 {
// CHECK:STDOUT:   call void @"_COp.C.Main:DestroyImpl.Core"(ptr %t)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.ac643b3a15d2eb86, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'parts.carbon'
// CHECK:STDOUT: source_filename = "parts.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Derived.val = internal constant { { i32 }, { i32, { i32 } } } { { i32 } { i32 1 }, { i32, { i32 } } { i32 2, { i32 } { i32 3 } } }
// CHECK:STDOUT: @Derived.val.loc15_43.1 = internal constant { { i32 }, { i32, { i32 } } } { { i32 } { i32 1 }, { i32, { i32 } } { i32 2, { i32 } { i32 3 } } }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CWrite.Base.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CWritePart.Main() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc15_41.2.temp = alloca { { i32 }, { i32, { i32 } } }, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc15_41.2.temp)
// CHECK:STDOUT:   %.loc15_41.3.base = getelementptr inbounds nuw i8, ptr %.loc15_41.2.temp, i64 0
// CHECK:STDOUT:   %.loc15_20.3.n = getelementptr inbounds nuw i8, ptr %.loc15_41.3.base, i64 0
// CHECK:STDOUT:   %.loc15_41.6.t = getelementptr inbounds nuw i8, ptr %.loc15_41.2.temp, i64 4
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc15_41.6.t, i64 0
// CHECK:STDOUT:   %tuple.elem1.loc15_40.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc15_41.6.t, i64 4
// CHECK:STDOUT:   %.loc15_39.3.n = getelementptr inbounds nuw i8, ptr %tuple.elem1.loc15_40.tuple.elem, i64 0
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc15_41.2.temp, ptr align 4 @Derived.val.loc15_43.1, i64 12, i1 false)
// CHECK:STDOUT:   %.loc15_54.t = getelementptr inbounds nuw i8, ptr %.loc15_41.2.temp, i64 4
// CHECK:STDOUT:   %tuple.elem1.loc15_56.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc15_54.t, i64 4
// CHECK:STDOUT:   call void @_CWrite.Base.Main(ptr %tuple.elem1.loc15_56.tuple.elem)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CWriteBase.Main() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_41.2.temp = alloca { { i32 }, { i32, { i32 } } }, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc19_41.2.temp)
// CHECK:STDOUT:   %.loc19_41.3.base = getelementptr inbounds nuw i8, ptr %.loc19_41.2.temp, i64 0
// CHECK:STDOUT:   %.loc19_20.3.n = getelementptr inbounds nuw i8, ptr %.loc19_41.3.base, i64 0
// CHECK:STDOUT:   %.loc19_41.6.t = getelementptr inbounds nuw i8, ptr %.loc19_41.2.temp, i64 4
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc19_41.6.t, i64 0
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc19_41.6.t, i64 4
// CHECK:STDOUT:   %.loc19_39.3.n = getelementptr inbounds nuw i8, ptr %tuple.elem1.tuple.elem, i64 0
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc19_41.2.temp, ptr align 4 @Derived.val.loc15_43.1, i64 12, i1 false)
// CHECK:STDOUT:   %.loc19_43.3.base = getelementptr inbounds nuw i8, ptr %.loc19_41.2.temp, i64 0
// CHECK:STDOUT:   call void @_CWrite.Base.Main(ptr %.loc19_43.3.base)
// CHECK:STDOUT:   ret void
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
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'address.carbon'
// CHECK:STDOUT: source_filename = "address.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val = internal constant { i32 } { i32 5 }
// CHECK:STDOUT: @Holder.val = internal constant { ptr, i32 } { ptr @C.val, i32 1 }
// CHECK:STDOUT: @C.val.loc18_28.1 = internal constant { i32 } { i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CAddress.C.Main(ptr %self) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret ptr %self
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i1 @_CCompare.Main(ptr, ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CTakeHolder.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CCompareAddresses.Main() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc18_26.3.temp = alloca { i32 }, align 4
// CHECK:STDOUT:   %.loc18_53.3.temp = alloca { i32 }, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc18_26.3.temp)
// CHECK:STDOUT:   %.loc18_26.4.n = getelementptr inbounds nuw i8, ptr %.loc18_26.3.temp, i64 0
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc18_26.3.temp, ptr align 4 @C.val.loc18_28.1, i64 4, i1 false)
// CHECK:STDOUT:   %C.Address.call.loc18_42 = call ptr @_CAddress.C.Main(ptr %.loc18_26.3.temp)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc18_53.3.temp)
// CHECK:STDOUT:   %.loc18_53.4.n = getelementptr inbounds nuw i8, ptr %.loc18_53.3.temp, i64 0
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc18_53.3.temp, ptr align 4 @C.val.loc18_28.1, i64 4, i1 false)
// CHECK:STDOUT:   %C.Address.call.loc18_69 = call ptr @_CAddress.C.Main(ptr %.loc18_53.3.temp)
// CHECK:STDOUT:   %Compare.call = call i1 @_CCompare.Main(ptr %C.Address.call.loc18_42, ptr %C.Address.call.loc18_69)
// CHECK:STDOUT:   ret i1 %Compare.call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CHoldAddress.Main() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc23_28.3.temp = alloca { i32 }, align 4
// CHECK:STDOUT:   %.loc23_53.2.temp = alloca { ptr, i32 }, align 8
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc23_28.3.temp)
// CHECK:STDOUT:   %.loc23_28.4.n = getelementptr inbounds nuw i8, ptr %.loc23_28.3.temp, i64 0
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc23_28.3.temp, ptr align 4 @C.val.loc18_28.1, i64 4, i1 false)
// CHECK:STDOUT:   %C.Address.call = call ptr @_CAddress.C.Main(ptr %.loc23_28.3.temp)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc23_53.2.temp)
// CHECK:STDOUT:   %.loc23_53.3.p = getelementptr inbounds nuw i8, ptr %.loc23_53.2.temp, i64 0
// CHECK:STDOUT:   store ptr %C.Address.call, ptr %.loc23_53.3.p, align 8
// CHECK:STDOUT:   %.loc23_53.6.n = getelementptr inbounds nuw i8, ptr %.loc23_53.2.temp, i64 8
// CHECK:STDOUT:   store i32 1, ptr %.loc23_53.6.n, align 4
// CHECK:STDOUT:   call void @_CTakeHolder.Main(ptr %.loc23_53.2.temp)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'generic.carbon'
// CHECK:STDOUT: source_filename = "generic.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val.881 = internal constant { i32 } { i32 1 }
// CHECK:STDOUT: @C.val.e59 = internal constant { i32 } { i32 2 }
// CHECK:STDOUT: @C.val.881.loc10_13.1 = internal constant { i32 } { i32 1 }
// CHECK:STDOUT: @C.val.e59.loc10_13.1 = internal constant { i32 } { i32 2 }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CWrite.C.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallF.Main() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.Main.2d038b05830b1a8c()
// CHECK:STDOUT:   call void @_CF.Main.9406548dbddf2540()
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.2d038b05830b1a8c() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_11.2.temp = alloca { i32 }, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc10_11.2.temp)
// CHECK:STDOUT:   %.loc10_11.3.n = getelementptr inbounds nuw i8, ptr %.loc10_11.2.temp, i64 0
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc10_11.2.temp, ptr align 4 @C.val.881.loc10_13.1, i64 4, i1 false)
// CHECK:STDOUT:   call void @_CWrite.C.Main(ptr %.loc10_11.2.temp)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.Main.9406548dbddf2540() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_11.2.temp = alloca { i32 }, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc10_11.2.temp)
// CHECK:STDOUT:   %.loc10_11.3.n = getelementptr inbounds nuw i8, ptr %.loc10_11.2.temp, i64 0
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc10_11.2.temp, ptr align 4 @C.val.e59.loc10_13.1, i64 4, i1 false)
// CHECK:STDOUT:   call void @_CWrite.C.Main(ptr %.loc10_11.2.temp)
// CHECK:STDOUT:   ret void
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
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'compile_time_parameter.carbon'
// CHECK:STDOUT: source_filename = "compile_time_parameter.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val = internal constant { i32 } { i32 5 }
// CHECK:STDOUT: @C.val.loc13_18.1 = internal constant { i32 } { i32 5 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CAddress.C.Main(ptr %self) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret ptr %self
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCallRead.Main() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_16.3.temp = alloca { i32 }, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc13_16.3.temp)
// CHECK:STDOUT:   %.loc13_16.4.n = getelementptr inbounds nuw i8, ptr %.loc13_16.3.temp, i64 0
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc13_16.3.temp, ptr align 4 @C.val.loc13_18.1, i64 4, i1 false)
// CHECK:STDOUT:   %C.Address.call = call ptr @_CAddress.C.Main(ptr %.loc13_16.3.temp)
// CHECK:STDOUT:   %Read.call = call i32 @_CRead.Main.ddfbcc496363feb6()
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CRead.Main.ddfbcc496363feb6() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_41.3 = load i32, ptr @C.val, align 4
// CHECK:STDOUT:   ret i32 %.loc10_41.3
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'musteval.carbon'
// CHECK:STDOUT: source_filename = "musteval.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @C.val = internal constant { i32 } { i32 6 }
// CHECK:STDOUT: @C.val.loc14_18.1 = internal constant { i32 } { i32 6 }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CTake.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CTakeAddress.Main() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_16.3.temp = alloca { i32 }, align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc14_16.3.temp)
// CHECK:STDOUT:   %.loc14_16.4.n = getelementptr inbounds nuw i8, ptr %.loc14_16.3.temp, i64 0
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %.loc14_16.3.temp, ptr align 4 @C.val.loc14_18.1, i64 4, i1 false)
// CHECK:STDOUT:   call void @_CTake.Main(ptr @C.val)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
