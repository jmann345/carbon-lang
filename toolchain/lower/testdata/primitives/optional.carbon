// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// This is an integration test for the Core.Optional in the prelude, so use the
// real prelude.
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-linux-gnu
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/primitives/optional.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/primitives/optional.carbon

// --- convert.carbon
library "[[@TEST_NAME]]";

fn Convert(o: Core.Optional(i32*)) -> Core.Optional(i32) {
  if (o.HasValue()) {
    return *o.Get();
  }
  return Core.Optional(i32).None();
}

fn AddOrRemoveConst(a: i32, b: const i32) {
  var _: Core.Optional(i32) = a;
  var _: const Core.Optional(i32) = a;
  var _: Core.Optional(const i32) = a;
  var _: const Core.Optional(const i32) = a;
  var _: Core.Optional(i32) = b;
  var _: const Core.Optional(i32) = b;
  var _: Core.Optional(const i32) = b;
  var _: const Core.Optional(const i32) = b;
}

// --- copy.carbon
library "[[@TEST_NAME]]";

class Copyable {
  impl as Core.Copy {
    fn Op(self) -> Self;
  }
}

fn F(c: Core.Optional(Copyable)) -> Core.Optional(Copyable) {
  // Should only perform one copy.
  return c;
}

// --- copy_pointer.carbon
library "[[@TEST_NAME]]";

class C {}

fn F(c: Core.Optional(C*)) -> Core.Optional(C*) {
  return c;
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'convert.carbon'
// CHECK:STDOUT: source_filename = "convert.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT: @const.anon = internal constant { ptr, i64 } { ptr @0, i64 57 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.b3126fe3b97d1b85:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !15 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6f1424a1f3fc4182:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !19 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.has_value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %self, i32 0, i32 1, !dbg !21
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8242e48f93ef210e(ptr %.1.has_value), !dbg !21
// CHECK:STDOUT:   %.4.value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %self, i32 0, i32 0, !dbg !21
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.38552a897eb918eb(ptr %.4.value), !dbg !21
// CHECK:STDOUT:   ret void, !dbg !21
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.af28a2b9e8fe42a8:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.has_value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %self, i32 0, i32 1, !dbg !27
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8242e48f93ef210e(ptr %.1.has_value), !dbg !27
// CHECK:STDOUT:   %.4.value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %self, i32 0, i32 0, !dbg !27
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.38552a897eb918eb(ptr %.4.value), !dbg !27
// CHECK:STDOUT:   ret void, !dbg !27
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CConvert.Main(ptr sret(<{ i32, i1 }>) %return, ptr %o) #0 !dbg !29 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Optional.HasValue.call = call i1 @_CHasValue.Optional.Core.2313f7f09b1ddaea(ptr %o), !dbg !34
// CHECK:STDOUT:   br i1 %Optional.HasValue.call, label %if.then, label %if.else, !dbg !35
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   %Optional.Get.call = call ptr @_CGet.Optional.Core.2313f7f09b1ddaea(ptr %o), !dbg !36
// CHECK:STDOUT:   %.loc5_12.2 = load i32, ptr %Optional.Get.call, align 4, !dbg !37
// CHECK:STDOUT:   call void @"_CConvert.ea416314509b9f57:ImplicitAs.1863e1559591c4e5.Core.74c31136f84330b1"(ptr %return, i32 %.loc5_12.2), !dbg !38
// CHECK:STDOUT:   ret void, !dbg !38
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CNone.Optional.Core.787b67b8b3ba12b7(ptr %return), !dbg !41
// CHECK:STDOUT:   ret void, !dbg !44
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CAddOrRemoveConst.Main(i32 %a, i32 %b) #0 !dbg !46 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %_.var.loc11 = alloca <{ i32, i1 }>, align 4, !dbg !51
// CHECK:STDOUT:   %_.var.loc12 = alloca <{ i32, i1 }>, align 4, !dbg !54
// CHECK:STDOUT:   %_.var.loc13 = alloca <{ i32, i1 }>, align 4, !dbg !57
// CHECK:STDOUT:   %_.var.loc14 = alloca <{ i32, i1 }>, align 4, !dbg !60
// CHECK:STDOUT:   %_.var.loc15 = alloca <{ i32, i1 }>, align 4, !dbg !63
// CHECK:STDOUT:   %_.var.loc16 = alloca <{ i32, i1 }>, align 4, !dbg !66
// CHECK:STDOUT:   %_.var.loc17 = alloca <{ i32, i1 }>, align 4, !dbg !69
// CHECK:STDOUT:   %_.var.loc18 = alloca <{ i32, i1 }>, align 4, !dbg !72
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var.loc11), !dbg !51
// CHECK:STDOUT:   call void @"_CConvert.ea416314509b9f57:ImplicitAs.1863e1559591c4e5.Core.74c31136f84330b1"(ptr %_.var.loc11, i32 %a), !dbg !51
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var.loc12), !dbg !54
// CHECK:STDOUT:   call void @"_CConvert.ef4ef968855d2979:ImplicitAs.ad22d1bbc0605210.Core.bd87f884f714419a"(ptr %_.var.loc12, i32 %a), !dbg !54
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var.loc13), !dbg !57
// CHECK:STDOUT:   call void @"_CConvert.ea416314509b9f57:ImplicitAs.1863e1559591c4e5.Core.65d0ac77bdf469d0"(ptr %_.var.loc13, i32 %a), !dbg !57
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var.loc14), !dbg !60
// CHECK:STDOUT:   call void @"_CConvert.ef4ef968855d2979:ImplicitAs.ad22d1bbc0605210.Core.9bf3cfed350cc00b"(ptr %_.var.loc14, i32 %a), !dbg !60
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var.loc15), !dbg !63
// CHECK:STDOUT:   call void @"_CConvert.aa801aecfd35fc2d:ImplicitAs.eb057aa32837c84e.Core.bd87f884f714419a"(ptr %_.var.loc15, i32 %b), !dbg !63
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var.loc16), !dbg !66
// CHECK:STDOUT:   call void @"_CConvert.aa801aecfd35fc2d:ImplicitAs.eb057aa32837c84e.Core.c0697012bd57e06d"(ptr %_.var.loc16, i32 %b), !dbg !66
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var.loc17), !dbg !69
// CHECK:STDOUT:   call void @"_CConvert.aa801aecfd35fc2d:ImplicitAs.eb057aa32837c84e.Core.9bf3cfed350cc00b"(ptr %_.var.loc17, i32 %b), !dbg !69
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var.loc18), !dbg !72
// CHECK:STDOUT:   call void @"_CConvert.aa801aecfd35fc2d:ImplicitAs.eb057aa32837c84e.Core.3d5265f4c4ec9eb6"(ptr %_.var.loc18, i32 %b), !dbg !72
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.210689ed411503f3(ptr %_.var.loc18), !dbg !72
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32ee0da637ab0071(ptr %_.var.loc17), !dbg !69
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9458de9f4c4a772d(ptr %_.var.loc16), !dbg !66
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.53c35e954ca62889(ptr %_.var.loc15), !dbg !63
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.210689ed411503f3(ptr %_.var.loc14), !dbg !60
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32ee0da637ab0071(ptr %_.var.loc13), !dbg !57
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9458de9f4c4a772d(ptr %_.var.loc12), !dbg !54
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.53c35e954ca62889(ptr %_.var.loc11), !dbg !51
// CHECK:STDOUT:   ret void, !dbg !75
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.00376942ebc5eb13:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !77 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !79
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6bcc43acb0485959:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !81 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !83
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.8a1de9c974566080:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !85 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.has_value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %self, i32 0, i32 1, !dbg !87
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8242e48f93ef210e(ptr %.1.has_value), !dbg !87
// CHECK:STDOUT:   %.4.value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %self, i32 0, i32 0, !dbg !87
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.422f36c0425d22b8(ptr %.4.value), !dbg !87
// CHECK:STDOUT:   ret void, !dbg !87
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6b3f634b94e7fb94:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !89 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.has_value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %self, i32 0, i32 1, !dbg !91
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8242e48f93ef210e(ptr %.1.has_value), !dbg !91
// CHECK:STDOUT:   %.4.value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %self, i32 0, i32 0, !dbg !91
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.422f36c0425d22b8(ptr %.4.value), !dbg !91
// CHECK:STDOUT:   ret void, !dbg !91
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.499199b7c3e7c0b9:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !93 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b8221a0a075b795b(ptr %self), !dbg !95
// CHECK:STDOUT:   ret void, !dbg !95
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6201e84caab74866:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !97 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b8221a0a075b795b(ptr %self), !dbg !99
// CHECK:STDOUT:   ret void, !dbg !99
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.5610b8dc1bc26689:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !101 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6f6f8ec530c07ac9(ptr %self), !dbg !103
// CHECK:STDOUT:   ret void, !dbg !103
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.749cb82e745a8200:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !105 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6f6f8ec530c07ac9(ptr %self), !dbg !107
// CHECK:STDOUT:   ret void, !dbg !107
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.8242e48f93ef210e(ptr %t) #0 !dbg !110 {
// CHECK:STDOUT:   ret void, !dbg !115
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.38552a897eb918eb(ptr %t) #0 !dbg !117 {
// CHECK:STDOUT:   ret void, !dbg !122
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CHasValue.Optional.Core.2313f7f09b1ddaea(ptr %self) #0 !dbg !127 {
// CHECK:STDOUT:   %1 = call i1 @"_CHas.e8f8f92d3d08d149:OptionalStorage.Core.55456748a8a2eb70"(ptr %self), !dbg !133
// CHECK:STDOUT:   ret i1 %1, !dbg !134
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @_CGet.Optional.Core.2313f7f09b1ddaea(ptr %self) #0 !dbg !136 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.2313f7f09b1ddaea(ptr %self), !dbg !141
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !142
// CHECK:STDOUT:   br i1 %2, label %3, label %5, !dbg !143
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !144
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !144
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !144
// CHECK:STDOUT:   %4 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !144
// CHECK:STDOUT:   call void @abort(), !dbg !144
// CHECK:STDOUT:   br label %5, !dbg !145
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %3, %0
// CHECK:STDOUT:   %6 = call ptr @"_CGet.e8f8f92d3d08d149:OptionalStorage.Core.55456748a8a2eb70"(ptr %self), !dbg !147
// CHECK:STDOUT:   ret ptr %6, !dbg !148
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CConvert.ea416314509b9f57:ImplicitAs.1863e1559591c4e5.Core.74c31136f84330b1"(ptr sret(<{ i32, i1 }>) %return, i32 %self) #0 !dbg !150 {
// CHECK:STDOUT:   call void @"_CConvert.9fdaf39d07a1dc4e:OptionalAs.24b7347a93330e68.Core.787b67b8b3ba12b7"(ptr %return, i32 %self), !dbg !155
// CHECK:STDOUT:   ret void, !dbg !156
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CNone.Optional.Core.787b67b8b3ba12b7(ptr sret(<{ i32, i1 }>) %return) #0 !dbg !158 {
// CHECK:STDOUT:   call void @"_CNone.c1cc3e41344c17ec:OptionalStorage.Core.de74407914bccca6"(ptr %return), !dbg !161
// CHECK:STDOUT:   ret void, !dbg !162
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CConvert.ef4ef968855d2979:ImplicitAs.ad22d1bbc0605210.Core.bd87f884f714419a"(ptr sret(<{ i32, i1 }>) %return, i32 %self) #0 !dbg !164 {
// CHECK:STDOUT:   call void @"_CConvert.ea416314509b9f57:ImplicitAs.1863e1559591c4e5.Core.74c31136f84330b1"(ptr %return, i32 %self), !dbg !169
// CHECK:STDOUT:   ret void, !dbg !170
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CConvert.ea416314509b9f57:ImplicitAs.1863e1559591c4e5.Core.65d0ac77bdf469d0"(ptr sret(<{ i32, i1 }>) %return, i32 %self) #0 !dbg !172 {
// CHECK:STDOUT:   call void @"_CConvert.56158d26cb64337a:OptionalAs.5cc57aaa5e35eede.Core.98b8f93c1b92fd53"(ptr %return, i32 %self), !dbg !177
// CHECK:STDOUT:   ret void, !dbg !178
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CConvert.ef4ef968855d2979:ImplicitAs.ad22d1bbc0605210.Core.9bf3cfed350cc00b"(ptr sret(<{ i32, i1 }>) %return, i32 %self) #0 !dbg !180 {
// CHECK:STDOUT:   call void @"_CConvert.ea416314509b9f57:ImplicitAs.1863e1559591c4e5.Core.65d0ac77bdf469d0"(ptr %return, i32 %self), !dbg !185
// CHECK:STDOUT:   ret void, !dbg !186
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CConvert.aa801aecfd35fc2d:ImplicitAs.eb057aa32837c84e.Core.bd87f884f714419a"(ptr sret(<{ i32, i1 }>) %return, i32 %self) #0 !dbg !188 {
// CHECK:STDOUT:   call void @"_CConvert.ea416314509b9f57:ImplicitAs.1863e1559591c4e5.Core.74c31136f84330b1"(ptr %return, i32 %self), !dbg !194
// CHECK:STDOUT:   ret void, !dbg !195
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CConvert.aa801aecfd35fc2d:ImplicitAs.eb057aa32837c84e.Core.c0697012bd57e06d"(ptr sret(<{ i32, i1 }>) %return, i32 %self) #0 !dbg !197 {
// CHECK:STDOUT:   call void @"_CConvert.ef4ef968855d2979:ImplicitAs.ad22d1bbc0605210.Core.bd87f884f714419a"(ptr %return, i32 %self), !dbg !203
// CHECK:STDOUT:   ret void, !dbg !204
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CConvert.aa801aecfd35fc2d:ImplicitAs.eb057aa32837c84e.Core.9bf3cfed350cc00b"(ptr sret(<{ i32, i1 }>) %return, i32 %self) #0 !dbg !206 {
// CHECK:STDOUT:   call void @"_CConvert.ea416314509b9f57:ImplicitAs.1863e1559591c4e5.Core.65d0ac77bdf469d0"(ptr %return, i32 %self), !dbg !212
// CHECK:STDOUT:   ret void, !dbg !213
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CConvert.aa801aecfd35fc2d:ImplicitAs.eb057aa32837c84e.Core.3d5265f4c4ec9eb6"(ptr sret(<{ i32, i1 }>) %return, i32 %self) #0 !dbg !215 {
// CHECK:STDOUT:   call void @"_CConvert.ef4ef968855d2979:ImplicitAs.ad22d1bbc0605210.Core.9bf3cfed350cc00b"(ptr %return, i32 %self), !dbg !221
// CHECK:STDOUT:   ret void, !dbg !222
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.210689ed411503f3(ptr %t) #0 !dbg !224 {
// CHECK:STDOUT:   call void @"_COp.6201e84caab74866:core.SubobjectDestroy.Core"(ptr %t), !dbg !228
// CHECK:STDOUT:   ret void, !dbg !229
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.32ee0da637ab0071(ptr %t) #0 !dbg !231 {
// CHECK:STDOUT:   call void @"_COp.499199b7c3e7c0b9:core.SubobjectDestroy.Core"(ptr %t), !dbg !235
// CHECK:STDOUT:   ret void, !dbg !236
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.9458de9f4c4a772d(ptr %t) #0 !dbg !238 {
// CHECK:STDOUT:   call void @"_COp.749cb82e745a8200:core.SubobjectDestroy.Core"(ptr %t), !dbg !242
// CHECK:STDOUT:   ret void, !dbg !243
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.53c35e954ca62889(ptr %t) #0 !dbg !245 {
// CHECK:STDOUT:   call void @"_COp.5610b8dc1bc26689:core.SubobjectDestroy.Core"(ptr %t), !dbg !249
// CHECK:STDOUT:   ret void, !dbg !250
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.422f36c0425d22b8(ptr %t) #0 !dbg !252 {
// CHECK:STDOUT:   ret void, !dbg !257
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.b8221a0a075b795b(ptr %t) #0 !dbg !259 {
// CHECK:STDOUT:   call void @"_COp.DefaultOptionalStorage.b30481ddd22ae53e.Core:DestroyImpl.Core.823a8f9f91058c72"(ptr %t), !dbg !262
// CHECK:STDOUT:   call void @"_COp.6b3f634b94e7fb94:core.SubobjectDestroy.Core"(ptr %t), !dbg !263
// CHECK:STDOUT:   ret void, !dbg !264
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.6f6f8ec530c07ac9(ptr %t) #0 !dbg !266 {
// CHECK:STDOUT:   call void @"_COp.DefaultOptionalStorage.b30481ddd22ae53e.Core:DestroyImpl.Core.de74407914bccca6"(ptr %t), !dbg !269
// CHECK:STDOUT:   call void @"_COp.af28a2b9e8fe42a8:core.SubobjectDestroy.Core"(ptr %t), !dbg !270
// CHECK:STDOUT:   ret void, !dbg !271
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CHas.e8f8f92d3d08d149:OptionalStorage.Core.55456748a8a2eb70"(ptr %value) #0 !dbg !273 {
// CHECK:STDOUT:   %1 = icmp eq ptr %value, null, !dbg !279
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !280
// CHECK:STDOUT:   ret i1 %2, !dbg !281
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noreturn
// CHECK:STDOUT: declare void @abort() #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_CGet.e8f8f92d3d08d149:OptionalStorage.Core.55456748a8a2eb70"(ptr %value) #0 !dbg !283 {
// CHECK:STDOUT:   ret ptr %value, !dbg !289
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CConvert.9fdaf39d07a1dc4e:OptionalAs.24b7347a93330e68.Core.787b67b8b3ba12b7"(ptr sret(<{ i32, i1 }>) %return, i32 %self) #0 !dbg !291 {
// CHECK:STDOUT:   call void @_CSome.Optional.Core.787b67b8b3ba12b7(ptr %return, i32 %self), !dbg !297
// CHECK:STDOUT:   ret void, !dbg !298
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CNone.c1cc3e41344c17ec:OptionalStorage.Core.de74407914bccca6"(ptr sret(<{ i32, i1 }>) %return) #0 !dbg !300 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %return, i32 0, i32 1, !dbg !307
// CHECK:STDOUT:   store i8 0, ptr %has_value, align 1, !dbg !307
// CHECK:STDOUT:   ret void, !dbg !308
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CConvert.56158d26cb64337a:OptionalAs.5cc57aaa5e35eede.Core.98b8f93c1b92fd53"(ptr sret(<{ i32, i1 }>) %return, i32 %self) #0 !dbg !309 {
// CHECK:STDOUT:   %temp = alloca i32, align 4, !dbg !314
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !314
// CHECK:STDOUT:   %1 = call i32 @"_CConvert.ef4ef968855d2979:ImplicitAs.ad22d1bbc0605210.Core.1f633674d24603c2"(i32 %self), !dbg !314
// CHECK:STDOUT:   store i32 %1, ptr %temp, align 4, !dbg !314
// CHECK:STDOUT:   %2 = load i32, ptr %temp, align 4, !dbg !314
// CHECK:STDOUT:   call void @_CSome.Optional.Core.45dd3cdcb0ab47d7(ptr %return, i32 %2), !dbg !315
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e7e31ffa4cd36781(ptr %temp), !dbg !314
// CHECK:STDOUT:   ret void, !dbg !316
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.DefaultOptionalStorage.b30481ddd22ae53e.Core:DestroyImpl.Core.823a8f9f91058c72"(ptr %self) #0 !dbg !318 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %self, i32 0, i32 1, !dbg !321
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !321
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !321
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !322
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %self, i32 0, i32 0, !dbg !323
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e7e31ffa4cd36781(ptr %value), !dbg !325
// CHECK:STDOUT:   br label %4, !dbg !326
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %3, %0
// CHECK:STDOUT:   ret void, !dbg !327
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.DefaultOptionalStorage.b30481ddd22ae53e.Core:DestroyImpl.Core.de74407914bccca6"(ptr %self) #0 !dbg !329 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %self, i32 0, i32 1, !dbg !332
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !332
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !332
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !333
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %self, i32 0, i32 0, !dbg !334
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.9a03059f269926ed(ptr %value), !dbg !336
// CHECK:STDOUT:   br label %4, !dbg !337
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %3, %0
// CHECK:STDOUT:   ret void, !dbg !338
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSome.Optional.Core.787b67b8b3ba12b7(ptr sret(<{ i32, i1 }>) %return, i32 %value) #0 !dbg !340 {
// CHECK:STDOUT:   call void @"_CSome.c1cc3e41344c17ec:OptionalStorage.Core.de74407914bccca6"(ptr %return, i32 %value), !dbg !345
// CHECK:STDOUT:   ret void, !dbg !346
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CConvert.ef4ef968855d2979:ImplicitAs.ad22d1bbc0605210.Core.1f633674d24603c2"(i32 %self) #0 !dbg !348 {
// CHECK:STDOUT:   %1 = call i32 @"_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.25ef994321ea0701"(i32 %self), !dbg !353
// CHECK:STDOUT:   ret i32 %1, !dbg !356
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSome.Optional.Core.45dd3cdcb0ab47d7(ptr sret(<{ i32, i1 }>) %return, i32 %value) #0 !dbg !358 {
// CHECK:STDOUT:   call void @"_CSome.c1cc3e41344c17ec:OptionalStorage.Core.823a8f9f91058c72"(ptr %return, i32 %value), !dbg !363
// CHECK:STDOUT:   ret void, !dbg !364
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.e7e31ffa4cd36781(ptr %t) #0 !dbg !366 {
// CHECK:STDOUT:   call void @"_COp.00376942ebc5eb13:core.SubobjectDestroy.Core"(ptr %t), !dbg !370
// CHECK:STDOUT:   ret void, !dbg !371
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.9a03059f269926ed(ptr %t) #0 !dbg !373 {
// CHECK:STDOUT:   ret void, !dbg !378
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CSome.c1cc3e41344c17ec:OptionalStorage.Core.de74407914bccca6"(ptr sret(<{ i32, i1 }>) %return, i32 %self) #0 !dbg !380 {
// CHECK:STDOUT:   %value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %return, i32 0, i32 0, !dbg !389
// CHECK:STDOUT:   store i32 %self, ptr %value, align 4, !dbg !389
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %return, i32 0, i32 1, !dbg !391
// CHECK:STDOUT:   store i8 1, ptr %has_value, align 1, !dbg !391
// CHECK:STDOUT:   ret void, !dbg !392
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.25ef994321ea0701"(i32 %self) #0 !dbg !395 {
// CHECK:STDOUT:   %1 = call i32 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.be1e879c1ad406d8"(i32 %self), !dbg !400
// CHECK:STDOUT:   ret i32 %1, !dbg !402
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CSome.c1cc3e41344c17ec:OptionalStorage.Core.823a8f9f91058c72"(ptr sret(<{ i32, i1 }>) %return, i32 %self) #0 !dbg !404 {
// CHECK:STDOUT:   %value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %return, i32 0, i32 0, !dbg !413
// CHECK:STDOUT:   %1 = call i32 @"_COp.a7c16f707f533a23:Copy.Core.2fad9574e050607e"(i32 %self), !dbg !414
// CHECK:STDOUT:   store i32 %1, ptr %value, align 4, !dbg !413
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %return, i32 0, i32 1, !dbg !415
// CHECK:STDOUT:   store i8 1, ptr %has_value, align 1, !dbg !415
// CHECK:STDOUT:   ret void, !dbg !416
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.be1e879c1ad406d8"(i32 %self) #0 !dbg !418 {
// CHECK:STDOUT:   ret i32 %self, !dbg !424
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_COp.a7c16f707f533a23:Copy.Core.2fad9574e050607e"(i32 %self) #0 !dbg !427 {
// CHECK:STDOUT:   ret i32 %self, !dbg !434
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.8242e48f93ef210e, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.38552a897eb918eb, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CConvert.ea416314509b9f57:ImplicitAs.1863e1559591c4e5.Core.74c31136f84330b1", { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 8, 7, 6, 5, 4, 3, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.210689ed411503f3, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.32ee0da637ab0071, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.9458de9f4c4a772d, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.53c35e954ca62889, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.422f36c0425d22b8, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.b8221a0a075b795b, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.6f6f8ec530c07ac9, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.e7e31ffa4cd36781, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #2 = { noreturn }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "convert.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{null, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!7, !7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !6, !6}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !15 = distinct !DISubprogram(name: "Op", linkageName: "_COp.b3126fe3b97d1b85:core.SubobjectDestroy.Core", scope: null, file: !14, line: 149, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !18)
// CHECK:STDOUT: !16 = !DILocalVariable(arg: 1, scope: !15, type: !7)
// CHECK:STDOUT: !17 = !DILocation(line: 149, column: 19, scope: !15)
// CHECK:STDOUT: !18 = !{!16}
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6f1424a1f3fc4182:core.SubobjectDestroy.Core", scope: null, file: !14, line: 149, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !24)
// CHECK:STDOUT: !20 = !DILocalVariable(arg: 1, scope: !19, type: !7)
// CHECK:STDOUT: !21 = !DILocation(line: 149, column: 19, scope: !19)
// CHECK:STDOUT: !22 = !{null, !6}
// CHECK:STDOUT: !23 = !DISubroutineType(types: !22)
// CHECK:STDOUT: !24 = !{!20}
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "Op", linkageName: "_COp.af28a2b9e8fe42a8:core.SubobjectDestroy.Core", scope: null, file: !14, line: 149, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !28)
// CHECK:STDOUT: !26 = !DILocalVariable(arg: 1, scope: !25, type: !7)
// CHECK:STDOUT: !27 = !DILocation(line: 149, column: 19, scope: !25)
// CHECK:STDOUT: !28 = !{!26}
// CHECK:STDOUT: !29 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.Main", scope: null, file: !4, line: 3, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !45)
// CHECK:STDOUT: !30 = !DILocalVariable(arg: 1, scope: !29, type: !7)
// CHECK:STDOUT: !34 = !DILocation(line: 4, column: 7, scope: !29)
// CHECK:STDOUT: !35 = !DILocation(line: 4, column: 6, scope: !29)
// CHECK:STDOUT: !36 = !DILocation(line: 5, column: 13, scope: !29)
// CHECK:STDOUT: !37 = !DILocation(line: 5, column: 12, scope: !29)
// CHECK:STDOUT: !38 = !DILocation(line: 5, column: 5, scope: !29)
// CHECK:STDOUT: !39 = !{!7, !6}
// CHECK:STDOUT: !40 = !DISubroutineType(types: !39)
// CHECK:STDOUT: !41 = !DILocation(line: 7, column: 10, scope: !29)
// CHECK:STDOUT: !42 = !{!7}
// CHECK:STDOUT: !43 = !DISubroutineType(types: !42)
// CHECK:STDOUT: !44 = !DILocation(line: 7, column: 3, scope: !29)
// CHECK:STDOUT: !45 = !{!30}
// CHECK:STDOUT: !46 = distinct !DISubprogram(name: "AddOrRemoveConst", linkageName: "_CAddOrRemoveConst.Main", scope: null, file: !4, line: 10, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !76)
// CHECK:STDOUT: !47 = !DILocalVariable(arg: 1, scope: !46, type: !6)
// CHECK:STDOUT: !48 = !DILocalVariable(arg: 2, scope: !46, type: !6)
// CHECK:STDOUT: !51 = !DILocation(line: 11, column: 3, scope: !46)
// CHECK:STDOUT: !54 = !DILocation(line: 12, column: 3, scope: !46)
// CHECK:STDOUT: !57 = !DILocation(line: 13, column: 3, scope: !46)
// CHECK:STDOUT: !60 = !DILocation(line: 14, column: 3, scope: !46)
// CHECK:STDOUT: !63 = !DILocation(line: 15, column: 3, scope: !46)
// CHECK:STDOUT: !66 = !DILocation(line: 16, column: 3, scope: !46)
// CHECK:STDOUT: !69 = !DILocation(line: 17, column: 3, scope: !46)
// CHECK:STDOUT: !72 = !DILocation(line: 18, column: 3, scope: !46)
// CHECK:STDOUT: !75 = !DILocation(line: 10, column: 1, scope: !46)
// CHECK:STDOUT: !76 = !{!47, !48}
// CHECK:STDOUT: !77 = distinct !DISubprogram(name: "Op", linkageName: "_COp.00376942ebc5eb13:core.SubobjectDestroy.Core", scope: null, file: !4, line: 13, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !80)
// CHECK:STDOUT: !78 = !DILocalVariable(arg: 1, scope: !77, type: !7)
// CHECK:STDOUT: !79 = !DILocation(line: 13, column: 10, scope: !77)
// CHECK:STDOUT: !80 = !{!78}
// CHECK:STDOUT: !81 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6bcc43acb0485959:core.SubobjectDestroy.Core", scope: null, file: !14, line: 149, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !84)
// CHECK:STDOUT: !82 = !DILocalVariable(arg: 1, scope: !81, type: !7)
// CHECK:STDOUT: !83 = !DILocation(line: 149, column: 19, scope: !81)
// CHECK:STDOUT: !84 = !{!82}
// CHECK:STDOUT: !85 = distinct !DISubprogram(name: "Op", linkageName: "_COp.8a1de9c974566080:core.SubobjectDestroy.Core", scope: null, file: !14, line: 149, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !88)
// CHECK:STDOUT: !86 = !DILocalVariable(arg: 1, scope: !85, type: !7)
// CHECK:STDOUT: !87 = !DILocation(line: 149, column: 19, scope: !85)
// CHECK:STDOUT: !88 = !{!86}
// CHECK:STDOUT: !89 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6b3f634b94e7fb94:core.SubobjectDestroy.Core", scope: null, file: !14, line: 149, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !92)
// CHECK:STDOUT: !90 = !DILocalVariable(arg: 1, scope: !89, type: !7)
// CHECK:STDOUT: !91 = !DILocation(line: 149, column: 19, scope: !89)
// CHECK:STDOUT: !92 = !{!90}
// CHECK:STDOUT: !93 = distinct !DISubprogram(name: "Op", linkageName: "_COp.499199b7c3e7c0b9:core.SubobjectDestroy.Core", scope: null, file: !4, line: 18, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !96)
// CHECK:STDOUT: !94 = !DILocalVariable(arg: 1, scope: !93, type: !7)
// CHECK:STDOUT: !95 = !DILocation(line: 18, column: 3, scope: !93)
// CHECK:STDOUT: !96 = !{!94}
// CHECK:STDOUT: !97 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6201e84caab74866:core.SubobjectDestroy.Core", scope: null, file: !4, line: 18, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !100)
// CHECK:STDOUT: !98 = !DILocalVariable(arg: 1, scope: !97, type: !7)
// CHECK:STDOUT: !99 = !DILocation(line: 18, column: 3, scope: !97)
// CHECK:STDOUT: !100 = !{!98}
// CHECK:STDOUT: !101 = distinct !DISubprogram(name: "Op", linkageName: "_COp.5610b8dc1bc26689:core.SubobjectDestroy.Core", scope: null, file: !4, line: 16, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !104)
// CHECK:STDOUT: !102 = !DILocalVariable(arg: 1, scope: !101, type: !7)
// CHECK:STDOUT: !103 = !DILocation(line: 16, column: 3, scope: !101)
// CHECK:STDOUT: !104 = !{!102}
// CHECK:STDOUT: !105 = distinct !DISubprogram(name: "Op", linkageName: "_COp.749cb82e745a8200:core.SubobjectDestroy.Core", scope: null, file: !4, line: 16, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !108)
// CHECK:STDOUT: !106 = !DILocalVariable(arg: 1, scope: !105, type: !7)
// CHECK:STDOUT: !107 = !DILocation(line: 16, column: 3, scope: !105)
// CHECK:STDOUT: !108 = !{!106}
// CHECK:STDOUT: !109 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !110 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.8242e48f93ef210e", scope: null, file: !109, line: 36, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !116)
// CHECK:STDOUT: !111 = !DILocalVariable(arg: 1, scope: !110, type: !7)
// CHECK:STDOUT: !115 = !DILocation(line: 36, column: 1, scope: !110)
// CHECK:STDOUT: !116 = !{!111}
// CHECK:STDOUT: !117 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.38552a897eb918eb", scope: null, file: !109, line: 36, type: !23, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !123)
// CHECK:STDOUT: !118 = !DILocalVariable(arg: 1, scope: !117, type: !6)
// CHECK:STDOUT: !122 = !DILocation(line: 36, column: 1, scope: !117)
// CHECK:STDOUT: !123 = !{!118}
// CHECK:STDOUT: !127 = distinct !DISubprogram(name: "HasValue", linkageName: "_CHasValue.Optional.Core.2313f7f09b1ddaea", scope: null, file: !14, line: 37, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !135)
// CHECK:STDOUT: !128 = !DILocalVariable(arg: 1, scope: !127, type: !7)
// CHECK:STDOUT: !133 = !DILocation(line: 38, column: 12, scope: !127)
// CHECK:STDOUT: !134 = !DILocation(line: 38, column: 5, scope: !127)
// CHECK:STDOUT: !135 = !{!128}
// CHECK:STDOUT: !136 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Optional.Core.2313f7f09b1ddaea", scope: null, file: !14, line: 40, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !149)
// CHECK:STDOUT: !137 = !DILocalVariable(arg: 1, scope: !136, type: !7)
// CHECK:STDOUT: !141 = !DILocation(line: 374, column: 11, scope: !136)
// CHECK:STDOUT: !142 = !DILocation(line: 374, column: 7, scope: !136)
// CHECK:STDOUT: !143 = !DILocation(line: 374, column: 6, scope: !136)
// CHECK:STDOUT: !144 = !DILocation(line: 375, column: 5, scope: !136)
// CHECK:STDOUT: !145 = !DILocation(line: 374, column: 3, scope: !136)
// CHECK:STDOUT: !147 = !DILocation(line: 377, column: 10, scope: !136)
// CHECK:STDOUT: !148 = !DILocation(line: 377, column: 3, scope: !136)
// CHECK:STDOUT: !149 = !{!137}
// CHECK:STDOUT: !150 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.ea416314509b9f57:ImplicitAs.1863e1559591c4e5.Core.74c31136f84330b1", scope: null, file: !14, line: 130, type: !40, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !157)
// CHECK:STDOUT: !151 = !DILocalVariable(arg: 1, scope: !150, type: !6)
// CHECK:STDOUT: !155 = !DILocation(line: 131, column: 12, scope: !150)
// CHECK:STDOUT: !156 = !DILocation(line: 131, column: 5, scope: !150)
// CHECK:STDOUT: !157 = !{!151}
// CHECK:STDOUT: !158 = distinct !DISubprogram(name: "None", linkageName: "_CNone.Optional.Core.787b67b8b3ba12b7", scope: null, file: !14, line: 31, type: !43, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !161 = !DILocation(line: 32, column: 12, scope: !158)
// CHECK:STDOUT: !162 = !DILocation(line: 32, column: 5, scope: !158)
// CHECK:STDOUT: !163 = !DIFile(filename: "{{.*}}/prelude/operators/as.carbon", directory: "")
// CHECK:STDOUT: !164 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.ef4ef968855d2979:ImplicitAs.ad22d1bbc0605210.Core.bd87f884f714419a", scope: null, file: !163, line: 43, type: !40, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !171)
// CHECK:STDOUT: !165 = !DILocalVariable(arg: 1, scope: !164, type: !6)
// CHECK:STDOUT: !169 = !DILocation(line: 43, column: 40, scope: !164)
// CHECK:STDOUT: !170 = !DILocation(line: 43, column: 33, scope: !164)
// CHECK:STDOUT: !171 = !{!165}
// CHECK:STDOUT: !172 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.ea416314509b9f57:ImplicitAs.1863e1559591c4e5.Core.65d0ac77bdf469d0", scope: null, file: !14, line: 130, type: !40, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !179)
// CHECK:STDOUT: !173 = !DILocalVariable(arg: 1, scope: !172, type: !6)
// CHECK:STDOUT: !177 = !DILocation(line: 131, column: 12, scope: !172)
// CHECK:STDOUT: !178 = !DILocation(line: 131, column: 5, scope: !172)
// CHECK:STDOUT: !179 = !{!173}
// CHECK:STDOUT: !180 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.ef4ef968855d2979:ImplicitAs.ad22d1bbc0605210.Core.9bf3cfed350cc00b", scope: null, file: !163, line: 43, type: !40, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !187)
// CHECK:STDOUT: !181 = !DILocalVariable(arg: 1, scope: !180, type: !6)
// CHECK:STDOUT: !185 = !DILocation(line: 43, column: 40, scope: !180)
// CHECK:STDOUT: !186 = !DILocation(line: 43, column: 33, scope: !180)
// CHECK:STDOUT: !187 = !{!181}
// CHECK:STDOUT: !188 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.aa801aecfd35fc2d:ImplicitAs.eb057aa32837c84e.Core.bd87f884f714419a", scope: null, file: !163, line: 47, type: !40, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !196)
// CHECK:STDOUT: !189 = !DILocalVariable(arg: 1, scope: !188, type: !6)
// CHECK:STDOUT: !194 = !DILocation(line: 47, column: 34, scope: !188)
// CHECK:STDOUT: !195 = !DILocation(line: 47, column: 27, scope: !188)
// CHECK:STDOUT: !196 = !{!189}
// CHECK:STDOUT: !197 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.aa801aecfd35fc2d:ImplicitAs.eb057aa32837c84e.Core.c0697012bd57e06d", scope: null, file: !163, line: 47, type: !40, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !205)
// CHECK:STDOUT: !198 = !DILocalVariable(arg: 1, scope: !197, type: !6)
// CHECK:STDOUT: !203 = !DILocation(line: 47, column: 34, scope: !197)
// CHECK:STDOUT: !204 = !DILocation(line: 47, column: 27, scope: !197)
// CHECK:STDOUT: !205 = !{!198}
// CHECK:STDOUT: !206 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.aa801aecfd35fc2d:ImplicitAs.eb057aa32837c84e.Core.9bf3cfed350cc00b", scope: null, file: !163, line: 47, type: !40, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !214)
// CHECK:STDOUT: !207 = !DILocalVariable(arg: 1, scope: !206, type: !6)
// CHECK:STDOUT: !212 = !DILocation(line: 47, column: 34, scope: !206)
// CHECK:STDOUT: !213 = !DILocation(line: 47, column: 27, scope: !206)
// CHECK:STDOUT: !214 = !{!207}
// CHECK:STDOUT: !215 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.aa801aecfd35fc2d:ImplicitAs.eb057aa32837c84e.Core.3d5265f4c4ec9eb6", scope: null, file: !163, line: 47, type: !40, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !223)
// CHECK:STDOUT: !216 = !DILocalVariable(arg: 1, scope: !215, type: !6)
// CHECK:STDOUT: !221 = !DILocation(line: 47, column: 34, scope: !215)
// CHECK:STDOUT: !222 = !DILocation(line: 47, column: 27, scope: !215)
// CHECK:STDOUT: !223 = !{!216}
// CHECK:STDOUT: !224 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.210689ed411503f3", scope: null, file: !109, line: 36, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !230)
// CHECK:STDOUT: !225 = !DILocalVariable(arg: 1, scope: !224, type: !7)
// CHECK:STDOUT: !228 = !DILocation(line: 38, column: 5, scope: !224)
// CHECK:STDOUT: !229 = !DILocation(line: 36, column: 1, scope: !224)
// CHECK:STDOUT: !230 = !{!225}
// CHECK:STDOUT: !231 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.32ee0da637ab0071", scope: null, file: !109, line: 36, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !237)
// CHECK:STDOUT: !232 = !DILocalVariable(arg: 1, scope: !231, type: !7)
// CHECK:STDOUT: !235 = !DILocation(line: 38, column: 5, scope: !231)
// CHECK:STDOUT: !236 = !DILocation(line: 36, column: 1, scope: !231)
// CHECK:STDOUT: !237 = !{!232}
// CHECK:STDOUT: !238 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.9458de9f4c4a772d", scope: null, file: !109, line: 36, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !244)
// CHECK:STDOUT: !239 = !DILocalVariable(arg: 1, scope: !238, type: !7)
// CHECK:STDOUT: !242 = !DILocation(line: 38, column: 5, scope: !238)
// CHECK:STDOUT: !243 = !DILocation(line: 36, column: 1, scope: !238)
// CHECK:STDOUT: !244 = !{!239}
// CHECK:STDOUT: !245 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.53c35e954ca62889", scope: null, file: !109, line: 36, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !251)
// CHECK:STDOUT: !246 = !DILocalVariable(arg: 1, scope: !245, type: !7)
// CHECK:STDOUT: !249 = !DILocation(line: 38, column: 5, scope: !245)
// CHECK:STDOUT: !250 = !DILocation(line: 36, column: 1, scope: !245)
// CHECK:STDOUT: !251 = !{!246}
// CHECK:STDOUT: !252 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.422f36c0425d22b8", scope: null, file: !109, line: 36, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !258)
// CHECK:STDOUT: !253 = !DILocalVariable(arg: 1, scope: !252, type: !7)
// CHECK:STDOUT: !257 = !DILocation(line: 36, column: 1, scope: !252)
// CHECK:STDOUT: !258 = !{!253}
// CHECK:STDOUT: !259 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.b8221a0a075b795b", scope: null, file: !109, line: 36, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !265)
// CHECK:STDOUT: !260 = !DILocalVariable(arg: 1, scope: !259, type: !7)
// CHECK:STDOUT: !262 = !DILocation(line: 37, column: 5, scope: !259)
// CHECK:STDOUT: !263 = !DILocation(line: 38, column: 5, scope: !259)
// CHECK:STDOUT: !264 = !DILocation(line: 36, column: 1, scope: !259)
// CHECK:STDOUT: !265 = !{!260}
// CHECK:STDOUT: !266 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.6f6f8ec530c07ac9", scope: null, file: !109, line: 36, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !272)
// CHECK:STDOUT: !267 = !DILocalVariable(arg: 1, scope: !266, type: !7)
// CHECK:STDOUT: !269 = !DILocation(line: 37, column: 5, scope: !266)
// CHECK:STDOUT: !270 = !DILocation(line: 38, column: 5, scope: !266)
// CHECK:STDOUT: !271 = !DILocation(line: 36, column: 1, scope: !266)
// CHECK:STDOUT: !272 = !{!267}
// CHECK:STDOUT: !273 = distinct !DISubprogram(name: "Has", linkageName: "_CHas.e8f8f92d3d08d149:OptionalStorage.Core.55456748a8a2eb70", scope: null, file: !14, line: 197, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !282)
// CHECK:STDOUT: !274 = !DILocalVariable(arg: 1, scope: !273, type: !7)
// CHECK:STDOUT: !279 = !DILocation(line: 198, column: 16, scope: !273)
// CHECK:STDOUT: !280 = !DILocation(line: 198, column: 12, scope: !273)
// CHECK:STDOUT: !281 = !DILocation(line: 198, column: 5, scope: !273)
// CHECK:STDOUT: !282 = !{!274}
// CHECK:STDOUT: !283 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.e8f8f92d3d08d149:OptionalStorage.Core.55456748a8a2eb70", scope: null, file: !14, line: 200, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !290)
// CHECK:STDOUT: !284 = !DILocalVariable(arg: 1, scope: !283, type: !7)
// CHECK:STDOUT: !289 = !DILocation(line: 201, column: 5, scope: !283)
// CHECK:STDOUT: !290 = !{!284}
// CHECK:STDOUT: !291 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.9fdaf39d07a1dc4e:OptionalAs.24b7347a93330e68.Core.787b67b8b3ba12b7", scope: null, file: !14, line: 105, type: !40, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !299)
// CHECK:STDOUT: !292 = !DILocalVariable(arg: 1, scope: !291, type: !6)
// CHECK:STDOUT: !297 = !DILocation(line: 106, column: 12, scope: !291)
// CHECK:STDOUT: !298 = !DILocation(line: 106, column: 5, scope: !291)
// CHECK:STDOUT: !299 = !{!292}
// CHECK:STDOUT: !300 = distinct !DISubprogram(name: "None", linkageName: "_CNone.c1cc3e41344c17ec:OptionalStorage.Core.de74407914bccca6", scope: null, file: !14, line: 150, type: !43, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !307 = !DILocation(line: 153, column: 5, scope: !300)
// CHECK:STDOUT: !308 = !DILocation(line: 154, column: 5, scope: !300)
// CHECK:STDOUT: !309 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.56158d26cb64337a:OptionalAs.5cc57aaa5e35eede.Core.98b8f93c1b92fd53", scope: null, file: !14, line: 112, type: !40, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !317)
// CHECK:STDOUT: !310 = !DILocalVariable(arg: 1, scope: !309, type: !6)
// CHECK:STDOUT: !314 = !DILocation(line: 113, column: 29, scope: !309)
// CHECK:STDOUT: !315 = !DILocation(line: 113, column: 12, scope: !309)
// CHECK:STDOUT: !316 = !DILocation(line: 113, column: 5, scope: !309)
// CHECK:STDOUT: !317 = !{!310}
// CHECK:STDOUT: !318 = distinct !DISubprogram(name: "Op", linkageName: "_COp.DefaultOptionalStorage.b30481ddd22ae53e.Core:DestroyImpl.Core.823a8f9f91058c72", scope: null, file: !14, line: 355, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !328)
// CHECK:STDOUT: !319 = !DILocalVariable(arg: 1, scope: !318, type: !7)
// CHECK:STDOUT: !321 = !DILocation(line: 356, column: 9, scope: !318)
// CHECK:STDOUT: !322 = !DILocation(line: 356, column: 8, scope: !318)
// CHECK:STDOUT: !323 = !DILocation(line: 357, column: 25, scope: !318)
// CHECK:STDOUT: !325 = !DILocation(line: 357, column: 7, scope: !318)
// CHECK:STDOUT: !326 = !DILocation(line: 356, column: 5, scope: !318)
// CHECK:STDOUT: !327 = !DILocation(line: 355, column: 3, scope: !318)
// CHECK:STDOUT: !328 = !{!319}
// CHECK:STDOUT: !329 = distinct !DISubprogram(name: "Op", linkageName: "_COp.DefaultOptionalStorage.b30481ddd22ae53e.Core:DestroyImpl.Core.de74407914bccca6", scope: null, file: !14, line: 355, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !339)
// CHECK:STDOUT: !330 = !DILocalVariable(arg: 1, scope: !329, type: !7)
// CHECK:STDOUT: !332 = !DILocation(line: 356, column: 9, scope: !329)
// CHECK:STDOUT: !333 = !DILocation(line: 356, column: 8, scope: !329)
// CHECK:STDOUT: !334 = !DILocation(line: 357, column: 25, scope: !329)
// CHECK:STDOUT: !336 = !DILocation(line: 357, column: 7, scope: !329)
// CHECK:STDOUT: !337 = !DILocation(line: 356, column: 5, scope: !329)
// CHECK:STDOUT: !338 = !DILocation(line: 355, column: 3, scope: !329)
// CHECK:STDOUT: !339 = !{!330}
// CHECK:STDOUT: !340 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.Optional.Core.787b67b8b3ba12b7", scope: null, file: !14, line: 34, type: !40, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !347)
// CHECK:STDOUT: !341 = !DILocalVariable(arg: 1, scope: !340, type: !6)
// CHECK:STDOUT: !345 = !DILocation(line: 35, column: 12, scope: !340)
// CHECK:STDOUT: !346 = !DILocation(line: 35, column: 5, scope: !340)
// CHECK:STDOUT: !347 = !{!341}
// CHECK:STDOUT: !348 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.ef4ef968855d2979:ImplicitAs.ad22d1bbc0605210.Core.1f633674d24603c2", scope: null, file: !163, line: 43, type: !40, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !357)
// CHECK:STDOUT: !349 = !DILocalVariable(arg: 1, scope: !348, type: !6)
// CHECK:STDOUT: !353 = !DILocation(line: 43, column: 40, scope: !348)
// CHECK:STDOUT: !354 = !{!6, !6}
// CHECK:STDOUT: !355 = !DISubroutineType(types: !354)
// CHECK:STDOUT: !356 = !DILocation(line: 43, column: 33, scope: !348)
// CHECK:STDOUT: !357 = !{!349}
// CHECK:STDOUT: !358 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.Optional.Core.45dd3cdcb0ab47d7", scope: null, file: !14, line: 34, type: !40, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !365)
// CHECK:STDOUT: !359 = !DILocalVariable(arg: 1, scope: !358, type: !6)
// CHECK:STDOUT: !363 = !DILocation(line: 35, column: 12, scope: !358)
// CHECK:STDOUT: !364 = !DILocation(line: 35, column: 5, scope: !358)
// CHECK:STDOUT: !365 = !{!359}
// CHECK:STDOUT: !366 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.e7e31ffa4cd36781", scope: null, file: !109, line: 36, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !372)
// CHECK:STDOUT: !367 = !DILocalVariable(arg: 1, scope: !366, type: !7)
// CHECK:STDOUT: !370 = !DILocation(line: 38, column: 5, scope: !366)
// CHECK:STDOUT: !371 = !DILocation(line: 36, column: 1, scope: !366)
// CHECK:STDOUT: !372 = !{!367}
// CHECK:STDOUT: !373 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.9a03059f269926ed", scope: null, file: !109, line: 36, type: !23, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !379)
// CHECK:STDOUT: !374 = !DILocalVariable(arg: 1, scope: !373, type: !6)
// CHECK:STDOUT: !378 = !DILocation(line: 36, column: 1, scope: !373)
// CHECK:STDOUT: !379 = !{!374}
// CHECK:STDOUT: !380 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.c1cc3e41344c17ec:OptionalStorage.Core.de74407914bccca6", scope: null, file: !14, line: 156, type: !40, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !393)
// CHECK:STDOUT: !381 = !DILocalVariable(arg: 1, scope: !380, type: !6)
// CHECK:STDOUT: !389 = !DILocation(line: 162, column: 5, scope: !380)
// CHECK:STDOUT: !391 = !DILocation(line: 163, column: 5, scope: !380)
// CHECK:STDOUT: !392 = !DILocation(line: 164, column: 5, scope: !380)
// CHECK:STDOUT: !393 = !{!381}
// CHECK:STDOUT: !394 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !395 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.df8c28cb3df17b7d:ImplicitAs.c95da57eee1d2d0f.Core.25ef994321ea0701", scope: null, file: !394, line: 64, type: !355, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !403)
// CHECK:STDOUT: !396 = !DILocalVariable(arg: 1, scope: !395, type: !6)
// CHECK:STDOUT: !400 = !DILocation(line: 66, column: 17, scope: !395)
// CHECK:STDOUT: !402 = !DILocation(line: 66, column: 5, scope: !395)
// CHECK:STDOUT: !403 = !{!396}
// CHECK:STDOUT: !404 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.c1cc3e41344c17ec:OptionalStorage.Core.823a8f9f91058c72", scope: null, file: !14, line: 156, type: !40, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !417)
// CHECK:STDOUT: !405 = !DILocalVariable(arg: 1, scope: !404, type: !6)
// CHECK:STDOUT: !413 = !DILocation(line: 162, column: 5, scope: !404)
// CHECK:STDOUT: !414 = !DILocation(line: 162, column: 28, scope: !404)
// CHECK:STDOUT: !415 = !DILocation(line: 163, column: 5, scope: !404)
// CHECK:STDOUT: !416 = !DILocation(line: 164, column: 5, scope: !404)
// CHECK:STDOUT: !417 = !{!405}
// CHECK:STDOUT: !418 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.9452f4c51951679b.Core:AnyInt.Core.be1e879c1ad406d8", scope: null, file: !394, line: 59, type: !355, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !425)
// CHECK:STDOUT: !419 = !DILocalVariable(arg: 1, scope: !418, type: !6)
// CHECK:STDOUT: !424 = !DILocation(line: 59, column: 28, scope: !418)
// CHECK:STDOUT: !425 = !{!419}
// CHECK:STDOUT: !426 = !DIFile(filename: "{{.*}}/prelude/copy.carbon", directory: "")
// CHECK:STDOUT: !427 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a7c16f707f533a23:Copy.Core.2fad9574e050607e", scope: null, file: !426, line: 23, type: !40, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !435)
// CHECK:STDOUT: !428 = !DILocalVariable(arg: 1, scope: !427, type: !6)
// CHECK:STDOUT: !434 = !DILocation(line: 23, column: 25, scope: !427)
// CHECK:STDOUT: !435 = !{!428}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'copy.carbon'
// CHECK:STDOUT: source_filename = "copy.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.Copyable.Main:Copy.Core"(ptr sret({}), ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6bd1f79fc6954f88:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !438 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !440
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.ec958a13a96a61e3:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !442 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.has_value = getelementptr inbounds nuw { {}, i1 }, ptr %self, i32 0, i32 1, !dbg !444
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8242e48f93ef210e(ptr %.1.has_value), !dbg !444
// CHECK:STDOUT:   %.4.value = getelementptr inbounds nuw { {}, i1 }, ptr %self, i32 0, i32 0, !dbg !444
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.70b6dc2884ea2ed1(ptr %.4.value), !dbg !444
// CHECK:STDOUT:   ret void, !dbg !444
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.cdaa101bf18faf2d:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !446 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.has_value = getelementptr inbounds nuw { {}, i1 }, ptr %self, i32 0, i32 1, !dbg !448
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8242e48f93ef210e(ptr %.1.has_value), !dbg !448
// CHECK:STDOUT:   %.4.value = getelementptr inbounds nuw { {}, i1 }, ptr %self, i32 0, i32 0, !dbg !448
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.70b6dc2884ea2ed1(ptr %.4.value), !dbg !448
// CHECK:STDOUT:   ret void, !dbg !448
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CF.Main(ptr sret({ {}, i1 }) %return, ptr %c) #0 !dbg !450 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.Optional.24b7347a93330e68.Core:Copy.Core.60b535298816170e"(ptr %return, ptr %c), !dbg !455
// CHECK:STDOUT:   ret void, !dbg !456
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.8242e48f93ef210e(ptr %t) #0 !dbg !458 {
// CHECK:STDOUT:   ret void, !dbg !463
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.70b6dc2884ea2ed1(ptr %t) #0 !dbg !465 {
// CHECK:STDOUT:   ret void, !dbg !470
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.Optional.24b7347a93330e68.Core:Copy.Core.60b535298816170e"(ptr sret({ {}, i1 }) %return, ptr %self) #0 !dbg !472 {
// CHECK:STDOUT:   call void @"_CCopy.c1cc3e41344c17ec:OptionalStorage.Core.0cee3c1ed1876f28"(ptr %return, ptr %self), !dbg !478
// CHECK:STDOUT:   ret void, !dbg !479
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CCopy.c1cc3e41344c17ec:OptionalStorage.Core.0cee3c1ed1876f28"(ptr sret({ {}, i1 }) %return, ptr %value) #0 !dbg !481 {
// CHECK:STDOUT:   %1 = call i1 @"_CHas.c1cc3e41344c17ec:OptionalStorage.Core.0cee3c1ed1876f28"(ptr %value), !dbg !487
// CHECK:STDOUT:   br i1 %1, label %2, label %3, !dbg !488
// CHECK:STDOUT:
// CHECK:STDOUT: 2:                                                ; preds = %0
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw { {}, i1 }, ptr %value, i32 0, i32 0, !dbg !489
// CHECK:STDOUT:   call void @"_CSome.c1cc3e41344c17ec:OptionalStorage.Core.0cee3c1ed1876f28"(ptr %return, ptr %value1), !dbg !490
// CHECK:STDOUT:   ret void, !dbg !491
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   call void @"_CNone.c1cc3e41344c17ec:OptionalStorage.Core.0cee3c1ed1876f28"(ptr %return), !dbg !492
// CHECK:STDOUT:   ret void, !dbg !493
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CHas.c1cc3e41344c17ec:OptionalStorage.Core.0cee3c1ed1876f28"(ptr %value) #0 !dbg !495 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw { {}, i1 }, ptr %value, i32 0, i32 1, !dbg !500
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !500
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !500
// CHECK:STDOUT:   ret i1 %2, !dbg !501
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CSome.c1cc3e41344c17ec:OptionalStorage.Core.0cee3c1ed1876f28"(ptr sret({ {}, i1 }) %return, ptr %self) #0 !dbg !503 {
// CHECK:STDOUT:   %value = getelementptr inbounds nuw { {}, i1 }, ptr %return, i32 0, i32 0, !dbg !512
// CHECK:STDOUT:   call void @"_COp.Copyable.Main:Copy.Core"(ptr %value, ptr %self), !dbg !513
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw { {}, i1 }, ptr %return, i32 0, i32 1, !dbg !514
// CHECK:STDOUT:   store i8 1, ptr %has_value, align 1, !dbg !514
// CHECK:STDOUT:   ret void, !dbg !515
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CNone.c1cc3e41344c17ec:OptionalStorage.Core.0cee3c1ed1876f28"(ptr sret({ {}, i1 }) %return) #0 !dbg !517 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw { {}, i1 }, ptr %return, i32 0, i32 1, !dbg !524
// CHECK:STDOUT:   store i8 0, ptr %has_value, align 1, !dbg !524
// CHECK:STDOUT:   ret void, !dbg !525
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.8242e48f93ef210e, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.70b6dc2884ea2ed1, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!437}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{null, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!7, !7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !14 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !42 = !{!7}
// CHECK:STDOUT: !43 = !DISubroutineType(types: !42)
// CHECK:STDOUT: !109 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !436 = !DIFile(filename: "copy.carbon", directory: "")
// CHECK:STDOUT: !437 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !436, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !438 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6bd1f79fc6954f88:core.SubobjectDestroy.Core", scope: null, file: !14, line: 149, type: !9, spFlags: DISPFlagDefinition, unit: !437, retainedNodes: !441)
// CHECK:STDOUT: !439 = !DILocalVariable(arg: 1, scope: !438, type: !7)
// CHECK:STDOUT: !440 = !DILocation(line: 149, column: 19, scope: !438)
// CHECK:STDOUT: !441 = !{!439}
// CHECK:STDOUT: !442 = distinct !DISubprogram(name: "Op", linkageName: "_COp.ec958a13a96a61e3:core.SubobjectDestroy.Core", scope: null, file: !14, line: 149, type: !9, spFlags: DISPFlagDefinition, unit: !437, retainedNodes: !445)
// CHECK:STDOUT: !443 = !DILocalVariable(arg: 1, scope: !442, type: !7)
// CHECK:STDOUT: !444 = !DILocation(line: 149, column: 19, scope: !442)
// CHECK:STDOUT: !445 = !{!443}
// CHECK:STDOUT: !446 = distinct !DISubprogram(name: "Op", linkageName: "_COp.cdaa101bf18faf2d:core.SubobjectDestroy.Core", scope: null, file: !14, line: 149, type: !9, spFlags: DISPFlagDefinition, unit: !437, retainedNodes: !449)
// CHECK:STDOUT: !447 = !DILocalVariable(arg: 1, scope: !446, type: !7)
// CHECK:STDOUT: !448 = !DILocation(line: 149, column: 19, scope: !446)
// CHECK:STDOUT: !449 = !{!447}
// CHECK:STDOUT: !450 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !436, line: 9, type: !11, spFlags: DISPFlagDefinition, unit: !437, retainedNodes: !457)
// CHECK:STDOUT: !451 = !DILocalVariable(arg: 1, scope: !450, type: !7)
// CHECK:STDOUT: !455 = !DILocation(line: 11, column: 10, scope: !450)
// CHECK:STDOUT: !456 = !DILocation(line: 11, column: 3, scope: !450)
// CHECK:STDOUT: !457 = !{!451}
// CHECK:STDOUT: !458 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.8242e48f93ef210e", scope: null, file: !109, line: 36, type: !9, spFlags: DISPFlagDefinition, unit: !437, retainedNodes: !464)
// CHECK:STDOUT: !459 = !DILocalVariable(arg: 1, scope: !458, type: !7)
// CHECK:STDOUT: !463 = !DILocation(line: 36, column: 1, scope: !458)
// CHECK:STDOUT: !464 = !{!459}
// CHECK:STDOUT: !465 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.70b6dc2884ea2ed1", scope: null, file: !109, line: 36, type: !9, spFlags: DISPFlagDefinition, unit: !437, retainedNodes: !471)
// CHECK:STDOUT: !466 = !DILocalVariable(arg: 1, scope: !465, type: !7)
// CHECK:STDOUT: !470 = !DILocation(line: 36, column: 1, scope: !465)
// CHECK:STDOUT: !471 = !{!466}
// CHECK:STDOUT: !472 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Optional.24b7347a93330e68.Core:Copy.Core.60b535298816170e", scope: null, file: !14, line: 51, type: !11, spFlags: DISPFlagDefinition, unit: !437, retainedNodes: !480)
// CHECK:STDOUT: !473 = !DILocalVariable(arg: 1, scope: !472, type: !7)
// CHECK:STDOUT: !478 = !DILocation(line: 52, column: 12, scope: !472)
// CHECK:STDOUT: !479 = !DILocation(line: 52, column: 5, scope: !472)
// CHECK:STDOUT: !480 = !{!473}
// CHECK:STDOUT: !481 = distinct !DISubprogram(name: "Copy", linkageName: "_CCopy.c1cc3e41344c17ec:OptionalStorage.Core.0cee3c1ed1876f28", scope: null, file: !14, line: 172, type: !11, spFlags: DISPFlagDefinition, unit: !437, retainedNodes: !494)
// CHECK:STDOUT: !482 = !DILocalVariable(arg: 1, scope: !481, type: !7)
// CHECK:STDOUT: !487 = !DILocation(line: 173, column: 9, scope: !481)
// CHECK:STDOUT: !488 = !DILocation(line: 173, column: 8, scope: !481)
// CHECK:STDOUT: !489 = !DILocation(line: 174, column: 15, scope: !481)
// CHECK:STDOUT: !490 = !DILocation(line: 174, column: 14, scope: !481)
// CHECK:STDOUT: !491 = !DILocation(line: 174, column: 7, scope: !481)
// CHECK:STDOUT: !492 = !DILocation(line: 176, column: 14, scope: !481)
// CHECK:STDOUT: !493 = !DILocation(line: 176, column: 7, scope: !481)
// CHECK:STDOUT: !494 = !{!482}
// CHECK:STDOUT: !495 = distinct !DISubprogram(name: "Has", linkageName: "_CHas.c1cc3e41344c17ec:OptionalStorage.Core.0cee3c1ed1876f28", scope: null, file: !14, line: 166, type: !11, spFlags: DISPFlagDefinition, unit: !437, retainedNodes: !502)
// CHECK:STDOUT: !496 = !DILocalVariable(arg: 1, scope: !495, type: !7)
// CHECK:STDOUT: !500 = !DILocation(line: 167, column: 12, scope: !495)
// CHECK:STDOUT: !501 = !DILocation(line: 167, column: 5, scope: !495)
// CHECK:STDOUT: !502 = !{!496}
// CHECK:STDOUT: !503 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.c1cc3e41344c17ec:OptionalStorage.Core.0cee3c1ed1876f28", scope: null, file: !14, line: 156, type: !11, spFlags: DISPFlagDefinition, unit: !437, retainedNodes: !516)
// CHECK:STDOUT: !504 = !DILocalVariable(arg: 1, scope: !503, type: !7)
// CHECK:STDOUT: !512 = !DILocation(line: 162, column: 5, scope: !503)
// CHECK:STDOUT: !513 = !DILocation(line: 162, column: 28, scope: !503)
// CHECK:STDOUT: !514 = !DILocation(line: 163, column: 5, scope: !503)
// CHECK:STDOUT: !515 = !DILocation(line: 164, column: 5, scope: !503)
// CHECK:STDOUT: !516 = !{!504}
// CHECK:STDOUT: !517 = distinct !DISubprogram(name: "None", linkageName: "_CNone.c1cc3e41344c17ec:OptionalStorage.Core.0cee3c1ed1876f28", scope: null, file: !14, line: 150, type: !43, spFlags: DISPFlagDefinition, unit: !437)
// CHECK:STDOUT: !524 = !DILocation(line: 153, column: 5, scope: !517)
// CHECK:STDOUT: !525 = !DILocation(line: 154, column: 5, scope: !517)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'copy_pointer.carbon'
// CHECK:STDOUT: source_filename = "copy_pointer.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CF.Main(ptr %c) #0 !dbg !528 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Optional.as.Copy.impl.Op.call = call ptr @"_COp.Optional.24b7347a93330e68.Core:Copy.Core.c0462262ee80e8d8"(ptr %c), !dbg !533
// CHECK:STDOUT:   ret ptr %Optional.as.Copy.impl.Op.call, !dbg !534
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_COp.Optional.24b7347a93330e68.Core:Copy.Core.c0462262ee80e8d8"(ptr %self) #0 !dbg !536 {
// CHECK:STDOUT:   ret ptr %self, !dbg !543
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!527}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!7, !7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !14 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !526 = !DIFile(filename: "copy_pointer.carbon", directory: "")
// CHECK:STDOUT: !527 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !526, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !528 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !526, line: 5, type: !11, spFlags: DISPFlagDefinition, unit: !527, retainedNodes: !535)
// CHECK:STDOUT: !529 = !DILocalVariable(arg: 1, scope: !528, type: !7)
// CHECK:STDOUT: !533 = !DILocation(line: 6, column: 10, scope: !528)
// CHECK:STDOUT: !534 = !DILocation(line: 6, column: 3, scope: !528)
// CHECK:STDOUT: !535 = !{!529}
// CHECK:STDOUT: !536 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Optional.24b7347a93330e68.Core:Copy.Core.c0462262ee80e8d8", scope: null, file: !14, line: 51, type: !11, spFlags: DISPFlagDefinition, unit: !527, retainedNodes: !544)
// CHECK:STDOUT: !537 = !DILocalVariable(arg: 1, scope: !536, type: !7)
// CHECK:STDOUT: !543 = !DILocation(line: 52, column: 5, scope: !536)
// CHECK:STDOUT: !544 = !{!537}
// CHECK:STDOUT:
