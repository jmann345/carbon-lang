// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/operators/question_pending_objects.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/operators/question_pending_objects.carbon

// What the early return of `?` does with the finished parts of a literal that is
// assigned. A checked generic is lowered for a class that an assignment builds
// in a temporary, whose parts are destroyed, and for a C++ class that is not
// trivially relocatable, which is built in the variable and destroyed with it.

// --- assigned_literal.carbon
library "[[@TEST_NAME]]";

import Cpp;

inline Cpp '''
struct CppObject {
  CppObject(const CppObject&);
  ~CppObject();
  int id;
};
CppObject MakeCpp();
''';

interface Makes {
  fn Make() -> Self;
}

class Object {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self); }
  impl as Makes { fn Make() -> Self; }
}
impl Cpp.CppObject as Makes {
  fn Make() -> Self { return Cpp.MakeCpp(); }
}

class Holder(T: Core.Destroy) {
  var object: T;
  var k: i32;
}

fn Assign[T: Makes & Core.Destroy](ref holder: Holder(T),
                                   x: Core.Optional(i32))
    -> Core.Optional(i32) {
  holder = {.object = T.Make(), .k = x?};
  return Core.Optional(i32).None();
}

fn Call(ref a: Holder(Object), ref b: Holder(Cpp.CppObject),
        x: Core.Optional(i32)) {
  Assign(ref a, x);
  Assign(ref b, x);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'assigned_literal.carbon'
// CHECK:STDOUT: source_filename = "assigned_literal.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.CppObject = type { i32 }
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @0 = private unnamed_addr constant [58 x i8] c"carbon: Core.Optional.Get on an empty value; terminating\0A\00", align 1
// CHECK:STDOUT: @const.anon = internal constant { ptr, i64 } { ptr @0, i64 57 }
// CHECK:STDOUT: @.str = private unnamed_addr constant [74 x i8] c"carbon: C++ exception escaped into Carbon through `MakeCpp`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_COp.Object.Main:DestroyImpl.Core"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @"_CMake.Object.Main:Makes.Main"(ptr sret({ i32 }))
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CMake.CppObject.8c28ca15791bd820.Cpp:Makes.Main"(ptr sret([4 x i8]) %return) #0 !dbg !15 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Z7MakeCppv.carbon_thunk.(ptr %return), !dbg !18
// CHECK:STDOUT:   ret void, !dbg !19
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z7MakeCppv.carbon_thunk.(ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !227
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !227
// CHECK:STDOUT:   invoke void @_Z7MakeCppv(ptr dead_on_unwind writable sret(%struct.CppObject) align 4 %0)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   br label %try.cont
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %1 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %2 = extractvalue { ptr, i32 } %1, 0
// CHECK:STDOUT:   store ptr %2, ptr %exn.slot, align 8
// CHECK:STDOUT:   %3 = extractvalue { ptr, i32 } %1, 1
// CHECK:STDOUT:   store i32 %3, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %4 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 73) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #4
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %5 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %6 = extractvalue { ptr, i32 } %5, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %6) #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare void @_ZN9CppObjectD1Ev(ptr noundef nonnull align 4 dead_on_return(4) dereferenceable(4)) unnamed_addr #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCall.Main(ptr %a, ptr %b, ptr %x) #0 !dbg !20 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc41_18.3.temp = alloca { i32, i1 }, align 4, !dbg !30
// CHECK:STDOUT:   %.loc42_18.3.temp = alloca { i32, i1 }, align 4, !dbg !36
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc41_18.3.temp), !dbg !30
// CHECK:STDOUT:   call void @_CAssign.Main.4ec713633d845251(ptr %.loc41_18.3.temp, ptr %a, ptr %x), !dbg !30
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4ba5da9408db47a9(ptr %.loc41_18.3.temp), !dbg !30
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc42_18.3.temp), !dbg !36
// CHECK:STDOUT:   call void @_CAssign.Main.54e8a47a98a888cd(ptr %.loc42_18.3.temp, ptr %b, ptr %x), !dbg !36
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.4ba5da9408db47a9(ptr %.loc42_18.3.temp), !dbg !36
// CHECK:STDOUT:   ret void, !dbg !37
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.ea722911877d1c3a:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e0a1ad47d7ed5aa7(ptr %self), !dbg !41
// CHECK:STDOUT:   ret void, !dbg !41
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAssign.Main.4ec713633d845251(ptr sret({ i32, i1 }) %return, ptr %holder, ptr %x) #0 !dbg !43 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc35_10.1.assign.temp = alloca { { i32 }, i32 }, align 4, !dbg !50
// CHECK:STDOUT:   %.loc35_39.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !53
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc35_10.1.assign.temp), !dbg !50
// CHECK:STDOUT:   %.loc35_40.2.object = getelementptr inbounds nuw i8, ptr %.loc35_10.1.assign.temp, i64 0, !dbg !51
// CHECK:STDOUT:   call void @"_CMake.Object.Main:Makes.Main"(ptr %.loc35_40.2.object), !dbg !52
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc35_39.1.temp), !dbg !53
// CHECK:STDOUT:   call void @"_CBranch.Optional.4351b0fb4180daa0.Core:Try.Core.9a8ca4d527d2bf07"(ptr %.loc35_39.1.temp, ptr %x), !dbg !53
// CHECK:STDOUT:   %.loc35_39.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc35_39.1.temp, i64 0, !dbg !53
// CHECK:STDOUT:   %.loc35_39.6 = load i8, ptr %.loc35_39.5.discriminant, align 1, !dbg !53
// CHECK:STDOUT:   %.loc35_39.61 = trunc i8 %.loc35_39.6 to i1, !dbg !53
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc35_39.61, !dbg !53
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc35_39.1, label %.loc35_39.2, !dbg !53
// CHECK:STDOUT:
// CHECK:STDOUT: .loc35_39.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc35_39.9.payload = getelementptr inbounds nuw i8, ptr %.loc35_39.1.temp, i64 4, !dbg !53
// CHECK:STDOUT:   %.loc35_39.10.Break = getelementptr inbounds nuw i8, ptr %.loc35_39.9.payload, i64 0, !dbg !53
// CHECK:STDOUT:   %tuple.elem0.loc35_39.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc35_39.10.Break, i64 0, !dbg !53
// CHECK:STDOUT:   call void @"_CFromBreak.Optional.4351b0fb4180daa0.Core:Try.Core.9a8ca4d527d2bf07"(ptr %return), !dbg !53
// CHECK:STDOUT:   br i1 false, label %.loc35_39.3, label %.loc35_39.4, !dbg !53
// CHECK:STDOUT:
// CHECK:STDOUT: .loc35_39.4:                                      ; preds = %.loc35_39.1
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.cd2a9d439c96ab2a(ptr %.loc35_40.2.object), !dbg !52
// CHECK:STDOUT:   br label %.loc35_39.3, !dbg !53
// CHECK:STDOUT:
// CHECK:STDOUT: .loc35_39.3:                                      ; preds = %.loc35_39.4, %.loc35_39.1
// CHECK:STDOUT:   ret void, !dbg !53
// CHECK:STDOUT:
// CHECK:STDOUT: .loc35_39.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc35_39.14.payload = getelementptr inbounds nuw i8, ptr %.loc35_39.1.temp, i64 4, !dbg !53
// CHECK:STDOUT:   %.loc35_39.15.Continue = getelementptr inbounds nuw i8, ptr %.loc35_39.14.payload, i64 0, !dbg !53
// CHECK:STDOUT:   %tuple.elem0.loc35_39.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc35_39.15.Continue, i64 0, !dbg !53
// CHECK:STDOUT:   %.loc35_39.16 = load i32, ptr %tuple.elem0.loc35_39.2.tuple.elem, align 4, !dbg !53
// CHECK:STDOUT:   %.loc35_40.5.k = getelementptr inbounds nuw i8, ptr %.loc35_10.1.assign.temp, i64 4, !dbg !51
// CHECK:STDOUT:   store i32 %.loc35_39.16, ptr %.loc35_40.5.k, align 4, !dbg !51
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %holder, ptr align 4 %.loc35_10.1.assign.temp, i64 8, i1 false), !dbg !50
// CHECK:STDOUT:   call void @_CNone.Optional.Core.82e313c972440d47(ptr %return), !dbg !56
// CHECK:STDOUT:   ret void, !dbg !57
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.4ba5da9408db47a9(ptr %t) #0 !dbg !60 {
// CHECK:STDOUT:   call void @"_COp.ea722911877d1c3a:core.SubobjectDestroy.Core"(ptr %t), !dbg !64
// CHECK:STDOUT:   ret void, !dbg !65
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CAssign.Main.54e8a47a98a888cd(ptr sret({ i32, i1 }) %return, ptr %holder, ptr %x) #0 !dbg !67 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc35_39.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !77
// CHECK:STDOUT:   %.loc35_40.2.object = getelementptr inbounds nuw i8, ptr %holder, i64 0, !dbg !75
// CHECK:STDOUT:   call void @"_CMake.CppObject.8c28ca15791bd820.Cpp:Makes.Main"(ptr %.loc35_40.2.object), !dbg !76
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc35_39.1.temp), !dbg !77
// CHECK:STDOUT:   call void @"_CBranch.Optional.4351b0fb4180daa0.Core:Try.Core.9a8ca4d527d2bf07"(ptr %.loc35_39.1.temp, ptr %x), !dbg !77
// CHECK:STDOUT:   %.loc35_39.5.discriminant = getelementptr inbounds nuw i8, ptr %.loc35_39.1.temp, i64 0, !dbg !77
// CHECK:STDOUT:   %.loc35_39.6 = load i8, ptr %.loc35_39.5.discriminant, align 1, !dbg !77
// CHECK:STDOUT:   %.loc35_39.61 = trunc i8 %.loc35_39.6 to i1, !dbg !77
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc35_39.61, !dbg !77
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %.loc35_39.1, label %.loc35_39.2, !dbg !77
// CHECK:STDOUT:
// CHECK:STDOUT: .loc35_39.1:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc35_39.9.payload = getelementptr inbounds nuw i8, ptr %.loc35_39.1.temp, i64 4, !dbg !77
// CHECK:STDOUT:   %.loc35_39.10.Break = getelementptr inbounds nuw i8, ptr %.loc35_39.9.payload, i64 0, !dbg !77
// CHECK:STDOUT:   %tuple.elem0.loc35_39.1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc35_39.10.Break, i64 0, !dbg !77
// CHECK:STDOUT:   call void @"_CFromBreak.Optional.4351b0fb4180daa0.Core:Try.Core.9a8ca4d527d2bf07"(ptr %return), !dbg !77
// CHECK:STDOUT:   br i1 true, label %.loc35_39.3, label %.loc35_39.4, !dbg !77
// CHECK:STDOUT:
// CHECK:STDOUT: .loc35_39.4:                                      ; preds = %.loc35_39.1
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.5b6c6b943dfb4615(ptr %.loc35_40.2.object), !dbg !76
// CHECK:STDOUT:   br label %.loc35_39.3, !dbg !77
// CHECK:STDOUT:
// CHECK:STDOUT: .loc35_39.3:                                      ; preds = %.loc35_39.4, %.loc35_39.1
// CHECK:STDOUT:   ret void, !dbg !77
// CHECK:STDOUT:
// CHECK:STDOUT: .loc35_39.2:                                      ; preds = %entry
// CHECK:STDOUT:   %.loc35_39.14.payload = getelementptr inbounds nuw i8, ptr %.loc35_39.1.temp, i64 4, !dbg !77
// CHECK:STDOUT:   %.loc35_39.15.Continue = getelementptr inbounds nuw i8, ptr %.loc35_39.14.payload, i64 0, !dbg !77
// CHECK:STDOUT:   %tuple.elem0.loc35_39.2.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc35_39.15.Continue, i64 0, !dbg !77
// CHECK:STDOUT:   %.loc35_39.16 = load i32, ptr %tuple.elem0.loc35_39.2.tuple.elem, align 4, !dbg !77
// CHECK:STDOUT:   %.loc35_40.5.k = getelementptr inbounds nuw i8, ptr %holder, i64 4, !dbg !75
// CHECK:STDOUT:   store i32 %.loc35_39.16, ptr %.loc35_40.5.k, align 4, !dbg !75
// CHECK:STDOUT:   call void @_CNone.Optional.Core.82e313c972440d47(ptr %return), !dbg !78
// CHECK:STDOUT:   ret void, !dbg !79
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.e0a1ad47d7ed5aa7(ptr %t) #0 !dbg !81 {
// CHECK:STDOUT:   call void @"_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.d97fa01463b1e7d2"(ptr %t), !dbg !84
// CHECK:STDOUT:   ret void, !dbg !86
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CBranch.Optional.4351b0fb4180daa0.Core:Try.Core.9a8ca4d527d2bf07"(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, ptr %self) #0 !dbg !91 {
// CHECK:STDOUT:   %temp = alloca i32, align 4, !dbg !98
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.82e313c972440d47(ptr %self), !dbg !96
// CHECK:STDOUT:   br i1 %1, label %2, label %5, !dbg !97
// CHECK:STDOUT:
// CHECK:STDOUT: 2:                                                ; preds = %0
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %temp), !dbg !98
// CHECK:STDOUT:   %3 = call i32 @_CGet.Optional.Core.82e313c972440d47(ptr %self), !dbg !98
// CHECK:STDOUT:   store i32 %3, ptr %temp, align 4, !dbg !98
// CHECK:STDOUT:   %4 = load i32, ptr %temp, align 4, !dbg !98
// CHECK:STDOUT:   call void @_CContinue.ControlFlow.Core.33be65c75a759405(ptr %return, i32 %4), !dbg !101
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.532282f4172ef384(ptr %temp), !dbg !98
// CHECK:STDOUT:   ret void, !dbg !106
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %0
// CHECK:STDOUT:   call void @_CBreak.ControlFlow.Core.33be65c75a759405(ptr %return), !dbg !107
// CHECK:STDOUT:   ret void, !dbg !108
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CFromBreak.Optional.4351b0fb4180daa0.Core:Try.Core.9a8ca4d527d2bf07"(ptr sret({ i32, i1 }) %return) #0 !dbg !110 {
// CHECK:STDOUT:   call void @_CNone.Optional.Core.82e313c972440d47(ptr %return), !dbg !114
// CHECK:STDOUT:   ret void, !dbg !115
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.cd2a9d439c96ab2a(ptr %t) #0 !dbg !116 {
// CHECK:STDOUT:   call void @"_COp.Object.Main:DestroyImpl.Core"(ptr %t), !dbg !119
// CHECK:STDOUT:   ret void, !dbg !121
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CNone.Optional.Core.82e313c972440d47(ptr sret({ i32, i1 }) %return) #0 !dbg !123 {
// CHECK:STDOUT:   call void @"_CNone.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.d97fa01463b1e7d2"(ptr %return), !dbg !126
// CHECK:STDOUT:   ret void, !dbg !127
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.5b6c6b943dfb4615(ptr %t) #0 !dbg !128 {
// CHECK:STDOUT:   call void @_ZN9CppObjectD1Ev(ptr %t), !dbg !132
// CHECK:STDOUT:   ret void, !dbg !133
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.d97fa01463b1e7d2"(ptr %self) #0 !dbg !135 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %self, i64 4, !dbg !138
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !138
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !138
// CHECK:STDOUT:   br i1 %2, label %3, label %4, !dbg !139
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %value = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !140
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.532282f4172ef384(ptr %value), !dbg !142
// CHECK:STDOUT:   br label %4, !dbg !143
// CHECK:STDOUT:
// CHECK:STDOUT: 4:                                                ; preds = %3, %0
// CHECK:STDOUT:   ret void, !dbg !144
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CHasValue.Optional.Core.82e313c972440d47(ptr %self) #0 !dbg !146 {
// CHECK:STDOUT:   %1 = call i1 @"_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.d97fa01463b1e7d2"(ptr %self), !dbg !152
// CHECK:STDOUT:   ret i1 %1, !dbg !153
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CGet.Optional.Core.82e313c972440d47(ptr %self) #0 !dbg !155 {
// CHECK:STDOUT:   %1 = call i1 @_CHasValue.Optional.Core.82e313c972440d47(ptr %self), !dbg !160
// CHECK:STDOUT:   %2 = xor i1 %1, true, !dbg !161
// CHECK:STDOUT:   br i1 %2, label %3, label %5, !dbg !162
// CHECK:STDOUT:
// CHECK:STDOUT: 3:                                                ; preds = %0
// CHECK:STDOUT:   %fail_stop.load = load { ptr, i64 }, ptr @const.anon, align 8, !dbg !163
// CHECK:STDOUT:   %fail_stop.ptr = extractvalue { ptr, i64 } %fail_stop.load, 0, !dbg !163
// CHECK:STDOUT:   %fail_stop.size = extractvalue { ptr, i64 } %fail_stop.load, 1, !dbg !163
// CHECK:STDOUT:   %4 = call i64 @write(i32 2, ptr %fail_stop.ptr, i64 %fail_stop.size), !dbg !163
// CHECK:STDOUT:   call void @abort(), !dbg !163
// CHECK:STDOUT:   br label %5, !dbg !164
// CHECK:STDOUT:
// CHECK:STDOUT: 5:                                                ; preds = %3, %0
// CHECK:STDOUT:   %6 = call i32 @"_CGet.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.d97fa01463b1e7d2"(ptr %self), !dbg !166
// CHECK:STDOUT:   ret i32 %6, !dbg !167
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CContinue.ControlFlow.Core.33be65c75a759405(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !170 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !172
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !172
// CHECK:STDOUT:   %Continue = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !172
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Continue, i64 0, !dbg !173
// CHECK:STDOUT:   %tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !173
// CHECK:STDOUT:   store { i32 } %tuple.init, ptr %Continue, align 4, !dbg !172
// CHECK:STDOUT:   store i8 0, ptr %discriminant, align 1, !dbg !172
// CHECK:STDOUT:   ret void, !dbg !172
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.532282f4172ef384(ptr %t) #0 !dbg !175 {
// CHECK:STDOUT:   ret void, !dbg !180
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBreak.ControlFlow.Core.33be65c75a759405(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return) #0 !dbg !182 {
// CHECK:STDOUT:   %discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !183
// CHECK:STDOUT:   %payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !183
// CHECK:STDOUT:   %Break = getelementptr inbounds nuw i8, ptr %payload, i64 0, !dbg !183
// CHECK:STDOUT:   %tuple.elem = getelementptr inbounds nuw i8, ptr %Break, i64 0, !dbg !183
// CHECK:STDOUT:   call void @"_COp.89fe4563a782929c:Copy.Core.152f873c2db0eb08"(), !dbg !183
// CHECK:STDOUT:   store { {} } poison, ptr %Break, align 1, !dbg !183
// CHECK:STDOUT:   store i8 1, ptr %discriminant, align 1, !dbg !183
// CHECK:STDOUT:   ret void, !dbg !183
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CNone.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.d97fa01463b1e7d2"(ptr sret({ i32, i1 }) %return) #0 !dbg !186 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !193
// CHECK:STDOUT:   store i8 0, ptr %has_value, align 1, !dbg !193
// CHECK:STDOUT:   ret void, !dbg !194
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @"_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.d97fa01463b1e7d2"(ptr %value) #0 !dbg !195 {
// CHECK:STDOUT:   %has_value = getelementptr inbounds nuw i8, ptr %value, i64 4, !dbg !200
// CHECK:STDOUT:   %1 = load i8, ptr %has_value, align 1, !dbg !200
// CHECK:STDOUT:   %2 = trunc i8 %1 to i1, !dbg !200
// CHECK:STDOUT:   ret i1 %2, !dbg !201
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i64 @write(i32, ptr, i64)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noreturn
// CHECK:STDOUT: declare void @abort() #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CGet.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.d97fa01463b1e7d2"(ptr %value) #0 !dbg !203 {
// CHECK:STDOUT:   %value1 = getelementptr inbounds nuw i8, ptr %value, i64 0, !dbg !208
// CHECK:STDOUT:   %1 = load i32, ptr %value1, align 4, !dbg !208
// CHECK:STDOUT:   ret i32 %1, !dbg !209
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_COp.89fe4563a782929c:Copy.Core.152f873c2db0eb08"() #0 !dbg !212 {
// CHECK:STDOUT:   %pack = alloca {}, align 1, !dbg !217
// CHECK:STDOUT:   %tuple.init = alloca {}, align 1, !dbg !221
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %pack), !dbg !217
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %tuple.init), !dbg !221
// CHECK:STDOUT:   ret void, !dbg !222
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_Z7MakeCppv(ptr dead_on_unwind writable sret(%struct.CppObject) align 4) #5
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @__gxx_personality_v0(...)
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @__cxa_begin_catch(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @__cxa_rethrow()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noinline noreturn nounwind uwtable
// CHECK:STDOUT: define linkonce_odr hidden void @__clang_call_terminate(ptr noundef %0) #6 comdat {
// CHECK:STDOUT:   %2 = call ptr @__cxa_begin_catch(ptr %0) #0
// CHECK:STDOUT:   call void @_ZSt9terminatev() #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZSt9terminatev()
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 2, 3, 4, 5, 7, 6 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.4ba5da9408db47a9, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CBranch.Optional.4351b0fb4180daa0.Core:Try.Core.9a8ca4d527d2bf07", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @"_CFromBreak.Optional.4351b0fb4180daa0.Core:Try.Core.9a8ca4d527d2bf07", { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CNone.Optional.Core.82e313c972440d47, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.532282f4172ef384, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #4 = { noreturn }
// CHECK:STDOUT: attributes #5 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #7 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!230, !231, !232, !233, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!235}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "assigned_literal.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !9 = !{null, !8}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = !{!8}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = !{null, !8, !8, !8}
// CHECK:STDOUT: !14 = !DISubroutineType(types: !13)
// CHECK:STDOUT: !15 = distinct !DISubprogram(name: "Make", linkageName: "_CMake.CppObject.8c28ca15791bd820.Cpp:Makes.Main", scope: null, file: !4, line: 24, type: !12, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !18 = !DILocation(line: 24, column: 30, scope: !15)
// CHECK:STDOUT: !19 = !DILocation(line: 24, column: 23, scope: !15)
// CHECK:STDOUT: !20 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !4, line: 39, type: !14, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !38)
// CHECK:STDOUT: !21 = !DILocalVariable(arg: 1, scope: !20, type: !8)
// CHECK:STDOUT: !22 = !DILocalVariable(arg: 2, scope: !20, type: !8)
// CHECK:STDOUT: !23 = !DILocalVariable(arg: 3, scope: !20, type: !8)
// CHECK:STDOUT: !30 = !DILocation(line: 41, column: 3, scope: !20)
// CHECK:STDOUT: !31 = !{!8, !8, !8}
// CHECK:STDOUT: !32 = !DISubroutineType(types: !31)
// CHECK:STDOUT: !36 = !DILocation(line: 42, column: 3, scope: !20)
// CHECK:STDOUT: !37 = !DILocation(line: 39, column: 1, scope: !20)
// CHECK:STDOUT: !38 = !{!21, !22, !23}
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "Op", linkageName: "_COp.ea722911877d1c3a:core.SubobjectDestroy.Core", scope: null, file: !4, line: 41, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !42)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !8)
// CHECK:STDOUT: !41 = !DILocation(line: 41, column: 3, scope: !39)
// CHECK:STDOUT: !42 = !{!40}
// CHECK:STDOUT: !43 = distinct !DISubprogram(name: "Assign", linkageName: "_CAssign.Main.4ec713633d845251", scope: null, file: !4, line: 32, type: !32, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !58)
// CHECK:STDOUT: !44 = !DILocalVariable(arg: 1, scope: !43, type: !8)
// CHECK:STDOUT: !45 = !DILocalVariable(arg: 2, scope: !43, type: !8)
// CHECK:STDOUT: !50 = !DILocation(line: 35, column: 3, scope: !43)
// CHECK:STDOUT: !51 = !DILocation(line: 35, column: 12, scope: !43)
// CHECK:STDOUT: !52 = !DILocation(line: 35, column: 23, scope: !43)
// CHECK:STDOUT: !53 = !DILocation(line: 35, column: 38, scope: !43)
// CHECK:STDOUT: !54 = !{!8, !8}
// CHECK:STDOUT: !55 = !DISubroutineType(types: !54)
// CHECK:STDOUT: !56 = !DILocation(line: 36, column: 10, scope: !43)
// CHECK:STDOUT: !57 = !DILocation(line: 36, column: 3, scope: !43)
// CHECK:STDOUT: !58 = !{!44, !45}
// CHECK:STDOUT: !59 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.4ba5da9408db47a9", scope: null, file: !59, line: 32, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !66)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !8)
// CHECK:STDOUT: !64 = !DILocation(line: 34, column: 5, scope: !60)
// CHECK:STDOUT: !65 = !DILocation(line: 32, column: 1, scope: !60)
// CHECK:STDOUT: !66 = !{!61}
// CHECK:STDOUT: !67 = distinct !DISubprogram(name: "Assign", linkageName: "_CAssign.Main.54e8a47a98a888cd", scope: null, file: !4, line: 32, type: !32, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !80)
// CHECK:STDOUT: !68 = !DILocalVariable(arg: 1, scope: !67, type: !8)
// CHECK:STDOUT: !69 = !DILocalVariable(arg: 2, scope: !67, type: !8)
// CHECK:STDOUT: !75 = !DILocation(line: 35, column: 12, scope: !67)
// CHECK:STDOUT: !76 = !DILocation(line: 35, column: 23, scope: !67)
// CHECK:STDOUT: !77 = !DILocation(line: 35, column: 38, scope: !67)
// CHECK:STDOUT: !78 = !DILocation(line: 36, column: 10, scope: !67)
// CHECK:STDOUT: !79 = !DILocation(line: 36, column: 3, scope: !67)
// CHECK:STDOUT: !80 = !{!68, !69}
// CHECK:STDOUT: !81 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.e0a1ad47d7ed5aa7", scope: null, file: !59, line: 32, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !87)
// CHECK:STDOUT: !82 = !DILocalVariable(arg: 1, scope: !81, type: !8)
// CHECK:STDOUT: !84 = !DILocation(line: 33, column: 5, scope: !81)
// CHECK:STDOUT: !86 = !DILocation(line: 32, column: 1, scope: !81)
// CHECK:STDOUT: !87 = !{!82}
// CHECK:STDOUT: !90 = !DIFile(filename: "{{.*}}/prelude/types/optional.carbon", directory: "")
// CHECK:STDOUT: !91 = distinct !DISubprogram(name: "Branch", linkageName: "_CBranch.Optional.4351b0fb4180daa0.Core:Try.Core.9a8ca4d527d2bf07", scope: null, file: !90, line: 69, type: !55, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !109)
// CHECK:STDOUT: !92 = !DILocalVariable(arg: 1, scope: !91, type: !8)
// CHECK:STDOUT: !96 = !DILocation(line: 70, column: 9, scope: !91)
// CHECK:STDOUT: !97 = !DILocation(line: 70, column: 8, scope: !91)
// CHECK:STDOUT: !98 = !DILocation(line: 71, column: 42, scope: !91)
// CHECK:STDOUT: !99 = !{!6, !8}
// CHECK:STDOUT: !100 = !DISubroutineType(types: !99)
// CHECK:STDOUT: !101 = !DILocation(line: 71, column: 14, scope: !91)
// CHECK:STDOUT: !102 = !{!8, !6}
// CHECK:STDOUT: !103 = !DISubroutineType(types: !102)
// CHECK:STDOUT: !104 = !{null, !6}
// CHECK:STDOUT: !105 = !DISubroutineType(types: !104)
// CHECK:STDOUT: !106 = !DILocation(line: 71, column: 7, scope: !91)
// CHECK:STDOUT: !107 = !DILocation(line: 73, column: 12, scope: !91)
// CHECK:STDOUT: !108 = !DILocation(line: 73, column: 5, scope: !91)
// CHECK:STDOUT: !109 = !{!92}
// CHECK:STDOUT: !110 = distinct !DISubprogram(name: "FromBreak", linkageName: "_CFromBreak.Optional.4351b0fb4180daa0.Core:Try.Core.9a8ca4d527d2bf07", scope: null, file: !90, line: 75, type: !12, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !114 = !DILocation(line: 75, column: 47, scope: !110)
// CHECK:STDOUT: !115 = !DILocation(line: 75, column: 40, scope: !110)
// CHECK:STDOUT: !116 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.cd2a9d439c96ab2a", scope: null, file: !59, line: 32, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !122)
// CHECK:STDOUT: !117 = !DILocalVariable(arg: 1, scope: !116, type: !8)
// CHECK:STDOUT: !119 = !DILocation(line: 33, column: 5, scope: !116)
// CHECK:STDOUT: !121 = !DILocation(line: 32, column: 1, scope: !116)
// CHECK:STDOUT: !122 = !{!117}
// CHECK:STDOUT: !123 = distinct !DISubprogram(name: "None", linkageName: "_CNone.Optional.Core.82e313c972440d47", scope: null, file: !90, line: 31, type: !12, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !126 = !DILocation(line: 32, column: 12, scope: !123)
// CHECK:STDOUT: !127 = !DILocation(line: 32, column: 5, scope: !123)
// CHECK:STDOUT: !128 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.5b6c6b943dfb4615", scope: null, file: !59, line: 32, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !134)
// CHECK:STDOUT: !129 = !DILocalVariable(arg: 1, scope: !128, type: !8)
// CHECK:STDOUT: !132 = !DILocation(line: 34, column: 5, scope: !128)
// CHECK:STDOUT: !133 = !DILocation(line: 32, column: 1, scope: !128)
// CHECK:STDOUT: !134 = !{!129}
// CHECK:STDOUT: !135 = distinct !DISubprogram(name: "Op", linkageName: "_COp.DefaultOptionalStorage.bb44557d40faee25.68f9170c4cf15aab.Core:DestroyImpl.Core.d97fa01463b1e7d2", scope: null, file: !90, line: 352, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !145)
// CHECK:STDOUT: !136 = !DILocalVariable(arg: 1, scope: !135, type: !8)
// CHECK:STDOUT: !138 = !DILocation(line: 353, column: 9, scope: !135)
// CHECK:STDOUT: !139 = !DILocation(line: 353, column: 8, scope: !135)
// CHECK:STDOUT: !140 = !DILocation(line: 354, column: 25, scope: !135)
// CHECK:STDOUT: !142 = !DILocation(line: 354, column: 7, scope: !135)
// CHECK:STDOUT: !143 = !DILocation(line: 353, column: 5, scope: !135)
// CHECK:STDOUT: !144 = !DILocation(line: 352, column: 3, scope: !135)
// CHECK:STDOUT: !145 = !{!136}
// CHECK:STDOUT: !146 = distinct !DISubprogram(name: "HasValue", linkageName: "_CHasValue.Optional.Core.82e313c972440d47", scope: null, file: !90, line: 37, type: !55, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !154)
// CHECK:STDOUT: !147 = !DILocalVariable(arg: 1, scope: !146, type: !8)
// CHECK:STDOUT: !152 = !DILocation(line: 38, column: 12, scope: !146)
// CHECK:STDOUT: !153 = !DILocation(line: 38, column: 5, scope: !146)
// CHECK:STDOUT: !154 = !{!147}
// CHECK:STDOUT: !155 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Optional.Core.82e313c972440d47", scope: null, file: !90, line: 40, type: !100, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !168)
// CHECK:STDOUT: !156 = !DILocalVariable(arg: 1, scope: !155, type: !8)
// CHECK:STDOUT: !160 = !DILocation(line: 370, column: 11, scope: !155)
// CHECK:STDOUT: !161 = !DILocation(line: 370, column: 7, scope: !155)
// CHECK:STDOUT: !162 = !DILocation(line: 370, column: 6, scope: !155)
// CHECK:STDOUT: !163 = !DILocation(line: 371, column: 5, scope: !155)
// CHECK:STDOUT: !164 = !DILocation(line: 370, column: 3, scope: !155)
// CHECK:STDOUT: !166 = !DILocation(line: 373, column: 10, scope: !155)
// CHECK:STDOUT: !167 = !DILocation(line: 373, column: 3, scope: !155)
// CHECK:STDOUT: !168 = !{!156}
// CHECK:STDOUT: !169 = !DIFile(filename: "{{.*}}/prelude/try.carbon", directory: "")
// CHECK:STDOUT: !170 = distinct !DISubprogram(name: "Continue", linkageName: "_CContinue.ControlFlow.Core.33be65c75a759405", scope: null, file: !169, line: 20, type: !103, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !174)
// CHECK:STDOUT: !171 = !DILocalVariable(arg: 1, scope: !170, type: !6)
// CHECK:STDOUT: !172 = !DILocation(line: 20, column: 1, scope: !170)
// CHECK:STDOUT: !173 = !DILocation(line: 21, column: 21, scope: !170)
// CHECK:STDOUT: !174 = !{!171}
// CHECK:STDOUT: !175 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.532282f4172ef384", scope: null, file: !59, line: 32, type: !105, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !181)
// CHECK:STDOUT: !176 = !DILocalVariable(arg: 1, scope: !175, type: !6)
// CHECK:STDOUT: !180 = !DILocation(line: 32, column: 1, scope: !175)
// CHECK:STDOUT: !181 = !{!176}
// CHECK:STDOUT: !182 = distinct !DISubprogram(name: "Break", linkageName: "_CBreak.ControlFlow.Core.33be65c75a759405", scope: null, file: !169, line: 20, type: !12, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !183 = !DILocation(line: 20, column: 1, scope: !182)
// CHECK:STDOUT: !184 = !{null}
// CHECK:STDOUT: !185 = !DISubroutineType(types: !184)
// CHECK:STDOUT: !186 = distinct !DISubprogram(name: "None", linkageName: "_CNone.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.d97fa01463b1e7d2", scope: null, file: !90, line: 148, type: !12, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !193 = !DILocation(line: 151, column: 5, scope: !186)
// CHECK:STDOUT: !194 = !DILocation(line: 152, column: 5, scope: !186)
// CHECK:STDOUT: !195 = distinct !DISubprogram(name: "Has", linkageName: "_CHas.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.d97fa01463b1e7d2", scope: null, file: !90, line: 164, type: !55, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !202)
// CHECK:STDOUT: !196 = !DILocalVariable(arg: 1, scope: !195, type: !8)
// CHECK:STDOUT: !200 = !DILocation(line: 165, column: 12, scope: !195)
// CHECK:STDOUT: !201 = !DILocation(line: 165, column: 5, scope: !195)
// CHECK:STDOUT: !202 = !{!196}
// CHECK:STDOUT: !203 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.69f65e75c1515c75:OptionalStorage.c656064457a306c5.Core.d97fa01463b1e7d2", scope: null, file: !90, line: 167, type: !100, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !210)
// CHECK:STDOUT: !204 = !DILocalVariable(arg: 1, scope: !203, type: !8)
// CHECK:STDOUT: !208 = !DILocation(line: 168, column: 12, scope: !203)
// CHECK:STDOUT: !209 = !DILocation(line: 168, column: 5, scope: !203)
// CHECK:STDOUT: !210 = !{!204}
// CHECK:STDOUT: !211 = !DIFile(filename: "{{.*}}/prelude/copy.carbon", directory: "")
// CHECK:STDOUT: !212 = distinct !DISubprogram(name: "Op", linkageName: "_COp.89fe4563a782929c:Copy.Core.152f873c2db0eb08", scope: null, file: !211, line: 51, type: !185, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !217 = !DILocation(line: 52, column: 10, scope: !212)
// CHECK:STDOUT: !221 = !DILocation(line: 53, column: 12, scope: !212)
// CHECK:STDOUT: !222 = !DILocation(line: 53, column: 5, scope: !212)
// CHECK:STDOUT: !223 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !224 = !{!"omnipotent char", !223, i64 0}
// CHECK:STDOUT: !225 = !{!"any pointer", !224, i64 0}
// CHECK:STDOUT: !226 = !{!"p1 _ZTS9CppObject", !225, i64 0}
// CHECK:STDOUT: !227 = !{!226, !226, i64 0}
// CHECK:STDOUT: !228 = !{!"int", !224, i64 0}
// CHECK:STDOUT: !230 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !231 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !232 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !233 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !234 = !{!"__libc_errno", !228, i64 0}
// CHECK:STDOUT: !235 = !{!234, !228, i64 0}
// CHECK:STDOUT:
