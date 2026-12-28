// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/slice/buf.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/slice/buf.carbon

// Fork (SL-1, fork/slices/plan.md §4.A): `Core.Buf(T)` over `malloc`/`free`.
// Predicted: `call ptr @malloc`, `icmp eq ptr ..., null` (`PointerIsNull`),
// the fill loop (`store i32 %fill`), and `call void @free(ptr ...)` inside the
// destroy specific called at `F`'s exit (risk R-12).

fn F(n: i64) -> i32 {
  var b: Core.Buf(i32) = Core.Buf(i32).Make(n, 7);
  b.Set(0, 9);
  return b[0] + b.Get(1);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'buf.carbon'
// CHECK:STDOUT: source_filename = "buf.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [48 x i8] c"carbon: Core.Buf size is negative; terminating\0A\00", align 1
// CHECK:STDOUT: @1 = private unnamed_addr constant [45 x i8] c"carbon: heap allocation failed; terminating\0A\00", align 1
// CHECK:STDOUT: @2 = private unnamed_addr constant [51 x i8] c"carbon: Core.Buf index out of bounds; terminating\0A\00", align 1
// CHECK:STDOUT: @const.anon = internal constant { ptr, i64 } { ptr @0, i64 47 }
// CHECK:STDOUT: @const.anon.1 = internal constant { ptr, i64 } { ptr @1, i64 44 }
// CHECK:STDOUT: @const.anon.2 = internal constant { ptr, i64 } { ptr @2, i64 50 }
// CHECK:STDOUT: @3 = private unnamed_addr constant [53 x i8] c"carbon: Core.Slice index out of bounds; terminating\0A\00", align 1
// CHECK:STDOUT: @4 = private unnamed_addr constant [62 x i8] c"carbon: Core.Slice.Subslice range out of bounds; terminating\0A\00", align 1
// CHECK:STDOUT: @const.anon.3 = internal constant { ptr, i64 } { ptr @3, i64 52 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CF.Main(i64 %n) #0 !dbg !10 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca { ptr, i64 }, align 8, !dbg !15
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !15
// CHECK:STDOUT:   call void @_CMake.Buf.Core.74d5c2f013648d33(ptr %b.var, i64 %n, i32 7), !dbg !17
// CHECK:STDOUT:   call void @_CSet.Buf.Core.74d5c2f013648d33(ptr %b.var, i64 0, i32 9), !dbg !22
// CHECK:STDOUT:   %Buf.as.IndirectIndexWith.impl.Ref.call = call ptr @"_CRef.Buf.535cb57531807375.Core:IndirectIndexWith.91c23f20d9f8e694.Core.74d5c2f013648d33"(ptr %b.var, i64 0), !dbg !25
// CHECK:STDOUT:   %Buf.Get.call = call i32 @_CGet.Buf.Core.74d5c2f013648d33(ptr %b.var, i64 1), !dbg !28
// CHECK:STDOUT:   %.loc21_13 = load i32, ptr %Buf.as.IndirectIndexWith.impl.Ref.call, align 4, !dbg !25
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc21_13, %Buf.Get.call, !dbg !25
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.766b9caebf6dd440(ptr %b.var), !dbg !15
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !33
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake.Buf.Core.74d5c2f013648d33(ptr sret({ ptr, i64 }) %return, i64 %size, i32 %fill) #0 !dbg !37 {
// CHECK:STDOUT:   %1 = alloca ptr, align 8, !dbg !48
// CHECK:STDOUT:   %2 = alloca i64, align 8, !dbg !60
// CHECK:STDOUT:   %3 = icmp slt i64 %size, 0, !dbg !44
// CHECK:STDOUT:   br i1 %3, label %4, label %6, !dbg !45
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !46
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !46
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !46
// CHECK:STDOUT:   %5 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !46
// CHECK:STDOUT:   call void @abort(), !dbg !46
// CHECK:STDOUT:   br label %6, !dbg !47
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %4, %0
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !48
// CHECK:STDOUT:   %heap.bytes.mul = call { i64, i1 } @llvm.umul.with.overflow.i64(i64 %size, i64 4), !dbg !50
// CHECK:STDOUT:   %heap.bytes = extractvalue { i64, i1 } %heap.bytes.mul, 0, !dbg !50
// CHECK:STDOUT:   %heap.bytes.overflow = extractvalue { i64, i1 } %heap.bytes.mul, 1, !dbg !50
// CHECK:STDOUT:   %heap.bytes.is_zero = icmp eq i64 %heap.bytes, 0, !dbg !50
// CHECK:STDOUT:   %heap.bytes.nonzero = select i1 %heap.bytes.is_zero, i64 1, i64 %heap.bytes, !dbg !50
// CHECK:STDOUT:   %heap.block = call ptr @malloc(i64 %heap.bytes.nonzero), !dbg !50
// CHECK:STDOUT:   %heap.result = select i1 %heap.bytes.overflow, ptr null, ptr %heap.block, !dbg !50
// CHECK:STDOUT:   store ptr %heap.result, ptr %1, align 8, !dbg !48
// CHECK:STDOUT:   %7 = load ptr, ptr %1, align 8, !dbg !52
// CHECK:STDOUT:   %8 = icmp eq ptr %7, null, !dbg !53
// CHECK:STDOUT:   br i1 %8, label %9, label %11, !dbg !54
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %6
// CHECK:STDOUT:   %fail_stop.load1 = load { ptr, i64 }, ptr @const.anon.1, align 8, !dbg !55
// CHECK:STDOUT:   %fail_stop.ptr2 = extractvalue { ptr, i64 } %fail_stop.load1, 0, !dbg !55
// CHECK:STDOUT:   %fail_stop.size3 = extractvalue { ptr, i64 } %fail_stop.load1, 1, !dbg !55
// CHECK:STDOUT:   %10 = call i64 @write(i32 2, ptr %fail_stop.ptr2, i64 %fail_stop.size3), !dbg !55
// CHECK:STDOUT:   call void @abort(), !dbg !55
// CHECK:STDOUT:   br label %11, !dbg !56
// CHECK:STDOUT:
// CHECK:STDOUT: 11:                                               ; preds = %9, %6
// CHECK:STDOUT:   %12 = load ptr, ptr %1, align 8, !dbg !57
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %2), !dbg !60
// CHECK:STDOUT:   store i64 0, ptr %2, align 8, !dbg !60
// CHECK:STDOUT:   br label %13, !dbg !62
// CHECK:STDOUT:
// CHECK:STDOUT: 13:                                               ; preds = %16, %11
// CHECK:STDOUT:   %14 = load i64, ptr %2, align 8, !dbg !63
// CHECK:STDOUT:   %15 = icmp slt i64 %14, %size, !dbg !63
// CHECK:STDOUT:   br i1 %15, label %16, label %18, !dbg !62
// CHECK:STDOUT:
// CHECK:STDOUT: 16:                                               ; preds = %13
// CHECK:STDOUT:   %17 = load i64, ptr %2, align 8, !dbg !66
// CHECK:STDOUT:   %ptr.offset = getelementptr inbounds [4 x i8], ptr %12, i64 %17, !dbg !67
// CHECK:STDOUT:   store i32 %fill, ptr %ptr.offset, align 4, !dbg !68
// CHECK:STDOUT:   call void @"_COp.Int.9452f4c51951679b.Core:Inc.Core.9025b11fc94ef1f2"(ptr %2), !dbg !71
// CHECK:STDOUT:   br label %13, !dbg !74
// CHECK:STDOUT:
// CHECK:STDOUT: 18:                                               ; preds = %13
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !77
// CHECK:STDOUT:   store ptr %12, ptr %ptr, align 8, !dbg !77
// CHECK:STDOUT:   %size4 = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !77
// CHECK:STDOUT:   store i64 %size, ptr %size4, align 8, !dbg !77
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ea56896bc5ba835b(ptr %1), !dbg !48
// CHECK:STDOUT:   ret void, !dbg !78
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSet.Buf.Core.74d5c2f013648d33(ptr %self, i64 %i, i32 %value) #0 !dbg !80 {
// CHECK:STDOUT:   %1 = icmp slt i64 %i, 0, !dbg !87
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !87
// CHECK:STDOUT:   br i1 %2, label %3, label %6, !dbg !87
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %size = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !89
// CHECK:STDOUT:   %4 = load i64, ptr %size, align 8, !dbg !89
// CHECK:STDOUT:   %5 = icmp sge i64 %i, %4, !dbg !88
// CHECK:STDOUT:   br label %6, !dbg !87
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %3, %0
// CHECK:STDOUT:   %7 = phi i1 [ true, %0 ], [ %5, %3 ]
// CHECK:STDOUT:   br i1 %7, label %8, label %10, !dbg !90
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %6
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon.2, align 8, !dbg !91
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !91
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !91
// CHECK:STDOUT:   %9 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !91
// CHECK:STDOUT:   call void @abort(), !dbg !91
// CHECK:STDOUT:   br label %10, !dbg !92
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %8, %6
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !93
// CHECK:STDOUT:   %11 = load ptr, ptr %ptr, align 8, !dbg !93
// CHECK:STDOUT:   %ptr.offset = getelementptr inbounds [4 x i8], ptr %11, i64 %i, !dbg !95
// CHECK:STDOUT:   store i32 %value, ptr %ptr.offset, align 4, !dbg !96
// CHECK:STDOUT:   ret void, !dbg !98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_CRef.Buf.535cb57531807375.Core:IndirectIndexWith.91c23f20d9f8e694.Core.74d5c2f013648d33"(ptr %self, i64 %subscript) #0 !dbg !100 {
// CHECK:STDOUT:   %temp = alloca { ptr, i64 }, align 8, !dbg !115
// CHECK:STDOUT:   %1 = icmp slt i64 %subscript, 0, !dbg !107
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !107
// CHECK:STDOUT:   br i1 %2, label %3, label %6, !dbg !107
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %4 = call i64 @_CSize.Buf.Core.74d5c2f013648d33(ptr %self), !dbg !109
// CHECK:STDOUT:   %5 = icmp sge i64 %subscript, %4, !dbg !108
// CHECK:STDOUT:   br label %6, !dbg !107
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %3, %0
// CHECK:STDOUT:   %7 = phi i1 [ true, %0 ], [ %5, %3 ]
// CHECK:STDOUT:   br i1 %7, label %8, label %10, !dbg !112
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %6
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon.2, align 8, !dbg !113
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !113
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !113
// CHECK:STDOUT:   %9 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !113
// CHECK:STDOUT:   call void @abort(), !dbg !113
// CHECK:STDOUT:   br label %10, !dbg !114
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %8, %6
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !115
// CHECK:STDOUT:   call void @_CAsSlice.Buf.Core.74d5c2f013648d33(ptr %temp, ptr %self), !dbg !115
// CHECK:STDOUT:   %11 = call ptr @_CData.Slice.Core.74d5c2f013648d33(ptr %temp), !dbg !115
// CHECK:STDOUT:   %ptr.offset = getelementptr inbounds [4 x i8], ptr %11, i64 %subscript, !dbg !119
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ad6e0ba2e791d9ed(ptr %temp), !dbg !115
// CHECK:STDOUT:   ret ptr %ptr.offset, !dbg !121
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Buf.Core.74d5c2f013648d33(ptr %self, i64 %i) #0 !dbg !123 {
// CHECK:STDOUT:   %temp = alloca { ptr, i64 }, align 8, !dbg !130
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !130
// CHECK:STDOUT:   call void @_CAsSlice.Buf.Core.74d5c2f013648d33(ptr %temp, ptr %self), !dbg !130
// CHECK:STDOUT:   %1 = call i32 @_CGet.Slice.Core.74d5c2f013648d33(ptr %temp, i64 %i), !dbg !130
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ad6e0ba2e791d9ed(ptr %temp), !dbg !130
// CHECK:STDOUT:   ret i32 %1, !dbg !132
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.766b9caebf6dd440(ptr %t) #0 !dbg !135 {
// CHECK:STDOUT:   call void @"_COp.Buf.535cb57531807375.Core:DestroyImpl.Core.74d5c2f013648d33"(ptr %t), !dbg !138
// CHECK:STDOUT:   ret void, !dbg !140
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
// CHECK:STDOUT: define linkonce_odr void @"_COp.Int.9452f4c51951679b.Core:Inc.Core.9025b11fc94ef1f2"(ptr %self) #0 !dbg !143 {
// CHECK:STDOUT:   call void @"_COp:thunk:AddAssignWith.f3dbcb0eb30bf912.Core:Int.9452f4c51951679b.Core:AddAssignWith.8205c6f102d77a32.Core.5268e23b1dcfa488"(ptr %self, i64 1), !dbg !146
// CHECK:STDOUT:   ret void, !dbg !149
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ea56896bc5ba835b(ptr %t) #0 !dbg !151 {
// CHECK:STDOUT:   ret void, !dbg !156
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSize.Buf.Core.74d5c2f013648d33(ptr %self) #0 !dbg !158 {
// CHECK:STDOUT:   %size = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !163
// CHECK:STDOUT:   %1 = load i64, ptr %size, align 8, !dbg !163
// CHECK:STDOUT:   ret i64 %1, !dbg !164
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAsSlice.Buf.Core.74d5c2f013648d33(ptr sret({ ptr, i64 }) %return, ptr %self) #0 !dbg !166 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !171
// CHECK:STDOUT:   %1 = load ptr, ptr %ptr, align 8, !dbg !171
// CHECK:STDOUT:   %size = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !172
// CHECK:STDOUT:   %2 = load i64, ptr %size, align 8, !dbg !172
// CHECK:STDOUT:   call void @_CUnsafeMake.Slice.Core.74d5c2f013648d33(ptr %return, ptr %1, i64 %2), !dbg !173
// CHECK:STDOUT:   ret void, !dbg !174
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @_CData.Slice.Core.74d5c2f013648d33(ptr %self) #0 !dbg !177 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !182
// CHECK:STDOUT:   %1 = load ptr, ptr %ptr, align 8, !dbg !182
// CHECK:STDOUT:   ret ptr %1, !dbg !183
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ad6e0ba2e791d9ed(ptr %t) #0 !dbg !185 {
// CHECK:STDOUT:   ret void, !dbg !190
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Slice.Core.74d5c2f013648d33(ptr %self, i64 %i) #0 !dbg !192 {
// CHECK:STDOUT:   %1 = icmp slt i64 %i, 0, !dbg !199
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !199
// CHECK:STDOUT:   br i1 %2, label %3, label %6, !dbg !199
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %size = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !201
// CHECK:STDOUT:   %4 = load i64, ptr %size, align 8, !dbg !201
// CHECK:STDOUT:   %5 = icmp sge i64 %i, %4, !dbg !200
// CHECK:STDOUT:   br label %6, !dbg !199
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %3, %0
// CHECK:STDOUT:   %7 = phi i1 [ true, %0 ], [ %5, %3 ]
// CHECK:STDOUT:   br i1 %7, label %8, label %10, !dbg !202
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %6
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon.3, align 8, !dbg !203
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !203
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !203
// CHECK:STDOUT:   %9 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !203
// CHECK:STDOUT:   call void @abort(), !dbg !203
// CHECK:STDOUT:   br label %10, !dbg !204
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %8, %6
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !205
// CHECK:STDOUT:   %11 = load ptr, ptr %ptr, align 8, !dbg !205
// CHECK:STDOUT:   %ptr.offset = getelementptr inbounds [4 x i8], ptr %11, i64 %i, !dbg !207
// CHECK:STDOUT:   %12 = load i32, ptr %ptr.offset, align 4, !dbg !208
// CHECK:STDOUT:   ret i32 %12, !dbg !209
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.Buf.535cb57531807375.Core:DestroyImpl.Core.74d5c2f013648d33"(ptr %self) #0 !dbg !211 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !214
// CHECK:STDOUT:   %1 = load ptr, ptr %ptr, align 8, !dbg !214
// CHECK:STDOUT:   call void @free(ptr %1), !dbg !215
// CHECK:STDOUT:   ret void, !dbg !216
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp:thunk:AddAssignWith.f3dbcb0eb30bf912.Core:Int.9452f4c51951679b.Core:AddAssignWith.8205c6f102d77a32.Core.5268e23b1dcfa488"(ptr %self, i64 %other) #4 !dbg !218 {
// CHECK:STDOUT:   %1 = call i64 @"_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.52c287146319b139"(i64 %other), !dbg !222
// CHECK:STDOUT:   %2 = load i64, ptr %self, align 8, !dbg !222
// CHECK:STDOUT:   %3 = add i64 %2, %1, !dbg !222
// CHECK:STDOUT:   store i64 %3, ptr %self, align 8, !dbg !222
// CHECK:STDOUT:   ret void, !dbg !222
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CUnsafeMake.Slice.Core.74d5c2f013648d33(ptr sret({ ptr, i64 }) %return, ptr %p, i64 %size) #0 !dbg !226 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !235
// CHECK:STDOUT:   store ptr %p, ptr %ptr, align 8, !dbg !235
// CHECK:STDOUT:   %size1 = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !235
// CHECK:STDOUT:   store i64 %size, ptr %size1, align 8, !dbg !235
// CHECK:STDOUT:   ret void, !dbg !236
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @free(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.52c287146319b139"(i64 %self) #0 !dbg !238 {
// CHECK:STDOUT:   %1 = call i64 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.9025b11fc94ef1f2"(i64 %self), !dbg !243
// CHECK:STDOUT:   ret i64 %1, !dbg !245
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.9025b11fc94ef1f2"(i64 %self) #0 !dbg !247 {
// CHECK:STDOUT:   ret i64 %self, !dbg !253
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @write, { 0, 4, 3, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @abort, { 0, 4, 3, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @_CAsSlice.Buf.Core.74d5c2f013648d33, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.ad6e0ba2e791d9ed, { 1, 0 }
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
// CHECK:STDOUT: !4 = !DIFile(filename: "buf.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !{!7, !6}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !4, line: 18, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !34)
// CHECK:STDOUT: !11 = !DILocalVariable(arg: 1, scope: !10, type: !6)
// CHECK:STDOUT: !15 = !DILocation(line: 19, column: 3, scope: !10)
// CHECK:STDOUT: !17 = !DILocation(line: 19, column: 26, scope: !10)
// CHECK:STDOUT: !18 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !19 = !{!18, !6, !7}
// CHECK:STDOUT: !20 = !DISubroutineType(types: !19)
// CHECK:STDOUT: !22 = !DILocation(line: 20, column: 3, scope: !10)
// CHECK:STDOUT: !23 = !{null, !18, !6, !7}
// CHECK:STDOUT: !24 = !DISubroutineType(types: !23)
// CHECK:STDOUT: !25 = !DILocation(line: 21, column: 10, scope: !10)
// CHECK:STDOUT: !26 = !{!18, !18, !6}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = !DILocation(line: 21, column: 17, scope: !10)
// CHECK:STDOUT: !29 = !{!7, !18, !6}
// CHECK:STDOUT: !30 = !DISubroutineType(types: !29)
// CHECK:STDOUT: !31 = !{null, !18}
// CHECK:STDOUT: !32 = !DISubroutineType(types: !31)
// CHECK:STDOUT: !33 = !DILocation(line: 21, column: 3, scope: !10)
// CHECK:STDOUT: !34 = !{!11}
// CHECK:STDOUT: !36 = !DIFile(filename: "{{.*}}/prelude/types/buf.carbon", directory: "")
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Buf.Core.74d5c2f013648d33", scope: null, file: !36, line: 28, type: !20, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !79)
// CHECK:STDOUT: !38 = !DILocalVariable(arg: 1, scope: !37, type: !6)
// CHECK:STDOUT: !39 = !DILocalVariable(arg: 2, scope: !37, type: !7)
// CHECK:STDOUT: !44 = !DILocation(line: 29, column: 9, scope: !37)
// CHECK:STDOUT: !45 = !DILocation(line: 29, column: 8, scope: !37)
// CHECK:STDOUT: !46 = !DILocation(line: 30, column: 7, scope: !37)
// CHECK:STDOUT: !47 = !DILocation(line: 29, column: 5, scope: !37)
// CHECK:STDOUT: !48 = !DILocation(line: 32, column: 5, scope: !37)
// CHECK:STDOUT: !50 = !DILocation(line: 32, column: 38, scope: !37)
// CHECK:STDOUT: !52 = !DILocation(line: 33, column: 23, scope: !37)
// CHECK:STDOUT: !53 = !DILocation(line: 33, column: 9, scope: !37)
// CHECK:STDOUT: !54 = !DILocation(line: 33, column: 8, scope: !37)
// CHECK:STDOUT: !55 = !DILocation(line: 34, column: 7, scope: !37)
// CHECK:STDOUT: !56 = !DILocation(line: 33, column: 5, scope: !37)
// CHECK:STDOUT: !57 = !DILocation(line: 36, column: 19, scope: !37)
// CHECK:STDOUT: !60 = !DILocation(line: 37, column: 5, scope: !37)
// CHECK:STDOUT: !62 = !DILocation(line: 38, column: 11, scope: !37)
// CHECK:STDOUT: !63 = !DILocation(line: 38, column: 12, scope: !37)
// CHECK:STDOUT: !66 = !DILocation(line: 39, column: 27, scope: !37)
// CHECK:STDOUT: !67 = !DILocation(line: 39, column: 8, scope: !37)
// CHECK:STDOUT: !68 = !DILocation(line: 39, column: 7, scope: !37)
// CHECK:STDOUT: !71 = !DILocation(line: 40, column: 7, scope: !37)
// CHECK:STDOUT: !72 = !{null, !6}
// CHECK:STDOUT: !73 = !DISubroutineType(types: !72)
// CHECK:STDOUT: !74 = !DILocation(line: 38, column: 5, scope: !37)
// CHECK:STDOUT: !77 = !DILocation(line: 42, column: 12, scope: !37)
// CHECK:STDOUT: !78 = !DILocation(line: 42, column: 5, scope: !37)
// CHECK:STDOUT: !79 = !{!38, !39}
// CHECK:STDOUT: !80 = distinct !DISubprogram(name: "Set", linkageName: "_CSet.Buf.Core.74d5c2f013648d33", scope: null, file: !36, line: 48, type: !24, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !99)
// CHECK:STDOUT: !81 = !DILocalVariable(arg: 1, scope: !80, type: !18)
// CHECK:STDOUT: !82 = !DILocalVariable(arg: 2, scope: !80, type: !6)
// CHECK:STDOUT: !83 = !DILocalVariable(arg: 3, scope: !80, type: !7)
// CHECK:STDOUT: !87 = !DILocation(line: 49, column: 9, scope: !80)
// CHECK:STDOUT: !88 = !DILocation(line: 49, column: 18, scope: !80)
// CHECK:STDOUT: !89 = !DILocation(line: 49, column: 23, scope: !80)
// CHECK:STDOUT: !90 = !DILocation(line: 49, column: 8, scope: !80)
// CHECK:STDOUT: !91 = !DILocation(line: 50, column: 7, scope: !80)
// CHECK:STDOUT: !92 = !DILocation(line: 49, column: 5, scope: !80)
// CHECK:STDOUT: !93 = !DILocation(line: 52, column: 20, scope: !80)
// CHECK:STDOUT: !95 = !DILocation(line: 52, column: 6, scope: !80)
// CHECK:STDOUT: !96 = !DILocation(line: 52, column: 5, scope: !80)
// CHECK:STDOUT: !98 = !DILocation(line: 48, column: 3, scope: !80)
// CHECK:STDOUT: !99 = !{!81, !82, !83}
// CHECK:STDOUT: !100 = distinct !DISubprogram(name: "Ref", linkageName: "_CRef.Buf.535cb57531807375.Core:IndirectIndexWith.91c23f20d9f8e694.Core.74d5c2f013648d33", scope: null, file: !36, line: 74, type: !27, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !122)
// CHECK:STDOUT: !101 = !DILocalVariable(arg: 1, scope: !100, type: !18)
// CHECK:STDOUT: !102 = !DILocalVariable(arg: 2, scope: !100, type: !6)
// CHECK:STDOUT: !107 = !DILocation(line: 75, column: 9, scope: !100)
// CHECK:STDOUT: !108 = !DILocation(line: 75, column: 26, scope: !100)
// CHECK:STDOUT: !109 = !DILocation(line: 75, column: 39, scope: !100)
// CHECK:STDOUT: !110 = !{!6, !18}
// CHECK:STDOUT: !111 = !DISubroutineType(types: !110)
// CHECK:STDOUT: !112 = !DILocation(line: 75, column: 8, scope: !100)
// CHECK:STDOUT: !113 = !DILocation(line: 76, column: 7, scope: !100)
// CHECK:STDOUT: !114 = !DILocation(line: 75, column: 5, scope: !100)
// CHECK:STDOUT: !115 = !DILocation(line: 78, column: 27, scope: !100)
// CHECK:STDOUT: !116 = !{!18, !18}
// CHECK:STDOUT: !117 = !DISubroutineType(types: !116)
// CHECK:STDOUT: !119 = !DILocation(line: 78, column: 13, scope: !100)
// CHECK:STDOUT: !121 = !DILocation(line: 78, column: 5, scope: !100)
// CHECK:STDOUT: !122 = !{!101, !102}
// CHECK:STDOUT: !123 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Buf.Core.74d5c2f013648d33", scope: null, file: !36, line: 45, type: !30, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !133)
// CHECK:STDOUT: !124 = !DILocalVariable(arg: 1, scope: !123, type: !18)
// CHECK:STDOUT: !125 = !DILocalVariable(arg: 2, scope: !123, type: !6)
// CHECK:STDOUT: !130 = !DILocation(line: 45, column: 38, scope: !123)
// CHECK:STDOUT: !132 = !DILocation(line: 45, column: 31, scope: !123)
// CHECK:STDOUT: !133 = !{!124, !125}
// CHECK:STDOUT: !134 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !135 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.766b9caebf6dd440", scope: null, file: !134, line: 32, type: !32, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !141)
// CHECK:STDOUT: !136 = !DILocalVariable(arg: 1, scope: !135, type: !18)
// CHECK:STDOUT: !138 = !DILocation(line: 33, column: 5, scope: !135)
// CHECK:STDOUT: !140 = !DILocation(line: 32, column: 1, scope: !135)
// CHECK:STDOUT: !141 = !{!136}
// CHECK:STDOUT: !142 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !143 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Int.9452f4c51951679b.Core:Inc.Core.9025b11fc94ef1f2", scope: null, file: !142, line: 396, type: !73, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !150)
// CHECK:STDOUT: !144 = !DILocalVariable(arg: 1, scope: !143, type: !6)
// CHECK:STDOUT: !146 = !DILocation(line: 398, column: 5, scope: !143)
// CHECK:STDOUT: !147 = !{null, !6, !6}
// CHECK:STDOUT: !148 = !DISubroutineType(types: !147)
// CHECK:STDOUT: !149 = !DILocation(line: 396, column: 3, scope: !143)
// CHECK:STDOUT: !150 = !{!144}
// CHECK:STDOUT: !151 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ea56896bc5ba835b", scope: null, file: !134, line: 32, type: !32, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !157)
// CHECK:STDOUT: !152 = !DILocalVariable(arg: 1, scope: !151, type: !18)
// CHECK:STDOUT: !156 = !DILocation(line: 32, column: 1, scope: !151)
// CHECK:STDOUT: !157 = !{!152}
// CHECK:STDOUT: !158 = distinct !DISubprogram(name: "Size", linkageName: "_CSize.Buf.Core.74d5c2f013648d33", scope: null, file: !36, line: 44, type: !111, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !165)
// CHECK:STDOUT: !159 = !DILocalVariable(arg: 1, scope: !158, type: !18)
// CHECK:STDOUT: !163 = !DILocation(line: 44, column: 33, scope: !158)
// CHECK:STDOUT: !164 = !DILocation(line: 44, column: 26, scope: !158)
// CHECK:STDOUT: !165 = !{!159}
// CHECK:STDOUT: !166 = distinct !DISubprogram(name: "AsSlice", linkageName: "_CAsSlice.Buf.Core.74d5c2f013648d33", scope: null, file: !36, line: 54, type: !117, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !175)
// CHECK:STDOUT: !167 = !DILocalVariable(arg: 1, scope: !166, type: !18)
// CHECK:STDOUT: !171 = !DILocation(line: 55, column: 32, scope: !166)
// CHECK:STDOUT: !172 = !DILocation(line: 55, column: 42, scope: !166)
// CHECK:STDOUT: !173 = !DILocation(line: 55, column: 12, scope: !166)
// CHECK:STDOUT: !174 = !DILocation(line: 55, column: 5, scope: !166)
// CHECK:STDOUT: !175 = !{!167}
// CHECK:STDOUT: !176 = !DIFile(filename: "{{.*}}/prelude/types/slice.carbon", directory: "")
// CHECK:STDOUT: !177 = distinct !DISubprogram(name: "Data", linkageName: "_CData.Slice.Core.74d5c2f013648d33", scope: null, file: !176, line: 37, type: !117, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !184)
// CHECK:STDOUT: !178 = !DILocalVariable(arg: 1, scope: !177, type: !18)
// CHECK:STDOUT: !182 = !DILocation(line: 37, column: 32, scope: !177)
// CHECK:STDOUT: !183 = !DILocation(line: 37, column: 25, scope: !177)
// CHECK:STDOUT: !184 = !{!178}
// CHECK:STDOUT: !185 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ad6e0ba2e791d9ed", scope: null, file: !134, line: 32, type: !32, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !191)
// CHECK:STDOUT: !186 = !DILocalVariable(arg: 1, scope: !185, type: !18)
// CHECK:STDOUT: !190 = !DILocation(line: 32, column: 1, scope: !185)
// CHECK:STDOUT: !191 = !{!186}
// CHECK:STDOUT: !192 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Slice.Core.74d5c2f013648d33", scope: null, file: !176, line: 39, type: !30, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !210)
// CHECK:STDOUT: !193 = !DILocalVariable(arg: 1, scope: !192, type: !18)
// CHECK:STDOUT: !194 = !DILocalVariable(arg: 2, scope: !192, type: !6)
// CHECK:STDOUT: !199 = !DILocation(line: 40, column: 9, scope: !192)
// CHECK:STDOUT: !200 = !DILocation(line: 40, column: 18, scope: !192)
// CHECK:STDOUT: !201 = !DILocation(line: 40, column: 23, scope: !192)
// CHECK:STDOUT: !202 = !DILocation(line: 40, column: 8, scope: !192)
// CHECK:STDOUT: !203 = !DILocation(line: 41, column: 7, scope: !192)
// CHECK:STDOUT: !204 = !DILocation(line: 40, column: 5, scope: !192)
// CHECK:STDOUT: !205 = !DILocation(line: 43, column: 27, scope: !192)
// CHECK:STDOUT: !207 = !DILocation(line: 43, column: 13, scope: !192)
// CHECK:STDOUT: !208 = !DILocation(line: 43, column: 12, scope: !192)
// CHECK:STDOUT: !209 = !DILocation(line: 43, column: 5, scope: !192)
// CHECK:STDOUT: !210 = !{!193, !194}
// CHECK:STDOUT: !211 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Buf.535cb57531807375.Core:DestroyImpl.Core.74d5c2f013648d33", scope: null, file: !36, line: 59, type: !32, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !217)
// CHECK:STDOUT: !212 = !DILocalVariable(arg: 1, scope: !211, type: !18)
// CHECK:STDOUT: !214 = !DILocation(line: 59, column: 32, scope: !211)
// CHECK:STDOUT: !215 = !DILocation(line: 59, column: 23, scope: !211)
// CHECK:STDOUT: !216 = !DILocation(line: 59, column: 5, scope: !211)
// CHECK:STDOUT: !217 = !{!212}
// CHECK:STDOUT: !218 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:AddAssignWith.f3dbcb0eb30bf912.Core:Int.9452f4c51951679b.Core:AddAssignWith.8205c6f102d77a32.Core.5268e23b1dcfa488", scope: null, file: !142, line: 331, type: !148, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !225)
// CHECK:STDOUT: !219 = !DILocalVariable(arg: 1, scope: !218, type: !6)
// CHECK:STDOUT: !220 = !DILocalVariable(arg: 2, scope: !218, type: !6)
// CHECK:STDOUT: !222 = !DILocation(line: 331, column: 3, scope: !218)
// CHECK:STDOUT: !223 = !{!6, !6}
// CHECK:STDOUT: !224 = !DISubroutineType(types: !223)
// CHECK:STDOUT: !225 = !{!219, !220}
// CHECK:STDOUT: !226 = distinct !DISubprogram(name: "UnsafeMake", linkageName: "_CUnsafeMake.Slice.Core.74d5c2f013648d33", scope: null, file: !176, line: 31, type: !27, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !237)
// CHECK:STDOUT: !227 = !DILocalVariable(arg: 1, scope: !226, type: !18)
// CHECK:STDOUT: !228 = !DILocalVariable(arg: 2, scope: !226, type: !6)
// CHECK:STDOUT: !235 = !DILocation(line: 32, column: 12, scope: !226)
// CHECK:STDOUT: !236 = !DILocation(line: 32, column: 5, scope: !226)
// CHECK:STDOUT: !237 = !{!227, !228}
// CHECK:STDOUT: !238 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.52c287146319b139", scope: null, file: !142, line: 64, type: !224, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !246)
// CHECK:STDOUT: !239 = !DILocalVariable(arg: 1, scope: !238, type: !6)
// CHECK:STDOUT: !243 = !DILocation(line: 66, column: 17, scope: !238)
// CHECK:STDOUT: !245 = !DILocation(line: 66, column: 5, scope: !238)
// CHECK:STDOUT: !246 = !{!239}
// CHECK:STDOUT: !247 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.9025b11fc94ef1f2", scope: null, file: !142, line: 59, type: !224, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !254)
// CHECK:STDOUT: !248 = !DILocalVariable(arg: 1, scope: !247, type: !6)
// CHECK:STDOUT: !253 = !DILocation(line: 59, column: 28, scope: !247)
// CHECK:STDOUT: !254 = !{!248}
// CHECK:STDOUT:
