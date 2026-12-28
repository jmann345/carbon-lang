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
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CIsEq.Main(ptr %a, ptr %b) #0 !dbg !10 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Optional.as.EqWith.impl.Equal.call = call i1 @"_CEqual.Optional.0eca629146ea0bee.Core:EqWith.b3a63cb1dcd6692e.Core.92c18a888b9ee11a"(ptr %a, ptr %b), !dbg !17
// CHECK:STDOUT:   ret i1 %Optional.as.EqWith.impl.Equal.call, !dbg !19
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CIsNe.Main(ptr %a, ptr %b) #0 !dbg !21 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Optional.as.EqWith.impl.NotEqual.call = call i1 @"_CNotEqual.Optional.0eca629146ea0bee.Core:EqWith.b3a63cb1dcd6692e.Core.92c18a888b9ee11a"(ptr %a, ptr %b), !dbg !28
// CHECK:STDOUT:   ret i1 %Optional.as.EqWith.impl.NotEqual.call, !dbg !30
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CIsLt.Main(ptr %a, ptr %b) #0 !dbg !32 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Less.call = call i1 @"_CLess.Optional.da39680c4ca2946f.Core:OrderedWith.806bb723f80751d5.Core.8d85513875ec1c46"(ptr %a, ptr %b), !dbg !39
// CHECK:STDOUT:   ret i1 %Optional.as.OrderedWith.impl.Less.call, !dbg !41
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CIsLe.Main(ptr %a, ptr %b) #0 !dbg !43 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.LessOrEquivalent.call = call i1 @"_CLessOrEquivalent.Optional.da39680c4ca2946f.Core:OrderedWith.806bb723f80751d5.Core.8d85513875ec1c46"(ptr %a, ptr %b), !dbg !50
// CHECK:STDOUT:   ret i1 %Optional.as.OrderedWith.impl.LessOrEquivalent.call, !dbg !52
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CIsGt.Main(ptr %a, ptr %b) #0 !dbg !54 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.Greater.call = call i1 @"_CGreater.Optional.da39680c4ca2946f.Core:OrderedWith.806bb723f80751d5.Core.8d85513875ec1c46"(ptr %a, ptr %b), !dbg !61
// CHECK:STDOUT:   ret i1 %Optional.as.OrderedWith.impl.Greater.call, !dbg !63
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CIsGe.Main(ptr %a, ptr %b) #0 !dbg !65 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Optional.as.OrderedWith.impl.GreaterOrEquivalent.call = call i1 @"_CGreaterOrEquivalent.Optional.da39680c4ca2946f.Core:OrderedWith.806bb723f80751d5.Core.8d85513875ec1c46"(ptr %a, ptr %b), !dbg !72
// CHECK:STDOUT:   ret i1 %Optional.as.OrderedWith.impl.GreaterOrEquivalent.call, !dbg !74
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CEqual.Optional.0eca629146ea0bee.Core:EqWith.b3a63cb1dcd6692e.Core.92c18a888b9ee11a"(ptr %self, ptr %other) #0 !dbg !80 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.570528b31440722e(ptr %self), !dbg !87
// CHECK:STDOUT:   %2 = call i1 @_CHasValue.Optional.Core.570528b31440722e(ptr %other), !dbg !90
// CHECK:STDOUT:   %3 = icmp ne i1 %1, %2, !dbg !87
// CHECK:STDOUT:   br i1 %3, label %4, label %5, !dbg !91
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   ret i1 false, !dbg !92
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %0
// CHECK:STDOUT:   %6 = call i1 @_CHasValue.Optional.Core.570528b31440722e(ptr %self), !dbg !93
// CHECK:STDOUT:   %7 = xor i1 %6, true, !dbg !94
// CHECK:STDOUT:   br i1 %7, label %8, label %9, !dbg !95
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %5
// CHECK:STDOUT:   ret i1 true, !dbg !96
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %5
// CHECK:STDOUT:   %10 = call i1 @"_CPayloadEqual.DefaultOptionalStorage.ba9ae71f9ee993f1.68f9170c4cf15aab.Core:OptionalStorageEq.144727c1edb40c05.419b80be3a2ea4da.Core.15cfe7e96c0b0dc8"(ptr %self, ptr %other), !dbg !99
// CHECK:STDOUT:   ret i1 %10, !dbg !100
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CNotEqual.Optional.0eca629146ea0bee.Core:EqWith.b3a63cb1dcd6692e.Core.92c18a888b9ee11a"(ptr %self, ptr %other) #0 !dbg !102 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.570528b31440722e(ptr %self), !dbg !109
// CHECK:STDOUT:   %2 = call i1 @_CHasValue.Optional.Core.570528b31440722e(ptr %other), !dbg !110
// CHECK:STDOUT:   %3 = icmp ne i1 %1, %2, !dbg !109
// CHECK:STDOUT:   br i1 %3, label %4, label %5, !dbg !111
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   ret i1 true, !dbg !112
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %0
// CHECK:STDOUT:   %6 = call i1 @_CHasValue.Optional.Core.570528b31440722e(ptr %self), !dbg !113
// CHECK:STDOUT:   %7 = xor i1 %6, true, !dbg !114
// CHECK:STDOUT:   br i1 %7, label %8, label %9, !dbg !115
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %5
// CHECK:STDOUT:   ret i1 false, !dbg !116
// CHECK:STDOUT:
// CHECK:STDOUT: 9:                                                ; preds = %5
// CHECK:STDOUT:   %10 = call i1 @"_CPayloadNotEqual.DefaultOptionalStorage.ba9ae71f9ee993f1.68f9170c4cf15aab.Core:OptionalStorageEq.144727c1edb40c05.419b80be3a2ea4da.Core.15cfe7e96c0b0dc8"(ptr %self, ptr %other), !dbg !119
// CHECK:STDOUT:   ret i1 %10, !dbg !120
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CLess.Optional.da39680c4ca2946f.Core:OrderedWith.806bb723f80751d5.Core.8d85513875ec1c46"(ptr %self, ptr %other) #0 !dbg !122 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.570528b31440722e(ptr %other), !dbg !129
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !130
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !131
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   ret i1 false, !dbg !132
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %5 = call i1 @_CHasValue.Optional.Core.570528b31440722e(ptr %self), !dbg !133
// CHECK:STDOUT:   %6 = xor i1 %5, true, !dbg !134
// CHECK:STDOUT:   br i1 %6, label %7, label %8, !dbg !135
// CHECK:STDOUT:
// CHECK:STDOUT: 7:                                                ; preds = %4
// CHECK:STDOUT:   ret i1 true, !dbg !136
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %4
// CHECK:STDOUT:   %9 = call i1 @"_CPayloadLess.DefaultOptionalStorage.0ad72bac8df3f492.68f9170c4cf15aab.Core:OptionalStorageOrdered.33c33afabc378d4a.ae67d65f826ef255.Core.d9c1fa65df135ee8"(ptr %self, ptr %other), !dbg !139
// CHECK:STDOUT:   ret i1 %9, !dbg !140
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CLessOrEquivalent.Optional.da39680c4ca2946f.Core:OrderedWith.806bb723f80751d5.Core.8d85513875ec1c46"(ptr %self, ptr %other) #0 !dbg !142 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.570528b31440722e(ptr %self), !dbg !149
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !150
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !151
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   ret i1 true, !dbg !152
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %5 = call i1 @_CHasValue.Optional.Core.570528b31440722e(ptr %other), !dbg !153
// CHECK:STDOUT:   %6 = xor i1 %5, true, !dbg !154
// CHECK:STDOUT:   br i1 %6, label %7, label %8, !dbg !155
// CHECK:STDOUT:
// CHECK:STDOUT: 7:                                                ; preds = %4
// CHECK:STDOUT:   ret i1 false, !dbg !156
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %4
// CHECK:STDOUT:   %9 = call i1 @"_CPayloadLessOrEquivalent.DefaultOptionalStorage.0ad72bac8df3f492.68f9170c4cf15aab.Core:OptionalStorageOrdered.33c33afabc378d4a.ae67d65f826ef255.Core.d9c1fa65df135ee8"(ptr %self, ptr %other), !dbg !159
// CHECK:STDOUT:   ret i1 %9, !dbg !160
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CGreater.Optional.da39680c4ca2946f.Core:OrderedWith.806bb723f80751d5.Core.8d85513875ec1c46"(ptr %self, ptr %other) #0 !dbg !162 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.570528b31440722e(ptr %self), !dbg !169
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !170
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !171
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   ret i1 false, !dbg !172
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %5 = call i1 @_CHasValue.Optional.Core.570528b31440722e(ptr %other), !dbg !173
// CHECK:STDOUT:   %6 = xor i1 %5, true, !dbg !174
// CHECK:STDOUT:   br i1 %6, label %7, label %8, !dbg !175
// CHECK:STDOUT:
// CHECK:STDOUT: 7:                                                ; preds = %4
// CHECK:STDOUT:   ret i1 true, !dbg !176
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %4
// CHECK:STDOUT:   %9 = call i1 @"_CPayloadGreater.DefaultOptionalStorage.0ad72bac8df3f492.68f9170c4cf15aab.Core:OptionalStorageOrdered.33c33afabc378d4a.ae67d65f826ef255.Core.d9c1fa65df135ee8"(ptr %self, ptr %other), !dbg !179
// CHECK:STDOUT:   ret i1 %9, !dbg !180
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CGreaterOrEquivalent.Optional.da39680c4ca2946f.Core:OrderedWith.806bb723f80751d5.Core.8d85513875ec1c46"(ptr %self, ptr %other) #0 !dbg !182 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.570528b31440722e(ptr %other), !dbg !189
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !190
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !191
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   ret i1 true, !dbg !192
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %0
// CHECK:STDOUT:   %5 = call i1 @_CHasValue.Optional.Core.570528b31440722e(ptr %self), !dbg !193
// CHECK:STDOUT:   %6 = xor i1 %5, true, !dbg !194
// CHECK:STDOUT:   br i1 %6, label %7, label %8, !dbg !195
// CHECK:STDOUT:
// CHECK:STDOUT: 7:                                                ; preds = %4
// CHECK:STDOUT:   ret i1 false, !dbg !196
// CHECK:STDOUT:
// CHECK:STDOUT: 8:                                                ; preds = %4
// CHECK:STDOUT:   %9 = call i1 @"_CPayloadGreaterOrEquivalent.DefaultOptionalStorage.0ad72bac8df3f492.68f9170c4cf15aab.Core:OptionalStorageOrdered.33c33afabc378d4a.ae67d65f826ef255.Core.d9c1fa65df135ee8"(ptr %self, ptr %other), !dbg !199
// CHECK:STDOUT:   ret i1 %9, !dbg !200
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CHasValue.Optional.Core.570528b31440722e(ptr %self) #0 !dbg !202 {
// CHECK:STDOUT:   %1 = call i1 @"_CHas.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.5b9adaebc31f2ea5"(ptr %self), !dbg !208
// CHECK:STDOUT:   ret i1 %1, !dbg !209
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CPayloadEqual.DefaultOptionalStorage.ba9ae71f9ee993f1.68f9170c4cf15aab.Core:OptionalStorageEq.144727c1edb40c05.419b80be3a2ea4da.Core.15cfe7e96c0b0dc8"(ptr %a, ptr %b) #0 !dbg !211 {
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %a, i64 0, !dbg !218
// CHECK:STDOUT:   %1 = load i32, ptr %value, align 4, !dbg !218
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw i8, ptr %b, i64 0, !dbg !219
// CHECK:STDOUT:   %2 = load i32, ptr %value1, align 4, !dbg !219
// CHECK:STDOUT:   %3 = icmp eq i32 %1, %2, !dbg !220
// CHECK:STDOUT:   ret i1 %3, !dbg !221
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CPayloadNotEqual.DefaultOptionalStorage.ba9ae71f9ee993f1.68f9170c4cf15aab.Core:OptionalStorageEq.144727c1edb40c05.419b80be3a2ea4da.Core.15cfe7e96c0b0dc8"(ptr %a, ptr %b) #0 !dbg !223 {
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %a, i64 0, !dbg !230
// CHECK:STDOUT:   %1 = load i32, ptr %value, align 4, !dbg !230
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw i8, ptr %b, i64 0, !dbg !231
// CHECK:STDOUT:   %2 = load i32, ptr %value1, align 4, !dbg !231
// CHECK:STDOUT:   %3 = icmp ne i32 %1, %2, !dbg !232
// CHECK:STDOUT:   ret i1 %3, !dbg !233
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CPayloadLess.DefaultOptionalStorage.0ad72bac8df3f492.68f9170c4cf15aab.Core:OptionalStorageOrdered.33c33afabc378d4a.ae67d65f826ef255.Core.d9c1fa65df135ee8"(ptr %a, ptr %b) #0 !dbg !235 {
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %a, i64 0, !dbg !242
// CHECK:STDOUT:   %1 = load i32, ptr %value, align 4, !dbg !242
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw i8, ptr %b, i64 0, !dbg !243
// CHECK:STDOUT:   %2 = load i32, ptr %value1, align 4, !dbg !243
// CHECK:STDOUT:   %3 = icmp slt i32 %1, %2, !dbg !244
// CHECK:STDOUT:   ret i1 %3, !dbg !245
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CPayloadLessOrEquivalent.DefaultOptionalStorage.0ad72bac8df3f492.68f9170c4cf15aab.Core:OptionalStorageOrdered.33c33afabc378d4a.ae67d65f826ef255.Core.d9c1fa65df135ee8"(ptr %a, ptr %b) #0 !dbg !247 {
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %a, i64 0, !dbg !254
// CHECK:STDOUT:   %1 = load i32, ptr %value, align 4, !dbg !254
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw i8, ptr %b, i64 0, !dbg !255
// CHECK:STDOUT:   %2 = load i32, ptr %value1, align 4, !dbg !255
// CHECK:STDOUT:   %3 = icmp sle i32 %1, %2, !dbg !256
// CHECK:STDOUT:   ret i1 %3, !dbg !257
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CPayloadGreater.DefaultOptionalStorage.0ad72bac8df3f492.68f9170c4cf15aab.Core:OptionalStorageOrdered.33c33afabc378d4a.ae67d65f826ef255.Core.d9c1fa65df135ee8"(ptr %a, ptr %b) #0 !dbg !259 {
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %a, i64 0, !dbg !266
// CHECK:STDOUT:   %1 = load i32, ptr %value, align 4, !dbg !266
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw i8, ptr %b, i64 0, !dbg !267
// CHECK:STDOUT:   %2 = load i32, ptr %value1, align 4, !dbg !267
// CHECK:STDOUT:   %3 = icmp sgt i32 %1, %2, !dbg !268
// CHECK:STDOUT:   ret i1 %3, !dbg !269
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CPayloadGreaterOrEquivalent.DefaultOptionalStorage.0ad72bac8df3f492.68f9170c4cf15aab.Core:OptionalStorageOrdered.33c33afabc378d4a.ae67d65f826ef255.Core.d9c1fa65df135ee8"(ptr %a, ptr %b) #0 !dbg !271 {
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %a, i64 0, !dbg !278
// CHECK:STDOUT:   %1 = load i32, ptr %value, align 4, !dbg !278
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw i8, ptr %b, i64 0, !dbg !279
// CHECK:STDOUT:   %2 = load i32, ptr %value1, align 4, !dbg !279
// CHECK:STDOUT:   %3 = icmp sge i32 %1, %2, !dbg !280
// CHECK:STDOUT:   ret i1 %3, !dbg !281
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CHas.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.5b9adaebc31f2ea5"(ptr %value) #0 !dbg !283 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %value, i64 4, !dbg !288
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !288
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !288
// CHECK:STDOUT:   ret i1 %2, !dbg !289
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CHasValue.Optional.Core.570528b31440722e, { 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1, 0 }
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
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = distinct !DISubprogram(name: "IsEq", linkageName: "_CIsEq.Main", scope: null, file: !4, line: 17, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !20)
// CHECK:STDOUT: !11 = !DILocalVariable(arg: 1, scope: !10, type: !7)
// CHECK:STDOUT: !12 = !DILocalVariable(arg: 2, scope: !10, type: !7)
// CHECK:STDOUT: !17 = !DILocation(line: 17, column: 72, scope: !10)
// CHECK:STDOUT: !19 = !DILocation(line: 17, column: 65, scope: !10)
// CHECK:STDOUT: !20 = !{!11, !12}
// CHECK:STDOUT: !21 = distinct !DISubprogram(name: "IsNe", linkageName: "_CIsNe.Main", scope: null, file: !4, line: 18, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !31)
// CHECK:STDOUT: !22 = !DILocalVariable(arg: 1, scope: !21, type: !7)
// CHECK:STDOUT: !23 = !DILocalVariable(arg: 2, scope: !21, type: !7)
// CHECK:STDOUT: !28 = !DILocation(line: 18, column: 72, scope: !21)
// CHECK:STDOUT: !30 = !DILocation(line: 18, column: 65, scope: !21)
// CHECK:STDOUT: !31 = !{!22, !23}
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "IsLt", linkageName: "_CIsLt.Main", scope: null, file: !4, line: 19, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !42)
// CHECK:STDOUT: !33 = !DILocalVariable(arg: 1, scope: !32, type: !7)
// CHECK:STDOUT: !34 = !DILocalVariable(arg: 2, scope: !32, type: !7)
// CHECK:STDOUT: !39 = !DILocation(line: 19, column: 72, scope: !32)
// CHECK:STDOUT: !41 = !DILocation(line: 19, column: 65, scope: !32)
// CHECK:STDOUT: !42 = !{!33, !34}
// CHECK:STDOUT: !43 = distinct !DISubprogram(name: "IsLe", linkageName: "_CIsLe.Main", scope: null, file: !4, line: 20, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !53)
// CHECK:STDOUT: !44 = !DILocalVariable(arg: 1, scope: !43, type: !7)
// CHECK:STDOUT: !45 = !DILocalVariable(arg: 2, scope: !43, type: !7)
// CHECK:STDOUT: !50 = !DILocation(line: 20, column: 72, scope: !43)
// CHECK:STDOUT: !52 = !DILocation(line: 20, column: 65, scope: !43)
// CHECK:STDOUT: !53 = !{!44, !45}
// CHECK:STDOUT: !54 = distinct !DISubprogram(name: "IsGt", linkageName: "_CIsGt.Main", scope: null, file: !4, line: 21, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !64)
// CHECK:STDOUT: !55 = !DILocalVariable(arg: 1, scope: !54, type: !7)
// CHECK:STDOUT: !56 = !DILocalVariable(arg: 2, scope: !54, type: !7)
// CHECK:STDOUT: !61 = !DILocation(line: 21, column: 72, scope: !54)
// CHECK:STDOUT: !63 = !DILocation(line: 21, column: 65, scope: !54)
// CHECK:STDOUT: !64 = !{!55, !56}
// CHECK:STDOUT: !65 = distinct !DISubprogram(name: "IsGe", linkageName: "_CIsGe.Main", scope: null, file: !4, line: 22, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !75)
// CHECK:STDOUT: !66 = !DILocalVariable(arg: 1, scope: !65, type: !7)
// CHECK:STDOUT: !67 = !DILocalVariable(arg: 2, scope: !65, type: !7)
// CHECK:STDOUT: !72 = !DILocation(line: 22, column: 72, scope: !65)
// CHECK:STDOUT: !74 = !DILocation(line: 22, column: 65, scope: !65)
// CHECK:STDOUT: !75 = !{!66, !67}
// CHECK:STDOUT: !79 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !80 = distinct !DISubprogram(name: "Equal", linkageName: "_CEqual.Optional.0eca629146ea0bee.Core:EqWith.b3a63cb1dcd6692e.Core.92c18a888b9ee11a", scope: null, file: !79, line: 279, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !101)
// CHECK:STDOUT: !81 = !DILocalVariable(arg: 1, scope: !80, type: !7)
// CHECK:STDOUT: !82 = !DILocalVariable(arg: 2, scope: !80, type: !7)
// CHECK:STDOUT: !87 = !DILocation(line: 280, column: 9, scope: !80)
// CHECK:STDOUT: !88 = !{!7, !7}
// CHECK:STDOUT: !89 = !DISubroutineType(types: !88)
// CHECK:STDOUT: !90 = !DILocation(line: 280, column: 28, scope: !80)
// CHECK:STDOUT: !91 = !DILocation(line: 280, column: 8, scope: !80)
// CHECK:STDOUT: !92 = !DILocation(line: 281, column: 7, scope: !80)
// CHECK:STDOUT: !93 = !DILocation(line: 283, column: 13, scope: !80)
// CHECK:STDOUT: !94 = !DILocation(line: 283, column: 9, scope: !80)
// CHECK:STDOUT: !95 = !DILocation(line: 283, column: 8, scope: !80)
// CHECK:STDOUT: !96 = !DILocation(line: 284, column: 7, scope: !80)
// CHECK:STDOUT: !99 = !DILocation(line: 286, column: 12, scope: !80)
// CHECK:STDOUT: !100 = !DILocation(line: 286, column: 5, scope: !80)
// CHECK:STDOUT: !101 = !{!81, !82}
// CHECK:STDOUT: !102 = distinct !DISubprogram(name: "NotEqual", linkageName: "_CNotEqual.Optional.0eca629146ea0bee.Core:EqWith.b3a63cb1dcd6692e.Core.92c18a888b9ee11a", scope: null, file: !79, line: 289, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !121)
// CHECK:STDOUT: !103 = !DILocalVariable(arg: 1, scope: !102, type: !7)
// CHECK:STDOUT: !104 = !DILocalVariable(arg: 2, scope: !102, type: !7)
// CHECK:STDOUT: !109 = !DILocation(line: 290, column: 9, scope: !102)
// CHECK:STDOUT: !110 = !DILocation(line: 290, column: 28, scope: !102)
// CHECK:STDOUT: !111 = !DILocation(line: 290, column: 8, scope: !102)
// CHECK:STDOUT: !112 = !DILocation(line: 291, column: 7, scope: !102)
// CHECK:STDOUT: !113 = !DILocation(line: 293, column: 13, scope: !102)
// CHECK:STDOUT: !114 = !DILocation(line: 293, column: 9, scope: !102)
// CHECK:STDOUT: !115 = !DILocation(line: 293, column: 8, scope: !102)
// CHECK:STDOUT: !116 = !DILocation(line: 294, column: 7, scope: !102)
// CHECK:STDOUT: !119 = !DILocation(line: 296, column: 12, scope: !102)
// CHECK:STDOUT: !120 = !DILocation(line: 296, column: 5, scope: !102)
// CHECK:STDOUT: !121 = !{!103, !104}
// CHECK:STDOUT: !122 = distinct !DISubprogram(name: "Less", linkageName: "_CLess.Optional.da39680c4ca2946f.Core:OrderedWith.806bb723f80751d5.Core.8d85513875ec1c46", scope: null, file: !79, line: 303, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !141)
// CHECK:STDOUT: !123 = !DILocalVariable(arg: 1, scope: !122, type: !7)
// CHECK:STDOUT: !124 = !DILocalVariable(arg: 2, scope: !122, type: !7)
// CHECK:STDOUT: !129 = !DILocation(line: 304, column: 13, scope: !122)
// CHECK:STDOUT: !130 = !DILocation(line: 304, column: 9, scope: !122)
// CHECK:STDOUT: !131 = !DILocation(line: 304, column: 8, scope: !122)
// CHECK:STDOUT: !132 = !DILocation(line: 305, column: 7, scope: !122)
// CHECK:STDOUT: !133 = !DILocation(line: 307, column: 13, scope: !122)
// CHECK:STDOUT: !134 = !DILocation(line: 307, column: 9, scope: !122)
// CHECK:STDOUT: !135 = !DILocation(line: 307, column: 8, scope: !122)
// CHECK:STDOUT: !136 = !DILocation(line: 308, column: 7, scope: !122)
// CHECK:STDOUT: !139 = !DILocation(line: 310, column: 12, scope: !122)
// CHECK:STDOUT: !140 = !DILocation(line: 310, column: 5, scope: !122)
// CHECK:STDOUT: !141 = !{!123, !124}
// CHECK:STDOUT: !142 = distinct !DISubprogram(name: "LessOrEquivalent", linkageName: "_CLessOrEquivalent.Optional.da39680c4ca2946f.Core:OrderedWith.806bb723f80751d5.Core.8d85513875ec1c46", scope: null, file: !79, line: 313, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !161)
// CHECK:STDOUT: !143 = !DILocalVariable(arg: 1, scope: !142, type: !7)
// CHECK:STDOUT: !144 = !DILocalVariable(arg: 2, scope: !142, type: !7)
// CHECK:STDOUT: !149 = !DILocation(line: 314, column: 13, scope: !142)
// CHECK:STDOUT: !150 = !DILocation(line: 314, column: 9, scope: !142)
// CHECK:STDOUT: !151 = !DILocation(line: 314, column: 8, scope: !142)
// CHECK:STDOUT: !152 = !DILocation(line: 315, column: 7, scope: !142)
// CHECK:STDOUT: !153 = !DILocation(line: 317, column: 13, scope: !142)
// CHECK:STDOUT: !154 = !DILocation(line: 317, column: 9, scope: !142)
// CHECK:STDOUT: !155 = !DILocation(line: 317, column: 8, scope: !142)
// CHECK:STDOUT: !156 = !DILocation(line: 318, column: 7, scope: !142)
// CHECK:STDOUT: !159 = !DILocation(line: 320, column: 12, scope: !142)
// CHECK:STDOUT: !160 = !DILocation(line: 320, column: 5, scope: !142)
// CHECK:STDOUT: !161 = !{!143, !144}
// CHECK:STDOUT: !162 = distinct !DISubprogram(name: "Greater", linkageName: "_CGreater.Optional.da39680c4ca2946f.Core:OrderedWith.806bb723f80751d5.Core.8d85513875ec1c46", scope: null, file: !79, line: 323, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !181)
// CHECK:STDOUT: !163 = !DILocalVariable(arg: 1, scope: !162, type: !7)
// CHECK:STDOUT: !164 = !DILocalVariable(arg: 2, scope: !162, type: !7)
// CHECK:STDOUT: !169 = !DILocation(line: 324, column: 13, scope: !162)
// CHECK:STDOUT: !170 = !DILocation(line: 324, column: 9, scope: !162)
// CHECK:STDOUT: !171 = !DILocation(line: 324, column: 8, scope: !162)
// CHECK:STDOUT: !172 = !DILocation(line: 325, column: 7, scope: !162)
// CHECK:STDOUT: !173 = !DILocation(line: 327, column: 13, scope: !162)
// CHECK:STDOUT: !174 = !DILocation(line: 327, column: 9, scope: !162)
// CHECK:STDOUT: !175 = !DILocation(line: 327, column: 8, scope: !162)
// CHECK:STDOUT: !176 = !DILocation(line: 328, column: 7, scope: !162)
// CHECK:STDOUT: !179 = !DILocation(line: 330, column: 12, scope: !162)
// CHECK:STDOUT: !180 = !DILocation(line: 330, column: 5, scope: !162)
// CHECK:STDOUT: !181 = !{!163, !164}
// CHECK:STDOUT: !182 = distinct !DISubprogram(name: "GreaterOrEquivalent", linkageName: "_CGreaterOrEquivalent.Optional.da39680c4ca2946f.Core:OrderedWith.806bb723f80751d5.Core.8d85513875ec1c46", scope: null, file: !79, line: 333, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !201)
// CHECK:STDOUT: !183 = !DILocalVariable(arg: 1, scope: !182, type: !7)
// CHECK:STDOUT: !184 = !DILocalVariable(arg: 2, scope: !182, type: !7)
// CHECK:STDOUT: !189 = !DILocation(line: 334, column: 13, scope: !182)
// CHECK:STDOUT: !190 = !DILocation(line: 334, column: 9, scope: !182)
// CHECK:STDOUT: !191 = !DILocation(line: 334, column: 8, scope: !182)
// CHECK:STDOUT: !192 = !DILocation(line: 335, column: 7, scope: !182)
// CHECK:STDOUT: !193 = !DILocation(line: 337, column: 13, scope: !182)
// CHECK:STDOUT: !194 = !DILocation(line: 337, column: 9, scope: !182)
// CHECK:STDOUT: !195 = !DILocation(line: 337, column: 8, scope: !182)
// CHECK:STDOUT: !196 = !DILocation(line: 338, column: 7, scope: !182)
// CHECK:STDOUT: !199 = !DILocation(line: 340, column: 12, scope: !182)
// CHECK:STDOUT: !200 = !DILocation(line: 340, column: 5, scope: !182)
// CHECK:STDOUT: !201 = !{!183, !184}
// CHECK:STDOUT: !202 = distinct !DISubprogram(name: "HasValue", linkageName: "_CHasValue.Optional.Core.570528b31440722e", scope: null, file: !79, line: 37, type: !89, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !210)
// CHECK:STDOUT: !203 = !DILocalVariable(arg: 1, scope: !202, type: !7)
// CHECK:STDOUT: !208 = !DILocation(line: 38, column: 12, scope: !202)
// CHECK:STDOUT: !209 = !DILocation(line: 38, column: 5, scope: !202)
// CHECK:STDOUT: !210 = !{!203}
// CHECK:STDOUT: !211 = distinct !DISubprogram(name: "PayloadEqual", linkageName: "_CPayloadEqual.DefaultOptionalStorage.ba9ae71f9ee993f1.68f9170c4cf15aab.Core:OptionalStorageEq.144727c1edb40c05.419b80be3a2ea4da.Core.15cfe7e96c0b0dc8", scope: null, file: !79, line: 233, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !222)
// CHECK:STDOUT: !212 = !DILocalVariable(arg: 1, scope: !211, type: !7)
// CHECK:STDOUT: !213 = !DILocalVariable(arg: 2, scope: !211, type: !7)
// CHECK:STDOUT: !218 = !DILocation(line: 234, column: 13, scope: !211)
// CHECK:STDOUT: !219 = !DILocation(line: 234, column: 38, scope: !211)
// CHECK:STDOUT: !220 = !DILocation(line: 234, column: 12, scope: !211)
// CHECK:STDOUT: !221 = !DILocation(line: 234, column: 5, scope: !211)
// CHECK:STDOUT: !222 = !{!212, !213}
// CHECK:STDOUT: !223 = distinct !DISubprogram(name: "PayloadNotEqual", linkageName: "_CPayloadNotEqual.DefaultOptionalStorage.ba9ae71f9ee993f1.68f9170c4cf15aab.Core:OptionalStorageEq.144727c1edb40c05.419b80be3a2ea4da.Core.15cfe7e96c0b0dc8", scope: null, file: !79, line: 236, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !234)
// CHECK:STDOUT: !224 = !DILocalVariable(arg: 1, scope: !223, type: !7)
// CHECK:STDOUT: !225 = !DILocalVariable(arg: 2, scope: !223, type: !7)
// CHECK:STDOUT: !230 = !DILocation(line: 237, column: 13, scope: !223)
// CHECK:STDOUT: !231 = !DILocation(line: 237, column: 38, scope: !223)
// CHECK:STDOUT: !232 = !DILocation(line: 237, column: 12, scope: !223)
// CHECK:STDOUT: !233 = !DILocation(line: 237, column: 5, scope: !223)
// CHECK:STDOUT: !234 = !{!224, !225}
// CHECK:STDOUT: !235 = distinct !DISubprogram(name: "PayloadLess", linkageName: "_CPayloadLess.DefaultOptionalStorage.0ad72bac8df3f492.68f9170c4cf15aab.Core:OptionalStorageOrdered.33c33afabc378d4a.ae67d65f826ef255.Core.d9c1fa65df135ee8", scope: null, file: !79, line: 263, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !246)
// CHECK:STDOUT: !236 = !DILocalVariable(arg: 1, scope: !235, type: !7)
// CHECK:STDOUT: !237 = !DILocalVariable(arg: 2, scope: !235, type: !7)
// CHECK:STDOUT: !242 = !DILocation(line: 264, column: 13, scope: !235)
// CHECK:STDOUT: !243 = !DILocation(line: 264, column: 37, scope: !235)
// CHECK:STDOUT: !244 = !DILocation(line: 264, column: 12, scope: !235)
// CHECK:STDOUT: !245 = !DILocation(line: 264, column: 5, scope: !235)
// CHECK:STDOUT: !246 = !{!236, !237}
// CHECK:STDOUT: !247 = distinct !DISubprogram(name: "PayloadLessOrEquivalent", linkageName: "_CPayloadLessOrEquivalent.DefaultOptionalStorage.0ad72bac8df3f492.68f9170c4cf15aab.Core:OptionalStorageOrdered.33c33afabc378d4a.ae67d65f826ef255.Core.d9c1fa65df135ee8", scope: null, file: !79, line: 266, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !258)
// CHECK:STDOUT: !248 = !DILocalVariable(arg: 1, scope: !247, type: !7)
// CHECK:STDOUT: !249 = !DILocalVariable(arg: 2, scope: !247, type: !7)
// CHECK:STDOUT: !254 = !DILocation(line: 267, column: 13, scope: !247)
// CHECK:STDOUT: !255 = !DILocation(line: 267, column: 38, scope: !247)
// CHECK:STDOUT: !256 = !DILocation(line: 267, column: 12, scope: !247)
// CHECK:STDOUT: !257 = !DILocation(line: 267, column: 5, scope: !247)
// CHECK:STDOUT: !258 = !{!248, !249}
// CHECK:STDOUT: !259 = distinct !DISubprogram(name: "PayloadGreater", linkageName: "_CPayloadGreater.DefaultOptionalStorage.0ad72bac8df3f492.68f9170c4cf15aab.Core:OptionalStorageOrdered.33c33afabc378d4a.ae67d65f826ef255.Core.d9c1fa65df135ee8", scope: null, file: !79, line: 269, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !270)
// CHECK:STDOUT: !260 = !DILocalVariable(arg: 1, scope: !259, type: !7)
// CHECK:STDOUT: !261 = !DILocalVariable(arg: 2, scope: !259, type: !7)
// CHECK:STDOUT: !266 = !DILocation(line: 270, column: 13, scope: !259)
// CHECK:STDOUT: !267 = !DILocation(line: 270, column: 37, scope: !259)
// CHECK:STDOUT: !268 = !DILocation(line: 270, column: 12, scope: !259)
// CHECK:STDOUT: !269 = !DILocation(line: 270, column: 5, scope: !259)
// CHECK:STDOUT: !270 = !{!260, !261}
// CHECK:STDOUT: !271 = distinct !DISubprogram(name: "PayloadGreaterOrEquivalent", linkageName: "_CPayloadGreaterOrEquivalent.DefaultOptionalStorage.0ad72bac8df3f492.68f9170c4cf15aab.Core:OptionalStorageOrdered.33c33afabc378d4a.ae67d65f826ef255.Core.d9c1fa65df135ee8", scope: null, file: !79, line: 272, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !282)
// CHECK:STDOUT: !272 = !DILocalVariable(arg: 1, scope: !271, type: !7)
// CHECK:STDOUT: !273 = !DILocalVariable(arg: 2, scope: !271, type: !7)
// CHECK:STDOUT: !278 = !DILocation(line: 273, column: 13, scope: !271)
// CHECK:STDOUT: !279 = !DILocation(line: 273, column: 38, scope: !271)
// CHECK:STDOUT: !280 = !DILocation(line: 273, column: 12, scope: !271)
// CHECK:STDOUT: !281 = !DILocation(line: 273, column: 5, scope: !271)
// CHECK:STDOUT: !282 = !{!272, !273}
// CHECK:STDOUT: !283 = distinct !DISubprogram(name: "Has", linkageName: "_CHas.e84c9080b8e55e9f:OptionalStorage.c656064457a306c5.Core.5b9adaebc31f2ea5", scope: null, file: !79, line: 164, type: !89, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !290)
// CHECK:STDOUT: !284 = !DILocalVariable(arg: 1, scope: !283, type: !7)
// CHECK:STDOUT: !288 = !DILocation(line: 165, column: 12, scope: !283)
// CHECK:STDOUT: !289 = !DILocation(line: 165, column: 5, scope: !283)
// CHECK:STDOUT: !290 = !{!284}
// CHECK:STDOUT:
