// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/slice/buf_field.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/slice/buf_field.carbon

// Fork (UA-2, fork/upstream/plan.md §0.6 W-108 row): a `Core.Buf(i32)` held
// in a class FIELD — the arbiter of W-108 ("A `Core.Buf` stored in a field is
// not freed", docs/design/slices.md, 0.1 limits). Whether `call void
// @free(ptr ...)` is reached from the owner's destroy sequence is decided by
// this golden's fill, never asserted (R-3).

// --- synthesized_owner.carbon

library "[[@TEST_NAME]]";

// `Owner` declares no `DestroyImpl` impl. At `F`'s exit `Core.SelfDestruct`
// (`_CSelfDestruct.Core.<hash>`) is called on `%o.var`; its synthesized
// `_COp.<hash>:core.SubobjectDestroy.Core` (upstream's field walk, PR 7840)
// calls `Buf(i32)`'s `_CSelfDestruct.Core.<hash>` on the field, which calls
// the declared `_COp.Buf...:DestroyImpl.Core...` whose body is `call void
// @free`. So `free` IS reached in this module (W-108, discharged at UA-2 for
// the aggregate-without-impl shapes; the symbol names are UA-3's, upstream
// 05a7ecbd3).
class Owner {
  var b: Core.Buf(i32);
}

fn F(n: i64) -> i32 {
  var o: Owner = {.b = Core.Buf(i32).Make(n, 7)};
  return o.b.Get(0);
}

// --- declared_owner.carbon

library "[[@TEST_NAME]]";

// `OwnerWithOp` declares its own `DestroyImpl` impl. Since upstream 05a7ecbd3
// (taken at UA-3) `Core.SelfDestruct` calls the declared
// `_COp.OwnerWithOp.Main:DestroyImpl.Core` (`ret void`) first and then the
// synthesized `_COp.<hash>:core.SubobjectDestroy.Core`, whose field walk
// reaches `Buf(i32)`'s declared `Op` and its `call void @free`: the block
// `malloc`ed by `Make` is freed, and W-126 (the leak that stayed for owners
// with a user-declared impl) is discharged. Before UA-3 the `Destroy`
// interface's `final` placeholder `SubobjectDestroy` walked nothing and this
// module had no `free`.
class OwnerWithOp {
  var b: Core.Buf(i32);

  impl as Core.DestroyImpl {
    fn Op(unused ref self) {}
  }
}

fn G(n: i64) -> i32 {
  var o: OwnerWithOp = {.b = Core.Buf(i32).Make(n, 7)};
  return o.b.Get(0);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'synthesized_owner.carbon'
// CHECK:STDOUT: source_filename = "synthesized_owner.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [48 x i8] c"carbon: Core.Buf size is negative; terminating\0A\00", align 1
// CHECK:STDOUT: @1 = private unnamed_addr constant [45 x i8] c"carbon: heap allocation failed; terminating\0A\00", align 1
// CHECK:STDOUT: @2 = private unnamed_addr constant [51 x i8] c"carbon: Core.Buf index out of bounds; terminating\0A\00", align 1
// CHECK:STDOUT: @const = internal constant i64 1
// CHECK:STDOUT: @const.anon = internal constant { ptr, i64 } { ptr @0, i64 47 }
// CHECK:STDOUT: @const.anon.1 = internal constant { ptr, i64 } { ptr @1, i64 44 }
// CHECK:STDOUT: @3 = private unnamed_addr constant [53 x i8] c"carbon: Core.Slice index out of bounds; terminating\0A\00", align 1
// CHECK:STDOUT: @4 = private unnamed_addr constant [62 x i8] c"carbon: Core.Slice.Subslice range out of bounds; terminating\0A\00", align 1
// CHECK:STDOUT: @const.anon.2 = internal constant { ptr, i64 } { ptr @3, i64 52 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CF.Main(i64 %n) #0 !dbg !13 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca { { ptr, i64 } }, align 8, !dbg !18
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !18
// CHECK:STDOUT:   %.loc17_48.1.b = getelementptr inbounds nuw i8, ptr %o.var, i64 0, !dbg !20
// CHECK:STDOUT:   call void @_CMake.Buf.Core.d97fa01463b1e7d2(ptr %.loc17_48.1.b, i64 %n, i32 7), !dbg !21
// CHECK:STDOUT:   %.loc18_11.1.b = getelementptr inbounds nuw i8, ptr %o.var, i64 0, !dbg !25
// CHECK:STDOUT:   %Buf.Get.call = call i32 @_CGet.Buf.Core.d97fa01463b1e7d2(ptr %.loc18_11.1.b, i64 0), !dbg !25
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.1f70f0b14680be24(ptr %o.var), !dbg !18
// CHECK:STDOUT:   ret i32 %Buf.Get.call, !dbg !28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a97b2b12de121bed:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !30 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_3.1.b = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !32
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ccae35d2e7bc310a(ptr %.loc17_3.1.b), !dbg !32
// CHECK:STDOUT:   ret void, !dbg !32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake.Buf.Core.d97fa01463b1e7d2(ptr sret({ ptr, i64 }) %return, i64 %size, i32 %fill) #0 !dbg !36 {
// CHECK:STDOUT:   %1 = alloca ptr, align 8, !dbg !47
// CHECK:STDOUT:   %2 = alloca i64, align 8, !dbg !59
// CHECK:STDOUT:   %temp = alloca ptr, align 8, !dbg !66
// CHECK:STDOUT:   %3 = icmp slt i64 %size, 0, !dbg !43
// CHECK:STDOUT:   br i1 %3, label %4, label %6, !dbg !44
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !45
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !45
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !45
// CHECK:STDOUT:   %5 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !45
// CHECK:STDOUT:   call void @abort(), !dbg !45
// CHECK:STDOUT:   br label %6, !dbg !46
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %4, %0
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !47
// CHECK:STDOUT:   %heap.bytes.mul = call { i64, i1 } @llvm.umul.with.overflow.i64(i64 %size, i64 4), !dbg !49
// CHECK:STDOUT:   %heap.bytes = extractvalue { i64, i1 } %heap.bytes.mul, 0, !dbg !49
// CHECK:STDOUT:   %heap.bytes.overflow = extractvalue { i64, i1 } %heap.bytes.mul, 1, !dbg !49
// CHECK:STDOUT:   %heap.bytes.is_zero = icmp eq i64 %heap.bytes, 0, !dbg !49
// CHECK:STDOUT:   %heap.bytes.nonzero = select i1 %heap.bytes.is_zero, i64 1, i64 %heap.bytes, !dbg !49
// CHECK:STDOUT:   %heap.block = call ptr @malloc(i64 %heap.bytes.nonzero), !dbg !49
// CHECK:STDOUT:   %heap.result = select i1 %heap.bytes.overflow, ptr null, ptr %heap.block, !dbg !49
// CHECK:STDOUT:   store ptr %heap.result, ptr %1, align 8, !dbg !47
// CHECK:STDOUT:   %7 = load ptr, ptr %1, align 8, !dbg !51
// CHECK:STDOUT:   %8 = icmp eq ptr %7, null, !dbg !52
// CHECK:STDOUT:   br i1 %8, label %9, label %11, !dbg !53
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %6
// CHECK:STDOUT:   %fail_stop.load1 = load { ptr, i64 }, ptr @const.anon.1, align 8, !dbg !54
// CHECK:STDOUT:   %fail_stop.ptr2 = extractvalue { ptr, i64 } %fail_stop.load1, 0, !dbg !54
// CHECK:STDOUT:   %fail_stop.size3 = extractvalue { ptr, i64 } %fail_stop.load1, 1, !dbg !54
// CHECK:STDOUT:   %10 = call i64 @write(i32 2, ptr %fail_stop.ptr2, i64 %fail_stop.size3), !dbg !54
// CHECK:STDOUT:   call void @abort(), !dbg !54
// CHECK:STDOUT:   br label %11, !dbg !55
// CHECK:STDOUT:
// CHECK:STDOUT: 11:                                               ; preds = %9, %6
// CHECK:STDOUT:   %12 = load ptr, ptr %1, align 8, !dbg !56
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %2), !dbg !59
// CHECK:STDOUT:   store i64 0, ptr %2, align 8, !dbg !59
// CHECK:STDOUT:   br label %13, !dbg !61
// CHECK:STDOUT:
// CHECK:STDOUT: 13:                                               ; preds = %16, %11
// CHECK:STDOUT:   %14 = load i64, ptr %2, align 8, !dbg !62
// CHECK:STDOUT:   %15 = icmp slt i64 %14, %size, !dbg !62
// CHECK:STDOUT:   br i1 %15, label %16, label %19, !dbg !61
// CHECK:STDOUT:
// CHECK:STDOUT: 16:                                               ; preds = %13
// CHECK:STDOUT:   %17 = load i64, ptr %2, align 8, !dbg !65
// CHECK:STDOUT:   %ptr.offset = getelementptr inbounds [4 x i8], ptr %12, i64 %17, !dbg !66
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !66
// CHECK:STDOUT:   store ptr %ptr.offset, ptr %temp, align 8, !dbg !66
// CHECK:STDOUT:   %18 = load ptr, ptr %temp, align 8, !dbg !66
// CHECK:STDOUT:   store i32 %fill, ptr %18, align 4, !dbg !67
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ab343450320fce02(ptr %temp), !dbg !66
// CHECK:STDOUT:   call void @"_COp.Int.e1be0ef58f3b95bf.Core:Inc.Core.9025b11fc94ef1f2"(ptr %2), !dbg !70
// CHECK:STDOUT:   br label %13, !dbg !73
// CHECK:STDOUT:
// CHECK:STDOUT: 19:                                               ; preds = %13
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !76
// CHECK:STDOUT:   store ptr %12, ptr %ptr, align 8, !dbg !76
// CHECK:STDOUT:   %size4 = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !76
// CHECK:STDOUT:   store i64 %size, ptr %size4, align 8, !dbg !76
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.62923448c2fc2415(ptr %1), !dbg !47
// CHECK:STDOUT:   ret void, !dbg !77
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Buf.Core.d97fa01463b1e7d2(ptr %self, i64 %i) #0 !dbg !79 {
// CHECK:STDOUT:   %temp = alloca { ptr, i64 }, align 8, !dbg !86
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !86
// CHECK:STDOUT:   call void @_CAsSlice.Buf.Core.d97fa01463b1e7d2(ptr %temp, ptr %self), !dbg !86
// CHECK:STDOUT:   %1 = call i32 @_CGet.Slice.Core.d97fa01463b1e7d2(ptr %temp, i64 %i), !dbg !86
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.fc1e4fa2e3e7eb14(ptr %temp), !dbg !86
// CHECK:STDOUT:   ret i32 %1, !dbg !90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.1f70f0b14680be24(ptr %t) #0 !dbg !93 {
// CHECK:STDOUT:   call void @"_COp.a97b2b12de121bed:core.SubobjectDestroy.Core"(ptr %t), !dbg !97
// CHECK:STDOUT:   ret void, !dbg !98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ccae35d2e7bc310a(ptr %t) #0 !dbg !100 {
// CHECK:STDOUT:   call void @"_COp.Buf.bb44557d40faee25.Core:DestroyImpl.Core.d97fa01463b1e7d2"(ptr %t), !dbg !103
// CHECK:STDOUT:   ret void, !dbg !105
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noreturn
// CHECK:STDOUT: declare void @abort() #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nocreateundeforpoison nofree nosync nounwind speculatable willreturn memory(none)
// CHECK:STDOUT: declare { i64, i1 } @llvm.umul.with.overflow.i64(i64, i64) #3
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @malloc(i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ab343450320fce02(ptr %t) #0 !dbg !107 {
// CHECK:STDOUT:   ret void, !dbg !112
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.Int.e1be0ef58f3b95bf.Core:Inc.Core.9025b11fc94ef1f2"(ptr %self) #0 !dbg !115 {
// CHECK:STDOUT:   %temp = alloca i64, align 8, !dbg !119
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !119
// CHECK:STDOUT:   store i64 1, ptr %temp, align 8, !dbg !119
// CHECK:STDOUT:   call void @"_COp:thunk:AddAssignWith.be8923d8bf94dd2c.Core:Int.e1be0ef58f3b95bf.Core:AddAssignWith.c0162510fe42c563.Core.4f1ebcfcc91b3dab"(ptr %self, i64 1), !dbg !118
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e118acacd93d250(ptr %temp), !dbg !119
// CHECK:STDOUT:   ret void, !dbg !122
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.62923448c2fc2415(ptr %t) #0 !dbg !124 {
// CHECK:STDOUT:   ret void, !dbg !129
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAsSlice.Buf.Core.d97fa01463b1e7d2(ptr sret({ ptr, i64 }) %return, ptr %self) #0 !dbg !131 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !136
// CHECK:STDOUT:   %1 = load ptr, ptr %ptr, align 8, !dbg !136
// CHECK:STDOUT:   %size = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !137
// CHECK:STDOUT:   %2 = load i64, ptr %size, align 8, !dbg !137
// CHECK:STDOUT:   call void @_CUnsafeMake.Slice.Core.d97fa01463b1e7d2(ptr %return, ptr %1, i64 %2), !dbg !138
// CHECK:STDOUT:   ret void, !dbg !141
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Slice.Core.d97fa01463b1e7d2(ptr %self, i64 %i) #0 !dbg !144 {
// CHECK:STDOUT:   %temp = alloca ptr, align 8, !dbg !159
// CHECK:STDOUT:   %1 = icmp slt i64 %i, 0, !dbg !151
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !151
// CHECK:STDOUT:   br i1 %2, label %3, label %6, !dbg !151
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %size = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !153
// CHECK:STDOUT:   %4 = load i64, ptr %size, align 8, !dbg !153
// CHECK:STDOUT:   %5 = icmp sge i64 %i, %4, !dbg !152
// CHECK:STDOUT:   br label %6, !dbg !151
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %3, %0
// CHECK:STDOUT:   %7 = phi i1 [ true, %0 ], [ %5, %3 ]
// CHECK:STDOUT:   br i1 %7, label %8, label %10, !dbg !154
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %6
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon.2, align 8, !dbg !155
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !155
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !155
// CHECK:STDOUT:   %9 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !155
// CHECK:STDOUT:   call void @abort(), !dbg !155
// CHECK:STDOUT:   br label %10, !dbg !156
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %8, %6
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !157
// CHECK:STDOUT:   %11 = load ptr, ptr %ptr, align 8, !dbg !157
// CHECK:STDOUT:   %ptr.offset = getelementptr inbounds [4 x i8], ptr %11, i64 %i, !dbg !159
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !159
// CHECK:STDOUT:   store ptr %ptr.offset, ptr %temp, align 8, !dbg !159
// CHECK:STDOUT:   %12 = load ptr, ptr %temp, align 8, !dbg !159
// CHECK:STDOUT:   %13 = load i32, ptr %12, align 4, !dbg !160
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ab343450320fce02(ptr %temp), !dbg !159
// CHECK:STDOUT:   ret i32 %13, !dbg !161
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.fc1e4fa2e3e7eb14(ptr %t) #0 !dbg !163 {
// CHECK:STDOUT:   ret void, !dbg !168
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.Buf.bb44557d40faee25.Core:DestroyImpl.Core.d97fa01463b1e7d2"(ptr %self) #0 !dbg !170 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !173
// CHECK:STDOUT:   %1 = load ptr, ptr %ptr, align 8, !dbg !173
// CHECK:STDOUT:   call void @free(ptr %1), !dbg !174
// CHECK:STDOUT:   ret void, !dbg !175
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp:thunk:AddAssignWith.be8923d8bf94dd2c.Core:Int.e1be0ef58f3b95bf.Core:AddAssignWith.c0162510fe42c563.Core.4f1ebcfcc91b3dab"(ptr %self, i64 %other) #4 !dbg !177 {
// CHECK:STDOUT:   %temp = alloca i64, align 8, !dbg !181
// CHECK:STDOUT:   %1 = call i64 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.f6ca4a6fb5d162e0"(i64 %other), !dbg !181
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !181
// CHECK:STDOUT:   store i64 %1, ptr %temp, align 8, !dbg !181
// CHECK:STDOUT:   %2 = load i64, ptr %temp, align 8, !dbg !181
// CHECK:STDOUT:   %3 = load i64, ptr %self, align 8, !dbg !181
// CHECK:STDOUT:   %4 = add i64 %3, %2, !dbg !181
// CHECK:STDOUT:   store i64 %4, ptr %self, align 8, !dbg !181
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e118acacd93d250(ptr %temp), !dbg !181
// CHECK:STDOUT:   ret void, !dbg !181
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e118acacd93d250(ptr %t) #0 !dbg !185 {
// CHECK:STDOUT:   ret void, !dbg !190
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CUnsafeMake.Slice.Core.d97fa01463b1e7d2(ptr sret({ ptr, i64 }) %return, ptr %p, i64 %size) #0 !dbg !192 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !201
// CHECK:STDOUT:   store ptr %p, ptr %ptr, align 8, !dbg !201
// CHECK:STDOUT:   %size1 = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !201
// CHECK:STDOUT:   store i64 %size, ptr %size1, align 8, !dbg !201
// CHECK:STDOUT:   ret void, !dbg !202
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @free(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.f6ca4a6fb5d162e0"(i64 %self) #0 !dbg !204 {
// CHECK:STDOUT:   %temp = alloca i64, align 8, !dbg !209
// CHECK:STDOUT:   %1 = call i64 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.9025b11fc94ef1f2"(i64 %self), !dbg !209
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !209
// CHECK:STDOUT:   store i64 %1, ptr %temp, align 8, !dbg !209
// CHECK:STDOUT:   %2 = load i64, ptr %temp, align 8, !dbg !209
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e118acacd93d250(ptr %temp), !dbg !209
// CHECK:STDOUT:   ret i64 %2, !dbg !211
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.9025b11fc94ef1f2"(i64 %self) #0 !dbg !213 {
// CHECK:STDOUT:   ret i64 %self, !dbg !219
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @write, { 0, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @abort, { 0, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.7e118acacd93d250, { 0, 2, 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #2 = { noreturn }
// CHECK:STDOUT: attributes #3 = { nocallback nocreateundeforpoison nofree nosync nounwind speculatable willreturn memory(none) }
// CHECK:STDOUT: attributes #4 = { alwaysinline nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "synthesized_owner.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !{!6, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !11 = !{null, !10}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !4, line: 16, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !29)
// CHECK:STDOUT: !14 = !DILocalVariable(arg: 1, scope: !13, type: !7)
// CHECK:STDOUT: !18 = !DILocation(line: 17, column: 3, scope: !13)
// CHECK:STDOUT: !20 = !DILocation(line: 17, column: 18, scope: !13)
// CHECK:STDOUT: !21 = !DILocation(line: 17, column: 24, scope: !13)
// CHECK:STDOUT: !22 = !{!10, !7, !6}
// CHECK:STDOUT: !23 = !DISubroutineType(types: !22)
// CHECK:STDOUT: !25 = !DILocation(line: 18, column: 10, scope: !13)
// CHECK:STDOUT: !26 = !{!6, !10, !7}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = !DILocation(line: 18, column: 3, scope: !13)
// CHECK:STDOUT: !29 = !{!14}
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a97b2b12de121bed:core.SubobjectDestroy.Core", scope: null, file: !4, line: 17, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !33)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 1, scope: !30, type: !10)
// CHECK:STDOUT: !32 = !DILocation(line: 17, column: 3, scope: !30)
// CHECK:STDOUT: !33 = !{!31}
// CHECK:STDOUT: !35 = !DIFile(filename: "{{.*}}/prelude/types/buf.carbon", directory: "")
// CHECK:STDOUT: !36 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Buf.Core.d97fa01463b1e7d2", scope: null, file: !35, line: 28, type: !23, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !78)
// CHECK:STDOUT: !37 = !DILocalVariable(arg: 1, scope: !36, type: !7)
// CHECK:STDOUT: !38 = !DILocalVariable(arg: 2, scope: !36, type: !6)
// CHECK:STDOUT: !43 = !DILocation(line: 29, column: 9, scope: !36)
// CHECK:STDOUT: !44 = !DILocation(line: 29, column: 8, scope: !36)
// CHECK:STDOUT: !45 = !DILocation(line: 30, column: 7, scope: !36)
// CHECK:STDOUT: !46 = !DILocation(line: 29, column: 5, scope: !36)
// CHECK:STDOUT: !47 = !DILocation(line: 32, column: 5, scope: !36)
// CHECK:STDOUT: !49 = !DILocation(line: 32, column: 38, scope: !36)
// CHECK:STDOUT: !51 = !DILocation(line: 33, column: 23, scope: !36)
// CHECK:STDOUT: !52 = !DILocation(line: 33, column: 9, scope: !36)
// CHECK:STDOUT: !53 = !DILocation(line: 33, column: 8, scope: !36)
// CHECK:STDOUT: !54 = !DILocation(line: 34, column: 7, scope: !36)
// CHECK:STDOUT: !55 = !DILocation(line: 33, column: 5, scope: !36)
// CHECK:STDOUT: !56 = !DILocation(line: 36, column: 19, scope: !36)
// CHECK:STDOUT: !59 = !DILocation(line: 37, column: 5, scope: !36)
// CHECK:STDOUT: !61 = !DILocation(line: 38, column: 11, scope: !36)
// CHECK:STDOUT: !62 = !DILocation(line: 38, column: 12, scope: !36)
// CHECK:STDOUT: !65 = !DILocation(line: 39, column: 27, scope: !36)
// CHECK:STDOUT: !66 = !DILocation(line: 39, column: 8, scope: !36)
// CHECK:STDOUT: !67 = !DILocation(line: 39, column: 7, scope: !36)
// CHECK:STDOUT: !70 = !DILocation(line: 40, column: 7, scope: !36)
// CHECK:STDOUT: !71 = !{null, !7}
// CHECK:STDOUT: !72 = !DISubroutineType(types: !71)
// CHECK:STDOUT: !73 = !DILocation(line: 38, column: 5, scope: !36)
// CHECK:STDOUT: !76 = !DILocation(line: 42, column: 12, scope: !36)
// CHECK:STDOUT: !77 = !DILocation(line: 42, column: 5, scope: !36)
// CHECK:STDOUT: !78 = !{!37, !38}
// CHECK:STDOUT: !79 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Buf.Core.d97fa01463b1e7d2", scope: null, file: !35, line: 45, type: !27, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !91)
// CHECK:STDOUT: !80 = !DILocalVariable(arg: 1, scope: !79, type: !10)
// CHECK:STDOUT: !81 = !DILocalVariable(arg: 2, scope: !79, type: !7)
// CHECK:STDOUT: !86 = !DILocation(line: 45, column: 38, scope: !79)
// CHECK:STDOUT: !87 = !{!10, !10}
// CHECK:STDOUT: !88 = !DISubroutineType(types: !87)
// CHECK:STDOUT: !90 = !DILocation(line: 45, column: 31, scope: !79)
// CHECK:STDOUT: !91 = !{!80, !81}
// CHECK:STDOUT: !92 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !93 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.1f70f0b14680be24", scope: null, file: !92, line: 32, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !99)
// CHECK:STDOUT: !94 = !DILocalVariable(arg: 1, scope: !93, type: !10)
// CHECK:STDOUT: !97 = !DILocation(line: 34, column: 5, scope: !93)
// CHECK:STDOUT: !98 = !DILocation(line: 32, column: 1, scope: !93)
// CHECK:STDOUT: !99 = !{!94}
// CHECK:STDOUT: !100 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ccae35d2e7bc310a", scope: null, file: !92, line: 32, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !106)
// CHECK:STDOUT: !101 = !DILocalVariable(arg: 1, scope: !100, type: !10)
// CHECK:STDOUT: !103 = !DILocation(line: 33, column: 5, scope: !100)
// CHECK:STDOUT: !105 = !DILocation(line: 32, column: 1, scope: !100)
// CHECK:STDOUT: !106 = !{!101}
// CHECK:STDOUT: !107 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ab343450320fce02", scope: null, file: !92, line: 32, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !113)
// CHECK:STDOUT: !108 = !DILocalVariable(arg: 1, scope: !107, type: !10)
// CHECK:STDOUT: !112 = !DILocation(line: 32, column: 1, scope: !107)
// CHECK:STDOUT: !113 = !{!108}
// CHECK:STDOUT: !114 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !115 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Int.e1be0ef58f3b95bf.Core:Inc.Core.9025b11fc94ef1f2", scope: null, file: !114, line: 396, type: !72, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !123)
// CHECK:STDOUT: !116 = !DILocalVariable(arg: 1, scope: !115, type: !7)
// CHECK:STDOUT: !118 = !DILocation(line: 398, column: 5, scope: !115)
// CHECK:STDOUT: !119 = !DILocation(line: 398, column: 13, scope: !115)
// CHECK:STDOUT: !120 = !{null, !7, !7}
// CHECK:STDOUT: !121 = !DISubroutineType(types: !120)
// CHECK:STDOUT: !122 = !DILocation(line: 396, column: 3, scope: !115)
// CHECK:STDOUT: !123 = !{!116}
// CHECK:STDOUT: !124 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.62923448c2fc2415", scope: null, file: !92, line: 32, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !130)
// CHECK:STDOUT: !125 = !DILocalVariable(arg: 1, scope: !124, type: !10)
// CHECK:STDOUT: !129 = !DILocation(line: 32, column: 1, scope: !124)
// CHECK:STDOUT: !130 = !{!125}
// CHECK:STDOUT: !131 = distinct !DISubprogram(name: "AsSlice", linkageName: "_CAsSlice.Buf.Core.d97fa01463b1e7d2", scope: null, file: !35, line: 54, type: !88, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !142)
// CHECK:STDOUT: !132 = !DILocalVariable(arg: 1, scope: !131, type: !10)
// CHECK:STDOUT: !136 = !DILocation(line: 55, column: 32, scope: !131)
// CHECK:STDOUT: !137 = !DILocation(line: 55, column: 42, scope: !131)
// CHECK:STDOUT: !138 = !DILocation(line: 55, column: 12, scope: !131)
// CHECK:STDOUT: !139 = !{!10, !10, !7}
// CHECK:STDOUT: !140 = !DISubroutineType(types: !139)
// CHECK:STDOUT: !141 = !DILocation(line: 55, column: 5, scope: !131)
// CHECK:STDOUT: !142 = !{!132}
// CHECK:STDOUT: !143 = !DIFile(filename: "{{.*}}/prelude/types/slice.carbon", directory: "")
// CHECK:STDOUT: !144 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Slice.Core.d97fa01463b1e7d2", scope: null, file: !143, line: 39, type: !27, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !162)
// CHECK:STDOUT: !145 = !DILocalVariable(arg: 1, scope: !144, type: !10)
// CHECK:STDOUT: !146 = !DILocalVariable(arg: 2, scope: !144, type: !7)
// CHECK:STDOUT: !151 = !DILocation(line: 40, column: 9, scope: !144)
// CHECK:STDOUT: !152 = !DILocation(line: 40, column: 18, scope: !144)
// CHECK:STDOUT: !153 = !DILocation(line: 40, column: 23, scope: !144)
// CHECK:STDOUT: !154 = !DILocation(line: 40, column: 8, scope: !144)
// CHECK:STDOUT: !155 = !DILocation(line: 41, column: 7, scope: !144)
// CHECK:STDOUT: !156 = !DILocation(line: 40, column: 5, scope: !144)
// CHECK:STDOUT: !157 = !DILocation(line: 43, column: 27, scope: !144)
// CHECK:STDOUT: !159 = !DILocation(line: 43, column: 13, scope: !144)
// CHECK:STDOUT: !160 = !DILocation(line: 43, column: 12, scope: !144)
// CHECK:STDOUT: !161 = !DILocation(line: 43, column: 5, scope: !144)
// CHECK:STDOUT: !162 = !{!145, !146}
// CHECK:STDOUT: !163 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.fc1e4fa2e3e7eb14", scope: null, file: !92, line: 32, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !169)
// CHECK:STDOUT: !164 = !DILocalVariable(arg: 1, scope: !163, type: !10)
// CHECK:STDOUT: !168 = !DILocation(line: 32, column: 1, scope: !163)
// CHECK:STDOUT: !169 = !{!164}
// CHECK:STDOUT: !170 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Buf.bb44557d40faee25.Core:DestroyImpl.Core.d97fa01463b1e7d2", scope: null, file: !35, line: 59, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !176)
// CHECK:STDOUT: !171 = !DILocalVariable(arg: 1, scope: !170, type: !10)
// CHECK:STDOUT: !173 = !DILocation(line: 59, column: 32, scope: !170)
// CHECK:STDOUT: !174 = !DILocation(line: 59, column: 23, scope: !170)
// CHECK:STDOUT: !175 = !DILocation(line: 59, column: 5, scope: !170)
// CHECK:STDOUT: !176 = !{!171}
// CHECK:STDOUT: !177 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:AddAssignWith.be8923d8bf94dd2c.Core:Int.e1be0ef58f3b95bf.Core:AddAssignWith.c0162510fe42c563.Core.4f1ebcfcc91b3dab", scope: null, file: !114, line: 331, type: !121, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !184)
// CHECK:STDOUT: !178 = !DILocalVariable(arg: 1, scope: !177, type: !7)
// CHECK:STDOUT: !179 = !DILocalVariable(arg: 2, scope: !177, type: !7)
// CHECK:STDOUT: !181 = !DILocation(line: 331, column: 3, scope: !177)
// CHECK:STDOUT: !182 = !{!7, !7}
// CHECK:STDOUT: !183 = !DISubroutineType(types: !182)
// CHECK:STDOUT: !184 = !{!178, !179}
// CHECK:STDOUT: !185 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e118acacd93d250", scope: null, file: !92, line: 32, type: !72, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !191)
// CHECK:STDOUT: !186 = !DILocalVariable(arg: 1, scope: !185, type: !7)
// CHECK:STDOUT: !190 = !DILocation(line: 32, column: 1, scope: !185)
// CHECK:STDOUT: !191 = !{!186}
// CHECK:STDOUT: !192 = distinct !DISubprogram(name: "UnsafeMake", linkageName: "_CUnsafeMake.Slice.Core.d97fa01463b1e7d2", scope: null, file: !143, line: 31, type: !140, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !203)
// CHECK:STDOUT: !193 = !DILocalVariable(arg: 1, scope: !192, type: !10)
// CHECK:STDOUT: !194 = !DILocalVariable(arg: 2, scope: !192, type: !7)
// CHECK:STDOUT: !201 = !DILocation(line: 32, column: 12, scope: !192)
// CHECK:STDOUT: !202 = !DILocation(line: 32, column: 5, scope: !192)
// CHECK:STDOUT: !203 = !{!193, !194}
// CHECK:STDOUT: !204 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.f6ca4a6fb5d162e0", scope: null, file: !114, line: 64, type: !183, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !212)
// CHECK:STDOUT: !205 = !DILocalVariable(arg: 1, scope: !204, type: !7)
// CHECK:STDOUT: !209 = !DILocation(line: 66, column: 17, scope: !204)
// CHECK:STDOUT: !211 = !DILocation(line: 66, column: 5, scope: !204)
// CHECK:STDOUT: !212 = !{!205}
// CHECK:STDOUT: !213 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.9025b11fc94ef1f2", scope: null, file: !114, line: 59, type: !183, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !220)
// CHECK:STDOUT: !214 = !DILocalVariable(arg: 1, scope: !213, type: !7)
// CHECK:STDOUT: !219 = !DILocation(line: 59, column: 28, scope: !213)
// CHECK:STDOUT: !220 = !{!214}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'declared_owner.carbon'
// CHECK:STDOUT: source_filename = "declared_owner.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [48 x i8] c"carbon: Core.Buf size is negative; terminating\0A\00", align 1
// CHECK:STDOUT: @1 = private unnamed_addr constant [45 x i8] c"carbon: heap allocation failed; terminating\0A\00", align 1
// CHECK:STDOUT: @2 = private unnamed_addr constant [51 x i8] c"carbon: Core.Buf index out of bounds; terminating\0A\00", align 1
// CHECK:STDOUT: @const = internal constant i64 1
// CHECK:STDOUT: @const.anon = internal constant { ptr, i64 } { ptr @0, i64 47 }
// CHECK:STDOUT: @const.anon.1 = internal constant { ptr, i64 } { ptr @1, i64 44 }
// CHECK:STDOUT: @3 = private unnamed_addr constant [53 x i8] c"carbon: Core.Slice index out of bounds; terminating\0A\00", align 1
// CHECK:STDOUT: @4 = private unnamed_addr constant [62 x i8] c"carbon: Core.Slice.Subslice range out of bounds; terminating\0A\00", align 1
// CHECK:STDOUT: @const.anon.2 = internal constant { ptr, i64 } { ptr @3, i64 52 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.OwnerWithOp.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !223 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !226
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CG.Main(i64 %n) #0 !dbg !228 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca { { ptr, i64 } }, align 8, !dbg !233
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !233
// CHECK:STDOUT:   %.loc22_54.1.b = getelementptr inbounds nuw i8, ptr %o.var, i64 0, !dbg !235
// CHECK:STDOUT:   call void @_CMake.Buf.Core.d97fa01463b1e7d2(ptr %.loc22_54.1.b, i64 %n, i32 7), !dbg !236
// CHECK:STDOUT:   %.loc23_11.1.b = getelementptr inbounds nuw i8, ptr %o.var, i64 0, !dbg !238
// CHECK:STDOUT:   %Buf.Get.call = call i32 @_CGet.Buf.Core.d97fa01463b1e7d2(ptr %.loc23_11.1.b, i64 0), !dbg !238
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.184aa869921ca0dd(ptr %o.var), !dbg !233
// CHECK:STDOUT:   ret i32 %Buf.Get.call, !dbg !239
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.4ebbbc619da66348:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !241 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc22_3.1.b = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !243
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ccae35d2e7bc310a(ptr %.loc22_3.1.b), !dbg !243
// CHECK:STDOUT:   ret void, !dbg !243
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake.Buf.Core.d97fa01463b1e7d2(ptr sret({ ptr, i64 }) %return, i64 %size, i32 %fill) #0 !dbg !245 {
// CHECK:STDOUT:   %1 = alloca ptr, align 8, !dbg !256
// CHECK:STDOUT:   %2 = alloca i64, align 8, !dbg !268
// CHECK:STDOUT:   %temp = alloca ptr, align 8, !dbg !275
// CHECK:STDOUT:   %3 = icmp slt i64 %size, 0, !dbg !252
// CHECK:STDOUT:   br i1 %3, label %4, label %6, !dbg !253
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !254
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !254
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !254
// CHECK:STDOUT:   %5 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !254
// CHECK:STDOUT:   call void @abort(), !dbg !254
// CHECK:STDOUT:   br label %6, !dbg !255
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %4, %0
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !256
// CHECK:STDOUT:   %heap.bytes.mul = call { i64, i1 } @llvm.umul.with.overflow.i64(i64 %size, i64 4), !dbg !258
// CHECK:STDOUT:   %heap.bytes = extractvalue { i64, i1 } %heap.bytes.mul, 0, !dbg !258
// CHECK:STDOUT:   %heap.bytes.overflow = extractvalue { i64, i1 } %heap.bytes.mul, 1, !dbg !258
// CHECK:STDOUT:   %heap.bytes.is_zero = icmp eq i64 %heap.bytes, 0, !dbg !258
// CHECK:STDOUT:   %heap.bytes.nonzero = select i1 %heap.bytes.is_zero, i64 1, i64 %heap.bytes, !dbg !258
// CHECK:STDOUT:   %heap.block = call ptr @malloc(i64 %heap.bytes.nonzero), !dbg !258
// CHECK:STDOUT:   %heap.result = select i1 %heap.bytes.overflow, ptr null, ptr %heap.block, !dbg !258
// CHECK:STDOUT:   store ptr %heap.result, ptr %1, align 8, !dbg !256
// CHECK:STDOUT:   %7 = load ptr, ptr %1, align 8, !dbg !260
// CHECK:STDOUT:   %8 = icmp eq ptr %7, null, !dbg !261
// CHECK:STDOUT:   br i1 %8, label %9, label %11, !dbg !262
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %6
// CHECK:STDOUT:   %fail_stop.load1 = load { ptr, i64 }, ptr @const.anon.1, align 8, !dbg !263
// CHECK:STDOUT:   %fail_stop.ptr2 = extractvalue { ptr, i64 } %fail_stop.load1, 0, !dbg !263
// CHECK:STDOUT:   %fail_stop.size3 = extractvalue { ptr, i64 } %fail_stop.load1, 1, !dbg !263
// CHECK:STDOUT:   %10 = call i64 @write(i32 2, ptr %fail_stop.ptr2, i64 %fail_stop.size3), !dbg !263
// CHECK:STDOUT:   call void @abort(), !dbg !263
// CHECK:STDOUT:   br label %11, !dbg !264
// CHECK:STDOUT:
// CHECK:STDOUT: 11:                                               ; preds = %9, %6
// CHECK:STDOUT:   %12 = load ptr, ptr %1, align 8, !dbg !265
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %2), !dbg !268
// CHECK:STDOUT:   store i64 0, ptr %2, align 8, !dbg !268
// CHECK:STDOUT:   br label %13, !dbg !270
// CHECK:STDOUT:
// CHECK:STDOUT: 13:                                               ; preds = %16, %11
// CHECK:STDOUT:   %14 = load i64, ptr %2, align 8, !dbg !271
// CHECK:STDOUT:   %15 = icmp slt i64 %14, %size, !dbg !271
// CHECK:STDOUT:   br i1 %15, label %16, label %19, !dbg !270
// CHECK:STDOUT:
// CHECK:STDOUT: 16:                                               ; preds = %13
// CHECK:STDOUT:   %17 = load i64, ptr %2, align 8, !dbg !274
// CHECK:STDOUT:   %ptr.offset = getelementptr inbounds [4 x i8], ptr %12, i64 %17, !dbg !275
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !275
// CHECK:STDOUT:   store ptr %ptr.offset, ptr %temp, align 8, !dbg !275
// CHECK:STDOUT:   %18 = load ptr, ptr %temp, align 8, !dbg !275
// CHECK:STDOUT:   store i32 %fill, ptr %18, align 4, !dbg !276
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ab343450320fce02(ptr %temp), !dbg !275
// CHECK:STDOUT:   call void @"_COp.Int.e1be0ef58f3b95bf.Core:Inc.Core.9025b11fc94ef1f2"(ptr %2), !dbg !279
// CHECK:STDOUT:   br label %13, !dbg !280
// CHECK:STDOUT:
// CHECK:STDOUT: 19:                                               ; preds = %13
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !283
// CHECK:STDOUT:   store ptr %12, ptr %ptr, align 8, !dbg !283
// CHECK:STDOUT:   %size4 = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !283
// CHECK:STDOUT:   store i64 %size, ptr %size4, align 8, !dbg !283
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.62923448c2fc2415(ptr %1), !dbg !256
// CHECK:STDOUT:   ret void, !dbg !284
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Buf.Core.d97fa01463b1e7d2(ptr %self, i64 %i) #0 !dbg !286 {
// CHECK:STDOUT:   %temp = alloca { ptr, i64 }, align 8, !dbg !293
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !293
// CHECK:STDOUT:   call void @_CAsSlice.Buf.Core.d97fa01463b1e7d2(ptr %temp, ptr %self), !dbg !293
// CHECK:STDOUT:   %1 = call i32 @_CGet.Slice.Core.d97fa01463b1e7d2(ptr %temp, i64 %i), !dbg !293
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.fc1e4fa2e3e7eb14(ptr %temp), !dbg !293
// CHECK:STDOUT:   ret i32 %1, !dbg !295
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.184aa869921ca0dd(ptr %t) #0 !dbg !297 {
// CHECK:STDOUT:   call void @"_COp.OwnerWithOp.Main:DestroyImpl.Core"(ptr %t), !dbg !300
// CHECK:STDOUT:   call void @"_COp.4ebbbc619da66348:core.SubobjectDestroy.Core"(ptr %t), !dbg !301
// CHECK:STDOUT:   ret void, !dbg !302
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ccae35d2e7bc310a(ptr %t) #0 !dbg !304 {
// CHECK:STDOUT:   call void @"_COp.Buf.bb44557d40faee25.Core:DestroyImpl.Core.d97fa01463b1e7d2"(ptr %t), !dbg !307
// CHECK:STDOUT:   ret void, !dbg !309
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noreturn
// CHECK:STDOUT: declare void @abort() #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nocreateundeforpoison nofree nosync nounwind speculatable willreturn memory(none)
// CHECK:STDOUT: declare { i64, i1 } @llvm.umul.with.overflow.i64(i64, i64) #3
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @malloc(i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ab343450320fce02(ptr %t) #0 !dbg !311 {
// CHECK:STDOUT:   ret void, !dbg !316
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.Int.e1be0ef58f3b95bf.Core:Inc.Core.9025b11fc94ef1f2"(ptr %self) #0 !dbg !318 {
// CHECK:STDOUT:   %temp = alloca i64, align 8, !dbg !322
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !322
// CHECK:STDOUT:   store i64 1, ptr %temp, align 8, !dbg !322
// CHECK:STDOUT:   call void @"_COp:thunk:AddAssignWith.be8923d8bf94dd2c.Core:Int.e1be0ef58f3b95bf.Core:AddAssignWith.c0162510fe42c563.Core.4f1ebcfcc91b3dab"(ptr %self, i64 1), !dbg !321
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e118acacd93d250(ptr %temp), !dbg !322
// CHECK:STDOUT:   ret void, !dbg !323
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.62923448c2fc2415(ptr %t) #0 !dbg !325 {
// CHECK:STDOUT:   ret void, !dbg !330
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAsSlice.Buf.Core.d97fa01463b1e7d2(ptr sret({ ptr, i64 }) %return, ptr %self) #0 !dbg !332 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !337
// CHECK:STDOUT:   %1 = load ptr, ptr %ptr, align 8, !dbg !337
// CHECK:STDOUT:   %size = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !338
// CHECK:STDOUT:   %2 = load i64, ptr %size, align 8, !dbg !338
// CHECK:STDOUT:   call void @_CUnsafeMake.Slice.Core.d97fa01463b1e7d2(ptr %return, ptr %1, i64 %2), !dbg !339
// CHECK:STDOUT:   ret void, !dbg !340
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Slice.Core.d97fa01463b1e7d2(ptr %self, i64 %i) #0 !dbg !342 {
// CHECK:STDOUT:   %temp = alloca ptr, align 8, !dbg !357
// CHECK:STDOUT:   %1 = icmp slt i64 %i, 0, !dbg !349
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !349
// CHECK:STDOUT:   br i1 %2, label %3, label %6, !dbg !349
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %size = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !351
// CHECK:STDOUT:   %4 = load i64, ptr %size, align 8, !dbg !351
// CHECK:STDOUT:   %5 = icmp sge i64 %i, %4, !dbg !350
// CHECK:STDOUT:   br label %6, !dbg !349
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %3, %0
// CHECK:STDOUT:   %7 = phi i1 [ true, %0 ], [ %5, %3 ]
// CHECK:STDOUT:   br i1 %7, label %8, label %10, !dbg !352
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %6
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon.2, align 8, !dbg !353
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !353
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !353
// CHECK:STDOUT:   %9 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !353
// CHECK:STDOUT:   call void @abort(), !dbg !353
// CHECK:STDOUT:   br label %10, !dbg !354
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %8, %6
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !355
// CHECK:STDOUT:   %11 = load ptr, ptr %ptr, align 8, !dbg !355
// CHECK:STDOUT:   %ptr.offset = getelementptr inbounds [4 x i8], ptr %11, i64 %i, !dbg !357
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !357
// CHECK:STDOUT:   store ptr %ptr.offset, ptr %temp, align 8, !dbg !357
// CHECK:STDOUT:   %12 = load ptr, ptr %temp, align 8, !dbg !357
// CHECK:STDOUT:   %13 = load i32, ptr %12, align 4, !dbg !358
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ab343450320fce02(ptr %temp), !dbg !357
// CHECK:STDOUT:   ret i32 %13, !dbg !359
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.fc1e4fa2e3e7eb14(ptr %t) #0 !dbg !361 {
// CHECK:STDOUT:   ret void, !dbg !366
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.Buf.bb44557d40faee25.Core:DestroyImpl.Core.d97fa01463b1e7d2"(ptr %self) #0 !dbg !368 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !371
// CHECK:STDOUT:   %1 = load ptr, ptr %ptr, align 8, !dbg !371
// CHECK:STDOUT:   call void @free(ptr %1), !dbg !372
// CHECK:STDOUT:   ret void, !dbg !373
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp:thunk:AddAssignWith.be8923d8bf94dd2c.Core:Int.e1be0ef58f3b95bf.Core:AddAssignWith.c0162510fe42c563.Core.4f1ebcfcc91b3dab"(ptr %self, i64 %other) #4 !dbg !375 {
// CHECK:STDOUT:   %temp = alloca i64, align 8, !dbg !379
// CHECK:STDOUT:   %1 = call i64 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.f6ca4a6fb5d162e0"(i64 %other), !dbg !379
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !379
// CHECK:STDOUT:   store i64 %1, ptr %temp, align 8, !dbg !379
// CHECK:STDOUT:   %2 = load i64, ptr %temp, align 8, !dbg !379
// CHECK:STDOUT:   %3 = load i64, ptr %self, align 8, !dbg !379
// CHECK:STDOUT:   %4 = add i64 %3, %2, !dbg !379
// CHECK:STDOUT:   store i64 %4, ptr %self, align 8, !dbg !379
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e118acacd93d250(ptr %temp), !dbg !379
// CHECK:STDOUT:   ret void, !dbg !379
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e118acacd93d250(ptr %t) #0 !dbg !381 {
// CHECK:STDOUT:   ret void, !dbg !386
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CUnsafeMake.Slice.Core.d97fa01463b1e7d2(ptr sret({ ptr, i64 }) %return, ptr %p, i64 %size) #0 !dbg !388 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !397
// CHECK:STDOUT:   store ptr %p, ptr %ptr, align 8, !dbg !397
// CHECK:STDOUT:   %size1 = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !397
// CHECK:STDOUT:   store i64 %size, ptr %size1, align 8, !dbg !397
// CHECK:STDOUT:   ret void, !dbg !398
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @free(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.f6ca4a6fb5d162e0"(i64 %self) #0 !dbg !400 {
// CHECK:STDOUT:   %temp = alloca i64, align 8, !dbg !405
// CHECK:STDOUT:   %1 = call i64 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.9025b11fc94ef1f2"(i64 %self), !dbg !405
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !405
// CHECK:STDOUT:   store i64 %1, ptr %temp, align 8, !dbg !405
// CHECK:STDOUT:   %2 = load i64, ptr %temp, align 8, !dbg !405
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e118acacd93d250(ptr %temp), !dbg !405
// CHECK:STDOUT:   ret i64 %2, !dbg !407
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.9025b11fc94ef1f2"(i64 %self) #0 !dbg !409 {
// CHECK:STDOUT:   ret i64 %self, !dbg !415
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @write, { 0, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @abort, { 0, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.7e118acacd93d250, { 0, 2, 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #2 = { noreturn }
// CHECK:STDOUT: attributes #3 = { nocallback nocreateundeforpoison nofree nosync nounwind speculatable willreturn memory(none) }
// CHECK:STDOUT: attributes #4 = { alwaysinline nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!222}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !{!6, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !11 = !{null, !10}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !22 = !{!10, !7, !6}
// CHECK:STDOUT: !23 = !DISubroutineType(types: !22)
// CHECK:STDOUT: !26 = !{!6, !10, !7}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !35 = !DIFile(filename: "{{.*}}/prelude/types/buf.carbon", directory: "")
// CHECK:STDOUT: !71 = !{null, !7}
// CHECK:STDOUT: !72 = !DISubroutineType(types: !71)
// CHECK:STDOUT: !87 = !{!10, !10}
// CHECK:STDOUT: !88 = !DISubroutineType(types: !87)
// CHECK:STDOUT: !92 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !114 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !120 = !{null, !7, !7}
// CHECK:STDOUT: !121 = !DISubroutineType(types: !120)
// CHECK:STDOUT: !139 = !{!10, !10, !7}
// CHECK:STDOUT: !140 = !DISubroutineType(types: !139)
// CHECK:STDOUT: !143 = !DIFile(filename: "{{.*}}/prelude/types/slice.carbon", directory: "")
// CHECK:STDOUT: !182 = !{!7, !7}
// CHECK:STDOUT: !183 = !DISubroutineType(types: !182)
// CHECK:STDOUT: !221 = !DIFile(filename: "declared_owner.carbon", directory: "")
// CHECK:STDOUT: !222 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !221, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !223 = distinct !DISubprogram(name: "Op", linkageName: "_COp.OwnerWithOp.Main:DestroyImpl.Core", scope: null, file: !221, line: 17, type: !12, spFlags: DISPFlagDefinition, unit: !222, retainedNodes: !227)
// CHECK:STDOUT: !224 = !DILocalVariable(arg: 1, scope: !223, type: !10)
// CHECK:STDOUT: !226 = !DILocation(line: 17, column: 5, scope: !223)
// CHECK:STDOUT: !227 = !{!224}
// CHECK:STDOUT: !228 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main", scope: null, file: !221, line: 21, type: !9, spFlags: DISPFlagDefinition, unit: !222, retainedNodes: !240)
// CHECK:STDOUT: !229 = !DILocalVariable(arg: 1, scope: !228, type: !7)
// CHECK:STDOUT: !233 = !DILocation(line: 22, column: 3, scope: !228)
// CHECK:STDOUT: !235 = !DILocation(line: 22, column: 24, scope: !228)
// CHECK:STDOUT: !236 = !DILocation(line: 22, column: 30, scope: !228)
// CHECK:STDOUT: !238 = !DILocation(line: 23, column: 10, scope: !228)
// CHECK:STDOUT: !239 = !DILocation(line: 23, column: 3, scope: !228)
// CHECK:STDOUT: !240 = !{!229}
// CHECK:STDOUT: !241 = distinct !DISubprogram(name: "Op", linkageName: "_COp.4ebbbc619da66348:core.SubobjectDestroy.Core", scope: null, file: !221, line: 22, type: !12, spFlags: DISPFlagDefinition, unit: !222, retainedNodes: !244)
// CHECK:STDOUT: !242 = !DILocalVariable(arg: 1, scope: !241, type: !10)
// CHECK:STDOUT: !243 = !DILocation(line: 22, column: 3, scope: !241)
// CHECK:STDOUT: !244 = !{!242}
// CHECK:STDOUT: !245 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Buf.Core.d97fa01463b1e7d2", scope: null, file: !35, line: 28, type: !23, spFlags: DISPFlagDefinition, unit: !222, retainedNodes: !285)
// CHECK:STDOUT: !246 = !DILocalVariable(arg: 1, scope: !245, type: !7)
// CHECK:STDOUT: !247 = !DILocalVariable(arg: 2, scope: !245, type: !6)
// CHECK:STDOUT: !252 = !DILocation(line: 29, column: 9, scope: !245)
// CHECK:STDOUT: !253 = !DILocation(line: 29, column: 8, scope: !245)
// CHECK:STDOUT: !254 = !DILocation(line: 30, column: 7, scope: !245)
// CHECK:STDOUT: !255 = !DILocation(line: 29, column: 5, scope: !245)
// CHECK:STDOUT: !256 = !DILocation(line: 32, column: 5, scope: !245)
// CHECK:STDOUT: !258 = !DILocation(line: 32, column: 38, scope: !245)
// CHECK:STDOUT: !260 = !DILocation(line: 33, column: 23, scope: !245)
// CHECK:STDOUT: !261 = !DILocation(line: 33, column: 9, scope: !245)
// CHECK:STDOUT: !262 = !DILocation(line: 33, column: 8, scope: !245)
// CHECK:STDOUT: !263 = !DILocation(line: 34, column: 7, scope: !245)
// CHECK:STDOUT: !264 = !DILocation(line: 33, column: 5, scope: !245)
// CHECK:STDOUT: !265 = !DILocation(line: 36, column: 19, scope: !245)
// CHECK:STDOUT: !268 = !DILocation(line: 37, column: 5, scope: !245)
// CHECK:STDOUT: !270 = !DILocation(line: 38, column: 11, scope: !245)
// CHECK:STDOUT: !271 = !DILocation(line: 38, column: 12, scope: !245)
// CHECK:STDOUT: !274 = !DILocation(line: 39, column: 27, scope: !245)
// CHECK:STDOUT: !275 = !DILocation(line: 39, column: 8, scope: !245)
// CHECK:STDOUT: !276 = !DILocation(line: 39, column: 7, scope: !245)
// CHECK:STDOUT: !279 = !DILocation(line: 40, column: 7, scope: !245)
// CHECK:STDOUT: !280 = !DILocation(line: 38, column: 5, scope: !245)
// CHECK:STDOUT: !283 = !DILocation(line: 42, column: 12, scope: !245)
// CHECK:STDOUT: !284 = !DILocation(line: 42, column: 5, scope: !245)
// CHECK:STDOUT: !285 = !{!246, !247}
// CHECK:STDOUT: !286 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Buf.Core.d97fa01463b1e7d2", scope: null, file: !35, line: 45, type: !27, spFlags: DISPFlagDefinition, unit: !222, retainedNodes: !296)
// CHECK:STDOUT: !287 = !DILocalVariable(arg: 1, scope: !286, type: !10)
// CHECK:STDOUT: !288 = !DILocalVariable(arg: 2, scope: !286, type: !7)
// CHECK:STDOUT: !293 = !DILocation(line: 45, column: 38, scope: !286)
// CHECK:STDOUT: !295 = !DILocation(line: 45, column: 31, scope: !286)
// CHECK:STDOUT: !296 = !{!287, !288}
// CHECK:STDOUT: !297 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.184aa869921ca0dd", scope: null, file: !92, line: 32, type: !12, spFlags: DISPFlagDefinition, unit: !222, retainedNodes: !303)
// CHECK:STDOUT: !298 = !DILocalVariable(arg: 1, scope: !297, type: !10)
// CHECK:STDOUT: !300 = !DILocation(line: 33, column: 5, scope: !297)
// CHECK:STDOUT: !301 = !DILocation(line: 34, column: 5, scope: !297)
// CHECK:STDOUT: !302 = !DILocation(line: 32, column: 1, scope: !297)
// CHECK:STDOUT: !303 = !{!298}
// CHECK:STDOUT: !304 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ccae35d2e7bc310a", scope: null, file: !92, line: 32, type: !12, spFlags: DISPFlagDefinition, unit: !222, retainedNodes: !310)
// CHECK:STDOUT: !305 = !DILocalVariable(arg: 1, scope: !304, type: !10)
// CHECK:STDOUT: !307 = !DILocation(line: 33, column: 5, scope: !304)
// CHECK:STDOUT: !309 = !DILocation(line: 32, column: 1, scope: !304)
// CHECK:STDOUT: !310 = !{!305}
// CHECK:STDOUT: !311 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ab343450320fce02", scope: null, file: !92, line: 32, type: !12, spFlags: DISPFlagDefinition, unit: !222, retainedNodes: !317)
// CHECK:STDOUT: !312 = !DILocalVariable(arg: 1, scope: !311, type: !10)
// CHECK:STDOUT: !316 = !DILocation(line: 32, column: 1, scope: !311)
// CHECK:STDOUT: !317 = !{!312}
// CHECK:STDOUT: !318 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Int.e1be0ef58f3b95bf.Core:Inc.Core.9025b11fc94ef1f2", scope: null, file: !114, line: 396, type: !72, spFlags: DISPFlagDefinition, unit: !222, retainedNodes: !324)
// CHECK:STDOUT: !319 = !DILocalVariable(arg: 1, scope: !318, type: !7)
// CHECK:STDOUT: !321 = !DILocation(line: 398, column: 5, scope: !318)
// CHECK:STDOUT: !322 = !DILocation(line: 398, column: 13, scope: !318)
// CHECK:STDOUT: !323 = !DILocation(line: 396, column: 3, scope: !318)
// CHECK:STDOUT: !324 = !{!319}
// CHECK:STDOUT: !325 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.62923448c2fc2415", scope: null, file: !92, line: 32, type: !12, spFlags: DISPFlagDefinition, unit: !222, retainedNodes: !331)
// CHECK:STDOUT: !326 = !DILocalVariable(arg: 1, scope: !325, type: !10)
// CHECK:STDOUT: !330 = !DILocation(line: 32, column: 1, scope: !325)
// CHECK:STDOUT: !331 = !{!326}
// CHECK:STDOUT: !332 = distinct !DISubprogram(name: "AsSlice", linkageName: "_CAsSlice.Buf.Core.d97fa01463b1e7d2", scope: null, file: !35, line: 54, type: !88, spFlags: DISPFlagDefinition, unit: !222, retainedNodes: !341)
// CHECK:STDOUT: !333 = !DILocalVariable(arg: 1, scope: !332, type: !10)
// CHECK:STDOUT: !337 = !DILocation(line: 55, column: 32, scope: !332)
// CHECK:STDOUT: !338 = !DILocation(line: 55, column: 42, scope: !332)
// CHECK:STDOUT: !339 = !DILocation(line: 55, column: 12, scope: !332)
// CHECK:STDOUT: !340 = !DILocation(line: 55, column: 5, scope: !332)
// CHECK:STDOUT: !341 = !{!333}
// CHECK:STDOUT: !342 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Slice.Core.d97fa01463b1e7d2", scope: null, file: !143, line: 39, type: !27, spFlags: DISPFlagDefinition, unit: !222, retainedNodes: !360)
// CHECK:STDOUT: !343 = !DILocalVariable(arg: 1, scope: !342, type: !10)
// CHECK:STDOUT: !344 = !DILocalVariable(arg: 2, scope: !342, type: !7)
// CHECK:STDOUT: !349 = !DILocation(line: 40, column: 9, scope: !342)
// CHECK:STDOUT: !350 = !DILocation(line: 40, column: 18, scope: !342)
// CHECK:STDOUT: !351 = !DILocation(line: 40, column: 23, scope: !342)
// CHECK:STDOUT: !352 = !DILocation(line: 40, column: 8, scope: !342)
// CHECK:STDOUT: !353 = !DILocation(line: 41, column: 7, scope: !342)
// CHECK:STDOUT: !354 = !DILocation(line: 40, column: 5, scope: !342)
// CHECK:STDOUT: !355 = !DILocation(line: 43, column: 27, scope: !342)
// CHECK:STDOUT: !357 = !DILocation(line: 43, column: 13, scope: !342)
// CHECK:STDOUT: !358 = !DILocation(line: 43, column: 12, scope: !342)
// CHECK:STDOUT: !359 = !DILocation(line: 43, column: 5, scope: !342)
// CHECK:STDOUT: !360 = !{!343, !344}
// CHECK:STDOUT: !361 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.fc1e4fa2e3e7eb14", scope: null, file: !92, line: 32, type: !12, spFlags: DISPFlagDefinition, unit: !222, retainedNodes: !367)
// CHECK:STDOUT: !362 = !DILocalVariable(arg: 1, scope: !361, type: !10)
// CHECK:STDOUT: !366 = !DILocation(line: 32, column: 1, scope: !361)
// CHECK:STDOUT: !367 = !{!362}
// CHECK:STDOUT: !368 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Buf.bb44557d40faee25.Core:DestroyImpl.Core.d97fa01463b1e7d2", scope: null, file: !35, line: 59, type: !12, spFlags: DISPFlagDefinition, unit: !222, retainedNodes: !374)
// CHECK:STDOUT: !369 = !DILocalVariable(arg: 1, scope: !368, type: !10)
// CHECK:STDOUT: !371 = !DILocation(line: 59, column: 32, scope: !368)
// CHECK:STDOUT: !372 = !DILocation(line: 59, column: 23, scope: !368)
// CHECK:STDOUT: !373 = !DILocation(line: 59, column: 5, scope: !368)
// CHECK:STDOUT: !374 = !{!369}
// CHECK:STDOUT: !375 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:AddAssignWith.be8923d8bf94dd2c.Core:Int.e1be0ef58f3b95bf.Core:AddAssignWith.c0162510fe42c563.Core.4f1ebcfcc91b3dab", scope: null, file: !114, line: 331, type: !121, spFlags: DISPFlagDefinition, unit: !222, retainedNodes: !380)
// CHECK:STDOUT: !376 = !DILocalVariable(arg: 1, scope: !375, type: !7)
// CHECK:STDOUT: !377 = !DILocalVariable(arg: 2, scope: !375, type: !7)
// CHECK:STDOUT: !379 = !DILocation(line: 331, column: 3, scope: !375)
// CHECK:STDOUT: !380 = !{!376, !377}
// CHECK:STDOUT: !381 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e118acacd93d250", scope: null, file: !92, line: 32, type: !72, spFlags: DISPFlagDefinition, unit: !222, retainedNodes: !387)
// CHECK:STDOUT: !382 = !DILocalVariable(arg: 1, scope: !381, type: !7)
// CHECK:STDOUT: !386 = !DILocation(line: 32, column: 1, scope: !381)
// CHECK:STDOUT: !387 = !{!382}
// CHECK:STDOUT: !388 = distinct !DISubprogram(name: "UnsafeMake", linkageName: "_CUnsafeMake.Slice.Core.d97fa01463b1e7d2", scope: null, file: !143, line: 31, type: !140, spFlags: DISPFlagDefinition, unit: !222, retainedNodes: !399)
// CHECK:STDOUT: !389 = !DILocalVariable(arg: 1, scope: !388, type: !10)
// CHECK:STDOUT: !390 = !DILocalVariable(arg: 2, scope: !388, type: !7)
// CHECK:STDOUT: !397 = !DILocation(line: 32, column: 12, scope: !388)
// CHECK:STDOUT: !398 = !DILocation(line: 32, column: 5, scope: !388)
// CHECK:STDOUT: !399 = !{!389, !390}
// CHECK:STDOUT: !400 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.f6ca4a6fb5d162e0", scope: null, file: !114, line: 64, type: !183, spFlags: DISPFlagDefinition, unit: !222, retainedNodes: !408)
// CHECK:STDOUT: !401 = !DILocalVariable(arg: 1, scope: !400, type: !7)
// CHECK:STDOUT: !405 = !DILocation(line: 66, column: 17, scope: !400)
// CHECK:STDOUT: !407 = !DILocation(line: 66, column: 5, scope: !400)
// CHECK:STDOUT: !408 = !{!401}
// CHECK:STDOUT: !409 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.9025b11fc94ef1f2", scope: null, file: !114, line: 59, type: !183, spFlags: DISPFlagDefinition, unit: !222, retainedNodes: !416)
// CHECK:STDOUT: !410 = !DILocalVariable(arg: 1, scope: !409, type: !7)
// CHECK:STDOUT: !415 = !DILocation(line: 59, column: 28, scope: !409)
// CHECK:STDOUT: !416 = !{!410}
// CHECK:STDOUT:
