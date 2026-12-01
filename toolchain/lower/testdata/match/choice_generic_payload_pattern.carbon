// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/match/choice_generic_payload_pattern.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/match/choice_generic_payload_pattern.carbon

// What this pins beyond the S3b lower goldens (W5-S3c): ELEMENT extraction
// from the payload region per specific. S3b's destructure subfile
// (lower/testdata/choice/generic_payload.carbon) extracts a single-element
// payload from one specific; here the same generic choice destructures in
// two specifics with multi-element payloads, so the second element's
// offset differs per specific — `Pair(i32)`'s `(i32, i32)` reads at byte
// offsets 0 and 4 inside `[8 x i8]`, and `Pair(i64)`'s `(i64, i64)` at 0
// and 8 inside `[16 x i8]` (F-007k; risk R-1's derived numbers). Equal
// offsets across the specifics, or extraction through a stale region
// type, falsify the per-specific resolution. The symbolic subfile pins the
// R-8 lowering shape: a generic BODY's destructure instantiated at a
// concrete specific extracts through the substituted layout.

// --- two_sizes_destructure.carbon
library "[[@TEST_NAME]]";

choice Pair(T: type) {
  Both(x: T, y: T),
  Neither
}

fn Sum32(p: Pair(i32)) -> i32 {
  match (p) {
    case .Both(x: i32, y: i32) => { return x + y; }
    case .Neither => { return 0; }
  }
  // Unreachable: every arm returns.
  return -1;
}

fn Sum64(p: Pair(i64)) -> i64 {
  match (p) {
    case .Both(x: i64, y: i64) => { return x + y; }
    case .Neither => { return 0; }
  }
  // Unreachable: every arm returns.
  return -1;
}

fn Run() -> i32 {
  let a: Pair(i32) = Pair(i32).Both(1, 2);
  let b: Pair(i64) = Pair(i64).Both(3, 4);
  if (Sum64(b) != 7) {
    return 1;
  }
  return Sum32(a) - 3;
}

// --- symbolic.carbon
library "[[@TEST_NAME]]";

// The check-side symbolic subfile's lower counterpart
// (check/testdata/match/choice_generic_payload_pattern.carbon): the generic
// body's destructure is checked against the symbolic payload tuple, and
// `Call`'s `Classify(Pair-shaped P(i32))` instantiation lowers the element
// accesses through the specific's recomputed `[8 x i8]` region.
choice P(T: type) {
  Both(x: T, y: T),
  Neither
}

fn Discard[U: type](_: U, _: U) {}

fn Classify[T: type](p: P(T)) -> i32 {
  match (p) {
    case .Both(a: T, b: T) => {
      Discard(a, b);
      return 1;
    }
    case .Neither => { return 0; }
  }
  // Unreachable: every arm returns.
  return -1;
}

fn Call(p: P(i32)) -> i32 {
  return Classify(p);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'two_sizes_destructure.carbon'
// CHECK:STDOUT: source_filename = "two_sizes_destructure.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Pair.val.352 = internal constant <{ <{ i1, [3 x i8] }>, [8 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [8 x i8] zeroinitializer }>
// CHECK:STDOUT: @Pair.val.34a = internal constant <{ <{ i1, [7 x i8] }>, [16 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [16 x i8] zeroinitializer }>
// CHECK:STDOUT: @Pair.val.895.loc3_22.7 = internal constant <{ <{ i1, [3 x i8] }>, [8 x i8] }> zeroinitializer
// CHECK:STDOUT: @Pair.val.0f3.loc3_22.7 = internal constant <{ <{ i1, [7 x i8] }>, [16 x i8] }> zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CSum32.Main(ptr %p) #0 !dbg !18 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_32.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [8 x i8] }>, ptr %p, i32 0, i32 0, !dbg !24
// CHECK:STDOUT:   %.loc10_32.4 = load i8, ptr %.loc10_32.3.discriminant, align 1, !dbg !24
// CHECK:STDOUT:   %.loc10_32.41 = trunc i8 %.loc10_32.4 to i1, !dbg !24
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc10 = icmp eq i1 false, %.loc10_32.41, !dbg !24
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc10, label %match.case.then.loc10, label %match.case.else.loc10, !dbg !24
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc10:                            ; preds = %entry
// CHECK:STDOUT:   %.loc10_32.7.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [8 x i8] }>, ptr %p, i32 0, i32 1, !dbg !24
// CHECK:STDOUT:   %.loc10_32.8.Both = getelementptr inbounds nuw [8 x i8], ptr %.loc10_32.7.payload, i32 0, i32 0, !dbg !24
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.loc10_32.8.Both, i32 0, i32 0, !dbg !24
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.loc10_32.8.Both, i32 0, i32 1, !dbg !24
// CHECK:STDOUT:   %.loc10_32.9 = load i32, ptr %tuple.elem0.tuple.elem, align 4, !dbg !24
// CHECK:STDOUT:   %.loc10_32.10 = load i32, ptr %tuple.elem1.tuple.elem, align 4, !dbg !24
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc10_32.9, %.loc10_32.10, !dbg !27
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !29
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc10:                            ; preds = %entry
// CHECK:STDOUT:   %.loc11_19.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [8 x i8] }>, ptr %p, i32 0, i32 0, !dbg !30
// CHECK:STDOUT:   %.loc11_19.4 = load i8, ptr %.loc11_19.3.discriminant, align 1, !dbg !30
// CHECK:STDOUT:   %.loc11_19.42 = trunc i8 %.loc11_19.4 to i1, !dbg !30
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc11 = icmp eq i1 true, %.loc11_19.42, !dbg !30
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc11, label %match.case.then.loc11, label %match.done, !dbg !30
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc11:                            ; preds = %match.case.else.loc10
// CHECK:STDOUT:   ret i32 0, !dbg !31
// CHECK:STDOUT:
// CHECK:STDOUT: match.done:                                       ; preds = %match.case.else.loc10
// CHECK:STDOUT:   ret i32 -1, !dbg !33
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CSum64.Main(ptr %p) #0 !dbg !35 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_32.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [16 x i8] }>, ptr %p, i32 0, i32 0, !dbg !41
// CHECK:STDOUT:   %.loc19_32.4 = load i8, ptr %.loc19_32.3.discriminant, align 1, !dbg !41
// CHECK:STDOUT:   %.loc19_32.41 = trunc i8 %.loc19_32.4 to i1, !dbg !41
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc19 = icmp eq i1 false, %.loc19_32.41, !dbg !41
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc19, label %match.case.then.loc19, label %match.case.else.loc19, !dbg !41
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc19:                            ; preds = %entry
// CHECK:STDOUT:   %.loc19_32.7.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [16 x i8] }>, ptr %p, i32 0, i32 1, !dbg !41
// CHECK:STDOUT:   %.loc19_32.8.Both = getelementptr inbounds nuw [16 x i8], ptr %.loc19_32.7.payload, i32 0, i32 0, !dbg !41
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i64, i64 }, ptr %.loc19_32.8.Both, i32 0, i32 0, !dbg !41
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i64, i64 }, ptr %.loc19_32.8.Both, i32 0, i32 1, !dbg !41
// CHECK:STDOUT:   %.loc19_32.9 = load i64, ptr %tuple.elem0.tuple.elem, align 8, !dbg !41
// CHECK:STDOUT:   %.loc19_32.10 = load i64, ptr %tuple.elem1.tuple.elem, align 8, !dbg !41
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i64 %.loc19_32.9, %.loc19_32.10, !dbg !44
// CHECK:STDOUT:   ret i64 %Int.as.AddWith.impl.Op.call, !dbg !46
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc19:                            ; preds = %entry
// CHECK:STDOUT:   %.loc20_19.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [16 x i8] }>, ptr %p, i32 0, i32 0, !dbg !47
// CHECK:STDOUT:   %.loc20_19.4 = load i8, ptr %.loc20_19.3.discriminant, align 1, !dbg !47
// CHECK:STDOUT:   %.loc20_19.42 = trunc i8 %.loc20_19.4 to i1, !dbg !47
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc20 = icmp eq i1 true, %.loc20_19.42, !dbg !47
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc20, label %match.case.then.loc20, label %match.done, !dbg !47
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc20:                            ; preds = %match.case.else.loc19
// CHECK:STDOUT:   ret i64 0, !dbg !48
// CHECK:STDOUT:
// CHECK:STDOUT: match.done:                                       ; preds = %match.case.else.loc19
// CHECK:STDOUT:   ret i64 -1, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !52 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc27_41.1.temp = alloca <{ <{ i1, [3 x i8] }>, [8 x i8] }>, align 4, !dbg !55
// CHECK:STDOUT:   %.loc28_41.1.temp = alloca <{ <{ i1, [7 x i8] }>, [16 x i8] }>, align 8, !dbg !60
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc27_41.1.temp), !dbg !55
// CHECK:STDOUT:   call void @_CBoth.Pair.Main.55456748a8a2eb70(ptr %.loc27_41.1.temp, i32 1, i32 2), !dbg !55
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc28_41.1.temp), !dbg !60
// CHECK:STDOUT:   call void @_CBoth.Pair.Main.91c23f20d9f8e694(ptr %.loc28_41.1.temp, i64 3, i64 4), !dbg !60
// CHECK:STDOUT:   %Sum64.call = call i64 @_CSum64.Main(ptr %.loc28_41.1.temp), !dbg !66
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.call = icmp ne i64 %Sum64.call, 7, !dbg !66
// CHECK:STDOUT:   br i1 %Int.as.EqWith.impl.NotEqual.call, label %if.then, label %if.else, !dbg !67
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2558fa1ecb5803a6(ptr %.loc28_41.1.temp), !dbg !60
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7c86812d6ac77066(ptr %.loc27_41.1.temp), !dbg !55
// CHECK:STDOUT:   ret i32 1, !dbg !68
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   %Sum32.call = call i32 @_CSum32.Main(ptr %.loc27_41.1.temp), !dbg !70
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.call = sub i32 %Sum32.call, 3, !dbg !70
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2558fa1ecb5803a6(ptr %.loc28_41.1.temp), !dbg !60
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7c86812d6ac77066(ptr %.loc27_41.1.temp), !dbg !55
// CHECK:STDOUT:   ret i32 %Int.as.SubWith.impl.Op.call, !dbg !71
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.fc15717ff86e8f89:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !72 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i64, i64 }, ptr %self, i32 0, i32 1, !dbg !74
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %tuple.elem1.tuple.elem), !dbg !74
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i64, i64 }, ptr %self, i32 0, i32 0, !dbg !74
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %tuple.elem0.tuple.elem), !dbg !74
// CHECK:STDOUT:   ret void, !dbg !74
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.d43520a913e5d1c8:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !78 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !80
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.b291a8cb0f59c3be:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !82 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc28_41.1.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [16 x i8] }>, ptr %self, i32 0, i32 1, !dbg !84
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7ee43d81d1c6c25e(ptr %.loc28_41.1.payload), !dbg !84
// CHECK:STDOUT:   %.loc28_41.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [16 x i8] }>, ptr %self, i32 0, i32 0, !dbg !84
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc28_41.4.discriminant), !dbg !84
// CHECK:STDOUT:   ret void, !dbg !84
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e38ef8066d1761cf:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !88 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !92 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !94
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem1.tuple.elem), !dbg !94
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !94
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !94
// CHECK:STDOUT:   ret void, !dbg !94
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.434f9320a1d136eb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !98 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !100
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6f3261b2da0343e6:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !102 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc27_41.1.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 1, !dbg !104
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3e2a669f02ba9e76(ptr %.loc27_41.1.payload), !dbg !104
// CHECK:STDOUT:   %.loc27_41.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 0, !dbg !104
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc27_41.4.discriminant), !dbg !104
// CHECK:STDOUT:   ret void, !dbg !104
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e6e2a9ece4853ef6:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !106 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !108
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBoth.Pair.Main.55456748a8a2eb70(ptr sret(<{ <{ i1, [3 x i8] }>, [8 x i8] }>) %return, i32 %_, i32 %_1) #0 !dbg !110 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_22.1.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 0, !dbg !113
// CHECK:STDOUT:   %.loc3_22.4.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 1, !dbg !113
// CHECK:STDOUT:   %.loc3_22.5.Both = getelementptr inbounds nuw [8 x i8], ptr %.loc3_22.4.payload, i32 0, i32 0, !dbg !113
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Pair.val.895.loc3_22.7, i64 12, i1 false), !dbg !113
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.loc3_22.5.Both, i32 0, i32 0, !dbg !114
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !114
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.loc3_22.5.Both, i32 0, i32 1, !dbg !114
// CHECK:STDOUT:   store i32 %_1, ptr %tuple.elem1.tuple.elem, align 4, !dbg !114
// CHECK:STDOUT:   ret void, !dbg !113
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBoth.Pair.Main.91c23f20d9f8e694(ptr sret(<{ <{ i1, [7 x i8] }>, [16 x i8] }>) %return, i64 %_, i64 %_1) #0 !dbg !116 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_22.1.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [16 x i8] }>, ptr %return, i32 0, i32 0, !dbg !119
// CHECK:STDOUT:   %.loc3_22.4.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [16 x i8] }>, ptr %return, i32 0, i32 1, !dbg !119
// CHECK:STDOUT:   %.loc3_22.5.Both = getelementptr inbounds nuw [16 x i8], ptr %.loc3_22.4.payload, i32 0, i32 0, !dbg !119
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @Pair.val.0f3.loc3_22.7, i64 24, i1 false), !dbg !119
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i64, i64 }, ptr %.loc3_22.5.Both, i32 0, i32 0, !dbg !120
// CHECK:STDOUT:   store i64 %_, ptr %tuple.elem0.tuple.elem, align 8, !dbg !120
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i64, i64 }, ptr %.loc3_22.5.Both, i32 0, i32 1, !dbg !120
// CHECK:STDOUT:   store i64 %_1, ptr %tuple.elem1.tuple.elem, align 8, !dbg !120
// CHECK:STDOUT:   ret void, !dbg !119
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.2558fa1ecb5803a6(ptr %t) #0 !dbg !123 {
// CHECK:STDOUT:   call void @"_COp.e38ef8066d1761cf:core.SubobjectDestroy.Core"(ptr %t), !dbg !127
// CHECK:STDOUT:   ret void, !dbg !128
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7c86812d6ac77066(ptr %t) #0 !dbg !130 {
// CHECK:STDOUT:   call void @"_COp.e6e2a9ece4853ef6:core.SubobjectDestroy.Core"(ptr %t), !dbg !134
// CHECK:STDOUT:   ret void, !dbg !135
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !137 {
// CHECK:STDOUT:   ret void, !dbg !142
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7ee43d81d1c6c25e(ptr %t) #0 !dbg !144 {
// CHECK:STDOUT:   call void @"_COp.d43520a913e5d1c8:core.SubobjectDestroy.Core"(ptr %t), !dbg !148
// CHECK:STDOUT:   ret void, !dbg !149
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.32da17a238977846(ptr %t) #0 !dbg !151 {
// CHECK:STDOUT:   ret void, !dbg !156
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !158 {
// CHECK:STDOUT:   ret void, !dbg !163
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.3e2a669f02ba9e76(ptr %t) #0 !dbg !165 {
// CHECK:STDOUT:   call void @"_COp.434f9320a1d136eb:core.SubobjectDestroy.Core"(ptr %t), !dbg !169
// CHECK:STDOUT:   ret void, !dbg !170
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.2558fa1ecb5803a6, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.7c86812d6ac77066, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.7e9df21fc3951ad1, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.32da17a238977846, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "two_sizes_destructure.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 1, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!7, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!8, !9}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !{!7}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !16 = !{null, !9}
// CHECK:STDOUT: !17 = !DISubroutineType(types: !16)
// CHECK:STDOUT: !18 = distinct !DISubprogram(name: "Sum32", linkageName: "_CSum32.Main", scope: null, file: !4, line: 8, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !34)
// CHECK:STDOUT: !19 = !DILocalVariable(arg: 1, scope: !18, type: !9)
// CHECK:STDOUT: !24 = !DILocation(line: 10, column: 5, scope: !18)
// CHECK:STDOUT: !27 = !DILocation(line: 10, column: 44, scope: !18)
// CHECK:STDOUT: !29 = !DILocation(line: 10, column: 37, scope: !18)
// CHECK:STDOUT: !30 = !DILocation(line: 11, column: 5, scope: !18)
// CHECK:STDOUT: !31 = !DILocation(line: 11, column: 24, scope: !18)
// CHECK:STDOUT: !33 = !DILocation(line: 14, column: 3, scope: !18)
// CHECK:STDOUT: !34 = !{!19}
// CHECK:STDOUT: !35 = distinct !DISubprogram(name: "Sum64", linkageName: "_CSum64.Main", scope: null, file: !4, line: 17, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !51)
// CHECK:STDOUT: !36 = !DILocalVariable(arg: 1, scope: !35, type: !9)
// CHECK:STDOUT: !41 = !DILocation(line: 19, column: 5, scope: !35)
// CHECK:STDOUT: !44 = !DILocation(line: 19, column: 44, scope: !35)
// CHECK:STDOUT: !46 = !DILocation(line: 19, column: 37, scope: !35)
// CHECK:STDOUT: !47 = !DILocation(line: 20, column: 5, scope: !35)
// CHECK:STDOUT: !48 = !DILocation(line: 20, column: 24, scope: !35)
// CHECK:STDOUT: !50 = !DILocation(line: 23, column: 3, scope: !35)
// CHECK:STDOUT: !51 = !{!36}
// CHECK:STDOUT: !52 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !4, line: 26, type: !15, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !55 = !DILocation(line: 27, column: 22, scope: !52)
// CHECK:STDOUT: !56 = !{!9, !7, !7}
// CHECK:STDOUT: !57 = !DISubroutineType(types: !56)
// CHECK:STDOUT: !60 = !DILocation(line: 28, column: 22, scope: !52)
// CHECK:STDOUT: !61 = !{!9, !8, !8}
// CHECK:STDOUT: !62 = !DISubroutineType(types: !61)
// CHECK:STDOUT: !66 = !DILocation(line: 29, column: 7, scope: !52)
// CHECK:STDOUT: !67 = !DILocation(line: 29, column: 6, scope: !52)
// CHECK:STDOUT: !68 = !DILocation(line: 30, column: 5, scope: !52)
// CHECK:STDOUT: !70 = !DILocation(line: 32, column: 10, scope: !52)
// CHECK:STDOUT: !71 = !DILocation(line: 32, column: 3, scope: !52)
// CHECK:STDOUT: !72 = distinct !DISubprogram(name: "Op", linkageName: "_COp.fc15717ff86e8f89:core.SubobjectDestroy.Core", scope: null, file: !4, line: 28, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !77)
// CHECK:STDOUT: !73 = !DILocalVariable(arg: 1, scope: !72, type: !9)
// CHECK:STDOUT: !74 = !DILocation(line: 28, column: 22, scope: !72)
// CHECK:STDOUT: !75 = !{null, !8}
// CHECK:STDOUT: !76 = !DISubroutineType(types: !75)
// CHECK:STDOUT: !77 = !{!73}
// CHECK:STDOUT: !78 = distinct !DISubprogram(name: "Op", linkageName: "_COp.d43520a913e5d1c8:core.SubobjectDestroy.Core", scope: null, file: !4, line: 28, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !81)
// CHECK:STDOUT: !79 = !DILocalVariable(arg: 1, scope: !78, type: !9)
// CHECK:STDOUT: !80 = !DILocation(line: 28, column: 22, scope: !78)
// CHECK:STDOUT: !81 = !{!79}
// CHECK:STDOUT: !82 = distinct !DISubprogram(name: "Op", linkageName: "_COp.b291a8cb0f59c3be:core.SubobjectDestroy.Core", scope: null, file: !4, line: 28, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !87)
// CHECK:STDOUT: !83 = !DILocalVariable(arg: 1, scope: !82, type: !9)
// CHECK:STDOUT: !84 = !DILocation(line: 28, column: 22, scope: !82)
// CHECK:STDOUT: !85 = !{null, !6}
// CHECK:STDOUT: !86 = !DISubroutineType(types: !85)
// CHECK:STDOUT: !87 = !{!83}
// CHECK:STDOUT: !88 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e38ef8066d1761cf:core.SubobjectDestroy.Core", scope: null, file: !4, line: 28, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !91)
// CHECK:STDOUT: !89 = !DILocalVariable(arg: 1, scope: !88, type: !9)
// CHECK:STDOUT: !90 = !DILocation(line: 28, column: 22, scope: !88)
// CHECK:STDOUT: !91 = !{!89}
// CHECK:STDOUT: !92 = distinct !DISubprogram(name: "Op", linkageName: "_COp.35f6012581c5aabb:core.SubobjectDestroy.Core", scope: null, file: !4, line: 27, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !97)
// CHECK:STDOUT: !93 = !DILocalVariable(arg: 1, scope: !92, type: !9)
// CHECK:STDOUT: !94 = !DILocation(line: 27, column: 22, scope: !92)
// CHECK:STDOUT: !95 = !{null, !7}
// CHECK:STDOUT: !96 = !DISubroutineType(types: !95)
// CHECK:STDOUT: !97 = !{!93}
// CHECK:STDOUT: !98 = distinct !DISubprogram(name: "Op", linkageName: "_COp.434f9320a1d136eb:core.SubobjectDestroy.Core", scope: null, file: !4, line: 27, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !101)
// CHECK:STDOUT: !99 = !DILocalVariable(arg: 1, scope: !98, type: !9)
// CHECK:STDOUT: !100 = !DILocation(line: 27, column: 22, scope: !98)
// CHECK:STDOUT: !101 = !{!99}
// CHECK:STDOUT: !102 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6f3261b2da0343e6:core.SubobjectDestroy.Core", scope: null, file: !4, line: 27, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !105)
// CHECK:STDOUT: !103 = !DILocalVariable(arg: 1, scope: !102, type: !9)
// CHECK:STDOUT: !104 = !DILocation(line: 27, column: 22, scope: !102)
// CHECK:STDOUT: !105 = !{!103}
// CHECK:STDOUT: !106 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e6e2a9ece4853ef6:core.SubobjectDestroy.Core", scope: null, file: !4, line: 27, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !109)
// CHECK:STDOUT: !107 = !DILocalVariable(arg: 1, scope: !106, type: !9)
// CHECK:STDOUT: !108 = !DILocation(line: 27, column: 22, scope: !106)
// CHECK:STDOUT: !109 = !{!107}
// CHECK:STDOUT: !110 = distinct !DISubprogram(name: "Both", linkageName: "_CBoth.Pair.Main.55456748a8a2eb70", scope: null, file: !4, line: 3, type: !57, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !115)
// CHECK:STDOUT: !111 = !DILocalVariable(arg: 1, scope: !110, type: !7)
// CHECK:STDOUT: !112 = !DILocalVariable(arg: 2, scope: !110, type: !7)
// CHECK:STDOUT: !113 = !DILocation(line: 3, column: 1, scope: !110)
// CHECK:STDOUT: !114 = !DILocation(line: 4, column: 19, scope: !110)
// CHECK:STDOUT: !115 = !{!111, !112}
// CHECK:STDOUT: !116 = distinct !DISubprogram(name: "Both", linkageName: "_CBoth.Pair.Main.91c23f20d9f8e694", scope: null, file: !4, line: 3, type: !62, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !121)
// CHECK:STDOUT: !117 = !DILocalVariable(arg: 1, scope: !116, type: !8)
// CHECK:STDOUT: !118 = !DILocalVariable(arg: 2, scope: !116, type: !8)
// CHECK:STDOUT: !119 = !DILocation(line: 3, column: 1, scope: !116)
// CHECK:STDOUT: !120 = !DILocation(line: 4, column: 19, scope: !116)
// CHECK:STDOUT: !121 = !{!117, !118}
// CHECK:STDOUT: !122 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !123 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.2558fa1ecb5803a6", scope: null, file: !122, line: 36, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !129)
// CHECK:STDOUT: !124 = !DILocalVariable(arg: 1, scope: !123, type: !9)
// CHECK:STDOUT: !127 = !DILocation(line: 38, column: 5, scope: !123)
// CHECK:STDOUT: !128 = !DILocation(line: 36, column: 1, scope: !123)
// CHECK:STDOUT: !129 = !{!124}
// CHECK:STDOUT: !130 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7c86812d6ac77066", scope: null, file: !122, line: 36, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !136)
// CHECK:STDOUT: !131 = !DILocalVariable(arg: 1, scope: !130, type: !9)
// CHECK:STDOUT: !134 = !DILocation(line: 38, column: 5, scope: !130)
// CHECK:STDOUT: !135 = !DILocation(line: 36, column: 1, scope: !130)
// CHECK:STDOUT: !136 = !{!131}
// CHECK:STDOUT: !137 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !122, line: 36, type: !76, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !143)
// CHECK:STDOUT: !138 = !DILocalVariable(arg: 1, scope: !137, type: !8)
// CHECK:STDOUT: !142 = !DILocation(line: 36, column: 1, scope: !137)
// CHECK:STDOUT: !143 = !{!138}
// CHECK:STDOUT: !144 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7ee43d81d1c6c25e", scope: null, file: !122, line: 36, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !150)
// CHECK:STDOUT: !145 = !DILocalVariable(arg: 1, scope: !144, type: !9)
// CHECK:STDOUT: !148 = !DILocation(line: 38, column: 5, scope: !144)
// CHECK:STDOUT: !149 = !DILocation(line: 36, column: 1, scope: !144)
// CHECK:STDOUT: !150 = !{!145}
// CHECK:STDOUT: !151 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.32da17a238977846", scope: null, file: !122, line: 36, type: !86, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !157)
// CHECK:STDOUT: !152 = !DILocalVariable(arg: 1, scope: !151, type: !6)
// CHECK:STDOUT: !156 = !DILocation(line: 36, column: 1, scope: !151)
// CHECK:STDOUT: !157 = !{!152}
// CHECK:STDOUT: !158 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !122, line: 36, type: !96, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !164)
// CHECK:STDOUT: !159 = !DILocalVariable(arg: 1, scope: !158, type: !7)
// CHECK:STDOUT: !163 = !DILocation(line: 36, column: 1, scope: !158)
// CHECK:STDOUT: !164 = !{!159}
// CHECK:STDOUT: !165 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.3e2a669f02ba9e76", scope: null, file: !122, line: 36, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !171)
// CHECK:STDOUT: !166 = !DILocalVariable(arg: 1, scope: !165, type: !9)
// CHECK:STDOUT: !169 = !DILocation(line: 38, column: 5, scope: !165)
// CHECK:STDOUT: !170 = !DILocation(line: 36, column: 1, scope: !165)
// CHECK:STDOUT: !171 = !{!166}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'symbolic.carbon'
// CHECK:STDOUT: source_filename = "symbolic.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @P.val.37c = internal constant <{ <{ i1, [3 x i8] }>, [8 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [8 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCall.Main(ptr %p) #0 !dbg !174 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Classify.call = call i32 @_CClassify.Main.55456748a8a2eb70(ptr %p), !dbg !180
// CHECK:STDOUT:   ret i32 %Classify.call, !dbg !181
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CClassify.Main.55456748a8a2eb70(ptr %p) #0 !dbg !183 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_28.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [8 x i8] }>, ptr %p, i32 0, i32 0, !dbg !189
// CHECK:STDOUT:   %.loc17_28.4 = load i8, ptr %.loc17_28.3.discriminant, align 1, !dbg !189
// CHECK:STDOUT:   %.loc17_28.41 = trunc i8 %.loc17_28.4 to i1, !dbg !189
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc17 = icmp eq i1 false, %.loc17_28.41, !dbg !189
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc17, label %match.case.then.loc17, label %match.case.else.loc17, !dbg !189
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc17:                            ; preds = %entry
// CHECK:STDOUT:   %.loc17_28.7.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [8 x i8] }>, ptr %p, i32 0, i32 1, !dbg !189
// CHECK:STDOUT:   %.loc17_28.8.Both = getelementptr inbounds nuw [8 x i8], ptr %.loc17_28.7.payload, i32 0, i32 0, !dbg !189
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.loc17_28.8.Both, i32 0, i32 0, !dbg !189
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.loc17_28.8.Both, i32 0, i32 1, !dbg !189
// CHECK:STDOUT:   %.loc17_28.9 = load i32, ptr %tuple.elem0.tuple.elem, align 4, !dbg !189
// CHECK:STDOUT:   %.loc17_28.10 = load i32, ptr %tuple.elem1.tuple.elem, align 4, !dbg !189
// CHECK:STDOUT:   call void @_CDiscard.Main.55456748a8a2eb70(i32 %.loc17_28.9, i32 %.loc17_28.10), !dbg !194
// CHECK:STDOUT:   ret i32 1, !dbg !197
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc17:                            ; preds = %entry
// CHECK:STDOUT:   %.loc21_19.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [8 x i8] }>, ptr %p, i32 0, i32 0, !dbg !198
// CHECK:STDOUT:   %.loc21_19.4 = load i8, ptr %.loc21_19.3.discriminant, align 1, !dbg !198
// CHECK:STDOUT:   %.loc21_19.42 = trunc i8 %.loc21_19.4 to i1, !dbg !198
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc21 = icmp eq i1 true, %.loc21_19.42, !dbg !198
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc21, label %match.case.then.loc21, label %match.done, !dbg !198
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc21:                            ; preds = %match.case.else.loc17
// CHECK:STDOUT:   ret i32 0, !dbg !199
// CHECK:STDOUT:
// CHECK:STDOUT: match.done:                                       ; preds = %match.case.else.loc17
// CHECK:STDOUT:   ret i32 -1, !dbg !201
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDiscard.Main.55456748a8a2eb70(i32 %_, i32 %_1) #0 !dbg !203 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !208
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!173}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!7, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !172 = !DIFile(filename: "symbolic.carbon", directory: "")
// CHECK:STDOUT: !173 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !172, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !174 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !172, line: 27, type: !11, spFlags: DISPFlagDefinition, unit: !173, retainedNodes: !182)
// CHECK:STDOUT: !175 = !DILocalVariable(arg: 1, scope: !174, type: !9)
// CHECK:STDOUT: !180 = !DILocation(line: 28, column: 10, scope: !174)
// CHECK:STDOUT: !181 = !DILocation(line: 28, column: 3, scope: !174)
// CHECK:STDOUT: !182 = !{!175}
// CHECK:STDOUT: !183 = distinct !DISubprogram(name: "Classify", linkageName: "_CClassify.Main.55456748a8a2eb70", scope: null, file: !172, line: 15, type: !11, spFlags: DISPFlagDefinition, unit: !173, retainedNodes: !202)
// CHECK:STDOUT: !184 = !DILocalVariable(arg: 1, scope: !183, type: !9)
// CHECK:STDOUT: !189 = !DILocation(line: 17, column: 5, scope: !183)
// CHECK:STDOUT: !194 = !DILocation(line: 18, column: 7, scope: !183)
// CHECK:STDOUT: !195 = !{null, !7, !7}
// CHECK:STDOUT: !196 = !DISubroutineType(types: !195)
// CHECK:STDOUT: !197 = !DILocation(line: 19, column: 7, scope: !183)
// CHECK:STDOUT: !198 = !DILocation(line: 21, column: 5, scope: !183)
// CHECK:STDOUT: !199 = !DILocation(line: 21, column: 24, scope: !183)
// CHECK:STDOUT: !201 = !DILocation(line: 24, column: 3, scope: !183)
// CHECK:STDOUT: !202 = !{!184}
// CHECK:STDOUT: !203 = distinct !DISubprogram(name: "Discard", linkageName: "_CDiscard.Main.55456748a8a2eb70", scope: null, file: !172, line: 13, type: !196, spFlags: DISPFlagDefinition, unit: !173, retainedNodes: !209)
// CHECK:STDOUT: !204 = !DILocalVariable(arg: 1, scope: !203, type: !7)
// CHECK:STDOUT: !205 = !DILocalVariable(arg: 2, scope: !203, type: !7)
// CHECK:STDOUT: !208 = !DILocation(line: 13, column: 1, scope: !203)
// CHECK:STDOUT: !209 = !{!204, !205}
// CHECK:STDOUT:
