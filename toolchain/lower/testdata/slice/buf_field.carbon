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
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [48 x i8] c"carbon: Core.Buf size is negative; terminating\0A\00", align 1
// CHECK:STDOUT: @1 = private unnamed_addr constant [45 x i8] c"carbon: heap allocation failed; terminating\0A\00", align 1
// CHECK:STDOUT: @2 = private unnamed_addr constant [51 x i8] c"carbon: Core.Buf index out of bounds; terminating\0A\00", align 1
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
// CHECK:STDOUT:   %.loc17_48.1.b = getelementptr inbounds nuw { { ptr, i64 } }, ptr %o.var, i32 0, i32 0, !dbg !20
// CHECK:STDOUT:   call void @_CMake.Buf.Core.2fee1b7178adff69(ptr %.loc17_48.1.b, i64 %n, i32 7), !dbg !21
// CHECK:STDOUT:   %.loc18_11.1.b = getelementptr inbounds nuw { { ptr, i64 } }, ptr %o.var, i32 0, i32 0, !dbg !25
// CHECK:STDOUT:   %Buf.Get.call = call i32 @_CGet.Buf.Core.2fee1b7178adff69(ptr %.loc18_11.1.b, i64 0), !dbg !25
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5346fe18eab0451d(ptr %o.var), !dbg !18
// CHECK:STDOUT:   ret i32 %Buf.Get.call, !dbg !28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.0f76165e3856263b:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !30 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_3.1.size = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 1, !dbg !32
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %.loc17_3.1.size), !dbg !32
// CHECK:STDOUT:   %.loc17_3.4.ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 0, !dbg !32
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4f29d15a20894e9b(ptr %.loc17_3.4.ptr), !dbg !32
// CHECK:STDOUT:   ret void, !dbg !32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e30dd10acfd3c46c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !36 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_3.1.size = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 1, !dbg !38
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %.loc17_3.1.size), !dbg !38
// CHECK:STDOUT:   %.loc17_3.4.ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 0, !dbg !38
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4f29d15a20894e9b(ptr %.loc17_3.4.ptr), !dbg !38
// CHECK:STDOUT:   ret void, !dbg !38
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.5b128541135a2fa5:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !40 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_3.1.b = getelementptr inbounds nuw { { ptr, i64 } }, ptr %self, i32 0, i32 0, !dbg !42
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4681a5103d968f8b(ptr %.loc17_3.1.b), !dbg !42
// CHECK:STDOUT:   ret void, !dbg !42
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a97b2b12de121bed:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !44 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_3.1.b = getelementptr inbounds nuw { { ptr, i64 } }, ptr %self, i32 0, i32 0, !dbg !46
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4681a5103d968f8b(ptr %.loc17_3.1.b), !dbg !46
// CHECK:STDOUT:   ret void, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.7b0d96b60c10e511:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !49 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.size = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 1, !dbg !51
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %.1.size), !dbg !51
// CHECK:STDOUT:   %.4.ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 0, !dbg !51
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4f29d15a20894e9b(ptr %.4.ptr), !dbg !51
// CHECK:STDOUT:   ret void, !dbg !51
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake.Buf.Core.2fee1b7178adff69(ptr sret({ ptr, i64 }) %return, i64 %size, i32 %fill) #0 !dbg !54 {
// CHECK:STDOUT:   %1 = alloca ptr, align 8, !dbg !65
// CHECK:STDOUT:   %2 = alloca i64, align 8, !dbg !77
// CHECK:STDOUT:   %3 = icmp slt i64 %size, 0, !dbg !61
// CHECK:STDOUT:   br i1 %3, label %4, label %6, !dbg !62
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !63
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !63
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !63
// CHECK:STDOUT:   %5 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !63
// CHECK:STDOUT:   call void @abort(), !dbg !63
// CHECK:STDOUT:   br label %6, !dbg !64
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %4, %0
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !65
// CHECK:STDOUT:   %heap.bytes.mul = call { i64, i1 } @llvm.umul.with.overflow.i64(i64 %size, i64 4), !dbg !67
// CHECK:STDOUT:   %heap.bytes = extractvalue { i64, i1 } %heap.bytes.mul, 0, !dbg !67
// CHECK:STDOUT:   %heap.bytes.overflow = extractvalue { i64, i1 } %heap.bytes.mul, 1, !dbg !67
// CHECK:STDOUT:   %heap.bytes.is_zero = icmp eq i64 %heap.bytes, 0, !dbg !67
// CHECK:STDOUT:   %heap.bytes.nonzero = select i1 %heap.bytes.is_zero, i64 1, i64 %heap.bytes, !dbg !67
// CHECK:STDOUT:   %heap.block = call ptr @malloc(i64 %heap.bytes.nonzero), !dbg !67
// CHECK:STDOUT:   %heap.result = select i1 %heap.bytes.overflow, ptr null, ptr %heap.block, !dbg !67
// CHECK:STDOUT:   store ptr %heap.result, ptr %1, align 8, !dbg !65
// CHECK:STDOUT:   %7 = load ptr, ptr %1, align 8, !dbg !69
// CHECK:STDOUT:   %8 = icmp eq ptr %7, null, !dbg !70
// CHECK:STDOUT:   br i1 %8, label %9, label %11, !dbg !71
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %6
// CHECK:STDOUT:   %fail_stop.load1 = load { ptr, i64 }, ptr @const.anon.1, align 8, !dbg !72
// CHECK:STDOUT:   %fail_stop.ptr2 = extractvalue { ptr, i64 } %fail_stop.load1, 0, !dbg !72
// CHECK:STDOUT:   %fail_stop.size3 = extractvalue { ptr, i64 } %fail_stop.load1, 1, !dbg !72
// CHECK:STDOUT:   %10 = call i64 @write(i32 2, ptr %fail_stop.ptr2, i64 %fail_stop.size3), !dbg !72
// CHECK:STDOUT:   call void @abort(), !dbg !72
// CHECK:STDOUT:   br label %11, !dbg !73
// CHECK:STDOUT:
// CHECK:STDOUT: 11:                                               ; preds = %9, %6
// CHECK:STDOUT:   %12 = load ptr, ptr %1, align 8, !dbg !74
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %2), !dbg !77
// CHECK:STDOUT:   store i64 0, ptr %2, align 8, !dbg !77
// CHECK:STDOUT:   br label %13, !dbg !79
// CHECK:STDOUT:
// CHECK:STDOUT: 13:                                               ; preds = %16, %11
// CHECK:STDOUT:   %14 = load i64, ptr %2, align 8, !dbg !80
// CHECK:STDOUT:   %15 = icmp slt i64 %14, %size, !dbg !80
// CHECK:STDOUT:   br i1 %15, label %16, label %18, !dbg !79
// CHECK:STDOUT:
// CHECK:STDOUT: 16:                                               ; preds = %13
// CHECK:STDOUT:   %17 = load i64, ptr %2, align 8, !dbg !83
// CHECK:STDOUT:   %ptr.offset = getelementptr inbounds i32, ptr %12, i64 %17, !dbg !84
// CHECK:STDOUT:   store i32 %fill, ptr %ptr.offset, align 4, !dbg !85
// CHECK:STDOUT:   call void @"_COp.Int.9452f4c51951679b.Core:Inc.Core.9025b11fc94ef1f2"(ptr %2), !dbg !88
// CHECK:STDOUT:   br label %13, !dbg !89
// CHECK:STDOUT:
// CHECK:STDOUT: 18:                                               ; preds = %13
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %return, i32 0, i32 0, !dbg !92
// CHECK:STDOUT:   store ptr %12, ptr %ptr, align 8, !dbg !92
// CHECK:STDOUT:   %size4 = getelementptr inbounds nuw { ptr, i64 }, ptr %return, i32 0, i32 1, !dbg !92
// CHECK:STDOUT:   store i64 %size, ptr %size4, align 8, !dbg !92
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a666593c198d3006(ptr %2), !dbg !77
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.93b6bdd35887fe1e(ptr %1), !dbg !65
// CHECK:STDOUT:   ret void, !dbg !93
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Buf.Core.2fee1b7178adff69(ptr %self, i64 %i) #0 !dbg !95 {
// CHECK:STDOUT:   %temp = alloca { ptr, i64 }, align 8, !dbg !102
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !102
// CHECK:STDOUT:   call void @_CAsSlice.Buf.Core.2fee1b7178adff69(ptr %temp, ptr %self), !dbg !102
// CHECK:STDOUT:   %1 = call i32 @_CGet.Slice.Core.2fee1b7178adff69(ptr %temp, i64 %i), !dbg !102
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.79c980c322ceaa46(ptr %temp), !dbg !102
// CHECK:STDOUT:   ret i32 %1, !dbg !106
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.5346fe18eab0451d(ptr %t) #0 !dbg !109 {
// CHECK:STDOUT:   call void @"_COp.a97b2b12de121bed:core.SubobjectDestroy.Core"(ptr %t), !dbg !113
// CHECK:STDOUT:   ret void, !dbg !114
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !116 {
// CHECK:STDOUT:   ret void, !dbg !121
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4f29d15a20894e9b(ptr %t) #0 !dbg !123 {
// CHECK:STDOUT:   ret void, !dbg !128
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4681a5103d968f8b(ptr %t) #0 !dbg !130 {
// CHECK:STDOUT:   call void @"_COp.Buf.b30481ddd22ae53e.Core:DestroyImpl.Core.2fee1b7178adff69"(ptr %t), !dbg !133
// CHECK:STDOUT:   call void @"_COp.e30dd10acfd3c46c:core.SubobjectDestroy.Core"(ptr %t), !dbg !134
// CHECK:STDOUT:   ret void, !dbg !135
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
// CHECK:STDOUT: define linkonce_odr void @"_COp.Int.9452f4c51951679b.Core:Inc.Core.9025b11fc94ef1f2"(ptr %self) #0 !dbg !138 {
// CHECK:STDOUT:   call void @"_COp:thunk:AddAssignWith.b59e374b0649c9ad.Core:Int.9452f4c51951679b.Core:AddAssignWith.ab03190a9e911cb4.Core.953e44e7a6a5325d"(ptr %self, i64 1), !dbg !141
// CHECK:STDOUT:   ret void, !dbg !144
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.a666593c198d3006(ptr %t) #0 !dbg !146 {
// CHECK:STDOUT:   ret void, !dbg !151
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.93b6bdd35887fe1e(ptr %t) #0 !dbg !153 {
// CHECK:STDOUT:   ret void, !dbg !158
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAsSlice.Buf.Core.2fee1b7178adff69(ptr sret({ ptr, i64 }) %return, ptr %self) #0 !dbg !160 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 0, !dbg !165
// CHECK:STDOUT:   %1 = load ptr, ptr %ptr, align 8, !dbg !165
// CHECK:STDOUT:   %size = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 1, !dbg !166
// CHECK:STDOUT:   %2 = load i64, ptr %size, align 8, !dbg !166
// CHECK:STDOUT:   call void @_CUnsafeMake.Slice.Core.2fee1b7178adff69(ptr %return, ptr %1, i64 %2), !dbg !167
// CHECK:STDOUT:   ret void, !dbg !170
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Slice.Core.2fee1b7178adff69(ptr %self, i64 %i) #0 !dbg !173 {
// CHECK:STDOUT:   %1 = icmp slt i64 %i, 0, !dbg !180
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !180
// CHECK:STDOUT:   br i1 %2, label %3, label %6, !dbg !180
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %size = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 1, !dbg !182
// CHECK:STDOUT:   %4 = load i64, ptr %size, align 8, !dbg !182
// CHECK:STDOUT:   %5 = icmp sge i64 %i, %4, !dbg !181
// CHECK:STDOUT:   br label %6, !dbg !180
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %3, %0
// CHECK:STDOUT:   %7 = phi i1 [ true, %0 ], [ %5, %3 ]
// CHECK:STDOUT:   br i1 %7, label %8, label %10, !dbg !183
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %6
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon.2, align 8, !dbg !184
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !184
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !184
// CHECK:STDOUT:   %9 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !184
// CHECK:STDOUT:   call void @abort(), !dbg !184
// CHECK:STDOUT:   br label %10, !dbg !185
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %8, %6
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 0, !dbg !186
// CHECK:STDOUT:   %11 = load ptr, ptr %ptr, align 8, !dbg !186
// CHECK:STDOUT:   %ptr.offset = getelementptr inbounds i32, ptr %11, i64 %i, !dbg !188
// CHECK:STDOUT:   %12 = load i32, ptr %ptr.offset, align 4, !dbg !189
// CHECK:STDOUT:   ret i32 %12, !dbg !190
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.79c980c322ceaa46(ptr %t) #0 !dbg !192 {
// CHECK:STDOUT:   call void @"_COp.7b0d96b60c10e511:core.SubobjectDestroy.Core"(ptr %t), !dbg !196
// CHECK:STDOUT:   ret void, !dbg !197
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.Buf.b30481ddd22ae53e.Core:DestroyImpl.Core.2fee1b7178adff69"(ptr %self) #0 !dbg !199 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 0, !dbg !202
// CHECK:STDOUT:   %1 = load ptr, ptr %ptr, align 8, !dbg !202
// CHECK:STDOUT:   call void @free(ptr %1), !dbg !203
// CHECK:STDOUT:   ret void, !dbg !204
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp:thunk:AddAssignWith.b59e374b0649c9ad.Core:Int.9452f4c51951679b.Core:AddAssignWith.ab03190a9e911cb4.Core.953e44e7a6a5325d"(ptr %self, i64 %other) #4 !dbg !206 {
// CHECK:STDOUT:   %1 = call i64 @"_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.e15ccaa82e08611e"(i64 %other), !dbg !210
// CHECK:STDOUT:   %2 = load i64, ptr %self, align 8, !dbg !210
// CHECK:STDOUT:   %3 = add i64 %2, %1, !dbg !210
// CHECK:STDOUT:   store i64 %3, ptr %self, align 8, !dbg !210
// CHECK:STDOUT:   ret void, !dbg !210
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CUnsafeMake.Slice.Core.2fee1b7178adff69(ptr sret({ ptr, i64 }) %return, ptr %p, i64 %size) #0 !dbg !214 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %return, i32 0, i32 0, !dbg !223
// CHECK:STDOUT:   store ptr %p, ptr %ptr, align 8, !dbg !223
// CHECK:STDOUT:   %size1 = getelementptr inbounds nuw { ptr, i64 }, ptr %return, i32 0, i32 1, !dbg !223
// CHECK:STDOUT:   store i64 %size, ptr %size1, align 8, !dbg !223
// CHECK:STDOUT:   ret void, !dbg !224
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @free(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.e15ccaa82e08611e"(i64 %self) #0 !dbg !226 {
// CHECK:STDOUT:   %1 = call i64 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.9025b11fc94ef1f2"(i64 %self), !dbg !231
// CHECK:STDOUT:   ret i64 %1, !dbg !233
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.9025b11fc94ef1f2"(i64 %self) #0 !dbg !235 {
// CHECK:STDOUT:   ret i64 %self, !dbg !241
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.7e9df21fc3951ad1, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.4f29d15a20894e9b, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.4681a5103d968f8b, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @write, { 0, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @abort, { 0, 2, 1 }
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
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "Op", linkageName: "_COp.0f76165e3856263b:core.SubobjectDestroy.Core", scope: null, file: !4, line: 17, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !35)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 1, scope: !30, type: !10)
// CHECK:STDOUT: !32 = !DILocation(line: 17, column: 3, scope: !30)
// CHECK:STDOUT: !33 = !{null, !7}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !35 = !{!31}
// CHECK:STDOUT: !36 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e30dd10acfd3c46c:core.SubobjectDestroy.Core", scope: null, file: !4, line: 17, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !39)
// CHECK:STDOUT: !37 = !DILocalVariable(arg: 1, scope: !36, type: !10)
// CHECK:STDOUT: !38 = !DILocation(line: 17, column: 3, scope: !36)
// CHECK:STDOUT: !39 = !{!37}
// CHECK:STDOUT: !40 = distinct !DISubprogram(name: "Op", linkageName: "_COp.5b128541135a2fa5:core.SubobjectDestroy.Core", scope: null, file: !4, line: 17, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !43)
// CHECK:STDOUT: !41 = !DILocalVariable(arg: 1, scope: !40, type: !10)
// CHECK:STDOUT: !42 = !DILocation(line: 17, column: 3, scope: !40)
// CHECK:STDOUT: !43 = !{!41}
// CHECK:STDOUT: !44 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a97b2b12de121bed:core.SubobjectDestroy.Core", scope: null, file: !4, line: 17, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !47)
// CHECK:STDOUT: !45 = !DILocalVariable(arg: 1, scope: !44, type: !10)
// CHECK:STDOUT: !46 = !DILocation(line: 17, column: 3, scope: !44)
// CHECK:STDOUT: !47 = !{!45}
// CHECK:STDOUT: !48 = !DIFile(filename: "{{.*}}/prelude/types/buf.carbon", directory: "")
// CHECK:STDOUT: !49 = distinct !DISubprogram(name: "Op", linkageName: "_COp.7b0d96b60c10e511:core.SubobjectDestroy.Core", scope: null, file: !48, line: 45, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !52)
// CHECK:STDOUT: !50 = !DILocalVariable(arg: 1, scope: !49, type: !10)
// CHECK:STDOUT: !51 = !DILocation(line: 45, column: 38, scope: !49)
// CHECK:STDOUT: !52 = !{!50}
// CHECK:STDOUT: !54 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Buf.Core.2fee1b7178adff69", scope: null, file: !48, line: 28, type: !23, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !94)
// CHECK:STDOUT: !55 = !DILocalVariable(arg: 1, scope: !54, type: !7)
// CHECK:STDOUT: !56 = !DILocalVariable(arg: 2, scope: !54, type: !6)
// CHECK:STDOUT: !61 = !DILocation(line: 29, column: 9, scope: !54)
// CHECK:STDOUT: !62 = !DILocation(line: 29, column: 8, scope: !54)
// CHECK:STDOUT: !63 = !DILocation(line: 30, column: 7, scope: !54)
// CHECK:STDOUT: !64 = !DILocation(line: 29, column: 5, scope: !54)
// CHECK:STDOUT: !65 = !DILocation(line: 32, column: 5, scope: !54)
// CHECK:STDOUT: !67 = !DILocation(line: 32, column: 38, scope: !54)
// CHECK:STDOUT: !69 = !DILocation(line: 33, column: 23, scope: !54)
// CHECK:STDOUT: !70 = !DILocation(line: 33, column: 9, scope: !54)
// CHECK:STDOUT: !71 = !DILocation(line: 33, column: 8, scope: !54)
// CHECK:STDOUT: !72 = !DILocation(line: 34, column: 7, scope: !54)
// CHECK:STDOUT: !73 = !DILocation(line: 33, column: 5, scope: !54)
// CHECK:STDOUT: !74 = !DILocation(line: 36, column: 19, scope: !54)
// CHECK:STDOUT: !77 = !DILocation(line: 37, column: 5, scope: !54)
// CHECK:STDOUT: !79 = !DILocation(line: 38, column: 11, scope: !54)
// CHECK:STDOUT: !80 = !DILocation(line: 38, column: 12, scope: !54)
// CHECK:STDOUT: !83 = !DILocation(line: 39, column: 27, scope: !54)
// CHECK:STDOUT: !84 = !DILocation(line: 39, column: 8, scope: !54)
// CHECK:STDOUT: !85 = !DILocation(line: 39, column: 7, scope: !54)
// CHECK:STDOUT: !88 = !DILocation(line: 40, column: 7, scope: !54)
// CHECK:STDOUT: !89 = !DILocation(line: 38, column: 5, scope: !54)
// CHECK:STDOUT: !92 = !DILocation(line: 42, column: 12, scope: !54)
// CHECK:STDOUT: !93 = !DILocation(line: 42, column: 5, scope: !54)
// CHECK:STDOUT: !94 = !{!55, !56}
// CHECK:STDOUT: !95 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Buf.Core.2fee1b7178adff69", scope: null, file: !48, line: 45, type: !27, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !107)
// CHECK:STDOUT: !96 = !DILocalVariable(arg: 1, scope: !95, type: !10)
// CHECK:STDOUT: !97 = !DILocalVariable(arg: 2, scope: !95, type: !7)
// CHECK:STDOUT: !102 = !DILocation(line: 45, column: 38, scope: !95)
// CHECK:STDOUT: !103 = !{!10, !10}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !106 = !DILocation(line: 45, column: 31, scope: !95)
// CHECK:STDOUT: !107 = !{!96, !97}
// CHECK:STDOUT: !108 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !109 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.5346fe18eab0451d", scope: null, file: !108, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !115)
// CHECK:STDOUT: !110 = !DILocalVariable(arg: 1, scope: !109, type: !10)
// CHECK:STDOUT: !113 = !DILocation(line: 38, column: 5, scope: !109)
// CHECK:STDOUT: !114 = !DILocation(line: 36, column: 1, scope: !109)
// CHECK:STDOUT: !115 = !{!110}
// CHECK:STDOUT: !116 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !108, line: 36, type: !34, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !122)
// CHECK:STDOUT: !117 = !DILocalVariable(arg: 1, scope: !116, type: !7)
// CHECK:STDOUT: !121 = !DILocation(line: 36, column: 1, scope: !116)
// CHECK:STDOUT: !122 = !{!117}
// CHECK:STDOUT: !123 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4f29d15a20894e9b", scope: null, file: !108, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !129)
// CHECK:STDOUT: !124 = !DILocalVariable(arg: 1, scope: !123, type: !10)
// CHECK:STDOUT: !128 = !DILocation(line: 36, column: 1, scope: !123)
// CHECK:STDOUT: !129 = !{!124}
// CHECK:STDOUT: !130 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4681a5103d968f8b", scope: null, file: !108, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !136)
// CHECK:STDOUT: !131 = !DILocalVariable(arg: 1, scope: !130, type: !10)
// CHECK:STDOUT: !133 = !DILocation(line: 37, column: 5, scope: !130)
// CHECK:STDOUT: !134 = !DILocation(line: 38, column: 5, scope: !130)
// CHECK:STDOUT: !135 = !DILocation(line: 36, column: 1, scope: !130)
// CHECK:STDOUT: !136 = !{!131}
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !138 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Int.9452f4c51951679b.Core:Inc.Core.9025b11fc94ef1f2", scope: null, file: !137, line: 396, type: !34, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !145)
// CHECK:STDOUT: !139 = !DILocalVariable(arg: 1, scope: !138, type: !7)
// CHECK:STDOUT: !141 = !DILocation(line: 398, column: 5, scope: !138)
// CHECK:STDOUT: !142 = !{null, !7, !7}
// CHECK:STDOUT: !143 = !DISubroutineType(types: !142)
// CHECK:STDOUT: !144 = !DILocation(line: 396, column: 3, scope: !138)
// CHECK:STDOUT: !145 = !{!139}
// CHECK:STDOUT: !146 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.a666593c198d3006", scope: null, file: !108, line: 36, type: !34, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !152)
// CHECK:STDOUT: !147 = !DILocalVariable(arg: 1, scope: !146, type: !7)
// CHECK:STDOUT: !151 = !DILocation(line: 36, column: 1, scope: !146)
// CHECK:STDOUT: !152 = !{!147}
// CHECK:STDOUT: !153 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.93b6bdd35887fe1e", scope: null, file: !108, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !159)
// CHECK:STDOUT: !154 = !DILocalVariable(arg: 1, scope: !153, type: !10)
// CHECK:STDOUT: !158 = !DILocation(line: 36, column: 1, scope: !153)
// CHECK:STDOUT: !159 = !{!154}
// CHECK:STDOUT: !160 = distinct !DISubprogram(name: "AsSlice", linkageName: "_CAsSlice.Buf.Core.2fee1b7178adff69", scope: null, file: !48, line: 54, type: !104, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !171)
// CHECK:STDOUT: !161 = !DILocalVariable(arg: 1, scope: !160, type: !10)
// CHECK:STDOUT: !165 = !DILocation(line: 55, column: 32, scope: !160)
// CHECK:STDOUT: !166 = !DILocation(line: 55, column: 42, scope: !160)
// CHECK:STDOUT: !167 = !DILocation(line: 55, column: 12, scope: !160)
// CHECK:STDOUT: !168 = !{!10, !10, !7}
// CHECK:STDOUT: !169 = !DISubroutineType(types: !168)
// CHECK:STDOUT: !170 = !DILocation(line: 55, column: 5, scope: !160)
// CHECK:STDOUT: !171 = !{!161}
// CHECK:STDOUT: !172 = !DIFile(filename: "{{.*}}/prelude/types/slice.carbon", directory: "")
// CHECK:STDOUT: !173 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Slice.Core.2fee1b7178adff69", scope: null, file: !172, line: 40, type: !27, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !191)
// CHECK:STDOUT: !174 = !DILocalVariable(arg: 1, scope: !173, type: !10)
// CHECK:STDOUT: !175 = !DILocalVariable(arg: 2, scope: !173, type: !7)
// CHECK:STDOUT: !180 = !DILocation(line: 41, column: 9, scope: !173)
// CHECK:STDOUT: !181 = !DILocation(line: 41, column: 18, scope: !173)
// CHECK:STDOUT: !182 = !DILocation(line: 41, column: 23, scope: !173)
// CHECK:STDOUT: !183 = !DILocation(line: 41, column: 8, scope: !173)
// CHECK:STDOUT: !184 = !DILocation(line: 42, column: 7, scope: !173)
// CHECK:STDOUT: !185 = !DILocation(line: 41, column: 5, scope: !173)
// CHECK:STDOUT: !186 = !DILocation(line: 44, column: 27, scope: !173)
// CHECK:STDOUT: !188 = !DILocation(line: 44, column: 13, scope: !173)
// CHECK:STDOUT: !189 = !DILocation(line: 44, column: 12, scope: !173)
// CHECK:STDOUT: !190 = !DILocation(line: 44, column: 5, scope: !173)
// CHECK:STDOUT: !191 = !{!174, !175}
// CHECK:STDOUT: !192 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.79c980c322ceaa46", scope: null, file: !108, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !198)
// CHECK:STDOUT: !193 = !DILocalVariable(arg: 1, scope: !192, type: !10)
// CHECK:STDOUT: !196 = !DILocation(line: 38, column: 5, scope: !192)
// CHECK:STDOUT: !197 = !DILocation(line: 36, column: 1, scope: !192)
// CHECK:STDOUT: !198 = !{!193}
// CHECK:STDOUT: !199 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Buf.b30481ddd22ae53e.Core:DestroyImpl.Core.2fee1b7178adff69", scope: null, file: !48, line: 59, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !205)
// CHECK:STDOUT: !200 = !DILocalVariable(arg: 1, scope: !199, type: !10)
// CHECK:STDOUT: !202 = !DILocation(line: 59, column: 32, scope: !199)
// CHECK:STDOUT: !203 = !DILocation(line: 59, column: 23, scope: !199)
// CHECK:STDOUT: !204 = !DILocation(line: 59, column: 5, scope: !199)
// CHECK:STDOUT: !205 = !{!200}
// CHECK:STDOUT: !206 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:AddAssignWith.b59e374b0649c9ad.Core:Int.9452f4c51951679b.Core:AddAssignWith.ab03190a9e911cb4.Core.953e44e7a6a5325d", scope: null, file: !137, line: 331, type: !143, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !213)
// CHECK:STDOUT: !207 = !DILocalVariable(arg: 1, scope: !206, type: !7)
// CHECK:STDOUT: !208 = !DILocalVariable(arg: 2, scope: !206, type: !7)
// CHECK:STDOUT: !210 = !DILocation(line: 331, column: 3, scope: !206)
// CHECK:STDOUT: !211 = !{!7, !7}
// CHECK:STDOUT: !212 = !DISubroutineType(types: !211)
// CHECK:STDOUT: !213 = !{!207, !208}
// CHECK:STDOUT: !214 = distinct !DISubprogram(name: "UnsafeMake", linkageName: "_CUnsafeMake.Slice.Core.2fee1b7178adff69", scope: null, file: !172, line: 32, type: !169, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !225)
// CHECK:STDOUT: !215 = !DILocalVariable(arg: 1, scope: !214, type: !10)
// CHECK:STDOUT: !216 = !DILocalVariable(arg: 2, scope: !214, type: !7)
// CHECK:STDOUT: !223 = !DILocation(line: 33, column: 12, scope: !214)
// CHECK:STDOUT: !224 = !DILocation(line: 33, column: 5, scope: !214)
// CHECK:STDOUT: !225 = !{!215, !216}
// CHECK:STDOUT: !226 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.e15ccaa82e08611e", scope: null, file: !137, line: 64, type: !212, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !234)
// CHECK:STDOUT: !227 = !DILocalVariable(arg: 1, scope: !226, type: !7)
// CHECK:STDOUT: !231 = !DILocation(line: 66, column: 17, scope: !226)
// CHECK:STDOUT: !233 = !DILocation(line: 66, column: 5, scope: !226)
// CHECK:STDOUT: !234 = !{!227}
// CHECK:STDOUT: !235 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.9025b11fc94ef1f2", scope: null, file: !137, line: 59, type: !212, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !242)
// CHECK:STDOUT: !236 = !DILocalVariable(arg: 1, scope: !235, type: !7)
// CHECK:STDOUT: !241 = !DILocation(line: 59, column: 28, scope: !235)
// CHECK:STDOUT: !242 = !{!236}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'declared_owner.carbon'
// CHECK:STDOUT: source_filename = "declared_owner.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [48 x i8] c"carbon: Core.Buf size is negative; terminating\0A\00", align 1
// CHECK:STDOUT: @1 = private unnamed_addr constant [45 x i8] c"carbon: heap allocation failed; terminating\0A\00", align 1
// CHECK:STDOUT: @2 = private unnamed_addr constant [51 x i8] c"carbon: Core.Buf index out of bounds; terminating\0A\00", align 1
// CHECK:STDOUT: @const.anon = internal constant { ptr, i64 } { ptr @0, i64 47 }
// CHECK:STDOUT: @const.anon.1 = internal constant { ptr, i64 } { ptr @1, i64 44 }
// CHECK:STDOUT: @3 = private unnamed_addr constant [53 x i8] c"carbon: Core.Slice index out of bounds; terminating\0A\00", align 1
// CHECK:STDOUT: @4 = private unnamed_addr constant [62 x i8] c"carbon: Core.Slice.Subslice range out of bounds; terminating\0A\00", align 1
// CHECK:STDOUT: @const.anon.2 = internal constant { ptr, i64 } { ptr @3, i64 52 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.OwnerWithOp.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !245 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !248
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CG.Main(i64 %n) #0 !dbg !250 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca { { ptr, i64 } }, align 8, !dbg !255
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !255
// CHECK:STDOUT:   %.loc22_54.1.b = getelementptr inbounds nuw { { ptr, i64 } }, ptr %o.var, i32 0, i32 0, !dbg !257
// CHECK:STDOUT:   call void @_CMake.Buf.Core.2fee1b7178adff69(ptr %.loc22_54.1.b, i64 %n, i32 7), !dbg !258
// CHECK:STDOUT:   %.loc23_11.1.b = getelementptr inbounds nuw { { ptr, i64 } }, ptr %o.var, i32 0, i32 0, !dbg !260
// CHECK:STDOUT:   %Buf.Get.call = call i32 @_CGet.Buf.Core.2fee1b7178adff69(ptr %.loc23_11.1.b, i64 0), !dbg !260
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.d2dc6a3d141aa3d0(ptr %o.var), !dbg !255
// CHECK:STDOUT:   ret i32 %Buf.Get.call, !dbg !261
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.0f76165e3856263b:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !263 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc22_3.1.size = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 1, !dbg !265
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %.loc22_3.1.size), !dbg !265
// CHECK:STDOUT:   %.loc22_3.4.ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 0, !dbg !265
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4f29d15a20894e9b(ptr %.loc22_3.4.ptr), !dbg !265
// CHECK:STDOUT:   ret void, !dbg !265
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e30dd10acfd3c46c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !267 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc22_3.1.size = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 1, !dbg !269
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %.loc22_3.1.size), !dbg !269
// CHECK:STDOUT:   %.loc22_3.4.ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 0, !dbg !269
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4f29d15a20894e9b(ptr %.loc22_3.4.ptr), !dbg !269
// CHECK:STDOUT:   ret void, !dbg !269
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.5b128541135a2fa5:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !271 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc22_3.1.b = getelementptr inbounds nuw { { ptr, i64 } }, ptr %self, i32 0, i32 0, !dbg !273
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4681a5103d968f8b(ptr %.loc22_3.1.b), !dbg !273
// CHECK:STDOUT:   ret void, !dbg !273
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.4ebbbc619da66348:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !275 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc22_3.1.b = getelementptr inbounds nuw { { ptr, i64 } }, ptr %self, i32 0, i32 0, !dbg !277
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4681a5103d968f8b(ptr %.loc22_3.1.b), !dbg !277
// CHECK:STDOUT:   ret void, !dbg !277
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.7b0d96b60c10e511:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !279 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.size = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 1, !dbg !281
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %.1.size), !dbg !281
// CHECK:STDOUT:   %.4.ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 0, !dbg !281
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4f29d15a20894e9b(ptr %.4.ptr), !dbg !281
// CHECK:STDOUT:   ret void, !dbg !281
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake.Buf.Core.2fee1b7178adff69(ptr sret({ ptr, i64 }) %return, i64 %size, i32 %fill) #0 !dbg !283 {
// CHECK:STDOUT:   %1 = alloca ptr, align 8, !dbg !294
// CHECK:STDOUT:   %2 = alloca i64, align 8, !dbg !306
// CHECK:STDOUT:   %3 = icmp slt i64 %size, 0, !dbg !290
// CHECK:STDOUT:   br i1 %3, label %4, label %6, !dbg !291
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !292
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !292
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !292
// CHECK:STDOUT:   %5 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !292
// CHECK:STDOUT:   call void @abort(), !dbg !292
// CHECK:STDOUT:   br label %6, !dbg !293
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %4, %0
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !294
// CHECK:STDOUT:   %heap.bytes.mul = call { i64, i1 } @llvm.umul.with.overflow.i64(i64 %size, i64 4), !dbg !296
// CHECK:STDOUT:   %heap.bytes = extractvalue { i64, i1 } %heap.bytes.mul, 0, !dbg !296
// CHECK:STDOUT:   %heap.bytes.overflow = extractvalue { i64, i1 } %heap.bytes.mul, 1, !dbg !296
// CHECK:STDOUT:   %heap.bytes.is_zero = icmp eq i64 %heap.bytes, 0, !dbg !296
// CHECK:STDOUT:   %heap.bytes.nonzero = select i1 %heap.bytes.is_zero, i64 1, i64 %heap.bytes, !dbg !296
// CHECK:STDOUT:   %heap.block = call ptr @malloc(i64 %heap.bytes.nonzero), !dbg !296
// CHECK:STDOUT:   %heap.result = select i1 %heap.bytes.overflow, ptr null, ptr %heap.block, !dbg !296
// CHECK:STDOUT:   store ptr %heap.result, ptr %1, align 8, !dbg !294
// CHECK:STDOUT:   %7 = load ptr, ptr %1, align 8, !dbg !298
// CHECK:STDOUT:   %8 = icmp eq ptr %7, null, !dbg !299
// CHECK:STDOUT:   br i1 %8, label %9, label %11, !dbg !300
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %6
// CHECK:STDOUT:   %fail_stop.load1 = load { ptr, i64 }, ptr @const.anon.1, align 8, !dbg !301
// CHECK:STDOUT:   %fail_stop.ptr2 = extractvalue { ptr, i64 } %fail_stop.load1, 0, !dbg !301
// CHECK:STDOUT:   %fail_stop.size3 = extractvalue { ptr, i64 } %fail_stop.load1, 1, !dbg !301
// CHECK:STDOUT:   %10 = call i64 @write(i32 2, ptr %fail_stop.ptr2, i64 %fail_stop.size3), !dbg !301
// CHECK:STDOUT:   call void @abort(), !dbg !301
// CHECK:STDOUT:   br label %11, !dbg !302
// CHECK:STDOUT:
// CHECK:STDOUT: 11:                                               ; preds = %9, %6
// CHECK:STDOUT:   %12 = load ptr, ptr %1, align 8, !dbg !303
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %2), !dbg !306
// CHECK:STDOUT:   store i64 0, ptr %2, align 8, !dbg !306
// CHECK:STDOUT:   br label %13, !dbg !308
// CHECK:STDOUT:
// CHECK:STDOUT: 13:                                               ; preds = %16, %11
// CHECK:STDOUT:   %14 = load i64, ptr %2, align 8, !dbg !309
// CHECK:STDOUT:   %15 = icmp slt i64 %14, %size, !dbg !309
// CHECK:STDOUT:   br i1 %15, label %16, label %18, !dbg !308
// CHECK:STDOUT:
// CHECK:STDOUT: 16:                                               ; preds = %13
// CHECK:STDOUT:   %17 = load i64, ptr %2, align 8, !dbg !312
// CHECK:STDOUT:   %ptr.offset = getelementptr inbounds i32, ptr %12, i64 %17, !dbg !313
// CHECK:STDOUT:   store i32 %fill, ptr %ptr.offset, align 4, !dbg !314
// CHECK:STDOUT:   call void @"_COp.Int.9452f4c51951679b.Core:Inc.Core.9025b11fc94ef1f2"(ptr %2), !dbg !317
// CHECK:STDOUT:   br label %13, !dbg !318
// CHECK:STDOUT:
// CHECK:STDOUT: 18:                                               ; preds = %13
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %return, i32 0, i32 0, !dbg !321
// CHECK:STDOUT:   store ptr %12, ptr %ptr, align 8, !dbg !321
// CHECK:STDOUT:   %size4 = getelementptr inbounds nuw { ptr, i64 }, ptr %return, i32 0, i32 1, !dbg !321
// CHECK:STDOUT:   store i64 %size, ptr %size4, align 8, !dbg !321
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a666593c198d3006(ptr %2), !dbg !306
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.93b6bdd35887fe1e(ptr %1), !dbg !294
// CHECK:STDOUT:   ret void, !dbg !322
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Buf.Core.2fee1b7178adff69(ptr %self, i64 %i) #0 !dbg !324 {
// CHECK:STDOUT:   %temp = alloca { ptr, i64 }, align 8, !dbg !331
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !331
// CHECK:STDOUT:   call void @_CAsSlice.Buf.Core.2fee1b7178adff69(ptr %temp, ptr %self), !dbg !331
// CHECK:STDOUT:   %1 = call i32 @_CGet.Slice.Core.2fee1b7178adff69(ptr %temp, i64 %i), !dbg !331
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.79c980c322ceaa46(ptr %temp), !dbg !331
// CHECK:STDOUT:   ret i32 %1, !dbg !333
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.d2dc6a3d141aa3d0(ptr %t) #0 !dbg !335 {
// CHECK:STDOUT:   call void @"_COp.OwnerWithOp.Main:DestroyImpl.Core"(ptr %t), !dbg !338
// CHECK:STDOUT:   call void @"_COp.4ebbbc619da66348:core.SubobjectDestroy.Core"(ptr %t), !dbg !339
// CHECK:STDOUT:   ret void, !dbg !340
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !342 {
// CHECK:STDOUT:   ret void, !dbg !347
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4f29d15a20894e9b(ptr %t) #0 !dbg !349 {
// CHECK:STDOUT:   ret void, !dbg !354
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4681a5103d968f8b(ptr %t) #0 !dbg !356 {
// CHECK:STDOUT:   call void @"_COp.Buf.b30481ddd22ae53e.Core:DestroyImpl.Core.2fee1b7178adff69"(ptr %t), !dbg !359
// CHECK:STDOUT:   call void @"_COp.e30dd10acfd3c46c:core.SubobjectDestroy.Core"(ptr %t), !dbg !360
// CHECK:STDOUT:   ret void, !dbg !361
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
// CHECK:STDOUT: define linkonce_odr void @"_COp.Int.9452f4c51951679b.Core:Inc.Core.9025b11fc94ef1f2"(ptr %self) #0 !dbg !363 {
// CHECK:STDOUT:   call void @"_COp:thunk:AddAssignWith.b59e374b0649c9ad.Core:Int.9452f4c51951679b.Core:AddAssignWith.ab03190a9e911cb4.Core.953e44e7a6a5325d"(ptr %self, i64 1), !dbg !366
// CHECK:STDOUT:   ret void, !dbg !367
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.a666593c198d3006(ptr %t) #0 !dbg !369 {
// CHECK:STDOUT:   ret void, !dbg !374
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.93b6bdd35887fe1e(ptr %t) #0 !dbg !376 {
// CHECK:STDOUT:   ret void, !dbg !381
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAsSlice.Buf.Core.2fee1b7178adff69(ptr sret({ ptr, i64 }) %return, ptr %self) #0 !dbg !383 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 0, !dbg !388
// CHECK:STDOUT:   %1 = load ptr, ptr %ptr, align 8, !dbg !388
// CHECK:STDOUT:   %size = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 1, !dbg !389
// CHECK:STDOUT:   %2 = load i64, ptr %size, align 8, !dbg !389
// CHECK:STDOUT:   call void @_CUnsafeMake.Slice.Core.2fee1b7178adff69(ptr %return, ptr %1, i64 %2), !dbg !390
// CHECK:STDOUT:   ret void, !dbg !391
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Slice.Core.2fee1b7178adff69(ptr %self, i64 %i) #0 !dbg !393 {
// CHECK:STDOUT:   %1 = icmp slt i64 %i, 0, !dbg !400
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !400
// CHECK:STDOUT:   br i1 %2, label %3, label %6, !dbg !400
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %size = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 1, !dbg !402
// CHECK:STDOUT:   %4 = load i64, ptr %size, align 8, !dbg !402
// CHECK:STDOUT:   %5 = icmp sge i64 %i, %4, !dbg !401
// CHECK:STDOUT:   br label %6, !dbg !400
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %3, %0
// CHECK:STDOUT:   %7 = phi i1 [ true, %0 ], [ %5, %3 ]
// CHECK:STDOUT:   br i1 %7, label %8, label %10, !dbg !403
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %6
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon.2, align 8, !dbg !404
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !404
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !404
// CHECK:STDOUT:   %9 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !404
// CHECK:STDOUT:   call void @abort(), !dbg !404
// CHECK:STDOUT:   br label %10, !dbg !405
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %8, %6
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 0, !dbg !406
// CHECK:STDOUT:   %11 = load ptr, ptr %ptr, align 8, !dbg !406
// CHECK:STDOUT:   %ptr.offset = getelementptr inbounds i32, ptr %11, i64 %i, !dbg !408
// CHECK:STDOUT:   %12 = load i32, ptr %ptr.offset, align 4, !dbg !409
// CHECK:STDOUT:   ret i32 %12, !dbg !410
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.79c980c322ceaa46(ptr %t) #0 !dbg !412 {
// CHECK:STDOUT:   call void @"_COp.7b0d96b60c10e511:core.SubobjectDestroy.Core"(ptr %t), !dbg !416
// CHECK:STDOUT:   ret void, !dbg !417
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.Buf.b30481ddd22ae53e.Core:DestroyImpl.Core.2fee1b7178adff69"(ptr %self) #0 !dbg !419 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %self, i32 0, i32 0, !dbg !422
// CHECK:STDOUT:   %1 = load ptr, ptr %ptr, align 8, !dbg !422
// CHECK:STDOUT:   call void @free(ptr %1), !dbg !423
// CHECK:STDOUT:   ret void, !dbg !424
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp:thunk:AddAssignWith.b59e374b0649c9ad.Core:Int.9452f4c51951679b.Core:AddAssignWith.ab03190a9e911cb4.Core.953e44e7a6a5325d"(ptr %self, i64 %other) #4 !dbg !426 {
// CHECK:STDOUT:   %1 = call i64 @"_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.e15ccaa82e08611e"(i64 %other), !dbg !430
// CHECK:STDOUT:   %2 = load i64, ptr %self, align 8, !dbg !430
// CHECK:STDOUT:   %3 = add i64 %2, %1, !dbg !430
// CHECK:STDOUT:   store i64 %3, ptr %self, align 8, !dbg !430
// CHECK:STDOUT:   ret void, !dbg !430
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CUnsafeMake.Slice.Core.2fee1b7178adff69(ptr sret({ ptr, i64 }) %return, ptr %p, i64 %size) #0 !dbg !432 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw { ptr, i64 }, ptr %return, i32 0, i32 0, !dbg !441
// CHECK:STDOUT:   store ptr %p, ptr %ptr, align 8, !dbg !441
// CHECK:STDOUT:   %size1 = getelementptr inbounds nuw { ptr, i64 }, ptr %return, i32 0, i32 1, !dbg !441
// CHECK:STDOUT:   store i64 %size, ptr %size1, align 8, !dbg !441
// CHECK:STDOUT:   ret void, !dbg !442
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @free(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.e15ccaa82e08611e"(i64 %self) #0 !dbg !444 {
// CHECK:STDOUT:   %1 = call i64 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.9025b11fc94ef1f2"(i64 %self), !dbg !449
// CHECK:STDOUT:   ret i64 %1, !dbg !451
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.9025b11fc94ef1f2"(i64 %self) #0 !dbg !453 {
// CHECK:STDOUT:   ret i64 %self, !dbg !459
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.7e9df21fc3951ad1, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.4f29d15a20894e9b, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.4681a5103d968f8b, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @write, { 0, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @abort, { 0, 2, 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #2 = { noreturn }
// CHECK:STDOUT: attributes #3 = { nocallback nocreateundeforpoison nofree nosync nounwind speculatable willreturn memory(none) }
// CHECK:STDOUT: attributes #4 = { alwaysinline nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!244}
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
// CHECK:STDOUT: !33 = !{null, !7}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !48 = !DIFile(filename: "{{.*}}/prelude/types/buf.carbon", directory: "")
// CHECK:STDOUT: !103 = !{!10, !10}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !108 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !137 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !142 = !{null, !7, !7}
// CHECK:STDOUT: !143 = !DISubroutineType(types: !142)
// CHECK:STDOUT: !168 = !{!10, !10, !7}
// CHECK:STDOUT: !169 = !DISubroutineType(types: !168)
// CHECK:STDOUT: !172 = !DIFile(filename: "{{.*}}/prelude/types/slice.carbon", directory: "")
// CHECK:STDOUT: !211 = !{!7, !7}
// CHECK:STDOUT: !212 = !DISubroutineType(types: !211)
// CHECK:STDOUT: !243 = !DIFile(filename: "declared_owner.carbon", directory: "")
// CHECK:STDOUT: !244 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !243, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !245 = distinct !DISubprogram(name: "Op", linkageName: "_COp.OwnerWithOp.Main:DestroyImpl.Core", scope: null, file: !243, line: 17, type: !12, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !249)
// CHECK:STDOUT: !246 = !DILocalVariable(arg: 1, scope: !245, type: !10)
// CHECK:STDOUT: !248 = !DILocation(line: 17, column: 5, scope: !245)
// CHECK:STDOUT: !249 = !{!246}
// CHECK:STDOUT: !250 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main", scope: null, file: !243, line: 21, type: !9, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !262)
// CHECK:STDOUT: !251 = !DILocalVariable(arg: 1, scope: !250, type: !7)
// CHECK:STDOUT: !255 = !DILocation(line: 22, column: 3, scope: !250)
// CHECK:STDOUT: !257 = !DILocation(line: 22, column: 24, scope: !250)
// CHECK:STDOUT: !258 = !DILocation(line: 22, column: 30, scope: !250)
// CHECK:STDOUT: !260 = !DILocation(line: 23, column: 10, scope: !250)
// CHECK:STDOUT: !261 = !DILocation(line: 23, column: 3, scope: !250)
// CHECK:STDOUT: !262 = !{!251}
// CHECK:STDOUT: !263 = distinct !DISubprogram(name: "Op", linkageName: "_COp.0f76165e3856263b:core.SubobjectDestroy.Core", scope: null, file: !243, line: 22, type: !12, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !266)
// CHECK:STDOUT: !264 = !DILocalVariable(arg: 1, scope: !263, type: !10)
// CHECK:STDOUT: !265 = !DILocation(line: 22, column: 3, scope: !263)
// CHECK:STDOUT: !266 = !{!264}
// CHECK:STDOUT: !267 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e30dd10acfd3c46c:core.SubobjectDestroy.Core", scope: null, file: !243, line: 22, type: !12, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !270)
// CHECK:STDOUT: !268 = !DILocalVariable(arg: 1, scope: !267, type: !10)
// CHECK:STDOUT: !269 = !DILocation(line: 22, column: 3, scope: !267)
// CHECK:STDOUT: !270 = !{!268}
// CHECK:STDOUT: !271 = distinct !DISubprogram(name: "Op", linkageName: "_COp.5b128541135a2fa5:core.SubobjectDestroy.Core", scope: null, file: !243, line: 22, type: !12, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !274)
// CHECK:STDOUT: !272 = !DILocalVariable(arg: 1, scope: !271, type: !10)
// CHECK:STDOUT: !273 = !DILocation(line: 22, column: 3, scope: !271)
// CHECK:STDOUT: !274 = !{!272}
// CHECK:STDOUT: !275 = distinct !DISubprogram(name: "Op", linkageName: "_COp.4ebbbc619da66348:core.SubobjectDestroy.Core", scope: null, file: !243, line: 22, type: !12, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !278)
// CHECK:STDOUT: !276 = !DILocalVariable(arg: 1, scope: !275, type: !10)
// CHECK:STDOUT: !277 = !DILocation(line: 22, column: 3, scope: !275)
// CHECK:STDOUT: !278 = !{!276}
// CHECK:STDOUT: !279 = distinct !DISubprogram(name: "Op", linkageName: "_COp.7b0d96b60c10e511:core.SubobjectDestroy.Core", scope: null, file: !48, line: 45, type: !12, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !282)
// CHECK:STDOUT: !280 = !DILocalVariable(arg: 1, scope: !279, type: !10)
// CHECK:STDOUT: !281 = !DILocation(line: 45, column: 38, scope: !279)
// CHECK:STDOUT: !282 = !{!280}
// CHECK:STDOUT: !283 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Buf.Core.2fee1b7178adff69", scope: null, file: !48, line: 28, type: !23, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !323)
// CHECK:STDOUT: !284 = !DILocalVariable(arg: 1, scope: !283, type: !7)
// CHECK:STDOUT: !285 = !DILocalVariable(arg: 2, scope: !283, type: !6)
// CHECK:STDOUT: !290 = !DILocation(line: 29, column: 9, scope: !283)
// CHECK:STDOUT: !291 = !DILocation(line: 29, column: 8, scope: !283)
// CHECK:STDOUT: !292 = !DILocation(line: 30, column: 7, scope: !283)
// CHECK:STDOUT: !293 = !DILocation(line: 29, column: 5, scope: !283)
// CHECK:STDOUT: !294 = !DILocation(line: 32, column: 5, scope: !283)
// CHECK:STDOUT: !296 = !DILocation(line: 32, column: 38, scope: !283)
// CHECK:STDOUT: !298 = !DILocation(line: 33, column: 23, scope: !283)
// CHECK:STDOUT: !299 = !DILocation(line: 33, column: 9, scope: !283)
// CHECK:STDOUT: !300 = !DILocation(line: 33, column: 8, scope: !283)
// CHECK:STDOUT: !301 = !DILocation(line: 34, column: 7, scope: !283)
// CHECK:STDOUT: !302 = !DILocation(line: 33, column: 5, scope: !283)
// CHECK:STDOUT: !303 = !DILocation(line: 36, column: 19, scope: !283)
// CHECK:STDOUT: !306 = !DILocation(line: 37, column: 5, scope: !283)
// CHECK:STDOUT: !308 = !DILocation(line: 38, column: 11, scope: !283)
// CHECK:STDOUT: !309 = !DILocation(line: 38, column: 12, scope: !283)
// CHECK:STDOUT: !312 = !DILocation(line: 39, column: 27, scope: !283)
// CHECK:STDOUT: !313 = !DILocation(line: 39, column: 8, scope: !283)
// CHECK:STDOUT: !314 = !DILocation(line: 39, column: 7, scope: !283)
// CHECK:STDOUT: !317 = !DILocation(line: 40, column: 7, scope: !283)
// CHECK:STDOUT: !318 = !DILocation(line: 38, column: 5, scope: !283)
// CHECK:STDOUT: !321 = !DILocation(line: 42, column: 12, scope: !283)
// CHECK:STDOUT: !322 = !DILocation(line: 42, column: 5, scope: !283)
// CHECK:STDOUT: !323 = !{!284, !285}
// CHECK:STDOUT: !324 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Buf.Core.2fee1b7178adff69", scope: null, file: !48, line: 45, type: !27, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !334)
// CHECK:STDOUT: !325 = !DILocalVariable(arg: 1, scope: !324, type: !10)
// CHECK:STDOUT: !326 = !DILocalVariable(arg: 2, scope: !324, type: !7)
// CHECK:STDOUT: !331 = !DILocation(line: 45, column: 38, scope: !324)
// CHECK:STDOUT: !333 = !DILocation(line: 45, column: 31, scope: !324)
// CHECK:STDOUT: !334 = !{!325, !326}
// CHECK:STDOUT: !335 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.d2dc6a3d141aa3d0", scope: null, file: !108, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !341)
// CHECK:STDOUT: !336 = !DILocalVariable(arg: 1, scope: !335, type: !10)
// CHECK:STDOUT: !338 = !DILocation(line: 37, column: 5, scope: !335)
// CHECK:STDOUT: !339 = !DILocation(line: 38, column: 5, scope: !335)
// CHECK:STDOUT: !340 = !DILocation(line: 36, column: 1, scope: !335)
// CHECK:STDOUT: !341 = !{!336}
// CHECK:STDOUT: !342 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !108, line: 36, type: !34, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !348)
// CHECK:STDOUT: !343 = !DILocalVariable(arg: 1, scope: !342, type: !7)
// CHECK:STDOUT: !347 = !DILocation(line: 36, column: 1, scope: !342)
// CHECK:STDOUT: !348 = !{!343}
// CHECK:STDOUT: !349 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4f29d15a20894e9b", scope: null, file: !108, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !355)
// CHECK:STDOUT: !350 = !DILocalVariable(arg: 1, scope: !349, type: !10)
// CHECK:STDOUT: !354 = !DILocation(line: 36, column: 1, scope: !349)
// CHECK:STDOUT: !355 = !{!350}
// CHECK:STDOUT: !356 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4681a5103d968f8b", scope: null, file: !108, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !362)
// CHECK:STDOUT: !357 = !DILocalVariable(arg: 1, scope: !356, type: !10)
// CHECK:STDOUT: !359 = !DILocation(line: 37, column: 5, scope: !356)
// CHECK:STDOUT: !360 = !DILocation(line: 38, column: 5, scope: !356)
// CHECK:STDOUT: !361 = !DILocation(line: 36, column: 1, scope: !356)
// CHECK:STDOUT: !362 = !{!357}
// CHECK:STDOUT: !363 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Int.9452f4c51951679b.Core:Inc.Core.9025b11fc94ef1f2", scope: null, file: !137, line: 396, type: !34, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !368)
// CHECK:STDOUT: !364 = !DILocalVariable(arg: 1, scope: !363, type: !7)
// CHECK:STDOUT: !366 = !DILocation(line: 398, column: 5, scope: !363)
// CHECK:STDOUT: !367 = !DILocation(line: 396, column: 3, scope: !363)
// CHECK:STDOUT: !368 = !{!364}
// CHECK:STDOUT: !369 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.a666593c198d3006", scope: null, file: !108, line: 36, type: !34, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !375)
// CHECK:STDOUT: !370 = !DILocalVariable(arg: 1, scope: !369, type: !7)
// CHECK:STDOUT: !374 = !DILocation(line: 36, column: 1, scope: !369)
// CHECK:STDOUT: !375 = !{!370}
// CHECK:STDOUT: !376 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.93b6bdd35887fe1e", scope: null, file: !108, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !382)
// CHECK:STDOUT: !377 = !DILocalVariable(arg: 1, scope: !376, type: !10)
// CHECK:STDOUT: !381 = !DILocation(line: 36, column: 1, scope: !376)
// CHECK:STDOUT: !382 = !{!377}
// CHECK:STDOUT: !383 = distinct !DISubprogram(name: "AsSlice", linkageName: "_CAsSlice.Buf.Core.2fee1b7178adff69", scope: null, file: !48, line: 54, type: !104, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !392)
// CHECK:STDOUT: !384 = !DILocalVariable(arg: 1, scope: !383, type: !10)
// CHECK:STDOUT: !388 = !DILocation(line: 55, column: 32, scope: !383)
// CHECK:STDOUT: !389 = !DILocation(line: 55, column: 42, scope: !383)
// CHECK:STDOUT: !390 = !DILocation(line: 55, column: 12, scope: !383)
// CHECK:STDOUT: !391 = !DILocation(line: 55, column: 5, scope: !383)
// CHECK:STDOUT: !392 = !{!384}
// CHECK:STDOUT: !393 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Slice.Core.2fee1b7178adff69", scope: null, file: !172, line: 40, type: !27, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !411)
// CHECK:STDOUT: !394 = !DILocalVariable(arg: 1, scope: !393, type: !10)
// CHECK:STDOUT: !395 = !DILocalVariable(arg: 2, scope: !393, type: !7)
// CHECK:STDOUT: !400 = !DILocation(line: 41, column: 9, scope: !393)
// CHECK:STDOUT: !401 = !DILocation(line: 41, column: 18, scope: !393)
// CHECK:STDOUT: !402 = !DILocation(line: 41, column: 23, scope: !393)
// CHECK:STDOUT: !403 = !DILocation(line: 41, column: 8, scope: !393)
// CHECK:STDOUT: !404 = !DILocation(line: 42, column: 7, scope: !393)
// CHECK:STDOUT: !405 = !DILocation(line: 41, column: 5, scope: !393)
// CHECK:STDOUT: !406 = !DILocation(line: 44, column: 27, scope: !393)
// CHECK:STDOUT: !408 = !DILocation(line: 44, column: 13, scope: !393)
// CHECK:STDOUT: !409 = !DILocation(line: 44, column: 12, scope: !393)
// CHECK:STDOUT: !410 = !DILocation(line: 44, column: 5, scope: !393)
// CHECK:STDOUT: !411 = !{!394, !395}
// CHECK:STDOUT: !412 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.79c980c322ceaa46", scope: null, file: !108, line: 36, type: !12, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !418)
// CHECK:STDOUT: !413 = !DILocalVariable(arg: 1, scope: !412, type: !10)
// CHECK:STDOUT: !416 = !DILocation(line: 38, column: 5, scope: !412)
// CHECK:STDOUT: !417 = !DILocation(line: 36, column: 1, scope: !412)
// CHECK:STDOUT: !418 = !{!413}
// CHECK:STDOUT: !419 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Buf.b30481ddd22ae53e.Core:DestroyImpl.Core.2fee1b7178adff69", scope: null, file: !48, line: 59, type: !12, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !425)
// CHECK:STDOUT: !420 = !DILocalVariable(arg: 1, scope: !419, type: !10)
// CHECK:STDOUT: !422 = !DILocation(line: 59, column: 32, scope: !419)
// CHECK:STDOUT: !423 = !DILocation(line: 59, column: 23, scope: !419)
// CHECK:STDOUT: !424 = !DILocation(line: 59, column: 5, scope: !419)
// CHECK:STDOUT: !425 = !{!420}
// CHECK:STDOUT: !426 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:AddAssignWith.b59e374b0649c9ad.Core:Int.9452f4c51951679b.Core:AddAssignWith.ab03190a9e911cb4.Core.953e44e7a6a5325d", scope: null, file: !137, line: 331, type: !143, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !431)
// CHECK:STDOUT: !427 = !DILocalVariable(arg: 1, scope: !426, type: !7)
// CHECK:STDOUT: !428 = !DILocalVariable(arg: 2, scope: !426, type: !7)
// CHECK:STDOUT: !430 = !DILocation(line: 331, column: 3, scope: !426)
// CHECK:STDOUT: !431 = !{!427, !428}
// CHECK:STDOUT: !432 = distinct !DISubprogram(name: "UnsafeMake", linkageName: "_CUnsafeMake.Slice.Core.2fee1b7178adff69", scope: null, file: !172, line: 32, type: !169, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !443)
// CHECK:STDOUT: !433 = !DILocalVariable(arg: 1, scope: !432, type: !10)
// CHECK:STDOUT: !434 = !DILocalVariable(arg: 2, scope: !432, type: !7)
// CHECK:STDOUT: !441 = !DILocation(line: 33, column: 12, scope: !432)
// CHECK:STDOUT: !442 = !DILocation(line: 33, column: 5, scope: !432)
// CHECK:STDOUT: !443 = !{!433, !434}
// CHECK:STDOUT: !444 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.e15ccaa82e08611e", scope: null, file: !137, line: 64, type: !212, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !452)
// CHECK:STDOUT: !445 = !DILocalVariable(arg: 1, scope: !444, type: !7)
// CHECK:STDOUT: !449 = !DILocation(line: 66, column: 17, scope: !444)
// CHECK:STDOUT: !451 = !DILocation(line: 66, column: 5, scope: !444)
// CHECK:STDOUT: !452 = !{!445}
// CHECK:STDOUT: !453 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.9025b11fc94ef1f2", scope: null, file: !137, line: 59, type: !212, spFlags: DISPFlagDefinition, unit: !244, retainedNodes: !460)
// CHECK:STDOUT: !454 = !DILocalVariable(arg: 1, scope: !453, type: !7)
// CHECK:STDOUT: !459 = !DILocation(line: 59, column: 28, scope: !453)
// CHECK:STDOUT: !460 = !{!454}
// CHECK:STDOUT:
