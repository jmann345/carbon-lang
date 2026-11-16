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
// CHECK:STDOUT: define i32 @_CF.Main(i64 %n) #0 !dbg !13 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %b.var = alloca { ptr, i64 }, align 8, !dbg !18
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b.var), !dbg !18
// CHECK:STDOUT:   call void @_CMake.Buf.Core.2fee1b7178adff69(ptr %b.var, i64 %n, i32 7), !dbg !20
// CHECK:STDOUT:   call void @_CSet.Buf.Core.2fee1b7178adff69(ptr %b.var, i64 0, i32 9), !dbg !24
// CHECK:STDOUT:   %Buf.as.IndirectIndexWith.impl.Ref.call = call ptr @"_CRef.Buf.b30481ddd22ae53e.Core:IndirectIndexWith.91c23f20d9f8e694.Core.2fee1b7178adff69"(ptr %b.var, i64 0), !dbg !27
// CHECK:STDOUT:   %Buf.Get.call = call i32 @_CGet.Buf.Core.2fee1b7178adff69(ptr %b.var, i64 1), !dbg !30
// CHECK:STDOUT:   %.loc21_13 = load i32, ptr %Buf.as.IndirectIndexWith.impl.Ref.call, align 4, !dbg !27
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc21_13, %Buf.Get.call, !dbg !27
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4681a5103d968f8b(ptr %b.var), !dbg !18
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !33
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.0f76165e3856263b:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !35 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_3.1.size = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 1, !dbg !37
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %.loc19_3.1.size), !dbg !37
// CHECK:STDOUT:   %.loc19_3.4.ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 0, !dbg !37
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4f29d15a20894e9b(ptr %.loc19_3.4.ptr), !dbg !37
// CHECK:STDOUT:   ret void, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e30dd10acfd3c46c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !41 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_3.1.size = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 1, !dbg !43
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %.loc19_3.1.size), !dbg !43
// CHECK:STDOUT:   %.loc19_3.4.ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 0, !dbg !43
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4f29d15a20894e9b(ptr %.loc19_3.4.ptr), !dbg !43
// CHECK:STDOUT:   ret void, !dbg !43
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.7b0d96b60c10e511:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !46 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.size = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 1, !dbg !48
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %.1.size), !dbg !48
// CHECK:STDOUT:   %.4.ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 0, !dbg !48
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4f29d15a20894e9b(ptr %.4.ptr), !dbg !48
// CHECK:STDOUT:   ret void, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake.Buf.Core.2fee1b7178adff69(ptr sret({ ptr, i64 }) %return, i64 %size, i32 %fill) #0 !dbg !51 {
// CHECK:STDOUT:   %1 = alloca ptr, align 8, !dbg !62
// CHECK:STDOUT:   %2 = alloca i64, align 8, !dbg !74
// CHECK:STDOUT:   %3 = icmp slt i64 %size, 0, !dbg !58
// CHECK:STDOUT:   br i1 %3, label %4, label %6, !dbg !59
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !60
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !60
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !60
// CHECK:STDOUT:   %5 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !60
// CHECK:STDOUT:   call void @abort(), !dbg !60
// CHECK:STDOUT:   br label %6, !dbg !61
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %4, %0
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !62
// CHECK:STDOUT:   %heap.bytes.mul = call { i64, i1 } @llvm.umul.with.overflow.i64(i64 %size, i64 4), !dbg !64
// CHECK:STDOUT:   %heap.bytes = extractvalue { i64, i1 } %heap.bytes.mul, 0, !dbg !64
// CHECK:STDOUT:   %heap.bytes.overflow = extractvalue { i64, i1 } %heap.bytes.mul, 1, !dbg !64
// CHECK:STDOUT:   %heap.bytes.is_zero = icmp eq i64 %heap.bytes, 0, !dbg !64
// CHECK:STDOUT:   %heap.bytes.nonzero = select i1 %heap.bytes.is_zero, i64 1, i64 %heap.bytes, !dbg !64
// CHECK:STDOUT:   %heap.block = call ptr @malloc(i64 %heap.bytes.nonzero), !dbg !64
// CHECK:STDOUT:   %heap.result = select i1 %heap.bytes.overflow, ptr null, ptr %heap.block, !dbg !64
// CHECK:STDOUT:   store ptr %heap.result, ptr %1, align 8, !dbg !62
// CHECK:STDOUT:   %7 = load ptr, ptr %1, align 8, !dbg !66
// CHECK:STDOUT:   %8 = icmp eq ptr %7, null, !dbg !67
// CHECK:STDOUT:   br i1 %8, label %9, label %11, !dbg !68
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %6
// CHECK:STDOUT:   %fail_stop.load1 = load { ptr, i64 }, ptr @const.anon.1, align 8, !dbg !69
// CHECK:STDOUT:   %fail_stop.ptr2 = extractvalue { ptr, i64 } %fail_stop.load1, 0, !dbg !69
// CHECK:STDOUT:   %fail_stop.size3 = extractvalue { ptr, i64 } %fail_stop.load1, 1, !dbg !69
// CHECK:STDOUT:   %10 = call i64 @write(i32 2, ptr %fail_stop.ptr2, i64 %fail_stop.size3), !dbg !69
// CHECK:STDOUT:   call void @abort(), !dbg !69
// CHECK:STDOUT:   br label %11, !dbg !70
// CHECK:STDOUT:
// CHECK:STDOUT: 11:                                               ; preds = %9, %6
// CHECK:STDOUT:   %12 = load ptr, ptr %1, align 8, !dbg !71
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %2), !dbg !74
// CHECK:STDOUT:   store i64 0, ptr %2, align 8, !dbg !74
// CHECK:STDOUT:   br label %13, !dbg !76
// CHECK:STDOUT:
// CHECK:STDOUT: 13:                                               ; preds = %16, %11
// CHECK:STDOUT:   %14 = load i64, ptr %2, align 8, !dbg !77
// CHECK:STDOUT:   %15 = icmp slt i64 %14, %size, !dbg !77
// CHECK:STDOUT:   br i1 %15, label %16, label %18, !dbg !76
// CHECK:STDOUT:
// CHECK:STDOUT: 16:                                               ; preds = %13
// CHECK:STDOUT:   %17 = load i64, ptr %2, align 8, !dbg !80
// CHECK:STDOUT:   %ptr.offset = getelementptr inbounds i32, ptr %12, i64 %17, !dbg !81
// CHECK:STDOUT:   store i32 %fill, ptr %ptr.offset, align 4, !dbg !82
// CHECK:STDOUT:   call void @"_COp.Int.9452f4c51951679b.Core:Inc.Core.9025b11fc94ef1f2"(ptr %2), !dbg !85
// CHECK:STDOUT:   br label %13, !dbg !86
// CHECK:STDOUT:
// CHECK:STDOUT: 18:                                               ; preds = %13
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %return, i32 0, i32 0, !dbg !89
// CHECK:STDOUT:   store ptr %12, ptr %ptr, align 8, !dbg !89
// CHECK:STDOUT:   %size4 = getelementptr inbounds nuw { ptr, i64 }, ptr %return, i32 0, i32 1, !dbg !89
// CHECK:STDOUT:   store i64 %size, ptr %size4, align 8, !dbg !89
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a666593c198d3006(ptr %2), !dbg !74
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.93b6bdd35887fe1e(ptr %1), !dbg !62
// CHECK:STDOUT:   ret void, !dbg !90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSet.Buf.Core.2fee1b7178adff69(ptr %self, i64 %i, i32 %value) #0 !dbg !92 {
// CHECK:STDOUT:   %1 = icmp slt i64 %i, 0, !dbg !99
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !99
// CHECK:STDOUT:   br i1 %2, label %3, label %6, !dbg !99
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %size = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 1, !dbg !101
// CHECK:STDOUT:   %4 = load i64, ptr %size, align 8, !dbg !101
// CHECK:STDOUT:   %5 = icmp sge i64 %i, %4, !dbg !100
// CHECK:STDOUT:   br label %6, !dbg !99
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %3, %0
// CHECK:STDOUT:   %7 = phi i1 [ true, %0 ], [ %5, %3 ]
// CHECK:STDOUT:   br i1 %7, label %8, label %10, !dbg !102
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %6
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon.2, align 8, !dbg !103
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !103
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !103
// CHECK:STDOUT:   %9 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !103
// CHECK:STDOUT:   call void @abort(), !dbg !103
// CHECK:STDOUT:   br label %10, !dbg !104
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %8, %6
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 0, !dbg !105
// CHECK:STDOUT:   %11 = load ptr, ptr %ptr, align 8, !dbg !105
// CHECK:STDOUT:   %ptr.offset = getelementptr inbounds i32, ptr %11, i64 %i, !dbg !107
// CHECK:STDOUT:   store i32 %value, ptr %ptr.offset, align 4, !dbg !108
// CHECK:STDOUT:   ret void, !dbg !110
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_CRef.Buf.b30481ddd22ae53e.Core:IndirectIndexWith.91c23f20d9f8e694.Core.2fee1b7178adff69"(ptr %self, i64 %subscript) #0 !dbg !112 {
// CHECK:STDOUT:   %temp = alloca { ptr, i64 }, align 8, !dbg !127
// CHECK:STDOUT:   %1 = icmp slt i64 %subscript, 0, !dbg !119
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !119
// CHECK:STDOUT:   br i1 %2, label %3, label %6, !dbg !119
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %4 = call i64 @_CSize.Buf.Core.2fee1b7178adff69(ptr %self), !dbg !121
// CHECK:STDOUT:   %5 = icmp sge i64 %subscript, %4, !dbg !120
// CHECK:STDOUT:   br label %6, !dbg !119
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %3, %0
// CHECK:STDOUT:   %7 = phi i1 [ true, %0 ], [ %5, %3 ]
// CHECK:STDOUT:   br i1 %7, label %8, label %10, !dbg !124
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %6
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon.2, align 8, !dbg !125
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !125
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !125
// CHECK:STDOUT:   %9 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !125
// CHECK:STDOUT:   call void @abort(), !dbg !125
// CHECK:STDOUT:   br label %10, !dbg !126
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %8, %6
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !127
// CHECK:STDOUT:   call void @_CAsSlice.Buf.Core.2fee1b7178adff69(ptr %temp, ptr %self), !dbg !127
// CHECK:STDOUT:   %11 = call ptr @_CData.Slice.Core.2fee1b7178adff69(ptr %temp), !dbg !127
// CHECK:STDOUT:   %ptr.offset = getelementptr inbounds i32, ptr %11, i64 %subscript, !dbg !131
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.79c980c322ceaa46(ptr %temp), !dbg !127
// CHECK:STDOUT:   ret ptr %ptr.offset, !dbg !133
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Buf.Core.2fee1b7178adff69(ptr %self, i64 %i) #0 !dbg !135 {
// CHECK:STDOUT:   %temp = alloca { ptr, i64 }, align 8, !dbg !142
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !142
// CHECK:STDOUT:   call void @_CAsSlice.Buf.Core.2fee1b7178adff69(ptr %temp, ptr %self), !dbg !142
// CHECK:STDOUT:   %1 = call i32 @_CGet.Slice.Core.2fee1b7178adff69(ptr %temp, i64 %i), !dbg !142
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.79c980c322ceaa46(ptr %temp), !dbg !142
// CHECK:STDOUT:   ret i32 %1, !dbg !144
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4681a5103d968f8b(ptr %t) #0 !dbg !147 {
// CHECK:STDOUT:   call void @"_COp.Buf.b30481ddd22ae53e.Core:DestroyImpl.Core.2fee1b7178adff69"(ptr %t), !dbg !150
// CHECK:STDOUT:   call void @"_COp.e30dd10acfd3c46c:core.SubobjectDestroy.Core"(ptr %t), !dbg !151
// CHECK:STDOUT:   ret void, !dbg !152
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !154 {
// CHECK:STDOUT:   ret void, !dbg !159
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4f29d15a20894e9b(ptr %t) #0 !dbg !161 {
// CHECK:STDOUT:   ret void, !dbg !166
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
// CHECK:STDOUT: define linkonce_odr void @"_COp.Int.9452f4c51951679b.Core:Inc.Core.9025b11fc94ef1f2"(ptr %self) #0 !dbg !169 {
// CHECK:STDOUT:   call void @"_COp:thunk:AddAssignWith.b59e374b0649c9ad.Core:Int.9452f4c51951679b.Core:AddAssignWith.ab03190a9e911cb4.Core.953e44e7a6a5325d"(ptr %self, i64 1), !dbg !172
// CHECK:STDOUT:   ret void, !dbg !175
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.a666593c198d3006(ptr %t) #0 !dbg !177 {
// CHECK:STDOUT:   ret void, !dbg !182
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.93b6bdd35887fe1e(ptr %t) #0 !dbg !184 {
// CHECK:STDOUT:   ret void, !dbg !189
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @_CSize.Buf.Core.2fee1b7178adff69(ptr %self) #0 !dbg !191 {
// CHECK:STDOUT:   %size = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 1, !dbg !196
// CHECK:STDOUT:   %1 = load i64, ptr %size, align 8, !dbg !196
// CHECK:STDOUT:   ret i64 %1, !dbg !197
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAsSlice.Buf.Core.2fee1b7178adff69(ptr sret({ ptr, i64 }) %return, ptr %self) #0 !dbg !199 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 0, !dbg !204
// CHECK:STDOUT:   %1 = load ptr, ptr %ptr, align 8, !dbg !204
// CHECK:STDOUT:   %size = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 1, !dbg !205
// CHECK:STDOUT:   %2 = load i64, ptr %size, align 8, !dbg !205
// CHECK:STDOUT:   call void @_CUnsafeMake.Slice.Core.2fee1b7178adff69(ptr %return, ptr %1, i64 %2), !dbg !206
// CHECK:STDOUT:   ret void, !dbg !207
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @_CData.Slice.Core.2fee1b7178adff69(ptr %self) #0 !dbg !210 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 0, !dbg !215
// CHECK:STDOUT:   %1 = load ptr, ptr %ptr, align 8, !dbg !215
// CHECK:STDOUT:   ret ptr %1, !dbg !216
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.79c980c322ceaa46(ptr %t) #0 !dbg !218 {
// CHECK:STDOUT:   call void @"_COp.7b0d96b60c10e511:core.SubobjectDestroy.Core"(ptr %t), !dbg !222
// CHECK:STDOUT:   ret void, !dbg !223
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Slice.Core.2fee1b7178adff69(ptr %self, i64 %i) #0 !dbg !225 {
// CHECK:STDOUT:   %1 = icmp slt i64 %i, 0, !dbg !232
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !232
// CHECK:STDOUT:   br i1 %2, label %3, label %6, !dbg !232
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %size = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 1, !dbg !234
// CHECK:STDOUT:   %4 = load i64, ptr %size, align 8, !dbg !234
// CHECK:STDOUT:   %5 = icmp sge i64 %i, %4, !dbg !233
// CHECK:STDOUT:   br label %6, !dbg !232
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %3, %0
// CHECK:STDOUT:   %7 = phi i1 [ true, %0 ], [ %5, %3 ]
// CHECK:STDOUT:   br i1 %7, label %8, label %10, !dbg !235
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %6
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon.3, align 8, !dbg !236
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !236
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !236
// CHECK:STDOUT:   %9 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !236
// CHECK:STDOUT:   call void @abort(), !dbg !236
// CHECK:STDOUT:   br label %10, !dbg !237
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %8, %6
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 0, !dbg !238
// CHECK:STDOUT:   %11 = load ptr, ptr %ptr, align 8, !dbg !238
// CHECK:STDOUT:   %ptr.offset = getelementptr inbounds i32, ptr %11, i64 %i, !dbg !240
// CHECK:STDOUT:   %12 = load i32, ptr %ptr.offset, align 4, !dbg !241
// CHECK:STDOUT:   ret i32 %12, !dbg !242
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.Buf.b30481ddd22ae53e.Core:DestroyImpl.Core.2fee1b7178adff69"(ptr %self) #0 !dbg !244 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 0, !dbg !247
// CHECK:STDOUT:   %1 = load ptr, ptr %ptr, align 8, !dbg !247
// CHECK:STDOUT:   call void @free(ptr %1), !dbg !248
// CHECK:STDOUT:   ret void, !dbg !249
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp:thunk:AddAssignWith.b59e374b0649c9ad.Core:Int.9452f4c51951679b.Core:AddAssignWith.ab03190a9e911cb4.Core.953e44e7a6a5325d"(ptr %self, i64 %other) #4 !dbg !251 {
// CHECK:STDOUT:   %1 = call i64 @"_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.e15ccaa82e08611e"(i64 %other), !dbg !255
// CHECK:STDOUT:   %2 = load i64, ptr %self, align 8, !dbg !255
// CHECK:STDOUT:   %3 = add i64 %2, %1, !dbg !255
// CHECK:STDOUT:   store i64 %3, ptr %self, align 8, !dbg !255
// CHECK:STDOUT:   ret void, !dbg !255
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CUnsafeMake.Slice.Core.2fee1b7178adff69(ptr sret({ ptr, i64 }) %return, ptr %p, i64 %size) #0 !dbg !259 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %return, i32 0, i32 0, !dbg !268
// CHECK:STDOUT:   store ptr %p, ptr %ptr, align 8, !dbg !268
// CHECK:STDOUT:   %size1 = getelementptr inbounds nuw { ptr, i64 }, ptr %return, i32 0, i32 1, !dbg !268
// CHECK:STDOUT:   store i64 %size, ptr %size1, align 8, !dbg !268
// CHECK:STDOUT:   ret void, !dbg !269
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @free(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.e15ccaa82e08611e"(i64 %self) #0 !dbg !271 {
// CHECK:STDOUT:   %1 = call i64 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.9025b11fc94ef1f2"(i64 %self), !dbg !276
// CHECK:STDOUT:   ret i64 %1, !dbg !278
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.9025b11fc94ef1f2"(i64 %self) #0 !dbg !280 {
// CHECK:STDOUT:   ret i64 %self, !dbg !286
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.7e9df21fc3951ad1, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.4f29d15a20894e9b, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @write, { 0, 4, 3, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @abort, { 0, 4, 3, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @_CAsSlice.Buf.Core.2fee1b7178adff69, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.79c980c322ceaa46, { 1, 0 }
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
// CHECK:STDOUT: !10 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !11 = !{null, !10}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !4, line: 18, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !34)
// CHECK:STDOUT: !14 = !DILocalVariable(arg: 1, scope: !13, type: !6)
// CHECK:STDOUT: !18 = !DILocation(line: 19, column: 3, scope: !13)
// CHECK:STDOUT: !20 = !DILocation(line: 19, column: 26, scope: !13)
// CHECK:STDOUT: !21 = !{!10, !6, !7}
// CHECK:STDOUT: !22 = !DISubroutineType(types: !21)
// CHECK:STDOUT: !24 = !DILocation(line: 20, column: 3, scope: !13)
// CHECK:STDOUT: !25 = !{null, !10, !6, !7}
// CHECK:STDOUT: !26 = !DISubroutineType(types: !25)
// CHECK:STDOUT: !27 = !DILocation(line: 21, column: 10, scope: !13)
// CHECK:STDOUT: !28 = !{!10, !10, !6}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !30 = !DILocation(line: 21, column: 17, scope: !13)
// CHECK:STDOUT: !31 = !{!7, !10, !6}
// CHECK:STDOUT: !32 = !DISubroutineType(types: !31)
// CHECK:STDOUT: !33 = !DILocation(line: 21, column: 3, scope: !13)
// CHECK:STDOUT: !34 = !{!14}
// CHECK:STDOUT: !35 = distinct !DISubprogram(name: "Op", linkageName: "_COp.0f76165e3856263b:core.SubobjectDestroy.Core", scope: null, file: !4, line: 19, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !40)
// CHECK:STDOUT: !36 = !DILocalVariable(arg: 1, scope: !35, type: !10)
// CHECK:STDOUT: !37 = !DILocation(line: 19, column: 3, scope: !35)
// CHECK:STDOUT: !38 = !{null, !6}
// CHECK:STDOUT: !39 = !DISubroutineType(types: !38)
// CHECK:STDOUT: !40 = !{!36}
// CHECK:STDOUT: !41 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e30dd10acfd3c46c:core.SubobjectDestroy.Core", scope: null, file: !4, line: 19, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !44)
// CHECK:STDOUT: !42 = !DILocalVariable(arg: 1, scope: !41, type: !10)
// CHECK:STDOUT: !43 = !DILocation(line: 19, column: 3, scope: !41)
// CHECK:STDOUT: !44 = !{!42}
// CHECK:STDOUT: !45 = !DIFile(filename: "{{.*}}/prelude/types/buf.carbon", directory: "")
// CHECK:STDOUT: !46 = distinct !DISubprogram(name: "Op", linkageName: "_COp.7b0d96b60c10e511:core.SubobjectDestroy.Core", scope: null, file: !45, line: 78, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !49)
// CHECK:STDOUT: !47 = !DILocalVariable(arg: 1, scope: !46, type: !10)
// CHECK:STDOUT: !48 = !DILocation(line: 78, column: 27, scope: !46)
// CHECK:STDOUT: !49 = !{!47}
// CHECK:STDOUT: !51 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Buf.Core.2fee1b7178adff69", scope: null, file: !45, line: 28, type: !22, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !91)
// CHECK:STDOUT: !52 = !DILocalVariable(arg: 1, scope: !51, type: !6)
// CHECK:STDOUT: !53 = !DILocalVariable(arg: 2, scope: !51, type: !7)
// CHECK:STDOUT: !58 = !DILocation(line: 29, column: 9, scope: !51)
// CHECK:STDOUT: !59 = !DILocation(line: 29, column: 8, scope: !51)
// CHECK:STDOUT: !60 = !DILocation(line: 30, column: 7, scope: !51)
// CHECK:STDOUT: !61 = !DILocation(line: 29, column: 5, scope: !51)
// CHECK:STDOUT: !62 = !DILocation(line: 32, column: 5, scope: !51)
// CHECK:STDOUT: !64 = !DILocation(line: 32, column: 38, scope: !51)
// CHECK:STDOUT: !66 = !DILocation(line: 33, column: 23, scope: !51)
// CHECK:STDOUT: !67 = !DILocation(line: 33, column: 9, scope: !51)
// CHECK:STDOUT: !68 = !DILocation(line: 33, column: 8, scope: !51)
// CHECK:STDOUT: !69 = !DILocation(line: 34, column: 7, scope: !51)
// CHECK:STDOUT: !70 = !DILocation(line: 33, column: 5, scope: !51)
// CHECK:STDOUT: !71 = !DILocation(line: 36, column: 19, scope: !51)
// CHECK:STDOUT: !74 = !DILocation(line: 37, column: 5, scope: !51)
// CHECK:STDOUT: !76 = !DILocation(line: 38, column: 11, scope: !51)
// CHECK:STDOUT: !77 = !DILocation(line: 38, column: 12, scope: !51)
// CHECK:STDOUT: !80 = !DILocation(line: 39, column: 27, scope: !51)
// CHECK:STDOUT: !81 = !DILocation(line: 39, column: 8, scope: !51)
// CHECK:STDOUT: !82 = !DILocation(line: 39, column: 7, scope: !51)
// CHECK:STDOUT: !85 = !DILocation(line: 40, column: 7, scope: !51)
// CHECK:STDOUT: !86 = !DILocation(line: 38, column: 5, scope: !51)
// CHECK:STDOUT: !89 = !DILocation(line: 42, column: 12, scope: !51)
// CHECK:STDOUT: !90 = !DILocation(line: 42, column: 5, scope: !51)
// CHECK:STDOUT: !91 = !{!52, !53}
// CHECK:STDOUT: !92 = distinct !DISubprogram(name: "Set", linkageName: "_CSet.Buf.Core.2fee1b7178adff69", scope: null, file: !45, line: 48, type: !26, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !111)
// CHECK:STDOUT: !93 = !DILocalVariable(arg: 1, scope: !92, type: !10)
// CHECK:STDOUT: !94 = !DILocalVariable(arg: 2, scope: !92, type: !6)
// CHECK:STDOUT: !95 = !DILocalVariable(arg: 3, scope: !92, type: !7)
// CHECK:STDOUT: !99 = !DILocation(line: 49, column: 9, scope: !92)
// CHECK:STDOUT: !100 = !DILocation(line: 49, column: 18, scope: !92)
// CHECK:STDOUT: !101 = !DILocation(line: 49, column: 23, scope: !92)
// CHECK:STDOUT: !102 = !DILocation(line: 49, column: 8, scope: !92)
// CHECK:STDOUT: !103 = !DILocation(line: 50, column: 7, scope: !92)
// CHECK:STDOUT: !104 = !DILocation(line: 49, column: 5, scope: !92)
// CHECK:STDOUT: !105 = !DILocation(line: 52, column: 20, scope: !92)
// CHECK:STDOUT: !107 = !DILocation(line: 52, column: 6, scope: !92)
// CHECK:STDOUT: !108 = !DILocation(line: 52, column: 5, scope: !92)
// CHECK:STDOUT: !110 = !DILocation(line: 48, column: 3, scope: !92)
// CHECK:STDOUT: !111 = !{!93, !94, !95}
// CHECK:STDOUT: !112 = distinct !DISubprogram(name: "Ref", linkageName: "_CRef.Buf.b30481ddd22ae53e.Core:IndirectIndexWith.91c23f20d9f8e694.Core.2fee1b7178adff69", scope: null, file: !45, line: 74, type: !29, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !134)
// CHECK:STDOUT: !113 = !DILocalVariable(arg: 1, scope: !112, type: !10)
// CHECK:STDOUT: !114 = !DILocalVariable(arg: 2, scope: !112, type: !6)
// CHECK:STDOUT: !119 = !DILocation(line: 75, column: 9, scope: !112)
// CHECK:STDOUT: !120 = !DILocation(line: 75, column: 26, scope: !112)
// CHECK:STDOUT: !121 = !DILocation(line: 75, column: 39, scope: !112)
// CHECK:STDOUT: !122 = !{!6, !10}
// CHECK:STDOUT: !123 = !DISubroutineType(types: !122)
// CHECK:STDOUT: !124 = !DILocation(line: 75, column: 8, scope: !112)
// CHECK:STDOUT: !125 = !DILocation(line: 76, column: 7, scope: !112)
// CHECK:STDOUT: !126 = !DILocation(line: 75, column: 5, scope: !112)
// CHECK:STDOUT: !127 = !DILocation(line: 78, column: 27, scope: !112)
// CHECK:STDOUT: !128 = !{!10, !10}
// CHECK:STDOUT: !129 = !DISubroutineType(types: !128)
// CHECK:STDOUT: !131 = !DILocation(line: 78, column: 13, scope: !112)
// CHECK:STDOUT: !133 = !DILocation(line: 78, column: 5, scope: !112)
// CHECK:STDOUT: !134 = !{!113, !114}
// CHECK:STDOUT: !135 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Buf.Core.2fee1b7178adff69", scope: null, file: !45, line: 45, type: !32, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !145)
// CHECK:STDOUT: !136 = !DILocalVariable(arg: 1, scope: !135, type: !10)
// CHECK:STDOUT: !137 = !DILocalVariable(arg: 2, scope: !135, type: !6)
// CHECK:STDOUT: !142 = !DILocation(line: 45, column: 38, scope: !135)
// CHECK:STDOUT: !144 = !DILocation(line: 45, column: 31, scope: !135)
// CHECK:STDOUT: !145 = !{!136, !137}
// CHECK:STDOUT: !146 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !147 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4681a5103d968f8b", scope: null, file: !146, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !153)
// CHECK:STDOUT: !148 = !DILocalVariable(arg: 1, scope: !147, type: !10)
// CHECK:STDOUT: !150 = !DILocation(line: 37, column: 5, scope: !147)
// CHECK:STDOUT: !151 = !DILocation(line: 38, column: 5, scope: !147)
// CHECK:STDOUT: !152 = !DILocation(line: 36, column: 1, scope: !147)
// CHECK:STDOUT: !153 = !{!148}
// CHECK:STDOUT: !154 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !146, line: 36, type: !39, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !160)
// CHECK:STDOUT: !155 = !DILocalVariable(arg: 1, scope: !154, type: !6)
// CHECK:STDOUT: !159 = !DILocation(line: 36, column: 1, scope: !154)
// CHECK:STDOUT: !160 = !{!155}
// CHECK:STDOUT: !161 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4f29d15a20894e9b", scope: null, file: !146, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !167)
// CHECK:STDOUT: !162 = !DILocalVariable(arg: 1, scope: !161, type: !10)
// CHECK:STDOUT: !166 = !DILocation(line: 36, column: 1, scope: !161)
// CHECK:STDOUT: !167 = !{!162}
// CHECK:STDOUT: !168 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !169 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Int.9452f4c51951679b.Core:Inc.Core.9025b11fc94ef1f2", scope: null, file: !168, line: 396, type: !39, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !176)
// CHECK:STDOUT: !170 = !DILocalVariable(arg: 1, scope: !169, type: !6)
// CHECK:STDOUT: !172 = !DILocation(line: 398, column: 5, scope: !169)
// CHECK:STDOUT: !173 = !{null, !6, !6}
// CHECK:STDOUT: !174 = !DISubroutineType(types: !173)
// CHECK:STDOUT: !175 = !DILocation(line: 396, column: 3, scope: !169)
// CHECK:STDOUT: !176 = !{!170}
// CHECK:STDOUT: !177 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.a666593c198d3006", scope: null, file: !146, line: 36, type: !39, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !183)
// CHECK:STDOUT: !178 = !DILocalVariable(arg: 1, scope: !177, type: !6)
// CHECK:STDOUT: !182 = !DILocation(line: 36, column: 1, scope: !177)
// CHECK:STDOUT: !183 = !{!178}
// CHECK:STDOUT: !184 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.93b6bdd35887fe1e", scope: null, file: !146, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !190)
// CHECK:STDOUT: !185 = !DILocalVariable(arg: 1, scope: !184, type: !10)
// CHECK:STDOUT: !189 = !DILocation(line: 36, column: 1, scope: !184)
// CHECK:STDOUT: !190 = !{!185}
// CHECK:STDOUT: !191 = distinct !DISubprogram(name: "Size", linkageName: "_CSize.Buf.Core.2fee1b7178adff69", scope: null, file: !45, line: 44, type: !123, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !198)
// CHECK:STDOUT: !192 = !DILocalVariable(arg: 1, scope: !191, type: !10)
// CHECK:STDOUT: !196 = !DILocation(line: 44, column: 33, scope: !191)
// CHECK:STDOUT: !197 = !DILocation(line: 44, column: 26, scope: !191)
// CHECK:STDOUT: !198 = !{!192}
// CHECK:STDOUT: !199 = distinct !DISubprogram(name: "AsSlice", linkageName: "_CAsSlice.Buf.Core.2fee1b7178adff69", scope: null, file: !45, line: 54, type: !129, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !208)
// CHECK:STDOUT: !200 = !DILocalVariable(arg: 1, scope: !199, type: !10)
// CHECK:STDOUT: !204 = !DILocation(line: 55, column: 32, scope: !199)
// CHECK:STDOUT: !205 = !DILocation(line: 55, column: 42, scope: !199)
// CHECK:STDOUT: !206 = !DILocation(line: 55, column: 12, scope: !199)
// CHECK:STDOUT: !207 = !DILocation(line: 55, column: 5, scope: !199)
// CHECK:STDOUT: !208 = !{!200}
// CHECK:STDOUT: !209 = !DIFile(filename: "{{.*}}/prelude/types/slice.carbon", directory: "")
// CHECK:STDOUT: !210 = distinct !DISubprogram(name: "Data", linkageName: "_CData.Slice.Core.2fee1b7178adff69", scope: null, file: !209, line: 38, type: !129, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !217)
// CHECK:STDOUT: !211 = !DILocalVariable(arg: 1, scope: !210, type: !10)
// CHECK:STDOUT: !215 = !DILocation(line: 38, column: 32, scope: !210)
// CHECK:STDOUT: !216 = !DILocation(line: 38, column: 25, scope: !210)
// CHECK:STDOUT: !217 = !{!211}
// CHECK:STDOUT: !218 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.79c980c322ceaa46", scope: null, file: !146, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !224)
// CHECK:STDOUT: !219 = !DILocalVariable(arg: 1, scope: !218, type: !10)
// CHECK:STDOUT: !222 = !DILocation(line: 38, column: 5, scope: !218)
// CHECK:STDOUT: !223 = !DILocation(line: 36, column: 1, scope: !218)
// CHECK:STDOUT: !224 = !{!219}
// CHECK:STDOUT: !225 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Slice.Core.2fee1b7178adff69", scope: null, file: !209, line: 40, type: !32, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !243)
// CHECK:STDOUT: !226 = !DILocalVariable(arg: 1, scope: !225, type: !10)
// CHECK:STDOUT: !227 = !DILocalVariable(arg: 2, scope: !225, type: !6)
// CHECK:STDOUT: !232 = !DILocation(line: 41, column: 9, scope: !225)
// CHECK:STDOUT: !233 = !DILocation(line: 41, column: 18, scope: !225)
// CHECK:STDOUT: !234 = !DILocation(line: 41, column: 23, scope: !225)
// CHECK:STDOUT: !235 = !DILocation(line: 41, column: 8, scope: !225)
// CHECK:STDOUT: !236 = !DILocation(line: 42, column: 7, scope: !225)
// CHECK:STDOUT: !237 = !DILocation(line: 41, column: 5, scope: !225)
// CHECK:STDOUT: !238 = !DILocation(line: 44, column: 27, scope: !225)
// CHECK:STDOUT: !240 = !DILocation(line: 44, column: 13, scope: !225)
// CHECK:STDOUT: !241 = !DILocation(line: 44, column: 12, scope: !225)
// CHECK:STDOUT: !242 = !DILocation(line: 44, column: 5, scope: !225)
// CHECK:STDOUT: !243 = !{!226, !227}
// CHECK:STDOUT: !244 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Buf.b30481ddd22ae53e.Core:DestroyImpl.Core.2fee1b7178adff69", scope: null, file: !45, line: 59, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !250)
// CHECK:STDOUT: !245 = !DILocalVariable(arg: 1, scope: !244, type: !10)
// CHECK:STDOUT: !247 = !DILocation(line: 59, column: 32, scope: !244)
// CHECK:STDOUT: !248 = !DILocation(line: 59, column: 23, scope: !244)
// CHECK:STDOUT: !249 = !DILocation(line: 59, column: 5, scope: !244)
// CHECK:STDOUT: !250 = !{!245}
// CHECK:STDOUT: !251 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:AddAssignWith.b59e374b0649c9ad.Core:Int.9452f4c51951679b.Core:AddAssignWith.ab03190a9e911cb4.Core.953e44e7a6a5325d", scope: null, file: !168, line: 331, type: !174, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !258)
// CHECK:STDOUT: !252 = !DILocalVariable(arg: 1, scope: !251, type: !6)
// CHECK:STDOUT: !253 = !DILocalVariable(arg: 2, scope: !251, type: !6)
// CHECK:STDOUT: !255 = !DILocation(line: 331, column: 3, scope: !251)
// CHECK:STDOUT: !256 = !{!6, !6}
// CHECK:STDOUT: !257 = !DISubroutineType(types: !256)
// CHECK:STDOUT: !258 = !{!252, !253}
// CHECK:STDOUT: !259 = distinct !DISubprogram(name: "UnsafeMake", linkageName: "_CUnsafeMake.Slice.Core.2fee1b7178adff69", scope: null, file: !209, line: 32, type: !29, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !270)
// CHECK:STDOUT: !260 = !DILocalVariable(arg: 1, scope: !259, type: !10)
// CHECK:STDOUT: !261 = !DILocalVariable(arg: 2, scope: !259, type: !6)
// CHECK:STDOUT: !268 = !DILocation(line: 33, column: 12, scope: !259)
// CHECK:STDOUT: !269 = !DILocation(line: 33, column: 5, scope: !259)
// CHECK:STDOUT: !270 = !{!260, !261}
// CHECK:STDOUT: !271 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.e15ccaa82e08611e", scope: null, file: !168, line: 64, type: !257, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !279)
// CHECK:STDOUT: !272 = !DILocalVariable(arg: 1, scope: !271, type: !6)
// CHECK:STDOUT: !276 = !DILocation(line: 66, column: 17, scope: !271)
// CHECK:STDOUT: !278 = !DILocation(line: 66, column: 5, scope: !271)
// CHECK:STDOUT: !279 = !{!272}
// CHECK:STDOUT: !280 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.9025b11fc94ef1f2", scope: null, file: !168, line: 59, type: !257, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !287)
// CHECK:STDOUT: !281 = !DILocalVariable(arg: 1, scope: !280, type: !6)
// CHECK:STDOUT: !286 = !DILocation(line: 59, column: 28, scope: !280)
// CHECK:STDOUT: !287 = !{!281}
// CHECK:STDOUT:
