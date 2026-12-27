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
// CHECK:STDOUT:   call void @_CMake.Buf.Core.e73fe3d5e3da6b68(ptr %.loc17_48.1.b, i64 %n, i32 7), !dbg !21
// CHECK:STDOUT:   %.loc18_11.1.b = getelementptr inbounds nuw i8, ptr %o.var, i64 0, !dbg !25
// CHECK:STDOUT:   %Buf.Get.call = call i32 @_CGet.Buf.Core.e73fe3d5e3da6b68(ptr %.loc18_11.1.b, i64 0), !dbg !25
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2cfa6003ea22ed48(ptr %o.var), !dbg !18
// CHECK:STDOUT:   ret i32 %Buf.Get.call, !dbg !28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f8eb9c2e2ec03d86:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !30 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_3.1.b = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !32
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9b8c5c419217f1b1(ptr %.loc17_3.1.b), !dbg !32
// CHECK:STDOUT:   ret void, !dbg !32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a97b2b12de121bed:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !34 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_3.1.b = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !36
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9b8c5c419217f1b1(ptr %.loc17_3.1.b), !dbg !36
// CHECK:STDOUT:   ret void, !dbg !36
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake.Buf.Core.e73fe3d5e3da6b68(ptr sret({ ptr, i64 }) %return, i64 %size, i32 %fill) #0 !dbg !40 {
// CHECK:STDOUT:   %1 = alloca ptr, align 8, !dbg !51
// CHECK:STDOUT:   %2 = alloca i64, align 8, !dbg !63
// CHECK:STDOUT:   %3 = icmp slt i64 %size, 0, !dbg !47
// CHECK:STDOUT:   br i1 %3, label %4, label %6, !dbg !48
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !49
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !49
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !49
// CHECK:STDOUT:   %5 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !49
// CHECK:STDOUT:   call void @abort(), !dbg !49
// CHECK:STDOUT:   br label %6, !dbg !50
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %4, %0
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !51
// CHECK:STDOUT:   %heap.bytes.mul = call { i64, i1 } @llvm.umul.with.overflow.i64(i64 %size, i64 4), !dbg !53
// CHECK:STDOUT:   %heap.bytes = extractvalue { i64, i1 } %heap.bytes.mul, 0, !dbg !53
// CHECK:STDOUT:   %heap.bytes.overflow = extractvalue { i64, i1 } %heap.bytes.mul, 1, !dbg !53
// CHECK:STDOUT:   %heap.bytes.is_zero = icmp eq i64 %heap.bytes, 0, !dbg !53
// CHECK:STDOUT:   %heap.bytes.nonzero = select i1 %heap.bytes.is_zero, i64 1, i64 %heap.bytes, !dbg !53
// CHECK:STDOUT:   %heap.block = call ptr @malloc(i64 %heap.bytes.nonzero), !dbg !53
// CHECK:STDOUT:   %heap.result = select i1 %heap.bytes.overflow, ptr null, ptr %heap.block, !dbg !53
// CHECK:STDOUT:   store ptr %heap.result, ptr %1, align 8, !dbg !51
// CHECK:STDOUT:   %7 = load ptr, ptr %1, align 8, !dbg !55
// CHECK:STDOUT:   %8 = icmp eq ptr %7, null, !dbg !56
// CHECK:STDOUT:   br i1 %8, label %9, label %11, !dbg !57
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %6
// CHECK:STDOUT:   %fail_stop.load1 = load { ptr, i64 }, ptr @const.anon.1, align 8, !dbg !58
// CHECK:STDOUT:   %fail_stop.ptr2 = extractvalue { ptr, i64 } %fail_stop.load1, 0, !dbg !58
// CHECK:STDOUT:   %fail_stop.size3 = extractvalue { ptr, i64 } %fail_stop.load1, 1, !dbg !58
// CHECK:STDOUT:   %10 = call i64 @write(i32 2, ptr %fail_stop.ptr2, i64 %fail_stop.size3), !dbg !58
// CHECK:STDOUT:   call void @abort(), !dbg !58
// CHECK:STDOUT:   br label %11, !dbg !59
// CHECK:STDOUT:
// CHECK:STDOUT: 11:                                               ; preds = %9, %6
// CHECK:STDOUT:   %12 = load ptr, ptr %1, align 8, !dbg !60
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %2), !dbg !63
// CHECK:STDOUT:   store i64 0, ptr %2, align 8, !dbg !63
// CHECK:STDOUT:   br label %13, !dbg !65
// CHECK:STDOUT:
// CHECK:STDOUT: 13:                                               ; preds = %16, %11
// CHECK:STDOUT:   %14 = load i64, ptr %2, align 8, !dbg !66
// CHECK:STDOUT:   %15 = icmp slt i64 %14, %size, !dbg !66
// CHECK:STDOUT:   br i1 %15, label %16, label %18, !dbg !65
// CHECK:STDOUT:
// CHECK:STDOUT: 16:                                               ; preds = %13
// CHECK:STDOUT:   %17 = load i64, ptr %2, align 8, !dbg !69
// CHECK:STDOUT:   %ptr.offset = getelementptr inbounds [4 x i8], ptr %12, i64 %17, !dbg !70
// CHECK:STDOUT:   store i32 %fill, ptr %ptr.offset, align 4, !dbg !71
// CHECK:STDOUT:   call void @"_COp.Int.9452f4c51951679b.Core:Inc.Core.9025b11fc94ef1f2"(ptr %2), !dbg !74
// CHECK:STDOUT:   br label %13, !dbg !77
// CHECK:STDOUT:
// CHECK:STDOUT: 18:                                               ; preds = %13
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !80
// CHECK:STDOUT:   store ptr %12, ptr %ptr, align 8, !dbg !80
// CHECK:STDOUT:   %size4 = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !80
// CHECK:STDOUT:   store i64 %size, ptr %size4, align 8, !dbg !80
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.84a7b9009a8e894e(ptr %1), !dbg !51
// CHECK:STDOUT:   ret void, !dbg !81
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Buf.Core.e73fe3d5e3da6b68(ptr %self, i64 %i) #0 !dbg !83 {
// CHECK:STDOUT:   %temp = alloca { ptr, i64 }, align 8, !dbg !90
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !90
// CHECK:STDOUT:   call void @_CAsSlice.Buf.Core.e73fe3d5e3da6b68(ptr %temp, ptr %self), !dbg !90
// CHECK:STDOUT:   %1 = call i32 @_CGet.Slice.Core.e73fe3d5e3da6b68(ptr %temp, i64 %i), !dbg !90
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.650d1009a8158f19(ptr %temp), !dbg !90
// CHECK:STDOUT:   ret i32 %1, !dbg !94
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.2cfa6003ea22ed48(ptr %t) #0 !dbg !97 {
// CHECK:STDOUT:   call void @"_COp.a97b2b12de121bed:core.SubobjectDestroy.Core"(ptr %t), !dbg !101
// CHECK:STDOUT:   ret void, !dbg !102
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.9b8c5c419217f1b1(ptr %t) #0 !dbg !104 {
// CHECK:STDOUT:   call void @"_COp.Buf.535cb57531807375.Core:DestroyImpl.Core.e73fe3d5e3da6b68"(ptr %t), !dbg !107
// CHECK:STDOUT:   ret void, !dbg !109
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
// CHECK:STDOUT: define linkonce_odr void @"_COp.Int.9452f4c51951679b.Core:Inc.Core.9025b11fc94ef1f2"(ptr %self) #0 !dbg !112 {
// CHECK:STDOUT:   call void @"_COp:thunk:AddAssignWith.fe6501836d743dca.Core:Int.9452f4c51951679b.Core:AddAssignWith.8205c6f102d77a32.Core.23bda18c28d0fa83"(ptr %self, i64 1), !dbg !115
// CHECK:STDOUT:   ret void, !dbg !118
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.84a7b9009a8e894e(ptr %t) #0 !dbg !120 {
// CHECK:STDOUT:   ret void, !dbg !125
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAsSlice.Buf.Core.e73fe3d5e3da6b68(ptr sret({ ptr, i64 }) %return, ptr %self) #0 !dbg !127 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !132
// CHECK:STDOUT:   %1 = load ptr, ptr %ptr, align 8, !dbg !132
// CHECK:STDOUT:   %size = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !133
// CHECK:STDOUT:   %2 = load i64, ptr %size, align 8, !dbg !133
// CHECK:STDOUT:   call void @_CUnsafeMake.Slice.Core.e73fe3d5e3da6b68(ptr %return, ptr %1, i64 %2), !dbg !134
// CHECK:STDOUT:   ret void, !dbg !137
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Slice.Core.e73fe3d5e3da6b68(ptr %self, i64 %i) #0 !dbg !140 {
// CHECK:STDOUT:   %1 = icmp slt i64 %i, 0, !dbg !147
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !147
// CHECK:STDOUT:   br i1 %2, label %3, label %6, !dbg !147
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %size = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !149
// CHECK:STDOUT:   %4 = load i64, ptr %size, align 8, !dbg !149
// CHECK:STDOUT:   %5 = icmp sge i64 %i, %4, !dbg !148
// CHECK:STDOUT:   br label %6, !dbg !147
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %3, %0
// CHECK:STDOUT:   %7 = phi i1 [ true, %0 ], [ %5, %3 ]
// CHECK:STDOUT:   br i1 %7, label %8, label %10, !dbg !150
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %6
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon.2, align 8, !dbg !151
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !151
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !151
// CHECK:STDOUT:   %9 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !151
// CHECK:STDOUT:   call void @abort(), !dbg !151
// CHECK:STDOUT:   br label %10, !dbg !152
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %8, %6
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !153
// CHECK:STDOUT:   %11 = load ptr, ptr %ptr, align 8, !dbg !153
// CHECK:STDOUT:   %ptr.offset = getelementptr inbounds [4 x i8], ptr %11, i64 %i, !dbg !155
// CHECK:STDOUT:   %12 = load i32, ptr %ptr.offset, align 4, !dbg !156
// CHECK:STDOUT:   ret i32 %12, !dbg !157
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.650d1009a8158f19(ptr %t) #0 !dbg !159 {
// CHECK:STDOUT:   ret void, !dbg !164
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.Buf.535cb57531807375.Core:DestroyImpl.Core.e73fe3d5e3da6b68"(ptr %self) #0 !dbg !166 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !169
// CHECK:STDOUT:   %1 = load ptr, ptr %ptr, align 8, !dbg !169
// CHECK:STDOUT:   call void @free(ptr %1), !dbg !170
// CHECK:STDOUT:   ret void, !dbg !171
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp:thunk:AddAssignWith.fe6501836d743dca.Core:Int.9452f4c51951679b.Core:AddAssignWith.8205c6f102d77a32.Core.23bda18c28d0fa83"(ptr %self, i64 %other) #4 !dbg !173 {
// CHECK:STDOUT:   %1 = call i64 @"_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.2586237ec65706d3"(i64 %other), !dbg !177
// CHECK:STDOUT:   %2 = load i64, ptr %self, align 8, !dbg !177
// CHECK:STDOUT:   %3 = add i64 %2, %1, !dbg !177
// CHECK:STDOUT:   store i64 %3, ptr %self, align 8, !dbg !177
// CHECK:STDOUT:   ret void, !dbg !177
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CUnsafeMake.Slice.Core.e73fe3d5e3da6b68(ptr sret({ ptr, i64 }) %return, ptr %p, i64 %size) #0 !dbg !181 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !190
// CHECK:STDOUT:   store ptr %p, ptr %ptr, align 8, !dbg !190
// CHECK:STDOUT:   %size1 = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !190
// CHECK:STDOUT:   store i64 %size, ptr %size1, align 8, !dbg !190
// CHECK:STDOUT:   ret void, !dbg !191
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @free(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.2586237ec65706d3"(i64 %self) #0 !dbg !193 {
// CHECK:STDOUT:   %1 = call i64 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.9025b11fc94ef1f2"(i64 %self), !dbg !198
// CHECK:STDOUT:   ret i64 %1, !dbg !200
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.9025b11fc94ef1f2"(i64 %self) #0 !dbg !202 {
// CHECK:STDOUT:   ret i64 %self, !dbg !208
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.9b8c5c419217f1b1, { 1, 0 }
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
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f8eb9c2e2ec03d86:core.SubobjectDestroy.Core", scope: null, file: !4, line: 17, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !33)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 1, scope: !30, type: !10)
// CHECK:STDOUT: !32 = !DILocation(line: 17, column: 3, scope: !30)
// CHECK:STDOUT: !33 = !{!31}
// CHECK:STDOUT: !34 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a97b2b12de121bed:core.SubobjectDestroy.Core", scope: null, file: !4, line: 17, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !37)
// CHECK:STDOUT: !35 = !DILocalVariable(arg: 1, scope: !34, type: !10)
// CHECK:STDOUT: !36 = !DILocation(line: 17, column: 3, scope: !34)
// CHECK:STDOUT: !37 = !{!35}
// CHECK:STDOUT: !39 = !DIFile(filename: "{{.*}}/prelude/types/buf.carbon", directory: "")
// CHECK:STDOUT: !40 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Buf.Core.e73fe3d5e3da6b68", scope: null, file: !39, line: 28, type: !23, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !82)
// CHECK:STDOUT: !41 = !DILocalVariable(arg: 1, scope: !40, type: !7)
// CHECK:STDOUT: !42 = !DILocalVariable(arg: 2, scope: !40, type: !6)
// CHECK:STDOUT: !47 = !DILocation(line: 29, column: 9, scope: !40)
// CHECK:STDOUT: !48 = !DILocation(line: 29, column: 8, scope: !40)
// CHECK:STDOUT: !49 = !DILocation(line: 30, column: 7, scope: !40)
// CHECK:STDOUT: !50 = !DILocation(line: 29, column: 5, scope: !40)
// CHECK:STDOUT: !51 = !DILocation(line: 32, column: 5, scope: !40)
// CHECK:STDOUT: !53 = !DILocation(line: 32, column: 38, scope: !40)
// CHECK:STDOUT: !55 = !DILocation(line: 33, column: 23, scope: !40)
// CHECK:STDOUT: !56 = !DILocation(line: 33, column: 9, scope: !40)
// CHECK:STDOUT: !57 = !DILocation(line: 33, column: 8, scope: !40)
// CHECK:STDOUT: !58 = !DILocation(line: 34, column: 7, scope: !40)
// CHECK:STDOUT: !59 = !DILocation(line: 33, column: 5, scope: !40)
// CHECK:STDOUT: !60 = !DILocation(line: 36, column: 19, scope: !40)
// CHECK:STDOUT: !63 = !DILocation(line: 37, column: 5, scope: !40)
// CHECK:STDOUT: !65 = !DILocation(line: 38, column: 11, scope: !40)
// CHECK:STDOUT: !66 = !DILocation(line: 38, column: 12, scope: !40)
// CHECK:STDOUT: !69 = !DILocation(line: 39, column: 27, scope: !40)
// CHECK:STDOUT: !70 = !DILocation(line: 39, column: 8, scope: !40)
// CHECK:STDOUT: !71 = !DILocation(line: 39, column: 7, scope: !40)
// CHECK:STDOUT: !74 = !DILocation(line: 40, column: 7, scope: !40)
// CHECK:STDOUT: !75 = !{null, !7}
// CHECK:STDOUT: !76 = !DISubroutineType(types: !75)
// CHECK:STDOUT: !77 = !DILocation(line: 38, column: 5, scope: !40)
// CHECK:STDOUT: !80 = !DILocation(line: 42, column: 12, scope: !40)
// CHECK:STDOUT: !81 = !DILocation(line: 42, column: 5, scope: !40)
// CHECK:STDOUT: !82 = !{!41, !42}
// CHECK:STDOUT: !83 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Buf.Core.e73fe3d5e3da6b68", scope: null, file: !39, line: 45, type: !27, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !95)
// CHECK:STDOUT: !84 = !DILocalVariable(arg: 1, scope: !83, type: !10)
// CHECK:STDOUT: !85 = !DILocalVariable(arg: 2, scope: !83, type: !7)
// CHECK:STDOUT: !90 = !DILocation(line: 45, column: 38, scope: !83)
// CHECK:STDOUT: !91 = !{!10, !10}
// CHECK:STDOUT: !92 = !DISubroutineType(types: !91)
// CHECK:STDOUT: !94 = !DILocation(line: 45, column: 31, scope: !83)
// CHECK:STDOUT: !95 = !{!84, !85}
// CHECK:STDOUT: !96 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !97 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.2cfa6003ea22ed48", scope: null, file: !96, line: 32, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !103)
// CHECK:STDOUT: !98 = !DILocalVariable(arg: 1, scope: !97, type: !10)
// CHECK:STDOUT: !101 = !DILocation(line: 34, column: 5, scope: !97)
// CHECK:STDOUT: !102 = !DILocation(line: 32, column: 1, scope: !97)
// CHECK:STDOUT: !103 = !{!98}
// CHECK:STDOUT: !104 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.9b8c5c419217f1b1", scope: null, file: !96, line: 32, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !110)
// CHECK:STDOUT: !105 = !DILocalVariable(arg: 1, scope: !104, type: !10)
// CHECK:STDOUT: !107 = !DILocation(line: 33, column: 5, scope: !104)
// CHECK:STDOUT: !109 = !DILocation(line: 32, column: 1, scope: !104)
// CHECK:STDOUT: !110 = !{!105}
// CHECK:STDOUT: !111 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !112 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Int.9452f4c51951679b.Core:Inc.Core.9025b11fc94ef1f2", scope: null, file: !111, line: 396, type: !76, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !119)
// CHECK:STDOUT: !113 = !DILocalVariable(arg: 1, scope: !112, type: !7)
// CHECK:STDOUT: !115 = !DILocation(line: 398, column: 5, scope: !112)
// CHECK:STDOUT: !116 = !{null, !7, !7}
// CHECK:STDOUT: !117 = !DISubroutineType(types: !116)
// CHECK:STDOUT: !118 = !DILocation(line: 396, column: 3, scope: !112)
// CHECK:STDOUT: !119 = !{!113}
// CHECK:STDOUT: !120 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.84a7b9009a8e894e", scope: null, file: !96, line: 32, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !126)
// CHECK:STDOUT: !121 = !DILocalVariable(arg: 1, scope: !120, type: !10)
// CHECK:STDOUT: !125 = !DILocation(line: 32, column: 1, scope: !120)
// CHECK:STDOUT: !126 = !{!121}
// CHECK:STDOUT: !127 = distinct !DISubprogram(name: "AsSlice", linkageName: "_CAsSlice.Buf.Core.e73fe3d5e3da6b68", scope: null, file: !39, line: 54, type: !92, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !138)
// CHECK:STDOUT: !128 = !DILocalVariable(arg: 1, scope: !127, type: !10)
// CHECK:STDOUT: !132 = !DILocation(line: 55, column: 32, scope: !127)
// CHECK:STDOUT: !133 = !DILocation(line: 55, column: 42, scope: !127)
// CHECK:STDOUT: !134 = !DILocation(line: 55, column: 12, scope: !127)
// CHECK:STDOUT: !135 = !{!10, !10, !7}
// CHECK:STDOUT: !136 = !DISubroutineType(types: !135)
// CHECK:STDOUT: !137 = !DILocation(line: 55, column: 5, scope: !127)
// CHECK:STDOUT: !138 = !{!128}
// CHECK:STDOUT: !139 = !DIFile(filename: "{{.*}}/prelude/types/slice.carbon", directory: "")
// CHECK:STDOUT: !140 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Slice.Core.e73fe3d5e3da6b68", scope: null, file: !139, line: 39, type: !27, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !158)
// CHECK:STDOUT: !141 = !DILocalVariable(arg: 1, scope: !140, type: !10)
// CHECK:STDOUT: !142 = !DILocalVariable(arg: 2, scope: !140, type: !7)
// CHECK:STDOUT: !147 = !DILocation(line: 40, column: 9, scope: !140)
// CHECK:STDOUT: !148 = !DILocation(line: 40, column: 18, scope: !140)
// CHECK:STDOUT: !149 = !DILocation(line: 40, column: 23, scope: !140)
// CHECK:STDOUT: !150 = !DILocation(line: 40, column: 8, scope: !140)
// CHECK:STDOUT: !151 = !DILocation(line: 41, column: 7, scope: !140)
// CHECK:STDOUT: !152 = !DILocation(line: 40, column: 5, scope: !140)
// CHECK:STDOUT: !153 = !DILocation(line: 43, column: 27, scope: !140)
// CHECK:STDOUT: !155 = !DILocation(line: 43, column: 13, scope: !140)
// CHECK:STDOUT: !156 = !DILocation(line: 43, column: 12, scope: !140)
// CHECK:STDOUT: !157 = !DILocation(line: 43, column: 5, scope: !140)
// CHECK:STDOUT: !158 = !{!141, !142}
// CHECK:STDOUT: !159 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.650d1009a8158f19", scope: null, file: !96, line: 32, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !165)
// CHECK:STDOUT: !160 = !DILocalVariable(arg: 1, scope: !159, type: !10)
// CHECK:STDOUT: !164 = !DILocation(line: 32, column: 1, scope: !159)
// CHECK:STDOUT: !165 = !{!160}
// CHECK:STDOUT: !166 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Buf.535cb57531807375.Core:DestroyImpl.Core.e73fe3d5e3da6b68", scope: null, file: !39, line: 59, type: !12, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !172)
// CHECK:STDOUT: !167 = !DILocalVariable(arg: 1, scope: !166, type: !10)
// CHECK:STDOUT: !169 = !DILocation(line: 59, column: 32, scope: !166)
// CHECK:STDOUT: !170 = !DILocation(line: 59, column: 23, scope: !166)
// CHECK:STDOUT: !171 = !DILocation(line: 59, column: 5, scope: !166)
// CHECK:STDOUT: !172 = !{!167}
// CHECK:STDOUT: !173 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:AddAssignWith.fe6501836d743dca.Core:Int.9452f4c51951679b.Core:AddAssignWith.8205c6f102d77a32.Core.23bda18c28d0fa83", scope: null, file: !111, line: 331, type: !117, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !180)
// CHECK:STDOUT: !174 = !DILocalVariable(arg: 1, scope: !173, type: !7)
// CHECK:STDOUT: !175 = !DILocalVariable(arg: 2, scope: !173, type: !7)
// CHECK:STDOUT: !177 = !DILocation(line: 331, column: 3, scope: !173)
// CHECK:STDOUT: !178 = !{!7, !7}
// CHECK:STDOUT: !179 = !DISubroutineType(types: !178)
// CHECK:STDOUT: !180 = !{!174, !175}
// CHECK:STDOUT: !181 = distinct !DISubprogram(name: "UnsafeMake", linkageName: "_CUnsafeMake.Slice.Core.e73fe3d5e3da6b68", scope: null, file: !139, line: 31, type: !136, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !192)
// CHECK:STDOUT: !182 = !DILocalVariable(arg: 1, scope: !181, type: !10)
// CHECK:STDOUT: !183 = !DILocalVariable(arg: 2, scope: !181, type: !7)
// CHECK:STDOUT: !190 = !DILocation(line: 32, column: 12, scope: !181)
// CHECK:STDOUT: !191 = !DILocation(line: 32, column: 5, scope: !181)
// CHECK:STDOUT: !192 = !{!182, !183}
// CHECK:STDOUT: !193 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.2586237ec65706d3", scope: null, file: !111, line: 64, type: !179, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !201)
// CHECK:STDOUT: !194 = !DILocalVariable(arg: 1, scope: !193, type: !7)
// CHECK:STDOUT: !198 = !DILocation(line: 66, column: 17, scope: !193)
// CHECK:STDOUT: !200 = !DILocation(line: 66, column: 5, scope: !193)
// CHECK:STDOUT: !201 = !{!194}
// CHECK:STDOUT: !202 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.9025b11fc94ef1f2", scope: null, file: !111, line: 59, type: !179, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !209)
// CHECK:STDOUT: !203 = !DILocalVariable(arg: 1, scope: !202, type: !7)
// CHECK:STDOUT: !208 = !DILocation(line: 59, column: 28, scope: !202)
// CHECK:STDOUT: !209 = !{!203}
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
// CHECK:STDOUT: @const.anon = internal constant { ptr, i64 } { ptr @0, i64 47 }
// CHECK:STDOUT: @const.anon.1 = internal constant { ptr, i64 } { ptr @1, i64 44 }
// CHECK:STDOUT: @3 = private unnamed_addr constant [53 x i8] c"carbon: Core.Slice index out of bounds; terminating\0A\00", align 1
// CHECK:STDOUT: @4 = private unnamed_addr constant [62 x i8] c"carbon: Core.Slice.Subslice range out of bounds; terminating\0A\00", align 1
// CHECK:STDOUT: @const.anon.2 = internal constant { ptr, i64 } { ptr @3, i64 52 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.OwnerWithOp.Main:DestroyImpl.Core"(ptr %self) #0 !dbg !212 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !215
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CG.Main(i64 %n) #0 !dbg !217 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %o.var = alloca { { ptr, i64 } }, align 8, !dbg !222
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %o.var), !dbg !222
// CHECK:STDOUT:   %.loc22_54.1.b = getelementptr inbounds nuw i8, ptr %o.var, i64 0, !dbg !224
// CHECK:STDOUT:   call void @_CMake.Buf.Core.e73fe3d5e3da6b68(ptr %.loc22_54.1.b, i64 %n, i32 7), !dbg !225
// CHECK:STDOUT:   %.loc23_11.1.b = getelementptr inbounds nuw i8, ptr %o.var, i64 0, !dbg !227
// CHECK:STDOUT:   %Buf.Get.call = call i32 @_CGet.Buf.Core.e73fe3d5e3da6b68(ptr %.loc23_11.1.b, i64 0), !dbg !227
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.faf8e5b54be38ba9(ptr %o.var), !dbg !222
// CHECK:STDOUT:   ret i32 %Buf.Get.call, !dbg !228
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.f8eb9c2e2ec03d86:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !230 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc22_3.1.b = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !232
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9b8c5c419217f1b1(ptr %.loc22_3.1.b), !dbg !232
// CHECK:STDOUT:   ret void, !dbg !232
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.4ebbbc619da66348:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !234 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc22_3.1.b = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !236
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9b8c5c419217f1b1(ptr %.loc22_3.1.b), !dbg !236
// CHECK:STDOUT:   ret void, !dbg !236
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CMake.Buf.Core.e73fe3d5e3da6b68(ptr sret({ ptr, i64 }) %return, i64 %size, i32 %fill) #0 !dbg !238 {
// CHECK:STDOUT:   %1 = alloca ptr, align 8, !dbg !249
// CHECK:STDOUT:   %2 = alloca i64, align 8, !dbg !261
// CHECK:STDOUT:   %3 = icmp slt i64 %size, 0, !dbg !245
// CHECK:STDOUT:   br i1 %3, label %4, label %6, !dbg !246
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !247
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !247
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !247
// CHECK:STDOUT:   %5 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !247
// CHECK:STDOUT:   call void @abort(), !dbg !247
// CHECK:STDOUT:   br label %6, !dbg !248
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %4, %0
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %1), !dbg !249
// CHECK:STDOUT:   %heap.bytes.mul = call { i64, i1 } @llvm.umul.with.overflow.i64(i64 %size, i64 4), !dbg !251
// CHECK:STDOUT:   %heap.bytes = extractvalue { i64, i1 } %heap.bytes.mul, 0, !dbg !251
// CHECK:STDOUT:   %heap.bytes.overflow = extractvalue { i64, i1 } %heap.bytes.mul, 1, !dbg !251
// CHECK:STDOUT:   %heap.bytes.is_zero = icmp eq i64 %heap.bytes, 0, !dbg !251
// CHECK:STDOUT:   %heap.bytes.nonzero = select i1 %heap.bytes.is_zero, i64 1, i64 %heap.bytes, !dbg !251
// CHECK:STDOUT:   %heap.block = call ptr @malloc(i64 %heap.bytes.nonzero), !dbg !251
// CHECK:STDOUT:   %heap.result = select i1 %heap.bytes.overflow, ptr null, ptr %heap.block, !dbg !251
// CHECK:STDOUT:   store ptr %heap.result, ptr %1, align 8, !dbg !249
// CHECK:STDOUT:   %7 = load ptr, ptr %1, align 8, !dbg !253
// CHECK:STDOUT:   %8 = icmp eq ptr %7, null, !dbg !254
// CHECK:STDOUT:   br i1 %8, label %9, label %11, !dbg !255
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %6
// CHECK:STDOUT:   %fail_stop.load1 = load { ptr, i64 }, ptr @const.anon.1, align 8, !dbg !256
// CHECK:STDOUT:   %fail_stop.ptr2 = extractvalue { ptr, i64 } %fail_stop.load1, 0, !dbg !256
// CHECK:STDOUT:   %fail_stop.size3 = extractvalue { ptr, i64 } %fail_stop.load1, 1, !dbg !256
// CHECK:STDOUT:   %10 = call i64 @write(i32 2, ptr %fail_stop.ptr2, i64 %fail_stop.size3), !dbg !256
// CHECK:STDOUT:   call void @abort(), !dbg !256
// CHECK:STDOUT:   br label %11, !dbg !257
// CHECK:STDOUT:
// CHECK:STDOUT: 11:                                               ; preds = %9, %6
// CHECK:STDOUT:   %12 = load ptr, ptr %1, align 8, !dbg !258
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %2), !dbg !261
// CHECK:STDOUT:   store i64 0, ptr %2, align 8, !dbg !261
// CHECK:STDOUT:   br label %13, !dbg !263
// CHECK:STDOUT:
// CHECK:STDOUT: 13:                                               ; preds = %16, %11
// CHECK:STDOUT:   %14 = load i64, ptr %2, align 8, !dbg !264
// CHECK:STDOUT:   %15 = icmp slt i64 %14, %size, !dbg !264
// CHECK:STDOUT:   br i1 %15, label %16, label %18, !dbg !263
// CHECK:STDOUT:
// CHECK:STDOUT: 16:                                               ; preds = %13
// CHECK:STDOUT:   %17 = load i64, ptr %2, align 8, !dbg !267
// CHECK:STDOUT:   %ptr.offset = getelementptr inbounds [4 x i8], ptr %12, i64 %17, !dbg !268
// CHECK:STDOUT:   store i32 %fill, ptr %ptr.offset, align 4, !dbg !269
// CHECK:STDOUT:   call void @"_COp.Int.9452f4c51951679b.Core:Inc.Core.9025b11fc94ef1f2"(ptr %2), !dbg !272
// CHECK:STDOUT:   br label %13, !dbg !273
// CHECK:STDOUT:
// CHECK:STDOUT: 18:                                               ; preds = %13
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !276
// CHECK:STDOUT:   store ptr %12, ptr %ptr, align 8, !dbg !276
// CHECK:STDOUT:   %size4 = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !276
// CHECK:STDOUT:   store i64 %size, ptr %size4, align 8, !dbg !276
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.84a7b9009a8e894e(ptr %1), !dbg !249
// CHECK:STDOUT:   ret void, !dbg !277
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Buf.Core.e73fe3d5e3da6b68(ptr %self, i64 %i) #0 !dbg !279 {
// CHECK:STDOUT:   %temp = alloca { ptr, i64 }, align 8, !dbg !286
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !286
// CHECK:STDOUT:   call void @_CAsSlice.Buf.Core.e73fe3d5e3da6b68(ptr %temp, ptr %self), !dbg !286
// CHECK:STDOUT:   %1 = call i32 @_CGet.Slice.Core.e73fe3d5e3da6b68(ptr %temp, i64 %i), !dbg !286
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.650d1009a8158f19(ptr %temp), !dbg !286
// CHECK:STDOUT:   ret i32 %1, !dbg !288
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.faf8e5b54be38ba9(ptr %t) #0 !dbg !290 {
// CHECK:STDOUT:   call void @"_COp.OwnerWithOp.Main:DestroyImpl.Core"(ptr %t), !dbg !293
// CHECK:STDOUT:   call void @"_COp.4ebbbc619da66348:core.SubobjectDestroy.Core"(ptr %t), !dbg !294
// CHECK:STDOUT:   ret void, !dbg !295
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.9b8c5c419217f1b1(ptr %t) #0 !dbg !297 {
// CHECK:STDOUT:   call void @"_COp.Buf.535cb57531807375.Core:DestroyImpl.Core.e73fe3d5e3da6b68"(ptr %t), !dbg !300
// CHECK:STDOUT:   ret void, !dbg !302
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
// CHECK:STDOUT: define linkonce_odr void @"_COp.Int.9452f4c51951679b.Core:Inc.Core.9025b11fc94ef1f2"(ptr %self) #0 !dbg !304 {
// CHECK:STDOUT:   call void @"_COp:thunk:AddAssignWith.fe6501836d743dca.Core:Int.9452f4c51951679b.Core:AddAssignWith.8205c6f102d77a32.Core.23bda18c28d0fa83"(ptr %self, i64 1), !dbg !307
// CHECK:STDOUT:   ret void, !dbg !308
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.84a7b9009a8e894e(ptr %t) #0 !dbg !310 {
// CHECK:STDOUT:   ret void, !dbg !315
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAsSlice.Buf.Core.e73fe3d5e3da6b68(ptr sret({ ptr, i64 }) %return, ptr %self) #0 !dbg !317 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !322
// CHECK:STDOUT:   %1 = load ptr, ptr %ptr, align 8, !dbg !322
// CHECK:STDOUT:   %size = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !323
// CHECK:STDOUT:   %2 = load i64, ptr %size, align 8, !dbg !323
// CHECK:STDOUT:   call void @_CUnsafeMake.Slice.Core.e73fe3d5e3da6b68(ptr %return, ptr %1, i64 %2), !dbg !324
// CHECK:STDOUT:   ret void, !dbg !325
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Slice.Core.e73fe3d5e3da6b68(ptr %self, i64 %i) #0 !dbg !327 {
// CHECK:STDOUT:   %1 = icmp slt i64 %i, 0, !dbg !334
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !334
// CHECK:STDOUT:   br i1 %2, label %3, label %6, !dbg !334
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %size = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !336
// CHECK:STDOUT:   %4 = load i64, ptr %size, align 8, !dbg !336
// CHECK:STDOUT:   %5 = icmp sge i64 %i, %4, !dbg !335
// CHECK:STDOUT:   br label %6, !dbg !334
// CHECK:STDOUT:
// CHECK:STDOUT: 6:                                                ; preds = %3, %0
// CHECK:STDOUT:   %7 = phi i1 [ true, %0 ], [ %5, %3 ]
// CHECK:STDOUT:   br i1 %7, label %8, label %10, !dbg !337
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %6
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon.2, align 8, !dbg !338
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !338
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !338
// CHECK:STDOUT:   %9 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !338
// CHECK:STDOUT:   call void @abort(), !dbg !338
// CHECK:STDOUT:   br label %10, !dbg !339
// CHECK:STDOUT:
// CHECK:STDOUT: 10:                                               ; preds = %8, %6
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !340
// CHECK:STDOUT:   %11 = load ptr, ptr %ptr, align 8, !dbg !340
// CHECK:STDOUT:   %ptr.offset = getelementptr inbounds [4 x i8], ptr %11, i64 %i, !dbg !342
// CHECK:STDOUT:   %12 = load i32, ptr %ptr.offset, align 4, !dbg !343
// CHECK:STDOUT:   ret i32 %12, !dbg !344
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.650d1009a8158f19(ptr %t) #0 !dbg !346 {
// CHECK:STDOUT:   ret void, !dbg !351
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.Buf.535cb57531807375.Core:DestroyImpl.Core.e73fe3d5e3da6b68"(ptr %self) #0 !dbg !353 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !356
// CHECK:STDOUT:   %1 = load ptr, ptr %ptr, align 8, !dbg !356
// CHECK:STDOUT:   call void @free(ptr %1), !dbg !357
// CHECK:STDOUT:   ret void, !dbg !358
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp:thunk:AddAssignWith.fe6501836d743dca.Core:Int.9452f4c51951679b.Core:AddAssignWith.8205c6f102d77a32.Core.23bda18c28d0fa83"(ptr %self, i64 %other) #4 !dbg !360 {
// CHECK:STDOUT:   %1 = call i64 @"_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.2586237ec65706d3"(i64 %other), !dbg !364
// CHECK:STDOUT:   %2 = load i64, ptr %self, align 8, !dbg !364
// CHECK:STDOUT:   %3 = add i64 %2, %1, !dbg !364
// CHECK:STDOUT:   store i64 %3, ptr %self, align 8, !dbg !364
// CHECK:STDOUT:   ret void, !dbg !364
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CUnsafeMake.Slice.Core.e73fe3d5e3da6b68(ptr sret({ ptr, i64 }) %return, ptr %p, i64 %size) #0 !dbg !366 {
// CHECK:STDOUT:   %ptr = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !375
// CHECK:STDOUT:   store ptr %p, ptr %ptr, align 8, !dbg !375
// CHECK:STDOUT:   %size1 = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !375
// CHECK:STDOUT:   store i64 %size, ptr %size1, align 8, !dbg !375
// CHECK:STDOUT:   ret void, !dbg !376
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @free(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.2586237ec65706d3"(i64 %self) #0 !dbg !378 {
// CHECK:STDOUT:   %1 = call i64 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.9025b11fc94ef1f2"(i64 %self), !dbg !383
// CHECK:STDOUT:   ret i64 %1, !dbg !385
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i64 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.9025b11fc94ef1f2"(i64 %self) #0 !dbg !387 {
// CHECK:STDOUT:   ret i64 %self, !dbg !393
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.9b8c5c419217f1b1, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @write, { 0, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @abort, { 0, 2, 1 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #2 = { noreturn }
// CHECK:STDOUT: attributes #3 = { nocallback nocreateundeforpoison nofree nosync nounwind speculatable willreturn memory(none) }
// CHECK:STDOUT: attributes #4 = { alwaysinline nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!211}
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
// CHECK:STDOUT: !39 = !DIFile(filename: "{{.*}}/prelude/types/buf.carbon", directory: "")
// CHECK:STDOUT: !75 = !{null, !7}
// CHECK:STDOUT: !76 = !DISubroutineType(types: !75)
// CHECK:STDOUT: !91 = !{!10, !10}
// CHECK:STDOUT: !92 = !DISubroutineType(types: !91)
// CHECK:STDOUT: !96 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !111 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !116 = !{null, !7, !7}
// CHECK:STDOUT: !117 = !DISubroutineType(types: !116)
// CHECK:STDOUT: !135 = !{!10, !10, !7}
// CHECK:STDOUT: !136 = !DISubroutineType(types: !135)
// CHECK:STDOUT: !139 = !DIFile(filename: "{{.*}}/prelude/types/slice.carbon", directory: "")
// CHECK:STDOUT: !178 = !{!7, !7}
// CHECK:STDOUT: !179 = !DISubroutineType(types: !178)
// CHECK:STDOUT: !210 = !DIFile(filename: "declared_owner.carbon", directory: "")
// CHECK:STDOUT: !211 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !210, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !212 = distinct !DISubprogram(name: "Op", linkageName: "_COp.OwnerWithOp.Main:DestroyImpl.Core", scope: null, file: !210, line: 17, type: !12, spFlags: DISPFlagDefinition, unit: !211, retainedNodes: !216)
// CHECK:STDOUT: !213 = !DILocalVariable(arg: 1, scope: !212, type: !10)
// CHECK:STDOUT: !215 = !DILocation(line: 17, column: 5, scope: !212)
// CHECK:STDOUT: !216 = !{!213}
// CHECK:STDOUT: !217 = distinct !DISubprogram(name: "G", linkageName: "_CG.Main", scope: null, file: !210, line: 21, type: !9, spFlags: DISPFlagDefinition, unit: !211, retainedNodes: !229)
// CHECK:STDOUT: !218 = !DILocalVariable(arg: 1, scope: !217, type: !7)
// CHECK:STDOUT: !222 = !DILocation(line: 22, column: 3, scope: !217)
// CHECK:STDOUT: !224 = !DILocation(line: 22, column: 24, scope: !217)
// CHECK:STDOUT: !225 = !DILocation(line: 22, column: 30, scope: !217)
// CHECK:STDOUT: !227 = !DILocation(line: 23, column: 10, scope: !217)
// CHECK:STDOUT: !228 = !DILocation(line: 23, column: 3, scope: !217)
// CHECK:STDOUT: !229 = !{!218}
// CHECK:STDOUT: !230 = distinct !DISubprogram(name: "Op", linkageName: "_COp.f8eb9c2e2ec03d86:core.SubobjectDestroy.Core", scope: null, file: !210, line: 22, type: !12, spFlags: DISPFlagDefinition, unit: !211, retainedNodes: !233)
// CHECK:STDOUT: !231 = !DILocalVariable(arg: 1, scope: !230, type: !10)
// CHECK:STDOUT: !232 = !DILocation(line: 22, column: 3, scope: !230)
// CHECK:STDOUT: !233 = !{!231}
// CHECK:STDOUT: !234 = distinct !DISubprogram(name: "Op", linkageName: "_COp.4ebbbc619da66348:core.SubobjectDestroy.Core", scope: null, file: !210, line: 22, type: !12, spFlags: DISPFlagDefinition, unit: !211, retainedNodes: !237)
// CHECK:STDOUT: !235 = !DILocalVariable(arg: 1, scope: !234, type: !10)
// CHECK:STDOUT: !236 = !DILocation(line: 22, column: 3, scope: !234)
// CHECK:STDOUT: !237 = !{!235}
// CHECK:STDOUT: !238 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.Buf.Core.e73fe3d5e3da6b68", scope: null, file: !39, line: 28, type: !23, spFlags: DISPFlagDefinition, unit: !211, retainedNodes: !278)
// CHECK:STDOUT: !239 = !DILocalVariable(arg: 1, scope: !238, type: !7)
// CHECK:STDOUT: !240 = !DILocalVariable(arg: 2, scope: !238, type: !6)
// CHECK:STDOUT: !245 = !DILocation(line: 29, column: 9, scope: !238)
// CHECK:STDOUT: !246 = !DILocation(line: 29, column: 8, scope: !238)
// CHECK:STDOUT: !247 = !DILocation(line: 30, column: 7, scope: !238)
// CHECK:STDOUT: !248 = !DILocation(line: 29, column: 5, scope: !238)
// CHECK:STDOUT: !249 = !DILocation(line: 32, column: 5, scope: !238)
// CHECK:STDOUT: !251 = !DILocation(line: 32, column: 38, scope: !238)
// CHECK:STDOUT: !253 = !DILocation(line: 33, column: 23, scope: !238)
// CHECK:STDOUT: !254 = !DILocation(line: 33, column: 9, scope: !238)
// CHECK:STDOUT: !255 = !DILocation(line: 33, column: 8, scope: !238)
// CHECK:STDOUT: !256 = !DILocation(line: 34, column: 7, scope: !238)
// CHECK:STDOUT: !257 = !DILocation(line: 33, column: 5, scope: !238)
// CHECK:STDOUT: !258 = !DILocation(line: 36, column: 19, scope: !238)
// CHECK:STDOUT: !261 = !DILocation(line: 37, column: 5, scope: !238)
// CHECK:STDOUT: !263 = !DILocation(line: 38, column: 11, scope: !238)
// CHECK:STDOUT: !264 = !DILocation(line: 38, column: 12, scope: !238)
// CHECK:STDOUT: !267 = !DILocation(line: 39, column: 27, scope: !238)
// CHECK:STDOUT: !268 = !DILocation(line: 39, column: 8, scope: !238)
// CHECK:STDOUT: !269 = !DILocation(line: 39, column: 7, scope: !238)
// CHECK:STDOUT: !272 = !DILocation(line: 40, column: 7, scope: !238)
// CHECK:STDOUT: !273 = !DILocation(line: 38, column: 5, scope: !238)
// CHECK:STDOUT: !276 = !DILocation(line: 42, column: 12, scope: !238)
// CHECK:STDOUT: !277 = !DILocation(line: 42, column: 5, scope: !238)
// CHECK:STDOUT: !278 = !{!239, !240}
// CHECK:STDOUT: !279 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Buf.Core.e73fe3d5e3da6b68", scope: null, file: !39, line: 45, type: !27, spFlags: DISPFlagDefinition, unit: !211, retainedNodes: !289)
// CHECK:STDOUT: !280 = !DILocalVariable(arg: 1, scope: !279, type: !10)
// CHECK:STDOUT: !281 = !DILocalVariable(arg: 2, scope: !279, type: !7)
// CHECK:STDOUT: !286 = !DILocation(line: 45, column: 38, scope: !279)
// CHECK:STDOUT: !288 = !DILocation(line: 45, column: 31, scope: !279)
// CHECK:STDOUT: !289 = !{!280, !281}
// CHECK:STDOUT: !290 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.faf8e5b54be38ba9", scope: null, file: !96, line: 32, type: !12, spFlags: DISPFlagDefinition, unit: !211, retainedNodes: !296)
// CHECK:STDOUT: !291 = !DILocalVariable(arg: 1, scope: !290, type: !10)
// CHECK:STDOUT: !293 = !DILocation(line: 33, column: 5, scope: !290)
// CHECK:STDOUT: !294 = !DILocation(line: 34, column: 5, scope: !290)
// CHECK:STDOUT: !295 = !DILocation(line: 32, column: 1, scope: !290)
// CHECK:STDOUT: !296 = !{!291}
// CHECK:STDOUT: !297 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.9b8c5c419217f1b1", scope: null, file: !96, line: 32, type: !12, spFlags: DISPFlagDefinition, unit: !211, retainedNodes: !303)
// CHECK:STDOUT: !298 = !DILocalVariable(arg: 1, scope: !297, type: !10)
// CHECK:STDOUT: !300 = !DILocation(line: 33, column: 5, scope: !297)
// CHECK:STDOUT: !302 = !DILocation(line: 32, column: 1, scope: !297)
// CHECK:STDOUT: !303 = !{!298}
// CHECK:STDOUT: !304 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Int.9452f4c51951679b.Core:Inc.Core.9025b11fc94ef1f2", scope: null, file: !111, line: 396, type: !76, spFlags: DISPFlagDefinition, unit: !211, retainedNodes: !309)
// CHECK:STDOUT: !305 = !DILocalVariable(arg: 1, scope: !304, type: !7)
// CHECK:STDOUT: !307 = !DILocation(line: 398, column: 5, scope: !304)
// CHECK:STDOUT: !308 = !DILocation(line: 396, column: 3, scope: !304)
// CHECK:STDOUT: !309 = !{!305}
// CHECK:STDOUT: !310 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.84a7b9009a8e894e", scope: null, file: !96, line: 32, type: !12, spFlags: DISPFlagDefinition, unit: !211, retainedNodes: !316)
// CHECK:STDOUT: !311 = !DILocalVariable(arg: 1, scope: !310, type: !10)
// CHECK:STDOUT: !315 = !DILocation(line: 32, column: 1, scope: !310)
// CHECK:STDOUT: !316 = !{!311}
// CHECK:STDOUT: !317 = distinct !DISubprogram(name: "AsSlice", linkageName: "_CAsSlice.Buf.Core.e73fe3d5e3da6b68", scope: null, file: !39, line: 54, type: !92, spFlags: DISPFlagDefinition, unit: !211, retainedNodes: !326)
// CHECK:STDOUT: !318 = !DILocalVariable(arg: 1, scope: !317, type: !10)
// CHECK:STDOUT: !322 = !DILocation(line: 55, column: 32, scope: !317)
// CHECK:STDOUT: !323 = !DILocation(line: 55, column: 42, scope: !317)
// CHECK:STDOUT: !324 = !DILocation(line: 55, column: 12, scope: !317)
// CHECK:STDOUT: !325 = !DILocation(line: 55, column: 5, scope: !317)
// CHECK:STDOUT: !326 = !{!318}
// CHECK:STDOUT: !327 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Slice.Core.e73fe3d5e3da6b68", scope: null, file: !139, line: 39, type: !27, spFlags: DISPFlagDefinition, unit: !211, retainedNodes: !345)
// CHECK:STDOUT: !328 = !DILocalVariable(arg: 1, scope: !327, type: !10)
// CHECK:STDOUT: !329 = !DILocalVariable(arg: 2, scope: !327, type: !7)
// CHECK:STDOUT: !334 = !DILocation(line: 40, column: 9, scope: !327)
// CHECK:STDOUT: !335 = !DILocation(line: 40, column: 18, scope: !327)
// CHECK:STDOUT: !336 = !DILocation(line: 40, column: 23, scope: !327)
// CHECK:STDOUT: !337 = !DILocation(line: 40, column: 8, scope: !327)
// CHECK:STDOUT: !338 = !DILocation(line: 41, column: 7, scope: !327)
// CHECK:STDOUT: !339 = !DILocation(line: 40, column: 5, scope: !327)
// CHECK:STDOUT: !340 = !DILocation(line: 43, column: 27, scope: !327)
// CHECK:STDOUT: !342 = !DILocation(line: 43, column: 13, scope: !327)
// CHECK:STDOUT: !343 = !DILocation(line: 43, column: 12, scope: !327)
// CHECK:STDOUT: !344 = !DILocation(line: 43, column: 5, scope: !327)
// CHECK:STDOUT: !345 = !{!328, !329}
// CHECK:STDOUT: !346 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.650d1009a8158f19", scope: null, file: !96, line: 32, type: !12, spFlags: DISPFlagDefinition, unit: !211, retainedNodes: !352)
// CHECK:STDOUT: !347 = !DILocalVariable(arg: 1, scope: !346, type: !10)
// CHECK:STDOUT: !351 = !DILocation(line: 32, column: 1, scope: !346)
// CHECK:STDOUT: !352 = !{!347}
// CHECK:STDOUT: !353 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Buf.535cb57531807375.Core:DestroyImpl.Core.e73fe3d5e3da6b68", scope: null, file: !39, line: 59, type: !12, spFlags: DISPFlagDefinition, unit: !211, retainedNodes: !359)
// CHECK:STDOUT: !354 = !DILocalVariable(arg: 1, scope: !353, type: !10)
// CHECK:STDOUT: !356 = !DILocation(line: 59, column: 32, scope: !353)
// CHECK:STDOUT: !357 = !DILocation(line: 59, column: 23, scope: !353)
// CHECK:STDOUT: !358 = !DILocation(line: 59, column: 5, scope: !353)
// CHECK:STDOUT: !359 = !{!354}
// CHECK:STDOUT: !360 = distinct !DISubprogram(name: "Op", linkageName: "_COp:thunk:AddAssignWith.fe6501836d743dca.Core:Int.9452f4c51951679b.Core:AddAssignWith.8205c6f102d77a32.Core.23bda18c28d0fa83", scope: null, file: !111, line: 331, type: !117, spFlags: DISPFlagDefinition, unit: !211, retainedNodes: !365)
// CHECK:STDOUT: !361 = !DILocalVariable(arg: 1, scope: !360, type: !7)
// CHECK:STDOUT: !362 = !DILocalVariable(arg: 2, scope: !360, type: !7)
// CHECK:STDOUT: !364 = !DILocation(line: 331, column: 3, scope: !360)
// CHECK:STDOUT: !365 = !{!361, !362}
// CHECK:STDOUT: !366 = distinct !DISubprogram(name: "UnsafeMake", linkageName: "_CUnsafeMake.Slice.Core.e73fe3d5e3da6b68", scope: null, file: !139, line: 31, type: !136, spFlags: DISPFlagDefinition, unit: !211, retainedNodes: !377)
// CHECK:STDOUT: !367 = !DILocalVariable(arg: 1, scope: !366, type: !10)
// CHECK:STDOUT: !368 = !DILocalVariable(arg: 2, scope: !366, type: !7)
// CHECK:STDOUT: !375 = !DILocation(line: 32, column: 12, scope: !366)
// CHECK:STDOUT: !376 = !DILocation(line: 32, column: 5, scope: !366)
// CHECK:STDOUT: !377 = !{!367, !368}
// CHECK:STDOUT: !378 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.52e99fc08a5f8c67:ImplicitAs.c95da57eee1d2d0f.Core.2586237ec65706d3", scope: null, file: !111, line: 64, type: !179, spFlags: DISPFlagDefinition, unit: !211, retainedNodes: !386)
// CHECK:STDOUT: !379 = !DILocalVariable(arg: 1, scope: !378, type: !7)
// CHECK:STDOUT: !383 = !DILocation(line: 66, column: 17, scope: !378)
// CHECK:STDOUT: !385 = !DILocation(line: 66, column: 5, scope: !378)
// CHECK:STDOUT: !386 = !{!379}
// CHECK:STDOUT: !387 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.9452f4c51951679b.Core:AnyInt.8c09f0186366c60b.Core.9025b11fc94ef1f2", scope: null, file: !111, line: 59, type: !179, spFlags: DISPFlagDefinition, unit: !211, retainedNodes: !394)
// CHECK:STDOUT: !388 = !DILocalVariable(arg: 1, scope: !387, type: !7)
// CHECK:STDOUT: !393 = !DILocation(line: 59, column: 28, scope: !387)
// CHECK:STDOUT: !394 = !{!388}
// CHECK:STDOUT:
