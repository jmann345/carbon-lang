// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --no-debug-info
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/class/empty_base_layout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/class/empty_base_layout.carbon

base class Tag {}

class Shared {
  extend base: Tag;
  var n: i32;
}

class Separate {
  extend base: Tag;
  var tag: Tag;
  var n: i32;
}

// A complete Tag needs an address. Copying the constant into a return
// slot must leave all its bytes untouched, even when it is an empty base.
fn MakeTag() -> Tag { return {}; }

// The constant has a base element at index zero but no base bytes before n.
fn MakeShared() -> Shared { return {.base = {}, .n = 37}; }

// The ordinary Tag needs its own address. The packed representation adds
// padding between the zero-width base and that field, and before n.
fn MakeSeparate() -> Separate {
  return {.base = {}, .tag = {}, .n = 53};
}

fn Observe(a: Tag*, b: Tag*, n: i32*);

fn Project(p: Separate*) {
  Observe(&p->base, &p->tag, &p->n);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'empty_base_layout.carbon'
// CHECK:STDOUT: source_filename = "empty_base_layout.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Tag.val.loc29_32 = internal constant <{ [1 x i8] }> zeroinitializer
// CHECK:STDOUT: @Shared.val.loc32_57 = internal constant { [0 x <{ [1 x i8] }>], i32 } { [0 x <{ [1 x i8] }>] zeroinitializer, i32 37 }
// CHECK:STDOUT: @Separate.val.loc37_42 = internal constant <{ <{ [0 x <{ [1 x i8] }>], [1 x i8] }>, <{ <{ [1 x i8] }>, [2 x i8] }>, i32 }> <{ <{ [0 x <{ [1 x i8] }>], [1 x i8] }> zeroinitializer, <{ <{ [1 x i8] }>, [2 x i8] }> zeroinitializer, i32 53 }>, align 4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeTag.Main(ptr sret(<{ [1 x i8] }>) %return) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 1 @Tag.val.loc29_32, i64 0, i1 false)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeShared.Main(ptr sret({ [0 x <{ [1 x i8] }>], i32 }) %return) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc32_56.2.base = getelementptr inbounds nuw i8, ptr %return, i64 0
// CHECK:STDOUT:   %.loc32_56.6.n = getelementptr inbounds nuw i8, ptr %return, i64 0
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Shared.val.loc32_57, i64 4, i1 false)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeSeparate.Main(ptr sret(<{ <{ [0 x <{ [1 x i8] }>], [1 x i8] }>, <{ <{ [1 x i8] }>, [2 x i8] }>, i32 }>) %return) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc37_41.2.base = getelementptr inbounds nuw i8, ptr %return, i64 0
// CHECK:STDOUT:   %.loc37_41.5.tag = getelementptr inbounds nuw i8, ptr %return, i64 1
// CHECK:STDOUT:   %.loc37_41.8.n = getelementptr inbounds nuw i8, ptr %return, i64 4
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 4 @Separate.val.loc37_42, i64 8, i1 false)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CObserve.Main(ptr, ptr, ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CProject.Main(ptr %p) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc43_13.2.base = getelementptr inbounds nuw i8, ptr %p, i64 0
// CHECK:STDOUT:   %.loc43_23.2.tag = getelementptr inbounds nuw i8, ptr %p, i64 1
// CHECK:STDOUT:   %.loc43_32.2.n = getelementptr inbounds nuw i8, ptr %p, i64 4
// CHECK:STDOUT:   call void @_CObserve.Main(ptr %.loc43_13.2.base, ptr %.loc43_23.2.tag, ptr %.loc43_32.2.n)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
