// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/optional/compare.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/optional/compare.carbon

// Fork (OP-1, fork/optional/plan.md §4): the comparison impls are generic, so
// the `Optional(i32)` specific of each impl function is emitted here; it tests
// `HasValue()`, then compares in place (D-OP-1, D-OP-2, D-OP-4, W-352).

fn IsEq(a: Core.Optional(i32), b: Core.Optional(i32)) -> bool { return a == b; }
fn IsNe(a: Core.Optional(i32), b: Core.Optional(i32)) -> bool { return a != b; }
fn IsLt(a: Core.Optional(i32), b: Core.Optional(i32)) -> bool { return a < b; }
fn IsLe(a: Core.Optional(i32), b: Core.Optional(i32)) -> bool { return a <= b; }
fn IsGt(a: Core.Optional(i32), b: Core.Optional(i32)) -> bool { return a > b; }
fn IsGe(a: Core.Optional(i32), b: Core.Optional(i32)) -> bool { return a >= b; }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'compare.carbon'
// CHECK:STDOUT: source_filename = "compare.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.b3126fe3b97d1b85:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !13 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !15
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6f1424a1f3fc4182:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !17 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.has_value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %self, i32 0, i32 1, !dbg !19
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8242e48f93ef210e(ptr %.1.has_value), !dbg !19
// CHECK:STDOUT:   %.4.value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %self, i32 0, i32 0, !dbg !19
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.38552a897eb918eb(ptr %.4.value), !dbg !19
// CHECK:STDOUT:   ret void, !dbg !19
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.af28a2b9e8fe42a8:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !23 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.has_value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %self, i32 0, i32 1, !dbg !25
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.8242e48f93ef210e(ptr %.1.has_value), !dbg !25
// CHECK:STDOUT:   %.4.value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %self, i32 0, i32 0, !dbg !25
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.38552a897eb918eb(ptr %.4.value), !dbg !25
// CHECK:STDOUT:   ret void, !dbg !25
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CIsEq.Main(ptr %a, ptr %b) #0 !dbg !27 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.call = call i1 @"_CEqual.Optional.5cc57aaa5e35eede.Core:EqWith.b7e5ef61f76fa13b.Core.534d544007193398"(ptr %a, ptr %b), !dbg !34
// CHECK:STDOUT:   ret i1 %Optional.as.EqWith.impl.Equal.call, !dbg !36
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CIsNe.Main(ptr %a, ptr %b) #0 !dbg !38 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.call = call i1 @"_CNotEqual.Optional.5cc57aaa5e35eede.Core:EqWith.b7e5ef61f76fa13b.Core.534d544007193398"(ptr %a, ptr %b), !dbg !45
// CHECK:STDOUT:   ret i1 %Optional.as.EqWith.impl.NotEqual.call, !dbg !47
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CIsLt.Main(ptr %a, ptr %b) #0 !dbg !49 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.call = call i1 @"_CLess.Optional.5cc57aaa5e35eede.Core:OrderedWith.b7e5ef61f76fa13b.Core.2ae41910127325bc"(ptr %a, ptr %b), !dbg !56
// CHECK:STDOUT:   ret i1 %Optional.as.OrderedWith.impl.Less.call, !dbg !58
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CIsLe.Main(ptr %a, ptr %b) #0 !dbg !60 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.call = call i1 @"_CLessOrEquivalent.Optional.5cc57aaa5e35eede.Core:OrderedWith.b7e5ef61f76fa13b.Core.2ae41910127325bc"(ptr %a, ptr %b), !dbg !67
// CHECK:STDOUT:   ret i1 %Optional.as.OrderedWith.impl.LessOrEquivalent.call, !dbg !69
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CIsGt.Main(ptr %a, ptr %b) #0 !dbg !71 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.call = call i1 @"_CGreater.Optional.5cc57aaa5e35eede.Core:OrderedWith.b7e5ef61f76fa13b.Core.2ae41910127325bc"(ptr %a, ptr %b), !dbg !78
// CHECK:STDOUT:   ret i1 %Optional.as.OrderedWith.impl.Greater.call, !dbg !80
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CIsGe.Main(ptr %a, ptr %b) #0 !dbg !82 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.GreaterOrEquivalent.call = call i1 @"_CGreaterOrEquivalent.Optional.5cc57aaa5e35eede.Core:OrderedWith.b7e5ef61f76fa13b.Core.2ae41910127325bc"(ptr %a, ptr %b), !dbg !89
// CHECK:STDOUT:   ret i1 %Optional.as.OrderedWith.impl.GreaterOrEquivalent.call, !dbg !91
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.8242e48f93ef210e(ptr %t) #0 !dbg !94 {
// CHECK:STDOUT:   ret void, !dbg !99
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.38552a897eb918eb(ptr %t) #0 !dbg !101 {
// CHECK:STDOUT:   ret void, !dbg !106
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CEqual.Optional.5cc57aaa5e35eede.Core:EqWith.b7e5ef61f76fa13b.Core.534d544007193398"(ptr %self, ptr %other) #0 !dbg !111 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.787b67b8b3ba12b7(ptr %self), !dbg !118
// CHECK:STDOUT:   %2 = call i1 @_CHasValue.Optional.Core.787b67b8b3ba12b7(ptr %other), !dbg !121
// CHECK:STDOUT:   %3 = icmp ne i1 %1, %2, !dbg !118
// CHECK:STDOUT:   br i1 %3, label %4, label %5, !dbg !122
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   ret i1 false, !dbg !123
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %0
// CHECK:STDOUT:   %6 = call i1 @_CHasValue.Optional.Core.787b67b8b3ba12b7(ptr %self), !dbg !124
// CHECK:STDOUT:   %7 = xor i1 %6, true, !dbg !125
// CHECK:STDOUT:   br i1 %7, label %8, label %9, !dbg !126
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %5
// CHECK:STDOUT:   ret i1 true, !dbg !127
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %5
// CHECK:STDOUT:   %10 = call i1 @"_CPayloadEqual.DefaultOptionalStorage.4b6044a32fa040fc.Core:OptionalStorageEq.0bf840d4c3f06316.Core.033f87c5f42a0567"(ptr %self, ptr %other), !dbg !130
// CHECK:STDOUT:   ret i1 %10, !dbg !131
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CNotEqual.Optional.5cc57aaa5e35eede.Core:EqWith.b7e5ef61f76fa13b.Core.534d544007193398"(ptr %self, ptr %other) #0 !dbg !133 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.787b67b8b3ba12b7(ptr %self), !dbg !140
// CHECK:STDOUT:   %2 = call i1 @_CHasValue.Optional.Core.787b67b8b3ba12b7(ptr %other), !dbg !141
// CHECK:STDOUT:   %3 = icmp ne i1 %1, %2, !dbg !140
// CHECK:STDOUT:   br i1 %3, label %4, label %5, !dbg !142
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   ret i1 true, !dbg !143
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %0
// CHECK:STDOUT:   %6 = call i1 @_CHasValue.Optional.Core.787b67b8b3ba12b7(ptr %self), !dbg !144
// CHECK:STDOUT:   %7 = xor i1 %6, true, !dbg !145
// CHECK:STDOUT:   br i1 %7, label %8, label %9, !dbg !146
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %5
// CHECK:STDOUT:   ret i1 false, !dbg !147
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %5
// CHECK:STDOUT:   %10 = call i1 @"_CPayloadNotEqual.DefaultOptionalStorage.4b6044a32fa040fc.Core:OptionalStorageEq.0bf840d4c3f06316.Core.033f87c5f42a0567"(ptr %self, ptr %other), !dbg !150
// CHECK:STDOUT:   ret i1 %10, !dbg !151
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CLess.Optional.5cc57aaa5e35eede.Core:OrderedWith.b7e5ef61f76fa13b.Core.2ae41910127325bc"(ptr %self, ptr %other) #0 !dbg !153 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.787b67b8b3ba12b7(ptr %other), !dbg !160
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !161
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !162
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   ret i1 false, !dbg !163
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %5 = call i1 @_CHasValue.Optional.Core.787b67b8b3ba12b7(ptr %self), !dbg !164
// CHECK:STDOUT:   %6 = xor i1 %5, true, !dbg !165
// CHECK:STDOUT:   br i1 %6, label %7, label %8, !dbg !166
// CHECK:STDOUT:
// CHECK:STDOUT: 7:                                                ; preds = %4
// CHECK:STDOUT:   ret i1 true, !dbg !167
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %4
// CHECK:STDOUT:   %9 = call i1 @"_CPayloadLess.DefaultOptionalStorage.4b6044a32fa040fc.Core:OptionalStorageOrdered.06bd88a6b38b0e3b.Core.4769ca7874f60b76"(ptr %self, ptr %other), !dbg !170
// CHECK:STDOUT:   ret i1 %9, !dbg !171
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CLessOrEquivalent.Optional.5cc57aaa5e35eede.Core:OrderedWith.b7e5ef61f76fa13b.Core.2ae41910127325bc"(ptr %self, ptr %other) #0 !dbg !173 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.787b67b8b3ba12b7(ptr %self), !dbg !180
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !181
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !182
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   ret i1 true, !dbg !183
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %5 = call i1 @_CHasValue.Optional.Core.787b67b8b3ba12b7(ptr %other), !dbg !184
// CHECK:STDOUT:   %6 = xor i1 %5, true, !dbg !185
// CHECK:STDOUT:   br i1 %6, label %7, label %8, !dbg !186
// CHECK:STDOUT:
// CHECK:STDOUT: 7:                                                ; preds = %4
// CHECK:STDOUT:   ret i1 false, !dbg !187
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %4
// CHECK:STDOUT:   %9 = call i1 @"_CPayloadLessOrEquivalent.DefaultOptionalStorage.4b6044a32fa040fc.Core:OptionalStorageOrdered.06bd88a6b38b0e3b.Core.4769ca7874f60b76"(ptr %self, ptr %other), !dbg !190
// CHECK:STDOUT:   ret i1 %9, !dbg !191
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CGreater.Optional.5cc57aaa5e35eede.Core:OrderedWith.b7e5ef61f76fa13b.Core.2ae41910127325bc"(ptr %self, ptr %other) #0 !dbg !193 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.787b67b8b3ba12b7(ptr %self), !dbg !200
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !201
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !202
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   ret i1 false, !dbg !203
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %5 = call i1 @_CHasValue.Optional.Core.787b67b8b3ba12b7(ptr %other), !dbg !204
// CHECK:STDOUT:   %6 = xor i1 %5, true, !dbg !205
// CHECK:STDOUT:   br i1 %6, label %7, label %8, !dbg !206
// CHECK:STDOUT:
// CHECK:STDOUT: 7:                                                ; preds = %4
// CHECK:STDOUT:   ret i1 true, !dbg !207
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %4
// CHECK:STDOUT:   %9 = call i1 @"_CPayloadGreater.DefaultOptionalStorage.4b6044a32fa040fc.Core:OptionalStorageOrdered.06bd88a6b38b0e3b.Core.4769ca7874f60b76"(ptr %self, ptr %other), !dbg !210
// CHECK:STDOUT:   ret i1 %9, !dbg !211
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CGreaterOrEquivalent.Optional.5cc57aaa5e35eede.Core:OrderedWith.b7e5ef61f76fa13b.Core.2ae41910127325bc"(ptr %self, ptr %other) #0 !dbg !213 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.787b67b8b3ba12b7(ptr %other), !dbg !220
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !221
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !222
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   ret i1 true, !dbg !223
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %5 = call i1 @_CHasValue.Optional.Core.787b67b8b3ba12b7(ptr %self), !dbg !224
// CHECK:STDOUT:   %6 = xor i1 %5, true, !dbg !225
// CHECK:STDOUT:   br i1 %6, label %7, label %8, !dbg !226
// CHECK:STDOUT:
// CHECK:STDOUT: 7:                                                ; preds = %4
// CHECK:STDOUT:   ret i1 false, !dbg !227
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %4
// CHECK:STDOUT:   %9 = call i1 @"_CPayloadGreaterOrEquivalent.DefaultOptionalStorage.4b6044a32fa040fc.Core:OptionalStorageOrdered.06bd88a6b38b0e3b.Core.4769ca7874f60b76"(ptr %self, ptr %other), !dbg !230
// CHECK:STDOUT:   ret i1 %9, !dbg !231
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CHasValue.Optional.Core.787b67b8b3ba12b7(ptr %self) #0 !dbg !233 {
// CHECK:STDOUT:   %1 = call i1 @"_CHas.c1cc3e41344c17ec:OptionalStorage.Core.de74407914bccca6"(ptr %self), !dbg !239
// CHECK:STDOUT:   ret i1 %1, !dbg !240
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CPayloadEqual.DefaultOptionalStorage.4b6044a32fa040fc.Core:OptionalStorageEq.0bf840d4c3f06316.Core.033f87c5f42a0567"(ptr %a, ptr %b) #0 !dbg !242 {
// CHECK:STDOUT:   %value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %a, i32 0, i32 0, !dbg !249
// CHECK:STDOUT:   %1 = load i32, ptr %value, align 4, !dbg !249
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw <{ i32, i1 }>, ptr %b, i32 0, i32 0, !dbg !250
// CHECK:STDOUT:   %2 = load i32, ptr %value1, align 4, !dbg !250
// CHECK:STDOUT:   %3 = icmp eq i32 %1, %2, !dbg !251
// CHECK:STDOUT:   ret i1 %3, !dbg !252
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CPayloadNotEqual.DefaultOptionalStorage.4b6044a32fa040fc.Core:OptionalStorageEq.0bf840d4c3f06316.Core.033f87c5f42a0567"(ptr %a, ptr %b) #0 !dbg !254 {
// CHECK:STDOUT:   %value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %a, i32 0, i32 0, !dbg !261
// CHECK:STDOUT:   %1 = load i32, ptr %value, align 4, !dbg !261
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw <{ i32, i1 }>, ptr %b, i32 0, i32 0, !dbg !262
// CHECK:STDOUT:   %2 = load i32, ptr %value1, align 4, !dbg !262
// CHECK:STDOUT:   %3 = icmp ne i32 %1, %2, !dbg !263
// CHECK:STDOUT:   ret i1 %3, !dbg !264
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CPayloadLess.DefaultOptionalStorage.4b6044a32fa040fc.Core:OptionalStorageOrdered.06bd88a6b38b0e3b.Core.4769ca7874f60b76"(ptr %a, ptr %b) #0 !dbg !266 {
// CHECK:STDOUT:   %value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %a, i32 0, i32 0, !dbg !273
// CHECK:STDOUT:   %1 = load i32, ptr %value, align 4, !dbg !273
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw <{ i32, i1 }>, ptr %b, i32 0, i32 0, !dbg !274
// CHECK:STDOUT:   %2 = load i32, ptr %value1, align 4, !dbg !274
// CHECK:STDOUT:   %3 = icmp slt i32 %1, %2, !dbg !275
// CHECK:STDOUT:   ret i1 %3, !dbg !276
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CPayloadLessOrEquivalent.DefaultOptionalStorage.4b6044a32fa040fc.Core:OptionalStorageOrdered.06bd88a6b38b0e3b.Core.4769ca7874f60b76"(ptr %a, ptr %b) #0 !dbg !278 {
// CHECK:STDOUT:   %value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %a, i32 0, i32 0, !dbg !285
// CHECK:STDOUT:   %1 = load i32, ptr %value, align 4, !dbg !285
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw <{ i32, i1 }>, ptr %b, i32 0, i32 0, !dbg !286
// CHECK:STDOUT:   %2 = load i32, ptr %value1, align 4, !dbg !286
// CHECK:STDOUT:   %3 = icmp sle i32 %1, %2, !dbg !287
// CHECK:STDOUT:   ret i1 %3, !dbg !288
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CPayloadGreater.DefaultOptionalStorage.4b6044a32fa040fc.Core:OptionalStorageOrdered.06bd88a6b38b0e3b.Core.4769ca7874f60b76"(ptr %a, ptr %b) #0 !dbg !290 {
// CHECK:STDOUT:   %value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %a, i32 0, i32 0, !dbg !297
// CHECK:STDOUT:   %1 = load i32, ptr %value, align 4, !dbg !297
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw <{ i32, i1 }>, ptr %b, i32 0, i32 0, !dbg !298
// CHECK:STDOUT:   %2 = load i32, ptr %value1, align 4, !dbg !298
// CHECK:STDOUT:   %3 = icmp sgt i32 %1, %2, !dbg !299
// CHECK:STDOUT:   ret i1 %3, !dbg !300
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CPayloadGreaterOrEquivalent.DefaultOptionalStorage.4b6044a32fa040fc.Core:OptionalStorageOrdered.06bd88a6b38b0e3b.Core.4769ca7874f60b76"(ptr %a, ptr %b) #0 !dbg !302 {
// CHECK:STDOUT:   %value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %a, i32 0, i32 0, !dbg !309
// CHECK:STDOUT:   %1 = load i32, ptr %value, align 4, !dbg !309
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw <{ i32, i1 }>, ptr %b, i32 0, i32 0, !dbg !310
// CHECK:STDOUT:   %2 = load i32, ptr %value1, align 4, !dbg !310
// CHECK:STDOUT:   %3 = icmp sge i32 %1, %2, !dbg !311
// CHECK:STDOUT:   ret i1 %3, !dbg !312
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CHas.c1cc3e41344c17ec:OptionalStorage.Core.de74407914bccca6"(ptr %value) #0 !dbg !314 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw <{ i32, i1 }>, ptr %value, i32 0, i32 1, !dbg !319
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !319
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !319
// CHECK:STDOUT:   ret i1 %2, !dbg !320
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.8242e48f93ef210e, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.38552a897eb918eb, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CHasValue.Optional.Core.787b67b8b3ba12b7, { 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "compare.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{null, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!7, !7, !7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !13 = distinct !DISubprogram(name: "Op", linkageName: "_COp.b3126fe3b97d1b85:core.SubobjectDestroy.Core", scope: null, file: !12, line: 149, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !16)
// CHECK:STDOUT: !14 = !DILocalVariable(arg: 1, scope: !13, type: !7)
// CHECK:STDOUT: !15 = !DILocation(line: 149, column: 19, scope: !13)
// CHECK:STDOUT: !16 = !{!14}
// CHECK:STDOUT: !17 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6f1424a1f3fc4182:core.SubobjectDestroy.Core", scope: null, file: !12, line: 149, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !22)
// CHECK:STDOUT: !18 = !DILocalVariable(arg: 1, scope: !17, type: !7)
// CHECK:STDOUT: !19 = !DILocation(line: 149, column: 19, scope: !17)
// CHECK:STDOUT: !20 = !{null, !6}
// CHECK:STDOUT: !21 = !DISubroutineType(types: !20)
// CHECK:STDOUT: !22 = !{!18}
// CHECK:STDOUT: !23 = distinct !DISubprogram(name: "Op", linkageName: "_COp.af28a2b9e8fe42a8:core.SubobjectDestroy.Core", scope: null, file: !12, line: 149, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !26)
// CHECK:STDOUT: !24 = !DILocalVariable(arg: 1, scope: !23, type: !7)
// CHECK:STDOUT: !25 = !DILocation(line: 149, column: 19, scope: !23)
// CHECK:STDOUT: !26 = !{!24}
// CHECK:STDOUT: !27 = distinct !DISubprogram(name: "IsEq", linkageName: "_CIsEq.Main", scope: null, file: !4, line: 17, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !37)
// CHECK:STDOUT: !28 = !DILocalVariable(arg: 1, scope: !27, type: !7)
// CHECK:STDOUT: !29 = !DILocalVariable(arg: 2, scope: !27, type: !7)
// CHECK:STDOUT: !34 = !DILocation(line: 17, column: 72, scope: !27)
// CHECK:STDOUT: !36 = !DILocation(line: 17, column: 65, scope: !27)
// CHECK:STDOUT: !37 = !{!28, !29}
// CHECK:STDOUT: !38 = distinct !DISubprogram(name: "IsNe", linkageName: "_CIsNe.Main", scope: null, file: !4, line: 18, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !48)
// CHECK:STDOUT: !39 = !DILocalVariable(arg: 1, scope: !38, type: !7)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 2, scope: !38, type: !7)
// CHECK:STDOUT: !45 = !DILocation(line: 18, column: 72, scope: !38)
// CHECK:STDOUT: !47 = !DILocation(line: 18, column: 65, scope: !38)
// CHECK:STDOUT: !48 = !{!39, !40}
// CHECK:STDOUT: !49 = distinct !DISubprogram(name: "IsLt", linkageName: "_CIsLt.Main", scope: null, file: !4, line: 19, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !59)
// CHECK:STDOUT: !50 = !DILocalVariable(arg: 1, scope: !49, type: !7)
// CHECK:STDOUT: !51 = !DILocalVariable(arg: 2, scope: !49, type: !7)
// CHECK:STDOUT: !56 = !DILocation(line: 19, column: 72, scope: !49)
// CHECK:STDOUT: !58 = !DILocation(line: 19, column: 65, scope: !49)
// CHECK:STDOUT: !59 = !{!50, !51}
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "IsLe", linkageName: "_CIsLe.Main", scope: null, file: !4, line: 20, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !70)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !7)
// CHECK:STDOUT: !62 = !DILocalVariable(arg: 2, scope: !60, type: !7)
// CHECK:STDOUT: !67 = !DILocation(line: 20, column: 72, scope: !60)
// CHECK:STDOUT: !69 = !DILocation(line: 20, column: 65, scope: !60)
// CHECK:STDOUT: !70 = !{!61, !62}
// CHECK:STDOUT: !71 = distinct !DISubprogram(name: "IsGt", linkageName: "_CIsGt.Main", scope: null, file: !4, line: 21, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !81)
// CHECK:STDOUT: !72 = !DILocalVariable(arg: 1, scope: !71, type: !7)
// CHECK:STDOUT: !73 = !DILocalVariable(arg: 2, scope: !71, type: !7)
// CHECK:STDOUT: !78 = !DILocation(line: 21, column: 72, scope: !71)
// CHECK:STDOUT: !80 = !DILocation(line: 21, column: 65, scope: !71)
// CHECK:STDOUT: !81 = !{!72, !73}
// CHECK:STDOUT: !82 = distinct !DISubprogram(name: "IsGe", linkageName: "_CIsGe.Main", scope: null, file: !4, line: 22, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !92)
// CHECK:STDOUT: !83 = !DILocalVariable(arg: 1, scope: !82, type: !7)
// CHECK:STDOUT: !84 = !DILocalVariable(arg: 2, scope: !82, type: !7)
// CHECK:STDOUT: !89 = !DILocation(line: 22, column: 72, scope: !82)
// CHECK:STDOUT: !91 = !DILocation(line: 22, column: 65, scope: !82)
// CHECK:STDOUT: !92 = !{!83, !84}
// CHECK:STDOUT: !93 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !94 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.8242e48f93ef210e", scope: null, file: !93, line: 36, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !100)
// CHECK:STDOUT: !95 = !DILocalVariable(arg: 1, scope: !94, type: !7)
// CHECK:STDOUT: !99 = !DILocation(line: 36, column: 1, scope: !94)
// CHECK:STDOUT: !100 = !{!95}
// CHECK:STDOUT: !101 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.38552a897eb918eb", scope: null, file: !93, line: 36, type: !21, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !107)
// CHECK:STDOUT: !102 = !DILocalVariable(arg: 1, scope: !101, type: !6)
// CHECK:STDOUT: !106 = !DILocation(line: 36, column: 1, scope: !101)
// CHECK:STDOUT: !107 = !{!102}
// CHECK:STDOUT: !111 = distinct !DISubprogram(name: "Equal", linkageName: "_CEqual.Optional.5cc57aaa5e35eede.Core:EqWith.b7e5ef61f76fa13b.Core.534d544007193398", scope: null, file: !12, line: 282, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !132)
// CHECK:STDOUT: !112 = !DILocalVariable(arg: 1, scope: !111, type: !7)
// CHECK:STDOUT: !113 = !DILocalVariable(arg: 2, scope: !111, type: !7)
// CHECK:STDOUT: !118 = !DILocation(line: 283, column: 9, scope: !111)
// CHECK:STDOUT: !119 = !{!7, !7}
// CHECK:STDOUT: !120 = !DISubroutineType(types: !119)
// CHECK:STDOUT: !121 = !DILocation(line: 283, column: 28, scope: !111)
// CHECK:STDOUT: !122 = !DILocation(line: 283, column: 8, scope: !111)
// CHECK:STDOUT: !123 = !DILocation(line: 284, column: 7, scope: !111)
// CHECK:STDOUT: !124 = !DILocation(line: 286, column: 13, scope: !111)
// CHECK:STDOUT: !125 = !DILocation(line: 286, column: 9, scope: !111)
// CHECK:STDOUT: !126 = !DILocation(line: 286, column: 8, scope: !111)
// CHECK:STDOUT: !127 = !DILocation(line: 287, column: 7, scope: !111)
// CHECK:STDOUT: !130 = !DILocation(line: 289, column: 12, scope: !111)
// CHECK:STDOUT: !131 = !DILocation(line: 289, column: 5, scope: !111)
// CHECK:STDOUT: !132 = !{!112, !113}
// CHECK:STDOUT: !133 = distinct !DISubprogram(name: "NotEqual", linkageName: "_CNotEqual.Optional.5cc57aaa5e35eede.Core:EqWith.b7e5ef61f76fa13b.Core.534d544007193398", scope: null, file: !12, line: 292, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !152)
// CHECK:STDOUT: !134 = !DILocalVariable(arg: 1, scope: !133, type: !7)
// CHECK:STDOUT: !135 = !DILocalVariable(arg: 2, scope: !133, type: !7)
// CHECK:STDOUT: !140 = !DILocation(line: 293, column: 9, scope: !133)
// CHECK:STDOUT: !141 = !DILocation(line: 293, column: 28, scope: !133)
// CHECK:STDOUT: !142 = !DILocation(line: 293, column: 8, scope: !133)
// CHECK:STDOUT: !143 = !DILocation(line: 294, column: 7, scope: !133)
// CHECK:STDOUT: !144 = !DILocation(line: 296, column: 13, scope: !133)
// CHECK:STDOUT: !145 = !DILocation(line: 296, column: 9, scope: !133)
// CHECK:STDOUT: !146 = !DILocation(line: 296, column: 8, scope: !133)
// CHECK:STDOUT: !147 = !DILocation(line: 297, column: 7, scope: !133)
// CHECK:STDOUT: !150 = !DILocation(line: 299, column: 12, scope: !133)
// CHECK:STDOUT: !151 = !DILocation(line: 299, column: 5, scope: !133)
// CHECK:STDOUT: !152 = !{!134, !135}
// CHECK:STDOUT: !153 = distinct !DISubprogram(name: "Less", linkageName: "_CLess.Optional.5cc57aaa5e35eede.Core:OrderedWith.b7e5ef61f76fa13b.Core.2ae41910127325bc", scope: null, file: !12, line: 306, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !172)
// CHECK:STDOUT: !154 = !DILocalVariable(arg: 1, scope: !153, type: !7)
// CHECK:STDOUT: !155 = !DILocalVariable(arg: 2, scope: !153, type: !7)
// CHECK:STDOUT: !160 = !DILocation(line: 307, column: 13, scope: !153)
// CHECK:STDOUT: !161 = !DILocation(line: 307, column: 9, scope: !153)
// CHECK:STDOUT: !162 = !DILocation(line: 307, column: 8, scope: !153)
// CHECK:STDOUT: !163 = !DILocation(line: 308, column: 7, scope: !153)
// CHECK:STDOUT: !164 = !DILocation(line: 310, column: 13, scope: !153)
// CHECK:STDOUT: !165 = !DILocation(line: 310, column: 9, scope: !153)
// CHECK:STDOUT: !166 = !DILocation(line: 310, column: 8, scope: !153)
// CHECK:STDOUT: !167 = !DILocation(line: 311, column: 7, scope: !153)
// CHECK:STDOUT: !170 = !DILocation(line: 313, column: 12, scope: !153)
// CHECK:STDOUT: !171 = !DILocation(line: 313, column: 5, scope: !153)
// CHECK:STDOUT: !172 = !{!154, !155}
// CHECK:STDOUT: !173 = distinct !DISubprogram(name: "LessOrEquivalent", linkageName: "_CLessOrEquivalent.Optional.5cc57aaa5e35eede.Core:OrderedWith.b7e5ef61f76fa13b.Core.2ae41910127325bc", scope: null, file: !12, line: 316, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !192)
// CHECK:STDOUT: !174 = !DILocalVariable(arg: 1, scope: !173, type: !7)
// CHECK:STDOUT: !175 = !DILocalVariable(arg: 2, scope: !173, type: !7)
// CHECK:STDOUT: !180 = !DILocation(line: 317, column: 13, scope: !173)
// CHECK:STDOUT: !181 = !DILocation(line: 317, column: 9, scope: !173)
// CHECK:STDOUT: !182 = !DILocation(line: 317, column: 8, scope: !173)
// CHECK:STDOUT: !183 = !DILocation(line: 318, column: 7, scope: !173)
// CHECK:STDOUT: !184 = !DILocation(line: 320, column: 13, scope: !173)
// CHECK:STDOUT: !185 = !DILocation(line: 320, column: 9, scope: !173)
// CHECK:STDOUT: !186 = !DILocation(line: 320, column: 8, scope: !173)
// CHECK:STDOUT: !187 = !DILocation(line: 321, column: 7, scope: !173)
// CHECK:STDOUT: !190 = !DILocation(line: 323, column: 12, scope: !173)
// CHECK:STDOUT: !191 = !DILocation(line: 323, column: 5, scope: !173)
// CHECK:STDOUT: !192 = !{!174, !175}
// CHECK:STDOUT: !193 = distinct !DISubprogram(name: "Greater", linkageName: "_CGreater.Optional.5cc57aaa5e35eede.Core:OrderedWith.b7e5ef61f76fa13b.Core.2ae41910127325bc", scope: null, file: !12, line: 326, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !212)
// CHECK:STDOUT: !194 = !DILocalVariable(arg: 1, scope: !193, type: !7)
// CHECK:STDOUT: !195 = !DILocalVariable(arg: 2, scope: !193, type: !7)
// CHECK:STDOUT: !200 = !DILocation(line: 327, column: 13, scope: !193)
// CHECK:STDOUT: !201 = !DILocation(line: 327, column: 9, scope: !193)
// CHECK:STDOUT: !202 = !DILocation(line: 327, column: 8, scope: !193)
// CHECK:STDOUT: !203 = !DILocation(line: 328, column: 7, scope: !193)
// CHECK:STDOUT: !204 = !DILocation(line: 330, column: 13, scope: !193)
// CHECK:STDOUT: !205 = !DILocation(line: 330, column: 9, scope: !193)
// CHECK:STDOUT: !206 = !DILocation(line: 330, column: 8, scope: !193)
// CHECK:STDOUT: !207 = !DILocation(line: 331, column: 7, scope: !193)
// CHECK:STDOUT: !210 = !DILocation(line: 333, column: 12, scope: !193)
// CHECK:STDOUT: !211 = !DILocation(line: 333, column: 5, scope: !193)
// CHECK:STDOUT: !212 = !{!194, !195}
// CHECK:STDOUT: !213 = distinct !DISubprogram(name: "GreaterOrEquivalent", linkageName: "_CGreaterOrEquivalent.Optional.5cc57aaa5e35eede.Core:OrderedWith.b7e5ef61f76fa13b.Core.2ae41910127325bc", scope: null, file: !12, line: 336, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !232)
// CHECK:STDOUT: !214 = !DILocalVariable(arg: 1, scope: !213, type: !7)
// CHECK:STDOUT: !215 = !DILocalVariable(arg: 2, scope: !213, type: !7)
// CHECK:STDOUT: !220 = !DILocation(line: 337, column: 13, scope: !213)
// CHECK:STDOUT: !221 = !DILocation(line: 337, column: 9, scope: !213)
// CHECK:STDOUT: !222 = !DILocation(line: 337, column: 8, scope: !213)
// CHECK:STDOUT: !223 = !DILocation(line: 338, column: 7, scope: !213)
// CHECK:STDOUT: !224 = !DILocation(line: 340, column: 13, scope: !213)
// CHECK:STDOUT: !225 = !DILocation(line: 340, column: 9, scope: !213)
// CHECK:STDOUT: !226 = !DILocation(line: 340, column: 8, scope: !213)
// CHECK:STDOUT: !227 = !DILocation(line: 341, column: 7, scope: !213)
// CHECK:STDOUT: !230 = !DILocation(line: 343, column: 12, scope: !213)
// CHECK:STDOUT: !231 = !DILocation(line: 343, column: 5, scope: !213)
// CHECK:STDOUT: !232 = !{!214, !215}
// CHECK:STDOUT: !233 = distinct !DISubprogram(name: "HasValue", linkageName: "_CHasValue.Optional.Core.787b67b8b3ba12b7", scope: null, file: !12, line: 37, type: !120, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !241)
// CHECK:STDOUT: !234 = !DILocalVariable(arg: 1, scope: !233, type: !7)
// CHECK:STDOUT: !239 = !DILocation(line: 38, column: 12, scope: !233)
// CHECK:STDOUT: !240 = !DILocation(line: 38, column: 5, scope: !233)
// CHECK:STDOUT: !241 = !{!234}
// CHECK:STDOUT: !242 = distinct !DISubprogram(name: "PayloadEqual", linkageName: "_CPayloadEqual.DefaultOptionalStorage.4b6044a32fa040fc.Core:OptionalStorageEq.0bf840d4c3f06316.Core.033f87c5f42a0567", scope: null, file: !12, line: 236, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !253)
// CHECK:STDOUT: !243 = !DILocalVariable(arg: 1, scope: !242, type: !7)
// CHECK:STDOUT: !244 = !DILocalVariable(arg: 2, scope: !242, type: !7)
// CHECK:STDOUT: !249 = !DILocation(line: 237, column: 13, scope: !242)
// CHECK:STDOUT: !250 = !DILocation(line: 237, column: 38, scope: !242)
// CHECK:STDOUT: !251 = !DILocation(line: 237, column: 12, scope: !242)
// CHECK:STDOUT: !252 = !DILocation(line: 237, column: 5, scope: !242)
// CHECK:STDOUT: !253 = !{!243, !244}
// CHECK:STDOUT: !254 = distinct !DISubprogram(name: "PayloadNotEqual", linkageName: "_CPayloadNotEqual.DefaultOptionalStorage.4b6044a32fa040fc.Core:OptionalStorageEq.0bf840d4c3f06316.Core.033f87c5f42a0567", scope: null, file: !12, line: 239, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !265)
// CHECK:STDOUT: !255 = !DILocalVariable(arg: 1, scope: !254, type: !7)
// CHECK:STDOUT: !256 = !DILocalVariable(arg: 2, scope: !254, type: !7)
// CHECK:STDOUT: !261 = !DILocation(line: 240, column: 13, scope: !254)
// CHECK:STDOUT: !262 = !DILocation(line: 240, column: 38, scope: !254)
// CHECK:STDOUT: !263 = !DILocation(line: 240, column: 12, scope: !254)
// CHECK:STDOUT: !264 = !DILocation(line: 240, column: 5, scope: !254)
// CHECK:STDOUT: !265 = !{!255, !256}
// CHECK:STDOUT: !266 = distinct !DISubprogram(name: "PayloadLess", linkageName: "_CPayloadLess.DefaultOptionalStorage.4b6044a32fa040fc.Core:OptionalStorageOrdered.06bd88a6b38b0e3b.Core.4769ca7874f60b76", scope: null, file: !12, line: 266, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !277)
// CHECK:STDOUT: !267 = !DILocalVariable(arg: 1, scope: !266, type: !7)
// CHECK:STDOUT: !268 = !DILocalVariable(arg: 2, scope: !266, type: !7)
// CHECK:STDOUT: !273 = !DILocation(line: 267, column: 13, scope: !266)
// CHECK:STDOUT: !274 = !DILocation(line: 267, column: 37, scope: !266)
// CHECK:STDOUT: !275 = !DILocation(line: 267, column: 12, scope: !266)
// CHECK:STDOUT: !276 = !DILocation(line: 267, column: 5, scope: !266)
// CHECK:STDOUT: !277 = !{!267, !268}
// CHECK:STDOUT: !278 = distinct !DISubprogram(name: "PayloadLessOrEquivalent", linkageName: "_CPayloadLessOrEquivalent.DefaultOptionalStorage.4b6044a32fa040fc.Core:OptionalStorageOrdered.06bd88a6b38b0e3b.Core.4769ca7874f60b76", scope: null, file: !12, line: 269, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !289)
// CHECK:STDOUT: !279 = !DILocalVariable(arg: 1, scope: !278, type: !7)
// CHECK:STDOUT: !280 = !DILocalVariable(arg: 2, scope: !278, type: !7)
// CHECK:STDOUT: !285 = !DILocation(line: 270, column: 13, scope: !278)
// CHECK:STDOUT: !286 = !DILocation(line: 270, column: 38, scope: !278)
// CHECK:STDOUT: !287 = !DILocation(line: 270, column: 12, scope: !278)
// CHECK:STDOUT: !288 = !DILocation(line: 270, column: 5, scope: !278)
// CHECK:STDOUT: !289 = !{!279, !280}
// CHECK:STDOUT: !290 = distinct !DISubprogram(name: "PayloadGreater", linkageName: "_CPayloadGreater.DefaultOptionalStorage.4b6044a32fa040fc.Core:OptionalStorageOrdered.06bd88a6b38b0e3b.Core.4769ca7874f60b76", scope: null, file: !12, line: 272, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !301)
// CHECK:STDOUT: !291 = !DILocalVariable(arg: 1, scope: !290, type: !7)
// CHECK:STDOUT: !292 = !DILocalVariable(arg: 2, scope: !290, type: !7)
// CHECK:STDOUT: !297 = !DILocation(line: 273, column: 13, scope: !290)
// CHECK:STDOUT: !298 = !DILocation(line: 273, column: 37, scope: !290)
// CHECK:STDOUT: !299 = !DILocation(line: 273, column: 12, scope: !290)
// CHECK:STDOUT: !300 = !DILocation(line: 273, column: 5, scope: !290)
// CHECK:STDOUT: !301 = !{!291, !292}
// CHECK:STDOUT: !302 = distinct !DISubprogram(name: "PayloadGreaterOrEquivalent", linkageName: "_CPayloadGreaterOrEquivalent.DefaultOptionalStorage.4b6044a32fa040fc.Core:OptionalStorageOrdered.06bd88a6b38b0e3b.Core.4769ca7874f60b76", scope: null, file: !12, line: 275, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !313)
// CHECK:STDOUT: !303 = !DILocalVariable(arg: 1, scope: !302, type: !7)
// CHECK:STDOUT: !304 = !DILocalVariable(arg: 2, scope: !302, type: !7)
// CHECK:STDOUT: !309 = !DILocation(line: 276, column: 13, scope: !302)
// CHECK:STDOUT: !310 = !DILocation(line: 276, column: 38, scope: !302)
// CHECK:STDOUT: !311 = !DILocation(line: 276, column: 12, scope: !302)
// CHECK:STDOUT: !312 = !DILocation(line: 276, column: 5, scope: !302)
// CHECK:STDOUT: !313 = !{!303, !304}
// CHECK:STDOUT: !314 = distinct !DISubprogram(name: "Has", linkageName: "_CHas.c1cc3e41344c17ec:OptionalStorage.Core.de74407914bccca6", scope: null, file: !12, line: 166, type: !120, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !321)
// CHECK:STDOUT: !315 = !DILocalVariable(arg: 1, scope: !314, type: !7)
// CHECK:STDOUT: !319 = !DILocation(line: 167, column: 12, scope: !314)
// CHECK:STDOUT: !320 = !DILocation(line: 167, column: 5, scope: !314)
// CHECK:STDOUT: !321 = !{!315}
// CHECK:STDOUT:
