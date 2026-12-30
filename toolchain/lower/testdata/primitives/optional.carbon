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
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT: @const.anon = internal constant { ptr, i64 } { ptr @0, i64 57 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CConvert.Main(ptr sret({ i32, i1 }) %return, ptr %o) #0 !dbg !14 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Optional.HasValue.call = call i1 @_CHasValue.Optional.Core.c76827adb901ec56(ptr %o), !dbg !19
// CHECK:STDOUT:   br i1 %Optional.HasValue.call, label %if.then, label %if.else, !dbg !20
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   %Optional.Get.call = call ptr @_CGet.Optional.Core.c76827adb901ec56(ptr %o), !dbg !21
// CHECK:STDOUT:   %.loc5_12.2 = load i32, ptr %Optional.Get.call, align 4, !dbg !22
// CHECK:STDOUT:   call void @"_CConvert.543423b4087d3e58:ImplicitAs.1e0b2cb7332809d8.Core.8fa72c8bf435d45a"(ptr %return, i32 %.loc5_12.2), !dbg !23
// CHECK:STDOUT:   ret void, !dbg !23
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CNone.Optional.Core.3ede742b0096d3ea(ptr %return), !dbg !26
// CHECK:STDOUT:   ret void, !dbg !29
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CAddOrRemoveConst.Main(i32 %a, i32 %b) #0 !dbg !31 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %_.var.loc11 = alloca { i32, i1 }, align 4, !dbg !36
// CHECK:STDOUT:   %_.var.loc12 = alloca { i32, i1 }, align 4, !dbg !39
// CHECK:STDOUT:   %_.var.loc13 = alloca { i32, i1 }, align 4, !dbg !42
// CHECK:STDOUT:   %_.var.loc14 = alloca { i32, i1 }, align 4, !dbg !45
// CHECK:STDOUT:   %_.var.loc15 = alloca { i32, i1 }, align 4, !dbg !48
// CHECK:STDOUT:   %_.var.loc16 = alloca { i32, i1 }, align 4, !dbg !51
// CHECK:STDOUT:   %_.var.loc17 = alloca { i32, i1 }, align 4, !dbg !54
// CHECK:STDOUT:   %_.var.loc18 = alloca { i32, i1 }, align 4, !dbg !57
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var.loc11), !dbg !36
// CHECK:STDOUT:   call void @"_CConvert.543423b4087d3e58:ImplicitAs.1e0b2cb7332809d8.Core.8fa72c8bf435d45a"(ptr %_.var.loc11, i32 %a), !dbg !36
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var.loc12), !dbg !39
// CHECK:STDOUT:   call void @"_CConvert.df8eefd1b129f69e:ImplicitAs.d2b4377f86000503.Core.63fe7e2c988a5caa"(ptr %_.var.loc12, i32 %a), !dbg !39
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var.loc13), !dbg !42
// CHECK:STDOUT:   call void @"_CConvert.543423b4087d3e58:ImplicitAs.1e0b2cb7332809d8.Core.697f7a064c5cba8c"(ptr %_.var.loc13, i32 %a), !dbg !42
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var.loc14), !dbg !45
// CHECK:STDOUT:   call void @"_CConvert.df8eefd1b129f69e:ImplicitAs.d2b4377f86000503.Core.afc2b4e692b801a0"(ptr %_.var.loc14, i32 %a), !dbg !45
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var.loc15), !dbg !48
// CHECK:STDOUT:   call void @"_CConvert.39696e8af9d73c16:ImplicitAs.b1503e02d616a614.Core.63fe7e2c988a5caa"(ptr %_.var.loc15, i32 %b), !dbg !48
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var.loc16), !dbg !51
// CHECK:STDOUT:   call void @"_CConvert.39696e8af9d73c16:ImplicitAs.b1503e02d616a614.Core.4c7c00f02bcecbc1"(ptr %_.var.loc16, i32 %b), !dbg !51
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var.loc17), !dbg !54
// CHECK:STDOUT:   call void @"_CConvert.39696e8af9d73c16:ImplicitAs.b1503e02d616a614.Core.afc2b4e692b801a0"(ptr %_.var.loc17, i32 %b), !dbg !54
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %_.var.loc18), !dbg !57
// CHECK:STDOUT:   call void @"_CConvert.39696e8af9d73c16:ImplicitAs.b1503e02d616a614.Core.52068aded82729a2"(ptr %_.var.loc18, i32 %b), !dbg !57
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.127eee9e557fe688(ptr %_.var.loc18), !dbg !57
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.88b40d2a234b233e(ptr %_.var.loc17), !dbg !54
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.60ae55e290c207d9(ptr %_.var.loc16), !dbg !51
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4bd65b4934dd0443(ptr %_.var.loc15), !dbg !48
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.127eee9e557fe688(ptr %_.var.loc14), !dbg !45
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.88b40d2a234b233e(ptr %_.var.loc13), !dbg !42
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.60ae55e290c207d9(ptr %_.var.loc12), !dbg !39
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4bd65b4934dd0443(ptr %_.var.loc11), !dbg !36
// CHECK:STDOUT:   ret void, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.561d6e3c57bdf564:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !62 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e4b7869e7cdd106e(ptr %self), !dbg !64
// CHECK:STDOUT:   ret void, !dbg !64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.5db969d82d747586:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !66 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e4b7869e7cdd106e(ptr %self), !dbg !68
// CHECK:STDOUT:   ret void, !dbg !68
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a529ba2d7e01339c:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !70 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.537007256688a4da(ptr %self), !dbg !72
// CHECK:STDOUT:   ret void, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.0790668ffae2a6b7:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !74 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.537007256688a4da(ptr %self), !dbg !76
// CHECK:STDOUT:   ret void, !dbg !76
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CHasValue.Optional.Core.c76827adb901ec56(ptr %self) #0 !dbg !82 {
// CHECK:STDOUT:   %1 = call i1 @"_CHas.4f0b5cc38af595d2:OptionalStorage.c656064457a306c5.Core.55456748a8a2eb70"(ptr %self), !dbg !88
// CHECK:STDOUT:   ret i1 %1, !dbg !89
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @_CGet.Optional.Core.c76827adb901ec56(ptr %self) #0 !dbg !91 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.c76827adb901ec56(ptr %self), !dbg !96
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !97
// CHECK:STDOUT:   br i1 %2, label %3, label %5, !dbg !98
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !99
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !99
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !99
// CHECK:STDOUT:   %4 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !99
// CHECK:STDOUT:   call void @abort(), !dbg !99
// CHECK:STDOUT:   br label %5, !dbg !100
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %3, %0
// CHECK:STDOUT:   %6 = call ptr @"_CGet.4f0b5cc38af595d2:OptionalStorage.c656064457a306c5.Core.55456748a8a2eb70"(ptr %self), !dbg !102
// CHECK:STDOUT:   ret ptr %6, !dbg !103
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CConvert.543423b4087d3e58:ImplicitAs.1e0b2cb7332809d8.Core.8fa72c8bf435d45a"(ptr sret({ i32, i1 }) %return, i32 %self) #0 !dbg !105 {
// CHECK:STDOUT:   call void @"_CConvert.70476d0b2a1a19cc:OptionalAs.2953579d69372e20.b42febb4cd7fd655.Core.3ede742b0096d3ea"(ptr %return, i32 %self), !dbg !110
// CHECK:STDOUT:   ret void, !dbg !111
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CNone.Optional.Core.3ede742b0096d3ea(ptr sret({ i32, i1 }) %return) #0 !dbg !113 {
// CHECK:STDOUT:   call void @"_CNone.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.8c20d152f43cddf3"(ptr %return), !dbg !116
// CHECK:STDOUT:   ret void, !dbg !117
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CConvert.df8eefd1b129f69e:ImplicitAs.d2b4377f86000503.Core.63fe7e2c988a5caa"(ptr sret({ i32, i1 }) %return, i32 %self) #0 !dbg !119 {
// CHECK:STDOUT:   call void @"_CConvert.543423b4087d3e58:ImplicitAs.1e0b2cb7332809d8.Core.8fa72c8bf435d45a"(ptr %return, i32 %self), !dbg !124
// CHECK:STDOUT:   ret void, !dbg !125
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CConvert.543423b4087d3e58:ImplicitAs.1e0b2cb7332809d8.Core.697f7a064c5cba8c"(ptr sret({ i32, i1 }) %return, i32 %self) #0 !dbg !127 {
// CHECK:STDOUT:   call void @"_CConvert.d7571509300241c5:OptionalAs.4351b0fb4180daa0.b42febb4cd7fd655.Core.c79201471ce4c559"(ptr %return, i32 %self), !dbg !132
// CHECK:STDOUT:   ret void, !dbg !133
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CConvert.df8eefd1b129f69e:ImplicitAs.d2b4377f86000503.Core.afc2b4e692b801a0"(ptr sret({ i32, i1 }) %return, i32 %self) #0 !dbg !135 {
// CHECK:STDOUT:   call void @"_CConvert.543423b4087d3e58:ImplicitAs.1e0b2cb7332809d8.Core.697f7a064c5cba8c"(ptr %return, i32 %self), !dbg !140
// CHECK:STDOUT:   ret void, !dbg !141
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CConvert.39696e8af9d73c16:ImplicitAs.b1503e02d616a614.Core.63fe7e2c988a5caa"(ptr sret({ i32, i1 }) %return, i32 %self) #0 !dbg !143 {
// CHECK:STDOUT:   call void @"_CConvert.543423b4087d3e58:ImplicitAs.1e0b2cb7332809d8.Core.8fa72c8bf435d45a"(ptr %return, i32 %self), !dbg !149
// CHECK:STDOUT:   ret void, !dbg !150
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CConvert.39696e8af9d73c16:ImplicitAs.b1503e02d616a614.Core.4c7c00f02bcecbc1"(ptr sret({ i32, i1 }) %return, i32 %self) #0 !dbg !152 {
// CHECK:STDOUT:   call void @"_CConvert.df8eefd1b129f69e:ImplicitAs.d2b4377f86000503.Core.63fe7e2c988a5caa"(ptr %return, i32 %self), !dbg !158
// CHECK:STDOUT:   ret void, !dbg !159
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CConvert.39696e8af9d73c16:ImplicitAs.b1503e02d616a614.Core.afc2b4e692b801a0"(ptr sret({ i32, i1 }) %return, i32 %self) #0 !dbg !161 {
// CHECK:STDOUT:   call void @"_CConvert.543423b4087d3e58:ImplicitAs.1e0b2cb7332809d8.Core.697f7a064c5cba8c"(ptr %return, i32 %self), !dbg !167
// CHECK:STDOUT:   ret void, !dbg !168
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CConvert.39696e8af9d73c16:ImplicitAs.b1503e02d616a614.Core.52068aded82729a2"(ptr sret({ i32, i1 }) %return, i32 %self) #0 !dbg !170 {
// CHECK:STDOUT:   call void @"_CConvert.df8eefd1b129f69e:ImplicitAs.d2b4377f86000503.Core.afc2b4e692b801a0"(ptr %return, i32 %self), !dbg !176
// CHECK:STDOUT:   ret void, !dbg !177
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.127eee9e557fe688(ptr %t) #0 !dbg !180 {
// CHECK:STDOUT:   call void @"_COp.8ecb2d2ff013603b:DestroyImpl.Core.88b40d2a234b233e"(ptr %t), !dbg !183
// CHECK:STDOUT:   call void @"_COp.5db969d82d747586:core.SubobjectDestroy.Core"(ptr %t), !dbg !184
// CHECK:STDOUT:   ret void, !dbg !185
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.88b40d2a234b233e(ptr %t) #0 !dbg !187 {
// CHECK:STDOUT:   call void @"_COp.561d6e3c57bdf564:core.SubobjectDestroy.Core"(ptr %t), !dbg !191
// CHECK:STDOUT:   ret void, !dbg !192
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.60ae55e290c207d9(ptr %t) #0 !dbg !194 {
// CHECK:STDOUT:   call void @"_COp.8ecb2d2ff013603b:DestroyImpl.Core.4bd65b4934dd0443"(ptr %t), !dbg !197
// CHECK:STDOUT:   call void @"_COp.0790668ffae2a6b7:core.SubobjectDestroy.Core"(ptr %t), !dbg !198
// CHECK:STDOUT:   ret void, !dbg !199
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4bd65b4934dd0443(ptr %t) #0 !dbg !201 {
// CHECK:STDOUT:   call void @"_COp.a529ba2d7e01339c:core.SubobjectDestroy.Core"(ptr %t), !dbg !205
// CHECK:STDOUT:   ret void, !dbg !206
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.e4b7869e7cdd106e(ptr %t) #0 !dbg !208 {
// CHECK:STDOUT:   call void @"_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.75406c79dbc6efb1"(ptr %t), !dbg !211
// CHECK:STDOUT:   ret void, !dbg !213
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.537007256688a4da(ptr %t) #0 !dbg !215 {
// CHECK:STDOUT:   call void @"_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.8c20d152f43cddf3"(ptr %t), !dbg !218
// CHECK:STDOUT:   ret void, !dbg !220
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CHas.4f0b5cc38af595d2:OptionalStorage.c656064457a306c5.Core.55456748a8a2eb70"(ptr %value) #0 !dbg !222 {
// CHECK:STDOUT:   %1 = icmp eq ptr %value, null, !dbg !228
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !229
// CHECK:STDOUT:   ret i1 %2, !dbg !230
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noreturn
// CHECK:STDOUT: declare void @abort() #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_CGet.4f0b5cc38af595d2:OptionalStorage.c656064457a306c5.Core.55456748a8a2eb70"(ptr %value) #0 !dbg !232 {
// CHECK:STDOUT:   ret ptr %value, !dbg !238
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CConvert.70476d0b2a1a19cc:OptionalAs.2953579d69372e20.b42febb4cd7fd655.Core.3ede742b0096d3ea"(ptr sret({ i32, i1 }) %return, i32 %self) #0 !dbg !240 {
// CHECK:STDOUT:   call void @_CSome.Optional.Core.3ede742b0096d3ea(ptr %return, i32 %self), !dbg !246
// CHECK:STDOUT:   ret void, !dbg !247
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CNone.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.8c20d152f43cddf3"(ptr sret({ i32, i1 }) %return) #0 !dbg !249 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !256
// CHECK:STDOUT:   store i8 0, ptr %has_value, align 1, !dbg !256
// CHECK:STDOUT:   ret void, !dbg !257
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CConvert.d7571509300241c5:OptionalAs.4351b0fb4180daa0.b42febb4cd7fd655.Core.c79201471ce4c559"(ptr sret({ i32, i1 }) %return, i32 %self) #0 !dbg !258 {
// CHECK:STDOUT:   %temp = alloca i32, align 4, !dbg !263
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !263
// CHECK:STDOUT:   %1 = call i32 @"_CConvert.df8eefd1b129f69e:ImplicitAs.d2b4377f86000503.Core.9709acbfeebe487b"(i32 %self), !dbg !263
// CHECK:STDOUT:   store i32 %1, ptr %temp, align 4, !dbg !263
// CHECK:STDOUT:   %2 = load i32, ptr %temp, align 4, !dbg !263
// CHECK:STDOUT:   call void @_CSome.Optional.Core.59a5def33876cf9d(ptr %return, i32 %2), !dbg !264
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.254f4dd3a0624daf(ptr %temp), !dbg !263
// CHECK:STDOUT:   ret void, !dbg !265
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.8ecb2d2ff013603b:DestroyImpl.Core.88b40d2a234b233e"(ptr %self) #0 !dbg !267 {
// CHECK:STDOUT:   ret void, !dbg !273
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.8ecb2d2ff013603b:DestroyImpl.Core.4bd65b4934dd0443"(ptr %self) #0 !dbg !275 {
// CHECK:STDOUT:   ret void, !dbg !281
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.75406c79dbc6efb1"(ptr %self) #0 !dbg !283 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !286
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !286
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !286
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !287
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !288
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.254f4dd3a0624daf(ptr %value), !dbg !290
// CHECK:STDOUT:   br label %4, !dbg !291
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %3, %0
// CHECK:STDOUT:   ret void, !dbg !292
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.8c20d152f43cddf3"(ptr %self) #0 !dbg !294 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !297
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !297
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !297
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !298
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !299
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0088c79e7f707507(ptr %value), !dbg !301
// CHECK:STDOUT:   br label %4, !dbg !304
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %3, %0
// CHECK:STDOUT:   ret void, !dbg !305
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSome.Optional.Core.3ede742b0096d3ea(ptr sret({ i32, i1 }) %return, i32 %value) #0 !dbg !307 {
// CHECK:STDOUT:   call void @"_CSome.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.8c20d152f43cddf3"(ptr %return, i32 %value), !dbg !312
// CHECK:STDOUT:   ret void, !dbg !313
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CConvert.df8eefd1b129f69e:ImplicitAs.d2b4377f86000503.Core.9709acbfeebe487b"(i32 %self) #0 !dbg !315 {
// CHECK:STDOUT:   %1 = call i32 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.63bd6fc28158f701"(i32 %self), !dbg !320
// CHECK:STDOUT:   ret i32 %1, !dbg !323
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSome.Optional.Core.59a5def33876cf9d(ptr sret({ i32, i1 }) %return, i32 %value) #0 !dbg !325 {
// CHECK:STDOUT:   call void @"_CSome.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.75406c79dbc6efb1"(ptr %return, i32 %value), !dbg !330
// CHECK:STDOUT:   ret void, !dbg !331
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.254f4dd3a0624daf(ptr %t) #0 !dbg !333 {
// CHECK:STDOUT:   ret void, !dbg !338
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.0088c79e7f707507(ptr %t) #0 !dbg !340 {
// CHECK:STDOUT:   ret void, !dbg !345
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CSome.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.8c20d152f43cddf3"(ptr sret({ i32, i1 }) %return, i32 %self) #0 !dbg !347 {
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !356
// CHECK:STDOUT:   store i32 %self, ptr %value, align 4, !dbg !356
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !358
// CHECK:STDOUT:   store i8 1, ptr %has_value, align 1, !dbg !358
// CHECK:STDOUT:   ret void, !dbg !359
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.63bd6fc28158f701"(i32 %self) #0 !dbg !362 {
// CHECK:STDOUT:   %1 = call i32 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self), !dbg !367
// CHECK:STDOUT:   ret i32 %1, !dbg !369
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CSome.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.75406c79dbc6efb1"(ptr sret({ i32, i1 }) %return, i32 %self) #0 !dbg !371 {
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !380
// CHECK:STDOUT:   %1 = call i32 @"_COp.5dabc6842ac721cf:Copy.Core.4c62b41e2276f61e"(i32 %self), !dbg !381
// CHECK:STDOUT:   store i32 %1, ptr %value, align 4, !dbg !380
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !382
// CHECK:STDOUT:   store i8 1, ptr %has_value, align 1, !dbg !382
// CHECK:STDOUT:   ret void, !dbg !383
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8"(i32 %self) #0 !dbg !385 {
// CHECK:STDOUT:   ret i32 %self, !dbg !391
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_COp.5dabc6842ac721cf:Copy.Core.4c62b41e2276f61e"(i32 %self) #0 !dbg !394 {
// CHECK:STDOUT:   ret i32 %self, !dbg !401
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @"_CConvert.543423b4087d3e58:ImplicitAs.1e0b2cb7332809d8.Core.8fa72c8bf435d45a", { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 8, 7, 6, 5, 4, 3, 2, 1 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.127eee9e557fe688, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.88b40d2a234b233e, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.60ae55e290c207d9, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.4bd65b4934dd0443, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.e4b7869e7cdd106e, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.537007256688a4da, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.254f4dd3a0624daf, { 1, 0 }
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
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{null, !6, !6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{null, !7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.Main", scope: null, file: !4, line: 3, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !30)
// CHECK:STDOUT: !15 = !DILocalVariable(arg: 1, scope: !14, type: !7)
// CHECK:STDOUT: !19 = !DILocation(line: 4, column: 7, scope: !14)
// CHECK:STDOUT: !20 = !DILocation(line: 4, column: 6, scope: !14)
// CHECK:STDOUT: !21 = !DILocation(line: 5, column: 13, scope: !14)
// CHECK:STDOUT: !22 = !DILocation(line: 5, column: 12, scope: !14)
// CHECK:STDOUT: !23 = !DILocation(line: 5, column: 5, scope: !14)
// CHECK:STDOUT: !24 = !{!7, !6}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !26 = !DILocation(line: 7, column: 10, scope: !14)
// CHECK:STDOUT: !27 = !{!7}
// CHECK:STDOUT: !28 = !DISubroutineType(types: !27)
// CHECK:STDOUT: !29 = !DILocation(line: 7, column: 3, scope: !14)
// CHECK:STDOUT: !30 = !{!15}
// CHECK:STDOUT: !31 = distinct !DISubprogram(name: "AddOrRemoveConst", linkageName: "_CAddOrRemoveConst.Main", scope: null, file: !4, line: 10, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !61)
// CHECK:STDOUT: !32 = !DILocalVariable(arg: 1, scope: !31, type: !6)
// CHECK:STDOUT: !33 = !DILocalVariable(arg: 2, scope: !31, type: !6)
// CHECK:STDOUT: !36 = !DILocation(line: 11, column: 3, scope: !31)
// CHECK:STDOUT: !39 = !DILocation(line: 12, column: 3, scope: !31)
// CHECK:STDOUT: !42 = !DILocation(line: 13, column: 3, scope: !31)
// CHECK:STDOUT: !45 = !DILocation(line: 14, column: 3, scope: !31)
// CHECK:STDOUT: !48 = !DILocation(line: 15, column: 3, scope: !31)
// CHECK:STDOUT: !51 = !DILocation(line: 16, column: 3, scope: !31)
// CHECK:STDOUT: !54 = !DILocation(line: 17, column: 3, scope: !31)
// CHECK:STDOUT: !57 = !DILocation(line: 18, column: 3, scope: !31)
// CHECK:STDOUT: !60 = !DILocation(line: 10, column: 1, scope: !31)
// CHECK:STDOUT: !61 = !{!32, !33}
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "Op", linkageName: "_COp.561d6e3c57bdf564:core.SubobjectDestroy.Core", scope: null, file: !4, line: 18, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !65)
// CHECK:STDOUT: !63 = !DILocalVariable(arg: 1, scope: !62, type: !7)
// CHECK:STDOUT: !64 = !DILocation(line: 18, column: 3, scope: !62)
// CHECK:STDOUT: !65 = !{!63}
// CHECK:STDOUT: !66 = distinct !DISubprogram(name: "Op", linkageName: "_COp.5db969d82d747586:core.SubobjectDestroy.Core", scope: null, file: !4, line: 18, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !69)
// CHECK:STDOUT: !67 = !DILocalVariable(arg: 1, scope: !66, type: !7)
// CHECK:STDOUT: !68 = !DILocation(line: 18, column: 3, scope: !66)
// CHECK:STDOUT: !69 = !{!67}
// CHECK:STDOUT: !70 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a529ba2d7e01339c:core.SubobjectDestroy.Core", scope: null, file: !4, line: 16, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !73)
// CHECK:STDOUT: !71 = !DILocalVariable(arg: 1, scope: !70, type: !7)
// CHECK:STDOUT: !72 = !DILocation(line: 16, column: 3, scope: !70)
// CHECK:STDOUT: !73 = !{!71}
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "Op", linkageName: "_COp.0790668ffae2a6b7:core.SubobjectDestroy.Core", scope: null, file: !4, line: 16, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !77)
// CHECK:STDOUT: !75 = !DILocalVariable(arg: 1, scope: !74, type: !7)
// CHECK:STDOUT: !76 = !DILocation(line: 16, column: 3, scope: !74)
// CHECK:STDOUT: !77 = !{!75}
// CHECK:STDOUT: !81 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !82 = distinct !DISubprogram(name: "HasValue", linkageName: "_CHasValue.Optional.Core.c76827adb901ec56", scope: null, file: !81, line: 37, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !90)
// CHECK:STDOUT: !83 = !DILocalVariable(arg: 1, scope: !82, type: !7)
// CHECK:STDOUT: !88 = !DILocation(line: 38, column: 12, scope: !82)
// CHECK:STDOUT: !89 = !DILocation(line: 38, column: 5, scope: !82)
// CHECK:STDOUT: !90 = !{!83}
// CHECK:STDOUT: !91 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Optional.Core.c76827adb901ec56", scope: null, file: !81, line: 40, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !104)
// CHECK:STDOUT: !92 = !DILocalVariable(arg: 1, scope: !91, type: !7)
// CHECK:STDOUT: !96 = !DILocation(line: 370, column: 11, scope: !91)
// CHECK:STDOUT: !97 = !DILocation(line: 370, column: 7, scope: !91)
// CHECK:STDOUT: !98 = !DILocation(line: 370, column: 6, scope: !91)
// CHECK:STDOUT: !99 = !DILocation(line: 371, column: 5, scope: !91)
// CHECK:STDOUT: !100 = !DILocation(line: 370, column: 3, scope: !91)
// CHECK:STDOUT: !102 = !DILocation(line: 373, column: 10, scope: !91)
// CHECK:STDOUT: !103 = !DILocation(line: 373, column: 3, scope: !91)
// CHECK:STDOUT: !104 = !{!92}
// CHECK:STDOUT: !105 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.543423b4087d3e58:ImplicitAs.1e0b2cb7332809d8.Core.8fa72c8bf435d45a", scope: null, file: !81, line: 128, type: !25, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !112)
// CHECK:STDOUT: !106 = !DILocalVariable(arg: 1, scope: !105, type: !6)
// CHECK:STDOUT: !110 = !DILocation(line: 129, column: 12, scope: !105)
// CHECK:STDOUT: !111 = !DILocation(line: 129, column: 5, scope: !105)
// CHECK:STDOUT: !112 = !{!106}
// CHECK:STDOUT: !113 = distinct !DISubprogram(name: "None", linkageName: "_CNone.Optional.Core.3ede742b0096d3ea", scope: null, file: !81, line: 31, type: !28, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !116 = !DILocation(line: 32, column: 12, scope: !113)
// CHECK:STDOUT: !117 = !DILocation(line: 32, column: 5, scope: !113)
// CHECK:STDOUT: !118 = !DIFile(filename: "{{.*}}/prelude/operators/as.carbon", directory: "")
// CHECK:STDOUT: !119 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.df8eefd1b129f69e:ImplicitAs.d2b4377f86000503.Core.63fe7e2c988a5caa", scope: null, file: !118, line: 43, type: !25, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !126)
// CHECK:STDOUT: !120 = !DILocalVariable(arg: 1, scope: !119, type: !6)
// CHECK:STDOUT: !124 = !DILocation(line: 43, column: 40, scope: !119)
// CHECK:STDOUT: !125 = !DILocation(line: 43, column: 33, scope: !119)
// CHECK:STDOUT: !126 = !{!120}
// CHECK:STDOUT: !127 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.543423b4087d3e58:ImplicitAs.1e0b2cb7332809d8.Core.697f7a064c5cba8c", scope: null, file: !81, line: 128, type: !25, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !134)
// CHECK:STDOUT: !128 = !DILocalVariable(arg: 1, scope: !127, type: !6)
// CHECK:STDOUT: !132 = !DILocation(line: 129, column: 12, scope: !127)
// CHECK:STDOUT: !133 = !DILocation(line: 129, column: 5, scope: !127)
// CHECK:STDOUT: !134 = !{!128}
// CHECK:STDOUT: !135 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.df8eefd1b129f69e:ImplicitAs.d2b4377f86000503.Core.afc2b4e692b801a0", scope: null, file: !118, line: 43, type: !25, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !142)
// CHECK:STDOUT: !136 = !DILocalVariable(arg: 1, scope: !135, type: !6)
// CHECK:STDOUT: !140 = !DILocation(line: 43, column: 40, scope: !135)
// CHECK:STDOUT: !141 = !DILocation(line: 43, column: 33, scope: !135)
// CHECK:STDOUT: !142 = !{!136}
// CHECK:STDOUT: !143 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.39696e8af9d73c16:ImplicitAs.b1503e02d616a614.Core.63fe7e2c988a5caa", scope: null, file: !118, line: 47, type: !25, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !151)
// CHECK:STDOUT: !144 = !DILocalVariable(arg: 1, scope: !143, type: !6)
// CHECK:STDOUT: !149 = !DILocation(line: 47, column: 34, scope: !143)
// CHECK:STDOUT: !150 = !DILocation(line: 47, column: 27, scope: !143)
// CHECK:STDOUT: !151 = !{!144}
// CHECK:STDOUT: !152 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.39696e8af9d73c16:ImplicitAs.b1503e02d616a614.Core.4c7c00f02bcecbc1", scope: null, file: !118, line: 47, type: !25, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !160)
// CHECK:STDOUT: !153 = !DILocalVariable(arg: 1, scope: !152, type: !6)
// CHECK:STDOUT: !158 = !DILocation(line: 47, column: 34, scope: !152)
// CHECK:STDOUT: !159 = !DILocation(line: 47, column: 27, scope: !152)
// CHECK:STDOUT: !160 = !{!153}
// CHECK:STDOUT: !161 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.39696e8af9d73c16:ImplicitAs.b1503e02d616a614.Core.afc2b4e692b801a0", scope: null, file: !118, line: 47, type: !25, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !169)
// CHECK:STDOUT: !162 = !DILocalVariable(arg: 1, scope: !161, type: !6)
// CHECK:STDOUT: !167 = !DILocation(line: 47, column: 34, scope: !161)
// CHECK:STDOUT: !168 = !DILocation(line: 47, column: 27, scope: !161)
// CHECK:STDOUT: !169 = !{!162}
// CHECK:STDOUT: !170 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.39696e8af9d73c16:ImplicitAs.b1503e02d616a614.Core.52068aded82729a2", scope: null, file: !118, line: 47, type: !25, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !178)
// CHECK:STDOUT: !171 = !DILocalVariable(arg: 1, scope: !170, type: !6)
// CHECK:STDOUT: !176 = !DILocation(line: 47, column: 34, scope: !170)
// CHECK:STDOUT: !177 = !DILocation(line: 47, column: 27, scope: !170)
// CHECK:STDOUT: !178 = !{!171}
// CHECK:STDOUT: !179 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !180 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.127eee9e557fe688", scope: null, file: !179, line: 29, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !186)
// CHECK:STDOUT: !181 = !DILocalVariable(arg: 1, scope: !180, type: !7)
// CHECK:STDOUT: !183 = !DILocation(line: 30, column: 5, scope: !180)
// CHECK:STDOUT: !184 = !DILocation(line: 31, column: 5, scope: !180)
// CHECK:STDOUT: !185 = !DILocation(line: 29, column: 1, scope: !180)
// CHECK:STDOUT: !186 = !{!181}
// CHECK:STDOUT: !187 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.88b40d2a234b233e", scope: null, file: !179, line: 29, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !193)
// CHECK:STDOUT: !188 = !DILocalVariable(arg: 1, scope: !187, type: !7)
// CHECK:STDOUT: !191 = !DILocation(line: 31, column: 5, scope: !187)
// CHECK:STDOUT: !192 = !DILocation(line: 29, column: 1, scope: !187)
// CHECK:STDOUT: !193 = !{!188}
// CHECK:STDOUT: !194 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.60ae55e290c207d9", scope: null, file: !179, line: 29, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !200)
// CHECK:STDOUT: !195 = !DILocalVariable(arg: 1, scope: !194, type: !7)
// CHECK:STDOUT: !197 = !DILocation(line: 30, column: 5, scope: !194)
// CHECK:STDOUT: !198 = !DILocation(line: 31, column: 5, scope: !194)
// CHECK:STDOUT: !199 = !DILocation(line: 29, column: 1, scope: !194)
// CHECK:STDOUT: !200 = !{!195}
// CHECK:STDOUT: !201 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4bd65b4934dd0443", scope: null, file: !179, line: 29, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !207)
// CHECK:STDOUT: !202 = !DILocalVariable(arg: 1, scope: !201, type: !7)
// CHECK:STDOUT: !205 = !DILocation(line: 31, column: 5, scope: !201)
// CHECK:STDOUT: !206 = !DILocation(line: 29, column: 1, scope: !201)
// CHECK:STDOUT: !207 = !{!202}
// CHECK:STDOUT: !208 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.e4b7869e7cdd106e", scope: null, file: !179, line: 29, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !214)
// CHECK:STDOUT: !209 = !DILocalVariable(arg: 1, scope: !208, type: !7)
// CHECK:STDOUT: !211 = !DILocation(line: 30, column: 5, scope: !208)
// CHECK:STDOUT: !213 = !DILocation(line: 29, column: 1, scope: !208)
// CHECK:STDOUT: !214 = !{!209}
// CHECK:STDOUT: !215 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.537007256688a4da", scope: null, file: !179, line: 29, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !221)
// CHECK:STDOUT: !216 = !DILocalVariable(arg: 1, scope: !215, type: !7)
// CHECK:STDOUT: !218 = !DILocation(line: 30, column: 5, scope: !215)
// CHECK:STDOUT: !220 = !DILocation(line: 29, column: 1, scope: !215)
// CHECK:STDOUT: !221 = !{!216}
// CHECK:STDOUT: !222 = distinct !DISubprogram(name: "Has", linkageName: "_CHas.4f0b5cc38af595d2:OptionalStorage.c656064457a306c5.Core.55456748a8a2eb70", scope: null, file: !81, line: 195, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !231)
// CHECK:STDOUT: !223 = !DILocalVariable(arg: 1, scope: !222, type: !7)
// CHECK:STDOUT: !228 = !DILocation(line: 196, column: 16, scope: !222)
// CHECK:STDOUT: !229 = !DILocation(line: 196, column: 12, scope: !222)
// CHECK:STDOUT: !230 = !DILocation(line: 196, column: 5, scope: !222)
// CHECK:STDOUT: !231 = !{!223}
// CHECK:STDOUT: !232 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.4f0b5cc38af595d2:OptionalStorage.c656064457a306c5.Core.55456748a8a2eb70", scope: null, file: !81, line: 198, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !239)
// CHECK:STDOUT: !233 = !DILocalVariable(arg: 1, scope: !232, type: !7)
// CHECK:STDOUT: !238 = !DILocation(line: 199, column: 5, scope: !232)
// CHECK:STDOUT: !239 = !{!233}
// CHECK:STDOUT: !240 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.70476d0b2a1a19cc:OptionalAs.2953579d69372e20.b42febb4cd7fd655.Core.3ede742b0096d3ea", scope: null, file: !81, line: 103, type: !25, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !248)
// CHECK:STDOUT: !241 = !DILocalVariable(arg: 1, scope: !240, type: !6)
// CHECK:STDOUT: !246 = !DILocation(line: 104, column: 12, scope: !240)
// CHECK:STDOUT: !247 = !DILocation(line: 104, column: 5, scope: !240)
// CHECK:STDOUT: !248 = !{!241}
// CHECK:STDOUT: !249 = distinct !DISubprogram(name: "None", linkageName: "_CNone.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.8c20d152f43cddf3", scope: null, file: !81, line: 148, type: !28, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !256 = !DILocation(line: 151, column: 5, scope: !249)
// CHECK:STDOUT: !257 = !DILocation(line: 152, column: 5, scope: !249)
// CHECK:STDOUT: !258 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.d7571509300241c5:OptionalAs.4351b0fb4180daa0.b42febb4cd7fd655.Core.c79201471ce4c559", scope: null, file: !81, line: 110, type: !25, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !266)
// CHECK:STDOUT: !259 = !DILocalVariable(arg: 1, scope: !258, type: !6)
// CHECK:STDOUT: !263 = !DILocation(line: 111, column: 29, scope: !258)
// CHECK:STDOUT: !264 = !DILocation(line: 111, column: 12, scope: !258)
// CHECK:STDOUT: !265 = !DILocation(line: 111, column: 5, scope: !258)
// CHECK:STDOUT: !266 = !{!259}
// CHECK:STDOUT: !267 = distinct !DISubprogram(name: "Op", linkageName: "_COp.8ecb2d2ff013603b:DestroyImpl.Core.88b40d2a234b233e", scope: null, file: !179, line: 64, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !274)
// CHECK:STDOUT: !268 = !DILocalVariable(arg: 1, scope: !267, type: !7)
// CHECK:STDOUT: !273 = !DILocation(line: 64, column: 5, scope: !267)
// CHECK:STDOUT: !274 = !{!268}
// CHECK:STDOUT: !275 = distinct !DISubprogram(name: "Op", linkageName: "_COp.8ecb2d2ff013603b:DestroyImpl.Core.4bd65b4934dd0443", scope: null, file: !179, line: 64, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !282)
// CHECK:STDOUT: !276 = !DILocalVariable(arg: 1, scope: !275, type: !7)
// CHECK:STDOUT: !281 = !DILocation(line: 64, column: 5, scope: !275)
// CHECK:STDOUT: !282 = !{!276}
// CHECK:STDOUT: !283 = distinct !DISubprogram(name: "Op", linkageName: "_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.75406c79dbc6efb1", scope: null, file: !81, line: 352, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !293)
// CHECK:STDOUT: !284 = !DILocalVariable(arg: 1, scope: !283, type: !7)
// CHECK:STDOUT: !286 = !DILocation(line: 353, column: 9, scope: !283)
// CHECK:STDOUT: !287 = !DILocation(line: 353, column: 8, scope: !283)
// CHECK:STDOUT: !288 = !DILocation(line: 354, column: 25, scope: !283)
// CHECK:STDOUT: !290 = !DILocation(line: 354, column: 7, scope: !283)
// CHECK:STDOUT: !291 = !DILocation(line: 353, column: 5, scope: !283)
// CHECK:STDOUT: !292 = !DILocation(line: 352, column: 3, scope: !283)
// CHECK:STDOUT: !293 = !{!284}
// CHECK:STDOUT: !294 = distinct !DISubprogram(name: "Op", linkageName: "_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.8c20d152f43cddf3", scope: null, file: !81, line: 352, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !306)
// CHECK:STDOUT: !295 = !DILocalVariable(arg: 1, scope: !294, type: !7)
// CHECK:STDOUT: !297 = !DILocation(line: 353, column: 9, scope: !294)
// CHECK:STDOUT: !298 = !DILocation(line: 353, column: 8, scope: !294)
// CHECK:STDOUT: !299 = !DILocation(line: 354, column: 25, scope: !294)
// CHECK:STDOUT: !301 = !DILocation(line: 354, column: 7, scope: !294)
// CHECK:STDOUT: !302 = !{null, !6}
// CHECK:STDOUT: !303 = !DISubroutineType(types: !302)
// CHECK:STDOUT: !304 = !DILocation(line: 353, column: 5, scope: !294)
// CHECK:STDOUT: !305 = !DILocation(line: 352, column: 3, scope: !294)
// CHECK:STDOUT: !306 = !{!295}
// CHECK:STDOUT: !307 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.Optional.Core.3ede742b0096d3ea", scope: null, file: !81, line: 34, type: !25, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !314)
// CHECK:STDOUT: !308 = !DILocalVariable(arg: 1, scope: !307, type: !6)
// CHECK:STDOUT: !312 = !DILocation(line: 35, column: 12, scope: !307)
// CHECK:STDOUT: !313 = !DILocation(line: 35, column: 5, scope: !307)
// CHECK:STDOUT: !314 = !{!308}
// CHECK:STDOUT: !315 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.df8eefd1b129f69e:ImplicitAs.d2b4377f86000503.Core.9709acbfeebe487b", scope: null, file: !118, line: 43, type: !25, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !324)
// CHECK:STDOUT: !316 = !DILocalVariable(arg: 1, scope: !315, type: !6)
// CHECK:STDOUT: !320 = !DILocation(line: 43, column: 40, scope: !315)
// CHECK:STDOUT: !321 = !{!6, !6}
// CHECK:STDOUT: !322 = !DISubroutineType(types: !321)
// CHECK:STDOUT: !323 = !DILocation(line: 43, column: 33, scope: !315)
// CHECK:STDOUT: !324 = !{!316}
// CHECK:STDOUT: !325 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.Optional.Core.59a5def33876cf9d", scope: null, file: !81, line: 34, type: !25, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !332)
// CHECK:STDOUT: !326 = !DILocalVariable(arg: 1, scope: !325, type: !6)
// CHECK:STDOUT: !330 = !DILocation(line: 35, column: 12, scope: !325)
// CHECK:STDOUT: !331 = !DILocation(line: 35, column: 5, scope: !325)
// CHECK:STDOUT: !332 = !{!326}
// CHECK:STDOUT: !333 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.254f4dd3a0624daf", scope: null, file: !179, line: 29, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !339)
// CHECK:STDOUT: !334 = !DILocalVariable(arg: 1, scope: !333, type: !7)
// CHECK:STDOUT: !338 = !DILocation(line: 29, column: 1, scope: !333)
// CHECK:STDOUT: !339 = !{!334}
// CHECK:STDOUT: !340 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.0088c79e7f707507", scope: null, file: !179, line: 29, type: !303, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !346)
// CHECK:STDOUT: !341 = !DILocalVariable(arg: 1, scope: !340, type: !6)
// CHECK:STDOUT: !345 = !DILocation(line: 29, column: 1, scope: !340)
// CHECK:STDOUT: !346 = !{!341}
// CHECK:STDOUT: !347 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.8c20d152f43cddf3", scope: null, file: !81, line: 154, type: !25, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !360)
// CHECK:STDOUT: !348 = !DILocalVariable(arg: 1, scope: !347, type: !6)
// CHECK:STDOUT: !356 = !DILocation(line: 160, column: 5, scope: !347)
// CHECK:STDOUT: !358 = !DILocation(line: 161, column: 5, scope: !347)
// CHECK:STDOUT: !359 = !DILocation(line: 162, column: 5, scope: !347)
// CHECK:STDOUT: !360 = !{!348}
// CHECK:STDOUT: !361 = !DIFile(filename: "{{.*}}/prelude/types/int.carbon", directory: "")
// CHECK:STDOUT: !362 = distinct !DISubprogram(name: "Convert", linkageName: "_CConvert.8e44fc9f3000c991:ImplicitAs.1b100a5e6cd3effd.Core.63bd6fc28158f701", scope: null, file: !361, line: 64, type: !322, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !370)
// CHECK:STDOUT: !363 = !DILocalVariable(arg: 1, scope: !362, type: !6)
// CHECK:STDOUT: !367 = !DILocation(line: 66, column: 17, scope: !362)
// CHECK:STDOUT: !369 = !DILocation(line: 66, column: 5, scope: !362)
// CHECK:STDOUT: !370 = !{!363}
// CHECK:STDOUT: !371 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.75406c79dbc6efb1", scope: null, file: !81, line: 154, type: !25, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !384)
// CHECK:STDOUT: !372 = !DILocalVariable(arg: 1, scope: !371, type: !6)
// CHECK:STDOUT: !380 = !DILocation(line: 160, column: 5, scope: !371)
// CHECK:STDOUT: !381 = !DILocation(line: 160, column: 28, scope: !371)
// CHECK:STDOUT: !382 = !DILocation(line: 161, column: 5, scope: !371)
// CHECK:STDOUT: !383 = !DILocation(line: 162, column: 5, scope: !371)
// CHECK:STDOUT: !384 = !{!372}
// CHECK:STDOUT: !385 = distinct !DISubprogram(name: "AsInt", linkageName: "_CAsInt.Int.e1be0ef58f3b95bf.Core:AnyInt.8c09f0186366c60b.Core.be1e879c1ad406d8", scope: null, file: !361, line: 59, type: !322, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !392)
// CHECK:STDOUT: !386 = !DILocalVariable(arg: 1, scope: !385, type: !6)
// CHECK:STDOUT: !391 = !DILocation(line: 59, column: 28, scope: !385)
// CHECK:STDOUT: !392 = !{!386}
// CHECK:STDOUT: !393 = !DIFile(filename: "{{.*}}/prelude/copy.carbon", directory: "")
// CHECK:STDOUT: !394 = distinct !DISubprogram(name: "Op", linkageName: "_COp.5dabc6842ac721cf:Copy.Core.4c62b41e2276f61e", scope: null, file: !393, line: 23, type: !25, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !402)
// CHECK:STDOUT: !395 = !DILocalVariable(arg: 1, scope: !394, type: !6)
// CHECK:STDOUT: !401 = !DILocation(line: 23, column: 25, scope: !394)
// CHECK:STDOUT: !402 = !{!395}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'copy.carbon'
// CHECK:STDOUT: source_filename = "copy.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.Copyable.Main:Copy.Core"(ptr sret({}), ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CF.Main(ptr sret({ {}, i1 }) %return, ptr %c) #0 !dbg !405 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @"_COp.Optional.2953579d69372e20.Core:Copy.Core.839af825958e20f5"(ptr %return, ptr %c), !dbg !410
// CHECK:STDOUT:   ret void, !dbg !411
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.Optional.2953579d69372e20.Core:Copy.Core.839af825958e20f5"(ptr sret({ {}, i1 }) %return, ptr %self) #0 !dbg !413 {
// CHECK:STDOUT:   call void @"_CCopy.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.1082ec84bf39624f"(ptr %return, ptr %self), !dbg !419
// CHECK:STDOUT:   ret void, !dbg !420
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CCopy.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.1082ec84bf39624f"(ptr sret({ {}, i1 }) %return, ptr %value) #0 !dbg !422 {
// CHECK:STDOUT:   %1 = call i1 @"_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.1082ec84bf39624f"(ptr %value), !dbg !428
// CHECK:STDOUT:   br i1 %1, label %2, label %3, !dbg !429
// CHECK:STDOUT:
// CHECK:STDOUT: 2:                                                ; preds = %0
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw i8, ptr %value, i64 0, !dbg !430
// CHECK:STDOUT:   call void @"_CSome.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.1082ec84bf39624f"(ptr %return, ptr %value1), !dbg !431
// CHECK:STDOUT:   ret void, !dbg !432
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   call void @"_CNone.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.1082ec84bf39624f"(ptr %return), !dbg !433
// CHECK:STDOUT:   ret void, !dbg !434
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.1082ec84bf39624f"(ptr %value) #0 !dbg !436 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %value, i64 0, !dbg !441
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !441
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !441
// CHECK:STDOUT:   ret i1 %2, !dbg !442
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CSome.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.1082ec84bf39624f"(ptr sret({ {}, i1 }) %return, ptr %self) #0 !dbg !444 {
// CHECK:STDOUT:   %assign.temp = alloca {}, align 1, !dbg !453
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !453
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %assign.temp), !dbg !453
// CHECK:STDOUT:   call void @"_COp.Copyable.Main:Copy.Core"(ptr %assign.temp, ptr %self), !dbg !454
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %value, ptr align 1 %assign.temp, i64 0, i1 false), !dbg !453
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !455
// CHECK:STDOUT:   store i8 1, ptr %has_value, align 1, !dbg !455
// CHECK:STDOUT:   ret void, !dbg !456
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CNone.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.1082ec84bf39624f"(ptr sret({ {}, i1 }) %return) #0 !dbg !458 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !465
// CHECK:STDOUT:   store i8 0, ptr %has_value, align 1, !dbg !465
// CHECK:STDOUT:   ret void, !dbg !466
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!404}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !27 = !{!7}
// CHECK:STDOUT: !28 = !DISubroutineType(types: !27)
// CHECK:STDOUT: !81 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !403 = !DIFile(filename: "copy.carbon", directory: "")
// CHECK:STDOUT: !404 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !403, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !405 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !403, line: 9, type: !9, spFlags: DISPFlagDefinition, unit: !404, retainedNodes: !412)
// CHECK:STDOUT: !406 = !DILocalVariable(arg: 1, scope: !405, type: !7)
// CHECK:STDOUT: !410 = !DILocation(line: 11, column: 10, scope: !405)
// CHECK:STDOUT: !411 = !DILocation(line: 11, column: 3, scope: !405)
// CHECK:STDOUT: !412 = !{!406}
// CHECK:STDOUT: !413 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Optional.2953579d69372e20.Core:Copy.Core.839af825958e20f5", scope: null, file: !81, line: 50, type: !9, spFlags: DISPFlagDefinition, unit: !404, retainedNodes: !421)
// CHECK:STDOUT: !414 = !DILocalVariable(arg: 1, scope: !413, type: !7)
// CHECK:STDOUT: !419 = !DILocation(line: 51, column: 12, scope: !413)
// CHECK:STDOUT: !420 = !DILocation(line: 51, column: 5, scope: !413)
// CHECK:STDOUT: !421 = !{!414}
// CHECK:STDOUT: !422 = distinct !DISubprogram(name: "Copy", linkageName: "_CCopy.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.1082ec84bf39624f", scope: null, file: !81, line: 170, type: !9, spFlags: DISPFlagDefinition, unit: !404, retainedNodes: !435)
// CHECK:STDOUT: !423 = !DILocalVariable(arg: 1, scope: !422, type: !7)
// CHECK:STDOUT: !428 = !DILocation(line: 171, column: 9, scope: !422)
// CHECK:STDOUT: !429 = !DILocation(line: 171, column: 8, scope: !422)
// CHECK:STDOUT: !430 = !DILocation(line: 172, column: 15, scope: !422)
// CHECK:STDOUT: !431 = !DILocation(line: 172, column: 14, scope: !422)
// CHECK:STDOUT: !432 = !DILocation(line: 172, column: 7, scope: !422)
// CHECK:STDOUT: !433 = !DILocation(line: 174, column: 14, scope: !422)
// CHECK:STDOUT: !434 = !DILocation(line: 174, column: 7, scope: !422)
// CHECK:STDOUT: !435 = !{!423}
// CHECK:STDOUT: !436 = distinct !DISubprogram(name: "Has", linkageName: "_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.1082ec84bf39624f", scope: null, file: !81, line: 164, type: !9, spFlags: DISPFlagDefinition, unit: !404, retainedNodes: !443)
// CHECK:STDOUT: !437 = !DILocalVariable(arg: 1, scope: !436, type: !7)
// CHECK:STDOUT: !441 = !DILocation(line: 165, column: 12, scope: !436)
// CHECK:STDOUT: !442 = !DILocation(line: 165, column: 5, scope: !436)
// CHECK:STDOUT: !443 = !{!437}
// CHECK:STDOUT: !444 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.1082ec84bf39624f", scope: null, file: !81, line: 154, type: !9, spFlags: DISPFlagDefinition, unit: !404, retainedNodes: !457)
// CHECK:STDOUT: !445 = !DILocalVariable(arg: 1, scope: !444, type: !7)
// CHECK:STDOUT: !453 = !DILocation(line: 160, column: 5, scope: !444)
// CHECK:STDOUT: !454 = !DILocation(line: 160, column: 28, scope: !444)
// CHECK:STDOUT: !455 = !DILocation(line: 161, column: 5, scope: !444)
// CHECK:STDOUT: !456 = !DILocation(line: 162, column: 5, scope: !444)
// CHECK:STDOUT: !457 = !{!445}
// CHECK:STDOUT: !458 = distinct !DISubprogram(name: "None", linkageName: "_CNone.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.1082ec84bf39624f", scope: null, file: !81, line: 148, type: !28, spFlags: DISPFlagDefinition, unit: !404)
// CHECK:STDOUT: !465 = !DILocation(line: 151, column: 5, scope: !458)
// CHECK:STDOUT: !466 = !DILocation(line: 152, column: 5, scope: !458)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'copy_pointer.carbon'
// CHECK:STDOUT: source_filename = "copy_pointer.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define ptr @_CF.Main(ptr %c) #0 !dbg !469 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Optional.as.Copy.impl.Op.call = call ptr @"_COp.Optional.2953579d69372e20.Core:Copy.Core.9a3e95c9e6207f6f"(ptr %c), !dbg !474
// CHECK:STDOUT:   ret ptr %Optional.as.Copy.impl.Op.call, !dbg !475
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr ptr @"_COp.Optional.2953579d69372e20.Core:Copy.Core.9a3e95c9e6207f6f"(ptr %self) #0 !dbg !477 {
// CHECK:STDOUT:   ret ptr %self, !dbg !484
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!468}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !81 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !467 = !DIFile(filename: "copy_pointer.carbon", directory: "")
// CHECK:STDOUT: !468 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !467, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !469 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !467, line: 5, type: !9, spFlags: DISPFlagDefinition, unit: !468, retainedNodes: !476)
// CHECK:STDOUT: !470 = !DILocalVariable(arg: 1, scope: !469, type: !7)
// CHECK:STDOUT: !474 = !DILocation(line: 6, column: 10, scope: !469)
// CHECK:STDOUT: !475 = !DILocation(line: 6, column: 3, scope: !469)
// CHECK:STDOUT: !476 = !{!470}
// CHECK:STDOUT: !477 = distinct !DISubprogram(name: "Op", linkageName: "_COp.Optional.2953579d69372e20.Core:Copy.Core.9a3e95c9e6207f6f", scope: null, file: !81, line: 50, type: !9, spFlags: DISPFlagDefinition, unit: !468, retainedNodes: !485)
// CHECK:STDOUT: !478 = !DILocalVariable(arg: 1, scope: !477, type: !7)
// CHECK:STDOUT: !484 = !DILocation(line: 51, column: 5, scope: !477)
// CHECK:STDOUT: !485 = !{!478}
// CHECK:STDOUT:
