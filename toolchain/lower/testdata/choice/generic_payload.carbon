// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/choice/generic_payload.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/choice/generic_payload.carbon

// Per-specific payload layout (W5-S3b, risk R-1's derived numbers): each
// specific's payload region lowers as its own `[N x i8]` byte array from the
// RECOMPUTED layout — `Pair(i32)` is `[8 x i8]` ((i32, i32), align 4) and
// `Pair(i64)` is `[16 x i8]` ((i64, i64), align 8). Equal regions, `[0 x i8]`
// (a leaked sentinel), or numbers off the derivation falsify the eval-time
// recompute. Both constructors called from one function must produce two
// distinct specific function bodies (risk R-3), each storing through its own
// specific's region type at byte offset zero (F-007k).

// --- two_sizes.carbon
library "[[@TEST_NAME]]";

choice Pair(T: type) {
  Both(x: T, y: T),
  Neither
}

fn Classify32(p: Pair(i32)) -> i32 {
  match (p) {
    case .Neither => { return 0; }
    default => { return 1; }
  }
}

fn Classify64(p: Pair(i64)) -> i32 {
  match (p) {
    case .Neither => { return 0; }
    default => { return 1; }
  }
}

fn Run() -> i32 {
  let a: Pair(i32) = Pair(i32).Both(1, 2);
  let b: Pair(i64) = Pair(i64).Both(3, 4);
  return Classify32(a) + Classify64(b) - 2;
}

// --- mixed.carbon
library "[[@TEST_NAME]]";

// The mixed-alternative max-of-fields flip: in `M(i8)` the concrete `(i32,)`
// payload is largest — `[4 x i8]` — and in `M(i64)` the substituted
// `(i64, i64)` payload is — `[16 x i8]`.
choice M(T: type) {
  Small(a: i32),
  Big(x: T, y: T),
  None
}

fn F8(m: M(i8)) -> i32 {
  match (m) {
    case .None => { return 0; }
    default => { return 1; }
  }
}

fn F64(m: M(i64)) -> i32 {
  match (m) {
    case .None => { return 0; }
    default => { return 1; }
  }
}

fn Run() -> i32 {
  let s: M(i8) = M(i8).Small(1);
  let b: M(i64) = M(i64).Big(3, 4);
  return F8(s) + F64(b) - 2;
}

// --- destructure.carbon
library "[[@TEST_NAME]]";

// The check-side destructure subfile's lower counterpart: `case .Some(v: i32)`
// on a concrete specific extracts the payload tuple from the `[4 x i8]`
// region at offset zero (F-007k) after the discriminant test.
choice Opt(T: type) {
  Some(value: T),
  None
}

fn Get(o: Opt(i32)) -> i32 {
  match (o) {
    case .Some(v: i32) => { return v; }
    case .None => { return -1; }
  }
  // Unreachable: every arm returns.
  return -2;
}

fn Run() -> i32 {
  let s: Opt(i32) = Opt(i32).Some(42);
  return Get(s) - 42;
}

// --- optional.carbon
library "[[@TEST_NAME]]";

// The doc's `Optional` shape: `.None` and `.Some(42)` constructed at runtime
// and dispatched by discriminant; the payload region is `[4 x i8]`.
choice Optional(T: type) {
  Some(value: T),
  None
}

fn IsPresent(o: Optional(i32)) -> i32 {
  match (o) {
    case .None => { return 0; }
    default => { return 1; }
  }
}

fn Run() -> i32 {
  let n: Optional(i32) = Optional(i32).None;
  if (IsPresent(n) != 0) {
    return 1;
  }
  let s: Optional(i32) = Optional(i32).Some(42);
  return IsPresent(s) - 1;
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'two_sizes.carbon'
// CHECK:STDOUT: source_filename = "two_sizes.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Pair.val.352 = internal constant <{ <{ i1, [3 x i8] }>, [8 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [8 x i8] zeroinitializer }>
// CHECK:STDOUT: @Pair.val.34a = internal constant <{ <{ i1, [7 x i8] }>, [16 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [16 x i8] zeroinitializer }>
// CHECK:STDOUT: @Pair.val.895.loc3_22.7 = internal constant <{ <{ i1, [3 x i8] }>, [8 x i8] }> zeroinitializer
// CHECK:STDOUT: @Pair.val.0f3.loc3_22.7 = internal constant <{ <{ i1, [7 x i8] }>, [16 x i8] }> zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CClassify32.Main(ptr %p) #0 !dbg !16 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_19.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [8 x i8] }>, ptr %p, i32 0, i32 0, !dbg !22
// CHECK:STDOUT:   %.loc10_19.4 = load i8, ptr %.loc10_19.3.discriminant, align 1, !dbg !22
// CHECK:STDOUT:   %.loc10_19.41 = trunc i8 %.loc10_19.4 to i1, !dbg !22
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc10_19.41, !dbg !22
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %match.case.then, label %match.case.else, !dbg !22
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 0, !dbg !23
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 1, !dbg !24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CClassify64.Main(ptr %p) #0 !dbg !26 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_19.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [16 x i8] }>, ptr %p, i32 0, i32 0, !dbg !32
// CHECK:STDOUT:   %.loc17_19.4 = load i8, ptr %.loc17_19.3.discriminant, align 1, !dbg !32
// CHECK:STDOUT:   %.loc17_19.41 = trunc i8 %.loc17_19.4 to i1, !dbg !32
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc17_19.41, !dbg !32
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %match.case.then, label %match.case.else, !dbg !32
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 0, !dbg !33
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 1, !dbg !34
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !36 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc23_41.1.temp = alloca <{ <{ i1, [3 x i8] }>, [8 x i8] }>, align 4, !dbg !39
// CHECK:STDOUT:   %.loc24_41.1.temp = alloca <{ <{ i1, [7 x i8] }>, [16 x i8] }>, align 8, !dbg !44
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc23_41.1.temp), !dbg !39
// CHECK:STDOUT:   call void @_CBoth.Pair.Main.55456748a8a2eb70(ptr %.loc23_41.1.temp, i32 1, i32 2), !dbg !39
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc24_41.1.temp), !dbg !44
// CHECK:STDOUT:   call void @_CBoth.Pair.Main.91c23f20d9f8e694(ptr %.loc24_41.1.temp, i64 3, i64 4), !dbg !44
// CHECK:STDOUT:   %Classify32.call = call i32 @_CClassify32.Main(ptr %.loc23_41.1.temp), !dbg !50
// CHECK:STDOUT:   %Classify64.call = call i32 @_CClassify64.Main(ptr %.loc24_41.1.temp), !dbg !52
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %Classify32.call, %Classify64.call, !dbg !50
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.call = sub i32 %Int.as.AddWith.impl.Op.call, 2, !dbg !50
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2558fa1ecb5803a6(ptr %.loc24_41.1.temp), !dbg !44
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7c86812d6ac77066(ptr %.loc23_41.1.temp), !dbg !39
// CHECK:STDOUT:   ret i32 %Int.as.SubWith.impl.Op.call, !dbg !53
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.fc15717ff86e8f89:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !54 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i64, i64 }, ptr %self, i32 0, i32 1, !dbg !56
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %tuple.elem1.tuple.elem), !dbg !56
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i64, i64 }, ptr %self, i32 0, i32 0, !dbg !56
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %tuple.elem0.tuple.elem), !dbg !56
// CHECK:STDOUT:   ret void, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.d43520a913e5d1c8:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !60 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.b291a8cb0f59c3be:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !64 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_41.1.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [16 x i8] }>, ptr %self, i32 0, i32 1, !dbg !66
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7ee43d81d1c6c25e(ptr %.loc24_41.1.payload), !dbg !66
// CHECK:STDOUT:   %.loc24_41.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [16 x i8] }>, ptr %self, i32 0, i32 0, !dbg !66
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc24_41.4.discriminant), !dbg !66
// CHECK:STDOUT:   ret void, !dbg !66
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e38ef8066d1761cf:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !70 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.35f6012581c5aabb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !74 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 1, !dbg !76
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem1.tuple.elem), !dbg !76
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %self, i32 0, i32 0, !dbg !76
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !76
// CHECK:STDOUT:   ret void, !dbg !76
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.434f9320a1d136eb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !80 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6f3261b2da0343e6:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !84 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc23_41.1.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 1, !dbg !86
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3e2a669f02ba9e76(ptr %.loc23_41.1.payload), !dbg !86
// CHECK:STDOUT:   %.loc23_41.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [8 x i8] }>, ptr %self, i32 0, i32 0, !dbg !86
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc23_41.4.discriminant), !dbg !86
// CHECK:STDOUT:   ret void, !dbg !86
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e6e2a9ece4853ef6:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !88 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBoth.Pair.Main.55456748a8a2eb70(ptr sret(<{ <{ i1, [3 x i8] }>, [8 x i8] }>) %return, i32 %_, i32 %_1) #0 !dbg !92 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_22.1.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 0, !dbg !95
// CHECK:STDOUT:   %.loc3_22.4.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [8 x i8] }>, ptr %return, i32 0, i32 1, !dbg !95
// CHECK:STDOUT:   %.loc3_22.5.Both = getelementptr inbounds nuw [8 x i8], ptr %.loc3_22.4.payload, i32 0, i32 0, !dbg !95
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Pair.val.895.loc3_22.7, i64 12, i1 false), !dbg !95
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.loc3_22.5.Both, i32 0, i32 0, !dbg !96
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !96
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i32, i32 }, ptr %.loc3_22.5.Both, i32 0, i32 1, !dbg !96
// CHECK:STDOUT:   store i32 %_1, ptr %tuple.elem1.tuple.elem, align 4, !dbg !96
// CHECK:STDOUT:   ret void, !dbg !95
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBoth.Pair.Main.91c23f20d9f8e694(ptr sret(<{ <{ i1, [7 x i8] }>, [16 x i8] }>) %return, i64 %_, i64 %_1) #0 !dbg !98 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_22.1.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [16 x i8] }>, ptr %return, i32 0, i32 0, !dbg !101
// CHECK:STDOUT:   %.loc3_22.4.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [16 x i8] }>, ptr %return, i32 0, i32 1, !dbg !101
// CHECK:STDOUT:   %.loc3_22.5.Both = getelementptr inbounds nuw [16 x i8], ptr %.loc3_22.4.payload, i32 0, i32 0, !dbg !101
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @Pair.val.0f3.loc3_22.7, i64 24, i1 false), !dbg !101
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i64, i64 }, ptr %.loc3_22.5.Both, i32 0, i32 0, !dbg !102
// CHECK:STDOUT:   store i64 %_, ptr %tuple.elem0.tuple.elem, align 8, !dbg !102
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i64, i64 }, ptr %.loc3_22.5.Both, i32 0, i32 1, !dbg !102
// CHECK:STDOUT:   store i64 %_1, ptr %tuple.elem1.tuple.elem, align 8, !dbg !102
// CHECK:STDOUT:   ret void, !dbg !101
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.2558fa1ecb5803a6(ptr %t) #0 !dbg !105 {
// CHECK:STDOUT:   call void @"_COp.e38ef8066d1761cf:core.SubobjectDestroy.Core"(ptr %t), !dbg !109
// CHECK:STDOUT:   ret void, !dbg !110
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7c86812d6ac77066(ptr %t) #0 !dbg !112 {
// CHECK:STDOUT:   call void @"_COp.e6e2a9ece4853ef6:core.SubobjectDestroy.Core"(ptr %t), !dbg !116
// CHECK:STDOUT:   ret void, !dbg !117
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !119 {
// CHECK:STDOUT:   ret void, !dbg !124
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7ee43d81d1c6c25e(ptr %t) #0 !dbg !126 {
// CHECK:STDOUT:   call void @"_COp.d43520a913e5d1c8:core.SubobjectDestroy.Core"(ptr %t), !dbg !130
// CHECK:STDOUT:   ret void, !dbg !131
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.32da17a238977846(ptr %t) #0 !dbg !133 {
// CHECK:STDOUT:   ret void, !dbg !138
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !140 {
// CHECK:STDOUT:   ret void, !dbg !145
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.3e2a669f02ba9e76(ptr %t) #0 !dbg !147 {
// CHECK:STDOUT:   call void @"_COp.434f9320a1d136eb:core.SubobjectDestroy.Core"(ptr %t), !dbg !151
// CHECK:STDOUT:   ret void, !dbg !152
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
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
// CHECK:STDOUT: !4 = !DIFile(filename: "two_sizes.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 1, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!7, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !{null, !9}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !16 = distinct !DISubprogram(name: "Classify32", linkageName: "_CClassify32.Main", scope: null, file: !4, line: 8, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !25)
// CHECK:STDOUT: !17 = !DILocalVariable(arg: 1, scope: !16, type: !9)
// CHECK:STDOUT: !22 = !DILocation(line: 10, column: 5, scope: !16)
// CHECK:STDOUT: !23 = !DILocation(line: 10, column: 24, scope: !16)
// CHECK:STDOUT: !24 = !DILocation(line: 11, column: 18, scope: !16)
// CHECK:STDOUT: !25 = !{!17}
// CHECK:STDOUT: !26 = distinct !DISubprogram(name: "Classify64", linkageName: "_CClassify64.Main", scope: null, file: !4, line: 15, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !35)
// CHECK:STDOUT: !27 = !DILocalVariable(arg: 1, scope: !26, type: !9)
// CHECK:STDOUT: !32 = !DILocation(line: 17, column: 5, scope: !26)
// CHECK:STDOUT: !33 = !DILocation(line: 17, column: 24, scope: !26)
// CHECK:STDOUT: !34 = !DILocation(line: 18, column: 18, scope: !26)
// CHECK:STDOUT: !35 = !{!27}
// CHECK:STDOUT: !36 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !4, line: 22, type: !13, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !39 = !DILocation(line: 23, column: 22, scope: !36)
// CHECK:STDOUT: !40 = !{!9, !7, !7}
// CHECK:STDOUT: !41 = !DISubroutineType(types: !40)
// CHECK:STDOUT: !44 = !DILocation(line: 24, column: 22, scope: !36)
// CHECK:STDOUT: !45 = !{!9, !8, !8}
// CHECK:STDOUT: !46 = !DISubroutineType(types: !45)
// CHECK:STDOUT: !50 = !DILocation(line: 25, column: 10, scope: !36)
// CHECK:STDOUT: !52 = !DILocation(line: 25, column: 26, scope: !36)
// CHECK:STDOUT: !53 = !DILocation(line: 25, column: 3, scope: !36)
// CHECK:STDOUT: !54 = distinct !DISubprogram(name: "Op", linkageName: "_COp.fc15717ff86e8f89:core.SubobjectDestroy.Core", scope: null, file: !4, line: 24, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !59)
// CHECK:STDOUT: !55 = !DILocalVariable(arg: 1, scope: !54, type: !9)
// CHECK:STDOUT: !56 = !DILocation(line: 24, column: 22, scope: !54)
// CHECK:STDOUT: !57 = !{null, !8}
// CHECK:STDOUT: !58 = !DISubroutineType(types: !57)
// CHECK:STDOUT: !59 = !{!55}
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "Op", linkageName: "_COp.d43520a913e5d1c8:core.SubobjectDestroy.Core", scope: null, file: !4, line: 24, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !63)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !9)
// CHECK:STDOUT: !62 = !DILocation(line: 24, column: 22, scope: !60)
// CHECK:STDOUT: !63 = !{!61}
// CHECK:STDOUT: !64 = distinct !DISubprogram(name: "Op", linkageName: "_COp.b291a8cb0f59c3be:core.SubobjectDestroy.Core", scope: null, file: !4, line: 24, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !69)
// CHECK:STDOUT: !65 = !DILocalVariable(arg: 1, scope: !64, type: !9)
// CHECK:STDOUT: !66 = !DILocation(line: 24, column: 22, scope: !64)
// CHECK:STDOUT: !67 = !{null, !6}
// CHECK:STDOUT: !68 = !DISubroutineType(types: !67)
// CHECK:STDOUT: !69 = !{!65}
// CHECK:STDOUT: !70 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e38ef8066d1761cf:core.SubobjectDestroy.Core", scope: null, file: !4, line: 24, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !73)
// CHECK:STDOUT: !71 = !DILocalVariable(arg: 1, scope: !70, type: !9)
// CHECK:STDOUT: !72 = !DILocation(line: 24, column: 22, scope: !70)
// CHECK:STDOUT: !73 = !{!71}
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "Op", linkageName: "_COp.35f6012581c5aabb:core.SubobjectDestroy.Core", scope: null, file: !4, line: 23, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !79)
// CHECK:STDOUT: !75 = !DILocalVariable(arg: 1, scope: !74, type: !9)
// CHECK:STDOUT: !76 = !DILocation(line: 23, column: 22, scope: !74)
// CHECK:STDOUT: !77 = !{null, !7}
// CHECK:STDOUT: !78 = !DISubroutineType(types: !77)
// CHECK:STDOUT: !79 = !{!75}
// CHECK:STDOUT: !80 = distinct !DISubprogram(name: "Op", linkageName: "_COp.434f9320a1d136eb:core.SubobjectDestroy.Core", scope: null, file: !4, line: 23, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !83)
// CHECK:STDOUT: !81 = !DILocalVariable(arg: 1, scope: !80, type: !9)
// CHECK:STDOUT: !82 = !DILocation(line: 23, column: 22, scope: !80)
// CHECK:STDOUT: !83 = !{!81}
// CHECK:STDOUT: !84 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6f3261b2da0343e6:core.SubobjectDestroy.Core", scope: null, file: !4, line: 23, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !87)
// CHECK:STDOUT: !85 = !DILocalVariable(arg: 1, scope: !84, type: !9)
// CHECK:STDOUT: !86 = !DILocation(line: 23, column: 22, scope: !84)
// CHECK:STDOUT: !87 = !{!85}
// CHECK:STDOUT: !88 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e6e2a9ece4853ef6:core.SubobjectDestroy.Core", scope: null, file: !4, line: 23, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !91)
// CHECK:STDOUT: !89 = !DILocalVariable(arg: 1, scope: !88, type: !9)
// CHECK:STDOUT: !90 = !DILocation(line: 23, column: 22, scope: !88)
// CHECK:STDOUT: !91 = !{!89}
// CHECK:STDOUT: !92 = distinct !DISubprogram(name: "Both", linkageName: "_CBoth.Pair.Main.55456748a8a2eb70", scope: null, file: !4, line: 3, type: !41, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !97)
// CHECK:STDOUT: !93 = !DILocalVariable(arg: 1, scope: !92, type: !7)
// CHECK:STDOUT: !94 = !DILocalVariable(arg: 2, scope: !92, type: !7)
// CHECK:STDOUT: !95 = !DILocation(line: 3, column: 1, scope: !92)
// CHECK:STDOUT: !96 = !DILocation(line: 4, column: 19, scope: !92)
// CHECK:STDOUT: !97 = !{!93, !94}
// CHECK:STDOUT: !98 = distinct !DISubprogram(name: "Both", linkageName: "_CBoth.Pair.Main.91c23f20d9f8e694", scope: null, file: !4, line: 3, type: !46, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !103)
// CHECK:STDOUT: !99 = !DILocalVariable(arg: 1, scope: !98, type: !8)
// CHECK:STDOUT: !100 = !DILocalVariable(arg: 2, scope: !98, type: !8)
// CHECK:STDOUT: !101 = !DILocation(line: 3, column: 1, scope: !98)
// CHECK:STDOUT: !102 = !DILocation(line: 4, column: 19, scope: !98)
// CHECK:STDOUT: !103 = !{!99, !100}
// CHECK:STDOUT: !104 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !105 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.2558fa1ecb5803a6", scope: null, file: !104, line: 36, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !111)
// CHECK:STDOUT: !106 = !DILocalVariable(arg: 1, scope: !105, type: !9)
// CHECK:STDOUT: !109 = !DILocation(line: 38, column: 5, scope: !105)
// CHECK:STDOUT: !110 = !DILocation(line: 36, column: 1, scope: !105)
// CHECK:STDOUT: !111 = !{!106}
// CHECK:STDOUT: !112 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7c86812d6ac77066", scope: null, file: !104, line: 36, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !118)
// CHECK:STDOUT: !113 = !DILocalVariable(arg: 1, scope: !112, type: !9)
// CHECK:STDOUT: !116 = !DILocation(line: 38, column: 5, scope: !112)
// CHECK:STDOUT: !117 = !DILocation(line: 36, column: 1, scope: !112)
// CHECK:STDOUT: !118 = !{!113}
// CHECK:STDOUT: !119 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !104, line: 36, type: !58, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !125)
// CHECK:STDOUT: !120 = !DILocalVariable(arg: 1, scope: !119, type: !8)
// CHECK:STDOUT: !124 = !DILocation(line: 36, column: 1, scope: !119)
// CHECK:STDOUT: !125 = !{!120}
// CHECK:STDOUT: !126 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7ee43d81d1c6c25e", scope: null, file: !104, line: 36, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !132)
// CHECK:STDOUT: !127 = !DILocalVariable(arg: 1, scope: !126, type: !9)
// CHECK:STDOUT: !130 = !DILocation(line: 38, column: 5, scope: !126)
// CHECK:STDOUT: !131 = !DILocation(line: 36, column: 1, scope: !126)
// CHECK:STDOUT: !132 = !{!127}
// CHECK:STDOUT: !133 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.32da17a238977846", scope: null, file: !104, line: 36, type: !68, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !139)
// CHECK:STDOUT: !134 = !DILocalVariable(arg: 1, scope: !133, type: !6)
// CHECK:STDOUT: !138 = !DILocation(line: 36, column: 1, scope: !133)
// CHECK:STDOUT: !139 = !{!134}
// CHECK:STDOUT: !140 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !104, line: 36, type: !78, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !146)
// CHECK:STDOUT: !141 = !DILocalVariable(arg: 1, scope: !140, type: !7)
// CHECK:STDOUT: !145 = !DILocation(line: 36, column: 1, scope: !140)
// CHECK:STDOUT: !146 = !{!141}
// CHECK:STDOUT: !147 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.3e2a669f02ba9e76", scope: null, file: !104, line: 36, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !153)
// CHECK:STDOUT: !148 = !DILocalVariable(arg: 1, scope: !147, type: !9)
// CHECK:STDOUT: !151 = !DILocation(line: 38, column: 5, scope: !147)
// CHECK:STDOUT: !152 = !DILocation(line: 36, column: 1, scope: !147)
// CHECK:STDOUT: !153 = !{!148}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'mixed.carbon'
// CHECK:STDOUT: source_filename = "mixed.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @M.val.eca = internal constant <{ <{ i2, [3 x i8] }>, [4 x i8] }> <{ <{ i2, [3 x i8] }> <{ i2 -2, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @M.val.d8b = internal constant <{ <{ i2, [7 x i8] }>, [16 x i8] }> <{ <{ i2, [7 x i8] }> <{ i2 -2, [7 x i8] zeroinitializer }>, [16 x i8] zeroinitializer }>
// CHECK:STDOUT: @M.val.190.loc6_19.7 = internal constant <{ <{ i2, [7 x i8] }>, [16 x i8] }> <{ <{ i2, [7 x i8] }> <{ i2 1, [7 x i8] zeroinitializer }>, [16 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CF8.Main(ptr %m) #0 !dbg !158 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_16.3.discriminant = getelementptr inbounds nuw <{ <{ i2, [3 x i8] }>, [4 x i8] }>, ptr %m, i32 0, i32 0, !dbg !164
// CHECK:STDOUT:   %.loc14_16.4 = load i8, ptr %.loc14_16.3.discriminant, align 1, !dbg !164
// CHECK:STDOUT:   %.loc14_16.41 = trunc i8 %.loc14_16.4 to i2, !dbg !164
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i2 -2, %.loc14_16.41, !dbg !164
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %match.case.then, label %match.case.else, !dbg !164
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 0, !dbg !165
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 1, !dbg !166
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CF64.Main(ptr %m) #0 !dbg !168 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_16.3.discriminant = getelementptr inbounds nuw <{ <{ i2, [7 x i8] }>, [16 x i8] }>, ptr %m, i32 0, i32 0, !dbg !174
// CHECK:STDOUT:   %.loc21_16.4 = load i8, ptr %.loc21_16.3.discriminant, align 1, !dbg !174
// CHECK:STDOUT:   %.loc21_16.41 = trunc i8 %.loc21_16.4 to i2, !dbg !174
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i2 -2, %.loc21_16.41, !dbg !174
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %match.case.then, label %match.case.else, !dbg !174
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 0, !dbg !175
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 1, !dbg !176
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !178 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc27_31.1.temp = alloca <{ <{ i2, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !181
// CHECK:STDOUT:   %.loc28_34.1.temp = alloca <{ <{ i2, [7 x i8] }>, [16 x i8] }>, align 8, !dbg !186
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc27_31.1.temp), !dbg !181
// CHECK:STDOUT:   call void @_CSmall.M.Main.9a4e391514a21955(ptr %.loc27_31.1.temp, i32 1), !dbg !181
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc28_34.1.temp), !dbg !186
// CHECK:STDOUT:   call void @_CBig.M.Main.91c23f20d9f8e694(ptr %.loc28_34.1.temp, i64 3, i64 4), !dbg !186
// CHECK:STDOUT:   %F8.call = call i32 @_CF8.Main(ptr %.loc27_31.1.temp), !dbg !190
// CHECK:STDOUT:   %F64.call = call i32 @_CF64.Main(ptr %.loc28_34.1.temp), !dbg !192
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %F8.call, %F64.call, !dbg !190
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.call = sub i32 %Int.as.AddWith.impl.Op.call, 2, !dbg !190
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.17f85792610dcdf4(ptr %.loc28_34.1.temp), !dbg !186
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b57563a2106debf3(ptr %.loc27_31.1.temp), !dbg !181
// CHECK:STDOUT:   ret i32 %Int.as.SubWith.impl.Op.call, !dbg !193
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.294984b7f996c3ff:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !194 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !196
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !196
// CHECK:STDOUT:   ret void, !dbg !196
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.fc15717ff86e8f89:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !198 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i64, i64 }, ptr %self, i32 0, i32 1, !dbg !200
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %tuple.elem1.tuple.elem), !dbg !200
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i64, i64 }, ptr %self, i32 0, i32 0, !dbg !200
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %tuple.elem0.tuple.elem), !dbg !200
// CHECK:STDOUT:   ret void, !dbg !200
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.7c1f421cb09fd4eb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !202 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !204
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6624e331dcf970ce:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !206 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc28_34.1.payload = getelementptr inbounds nuw <{ <{ i2, [7 x i8] }>, [16 x i8] }>, ptr %self, i32 0, i32 1, !dbg !208
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.930126ce21508358(ptr %.loc28_34.1.payload), !dbg !208
// CHECK:STDOUT:   %.loc28_34.4.discriminant = getelementptr inbounds nuw <{ <{ i2, [7 x i8] }>, [16 x i8] }>, ptr %self, i32 0, i32 0, !dbg !208
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.78af36c14aa18688(ptr %.loc28_34.4.discriminant), !dbg !208
// CHECK:STDOUT:   ret void, !dbg !208
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.3126994e24e80303:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !212 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !214
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.9349afaa152fefbb:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !216 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i8, i8 }, ptr %self, i32 0, i32 1, !dbg !218
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %tuple.elem1.tuple.elem), !dbg !218
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i8, i8 }, ptr %self, i32 0, i32 0, !dbg !218
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %tuple.elem0.tuple.elem), !dbg !218
// CHECK:STDOUT:   ret void, !dbg !218
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.8f30c1ecf36118d6:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !222 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !224
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.68f2d2a950693f90:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !226 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc27_31.1.payload = getelementptr inbounds nuw <{ <{ i2, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !228
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.ef65db8fcffda911(ptr %.loc27_31.1.payload), !dbg !228
// CHECK:STDOUT:   %.loc27_31.4.discriminant = getelementptr inbounds nuw <{ <{ i2, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !228
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.78af36c14aa18688(ptr %.loc27_31.4.discriminant), !dbg !228
// CHECK:STDOUT:   ret void, !dbg !228
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.a33a068264bd753b:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !230 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !232
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSmall.M.Main.9a4e391514a21955(ptr sret(<{ <{ i2, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !234 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_19.1.discriminant = getelementptr inbounds nuw <{ <{ i2, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !236
// CHECK:STDOUT:   %.loc6_19.4.payload = getelementptr inbounds nuw <{ <{ i2, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !236
// CHECK:STDOUT:   %.loc6_19.5.Small = getelementptr inbounds nuw [4 x i8], ptr %.loc6_19.4.payload, i32 0, i32 0, !dbg !236
// CHECK:STDOUT:   %.loc7_16.2.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !237
// CHECK:STDOUT:   store { i32 } %.loc7_16.2.tuple.init, ptr %.loc6_19.5.Small, align 4, !dbg !236
// CHECK:STDOUT:   store i8 0, ptr %.loc6_19.1.discriminant, align 1, !dbg !236
// CHECK:STDOUT:   ret void, !dbg !236
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBig.M.Main.91c23f20d9f8e694(ptr sret(<{ <{ i2, [7 x i8] }>, [16 x i8] }>) %return, i64 %_, i64 %_1) #0 !dbg !239 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_19.1.discriminant = getelementptr inbounds nuw <{ <{ i2, [7 x i8] }>, [16 x i8] }>, ptr %return, i32 0, i32 0, !dbg !242
// CHECK:STDOUT:   %.loc6_19.4.payload = getelementptr inbounds nuw <{ <{ i2, [7 x i8] }>, [16 x i8] }>, ptr %return, i32 0, i32 1, !dbg !242
// CHECK:STDOUT:   %.loc6_19.5.Big = getelementptr inbounds nuw [16 x i8], ptr %.loc6_19.4.payload, i32 0, i32 0, !dbg !242
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @M.val.190.loc6_19.7, i64 24, i1 false), !dbg !242
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i64, i64 }, ptr %.loc6_19.5.Big, i32 0, i32 0, !dbg !243
// CHECK:STDOUT:   store i64 %_, ptr %tuple.elem0.tuple.elem, align 8, !dbg !243
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i64, i64 }, ptr %.loc6_19.5.Big, i32 0, i32 1, !dbg !243
// CHECK:STDOUT:   store i64 %_1, ptr %tuple.elem1.tuple.elem, align 8, !dbg !243
// CHECK:STDOUT:   ret void, !dbg !242
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.17f85792610dcdf4(ptr %t) #0 !dbg !245 {
// CHECK:STDOUT:   call void @"_COp.3126994e24e80303:core.SubobjectDestroy.Core"(ptr %t), !dbg !249
// CHECK:STDOUT:   ret void, !dbg !250
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.b57563a2106debf3(ptr %t) #0 !dbg !252 {
// CHECK:STDOUT:   call void @"_COp.a33a068264bd753b:core.SubobjectDestroy.Core"(ptr %t), !dbg !256
// CHECK:STDOUT:   ret void, !dbg !257
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !259 {
// CHECK:STDOUT:   ret void, !dbg !264
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !266 {
// CHECK:STDOUT:   ret void, !dbg !271
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.930126ce21508358(ptr %t) #0 !dbg !273 {
// CHECK:STDOUT:   call void @"_COp.7c1f421cb09fd4eb:core.SubobjectDestroy.Core"(ptr %t), !dbg !277
// CHECK:STDOUT:   ret void, !dbg !278
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.78af36c14aa18688(ptr %t) #0 !dbg !280 {
// CHECK:STDOUT:   ret void, !dbg !285
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.6fb12317fdf5c9b3(ptr %t) #0 !dbg !287 {
// CHECK:STDOUT:   ret void, !dbg !292
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.ef65db8fcffda911(ptr %t) #0 !dbg !294 {
// CHECK:STDOUT:   call void @"_COp.8f30c1ecf36118d6:core.SubobjectDestroy.Core"(ptr %t), !dbg !298
// CHECK:STDOUT:   ret void, !dbg !299
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.7e9df21fc3951ad1, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.78af36c14aa18688, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.6fb12317fdf5c9b3, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!155}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!7, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !{null, !9}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !45 = !{!9, !8, !8}
// CHECK:STDOUT: !46 = !DISubroutineType(types: !45)
// CHECK:STDOUT: !57 = !{null, !8}
// CHECK:STDOUT: !58 = !DISubroutineType(types: !57)
// CHECK:STDOUT: !77 = !{null, !7}
// CHECK:STDOUT: !78 = !DISubroutineType(types: !77)
// CHECK:STDOUT: !104 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !154 = !DIFile(filename: "mixed.carbon", directory: "")
// CHECK:STDOUT: !155 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !154, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !156 = !DIBasicType(name: "int", size: 2, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !157 = !DIBasicType(name: "int", size: 8, encoding: DW_ATE_signed)
// CHECK:STDOUT: !158 = distinct !DISubprogram(name: "F8", linkageName: "_CF8.Main", scope: null, file: !154, line: 12, type: !11, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !167)
// CHECK:STDOUT: !159 = !DILocalVariable(arg: 1, scope: !158, type: !9)
// CHECK:STDOUT: !164 = !DILocation(line: 14, column: 5, scope: !158)
// CHECK:STDOUT: !165 = !DILocation(line: 14, column: 21, scope: !158)
// CHECK:STDOUT: !166 = !DILocation(line: 15, column: 18, scope: !158)
// CHECK:STDOUT: !167 = !{!159}
// CHECK:STDOUT: !168 = distinct !DISubprogram(name: "F64", linkageName: "_CF64.Main", scope: null, file: !154, line: 19, type: !11, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !177)
// CHECK:STDOUT: !169 = !DILocalVariable(arg: 1, scope: !168, type: !9)
// CHECK:STDOUT: !174 = !DILocation(line: 21, column: 5, scope: !168)
// CHECK:STDOUT: !175 = !DILocation(line: 21, column: 21, scope: !168)
// CHECK:STDOUT: !176 = !DILocation(line: 22, column: 18, scope: !168)
// CHECK:STDOUT: !177 = !{!169}
// CHECK:STDOUT: !178 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !154, line: 26, type: !13, spFlags: DISPFlagDefinition, unit: !155)
// CHECK:STDOUT: !181 = !DILocation(line: 27, column: 18, scope: !178)
// CHECK:STDOUT: !182 = !{!9, !7}
// CHECK:STDOUT: !183 = !DISubroutineType(types: !182)
// CHECK:STDOUT: !186 = !DILocation(line: 28, column: 19, scope: !178)
// CHECK:STDOUT: !190 = !DILocation(line: 29, column: 10, scope: !178)
// CHECK:STDOUT: !192 = !DILocation(line: 29, column: 18, scope: !178)
// CHECK:STDOUT: !193 = !DILocation(line: 29, column: 3, scope: !178)
// CHECK:STDOUT: !194 = distinct !DISubprogram(name: "Op", linkageName: "_COp.294984b7f996c3ff:core.SubobjectDestroy.Core", scope: null, file: !154, line: 28, type: !15, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !197)
// CHECK:STDOUT: !195 = !DILocalVariable(arg: 1, scope: !194, type: !9)
// CHECK:STDOUT: !196 = !DILocation(line: 28, column: 19, scope: !194)
// CHECK:STDOUT: !197 = !{!195}
// CHECK:STDOUT: !198 = distinct !DISubprogram(name: "Op", linkageName: "_COp.fc15717ff86e8f89:core.SubobjectDestroy.Core", scope: null, file: !154, line: 28, type: !15, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !201)
// CHECK:STDOUT: !199 = !DILocalVariable(arg: 1, scope: !198, type: !9)
// CHECK:STDOUT: !200 = !DILocation(line: 28, column: 19, scope: !198)
// CHECK:STDOUT: !201 = !{!199}
// CHECK:STDOUT: !202 = distinct !DISubprogram(name: "Op", linkageName: "_COp.7c1f421cb09fd4eb:core.SubobjectDestroy.Core", scope: null, file: !154, line: 28, type: !15, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !205)
// CHECK:STDOUT: !203 = !DILocalVariable(arg: 1, scope: !202, type: !9)
// CHECK:STDOUT: !204 = !DILocation(line: 28, column: 19, scope: !202)
// CHECK:STDOUT: !205 = !{!203}
// CHECK:STDOUT: !206 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6624e331dcf970ce:core.SubobjectDestroy.Core", scope: null, file: !154, line: 28, type: !15, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !211)
// CHECK:STDOUT: !207 = !DILocalVariable(arg: 1, scope: !206, type: !9)
// CHECK:STDOUT: !208 = !DILocation(line: 28, column: 19, scope: !206)
// CHECK:STDOUT: !209 = !{null, !156}
// CHECK:STDOUT: !210 = !DISubroutineType(types: !209)
// CHECK:STDOUT: !211 = !{!207}
// CHECK:STDOUT: !212 = distinct !DISubprogram(name: "Op", linkageName: "_COp.3126994e24e80303:core.SubobjectDestroy.Core", scope: null, file: !154, line: 28, type: !15, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !215)
// CHECK:STDOUT: !213 = !DILocalVariable(arg: 1, scope: !212, type: !9)
// CHECK:STDOUT: !214 = !DILocation(line: 28, column: 19, scope: !212)
// CHECK:STDOUT: !215 = !{!213}
// CHECK:STDOUT: !216 = distinct !DISubprogram(name: "Op", linkageName: "_COp.9349afaa152fefbb:core.SubobjectDestroy.Core", scope: null, file: !154, line: 27, type: !15, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !221)
// CHECK:STDOUT: !217 = !DILocalVariable(arg: 1, scope: !216, type: !9)
// CHECK:STDOUT: !218 = !DILocation(line: 27, column: 18, scope: !216)
// CHECK:STDOUT: !219 = !{null, !157}
// CHECK:STDOUT: !220 = !DISubroutineType(types: !219)
// CHECK:STDOUT: !221 = !{!217}
// CHECK:STDOUT: !222 = distinct !DISubprogram(name: "Op", linkageName: "_COp.8f30c1ecf36118d6:core.SubobjectDestroy.Core", scope: null, file: !154, line: 27, type: !15, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !225)
// CHECK:STDOUT: !223 = !DILocalVariable(arg: 1, scope: !222, type: !9)
// CHECK:STDOUT: !224 = !DILocation(line: 27, column: 18, scope: !222)
// CHECK:STDOUT: !225 = !{!223}
// CHECK:STDOUT: !226 = distinct !DISubprogram(name: "Op", linkageName: "_COp.68f2d2a950693f90:core.SubobjectDestroy.Core", scope: null, file: !154, line: 27, type: !15, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !229)
// CHECK:STDOUT: !227 = !DILocalVariable(arg: 1, scope: !226, type: !9)
// CHECK:STDOUT: !228 = !DILocation(line: 27, column: 18, scope: !226)
// CHECK:STDOUT: !229 = !{!227}
// CHECK:STDOUT: !230 = distinct !DISubprogram(name: "Op", linkageName: "_COp.a33a068264bd753b:core.SubobjectDestroy.Core", scope: null, file: !154, line: 27, type: !15, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !233)
// CHECK:STDOUT: !231 = !DILocalVariable(arg: 1, scope: !230, type: !9)
// CHECK:STDOUT: !232 = !DILocation(line: 27, column: 18, scope: !230)
// CHECK:STDOUT: !233 = !{!231}
// CHECK:STDOUT: !234 = distinct !DISubprogram(name: "Small", linkageName: "_CSmall.M.Main.9a4e391514a21955", scope: null, file: !154, line: 6, type: !183, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !238)
// CHECK:STDOUT: !235 = !DILocalVariable(arg: 1, scope: !234, type: !7)
// CHECK:STDOUT: !236 = !DILocation(line: 6, column: 1, scope: !234)
// CHECK:STDOUT: !237 = !DILocation(line: 7, column: 16, scope: !234)
// CHECK:STDOUT: !238 = !{!235}
// CHECK:STDOUT: !239 = distinct !DISubprogram(name: "Big", linkageName: "_CBig.M.Main.91c23f20d9f8e694", scope: null, file: !154, line: 6, type: !46, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !244)
// CHECK:STDOUT: !240 = !DILocalVariable(arg: 1, scope: !239, type: !8)
// CHECK:STDOUT: !241 = !DILocalVariable(arg: 2, scope: !239, type: !8)
// CHECK:STDOUT: !242 = !DILocation(line: 6, column: 1, scope: !239)
// CHECK:STDOUT: !243 = !DILocation(line: 8, column: 18, scope: !239)
// CHECK:STDOUT: !244 = !{!240, !241}
// CHECK:STDOUT: !245 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.17f85792610dcdf4", scope: null, file: !104, line: 36, type: !15, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !251)
// CHECK:STDOUT: !246 = !DILocalVariable(arg: 1, scope: !245, type: !9)
// CHECK:STDOUT: !249 = !DILocation(line: 38, column: 5, scope: !245)
// CHECK:STDOUT: !250 = !DILocation(line: 36, column: 1, scope: !245)
// CHECK:STDOUT: !251 = !{!246}
// CHECK:STDOUT: !252 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.b57563a2106debf3", scope: null, file: !104, line: 36, type: !15, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !258)
// CHECK:STDOUT: !253 = !DILocalVariable(arg: 1, scope: !252, type: !9)
// CHECK:STDOUT: !256 = !DILocation(line: 38, column: 5, scope: !252)
// CHECK:STDOUT: !257 = !DILocation(line: 36, column: 1, scope: !252)
// CHECK:STDOUT: !258 = !{!253}
// CHECK:STDOUT: !259 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !104, line: 36, type: !78, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !265)
// CHECK:STDOUT: !260 = !DILocalVariable(arg: 1, scope: !259, type: !7)
// CHECK:STDOUT: !264 = !DILocation(line: 36, column: 1, scope: !259)
// CHECK:STDOUT: !265 = !{!260}
// CHECK:STDOUT: !266 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !104, line: 36, type: !58, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !272)
// CHECK:STDOUT: !267 = !DILocalVariable(arg: 1, scope: !266, type: !8)
// CHECK:STDOUT: !271 = !DILocation(line: 36, column: 1, scope: !266)
// CHECK:STDOUT: !272 = !{!267}
// CHECK:STDOUT: !273 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.930126ce21508358", scope: null, file: !104, line: 36, type: !15, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !279)
// CHECK:STDOUT: !274 = !DILocalVariable(arg: 1, scope: !273, type: !9)
// CHECK:STDOUT: !277 = !DILocation(line: 38, column: 5, scope: !273)
// CHECK:STDOUT: !278 = !DILocation(line: 36, column: 1, scope: !273)
// CHECK:STDOUT: !279 = !{!274}
// CHECK:STDOUT: !280 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.78af36c14aa18688", scope: null, file: !104, line: 36, type: !210, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !286)
// CHECK:STDOUT: !281 = !DILocalVariable(arg: 1, scope: !280, type: !156)
// CHECK:STDOUT: !285 = !DILocation(line: 36, column: 1, scope: !280)
// CHECK:STDOUT: !286 = !{!281}
// CHECK:STDOUT: !287 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.6fb12317fdf5c9b3", scope: null, file: !104, line: 36, type: !220, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !293)
// CHECK:STDOUT: !288 = !DILocalVariable(arg: 1, scope: !287, type: !157)
// CHECK:STDOUT: !292 = !DILocation(line: 36, column: 1, scope: !287)
// CHECK:STDOUT: !293 = !{!288}
// CHECK:STDOUT: !294 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.ef65db8fcffda911", scope: null, file: !104, line: 36, type: !15, spFlags: DISPFlagDefinition, unit: !155, retainedNodes: !300)
// CHECK:STDOUT: !295 = !DILocalVariable(arg: 1, scope: !294, type: !9)
// CHECK:STDOUT: !298 = !DILocation(line: 38, column: 5, scope: !294)
// CHECK:STDOUT: !299 = !DILocation(line: 36, column: 1, scope: !294)
// CHECK:STDOUT: !300 = !{!295}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'destructure.carbon'
// CHECK:STDOUT: source_filename = "destructure.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Opt.val.306 = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @Opt.val.a68.loc6_21.7 = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGet.Main(ptr %o) #0 !dbg !303 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_24.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %o, i32 0, i32 0, !dbg !309
// CHECK:STDOUT:   %.loc13_24.4 = load i8, ptr %.loc13_24.3.discriminant, align 1, !dbg !309
// CHECK:STDOUT:   %.loc13_24.41 = trunc i8 %.loc13_24.4 to i1, !dbg !309
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc13 = icmp eq i1 false, %.loc13_24.41, !dbg !309
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc13, label %match.case.then.loc13, label %match.case.else.loc13, !dbg !309
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc13:                            ; preds = %entry
// CHECK:STDOUT:   %.loc13_24.7.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %o, i32 0, i32 1, !dbg !309
// CHECK:STDOUT:   %.loc13_24.8.Some = getelementptr inbounds nuw [4 x i8], ptr %.loc13_24.7.payload, i32 0, i32 0, !dbg !309
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc13_24.8.Some, i32 0, i32 0, !dbg !309
// CHECK:STDOUT:   %.loc13_24.9 = load i32, ptr %tuple.elem0.tuple.elem, align 4, !dbg !309
// CHECK:STDOUT:   ret i32 %.loc13_24.9, !dbg !312
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc13:                            ; preds = %entry
// CHECK:STDOUT:   %.loc14_16.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %o, i32 0, i32 0, !dbg !313
// CHECK:STDOUT:   %.loc14_16.4 = load i8, ptr %.loc14_16.3.discriminant, align 1, !dbg !313
// CHECK:STDOUT:   %.loc14_16.42 = trunc i8 %.loc14_16.4 to i1, !dbg !313
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc14 = icmp eq i1 true, %.loc14_16.42, !dbg !313
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc14, label %match.case.then.loc14, label %match.done, !dbg !313
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc14:                            ; preds = %match.case.else.loc13
// CHECK:STDOUT:   ret i32 -1, !dbg !314
// CHECK:STDOUT:
// CHECK:STDOUT: match.done:                                       ; preds = %match.case.else.loc13
// CHECK:STDOUT:   ret i32 -2, !dbg !316
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !318 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_37.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !321
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc21_37.1.temp), !dbg !321
// CHECK:STDOUT:   call void @_CSome.Opt.Main.55456748a8a2eb70(ptr %.loc21_37.1.temp, i32 42), !dbg !321
// CHECK:STDOUT:   %Get.call = call i32 @_CGet.Main(ptr %.loc21_37.1.temp), !dbg !325
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.call = sub i32 %Get.call, 42, !dbg !325
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.a4dcda0fdca2c39f(ptr %.loc21_37.1.temp), !dbg !321
// CHECK:STDOUT:   ret i32 %Int.as.SubWith.impl.Op.call, !dbg !326
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.294984b7f996c3ff:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !327 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !329
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !329
// CHECK:STDOUT:   ret void, !dbg !329
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.ece0ceb0f0392e87:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !331 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !333
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.023e708c215d3c34:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !335 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc21_37.1.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !337
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e24f2b9044402dda(ptr %.loc21_37.1.payload), !dbg !337
// CHECK:STDOUT:   %.loc21_37.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !337
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc21_37.4.discriminant), !dbg !337
// CHECK:STDOUT:   ret void, !dbg !337
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.90bb7c1938c3d484:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !339 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !341
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSome.Opt.Main.55456748a8a2eb70(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !343 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc6_21.1.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !345
// CHECK:STDOUT:   %.loc6_21.4.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !345
// CHECK:STDOUT:   %.loc6_21.5.Some = getelementptr inbounds nuw [4 x i8], ptr %.loc6_21.4.payload, i32 0, i32 0, !dbg !345
// CHECK:STDOUT:   %.loc7_17.1.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !346
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Opt.val.a68.loc6_21.7, i64 8, i1 false), !dbg !345
// CHECK:STDOUT:   store { i32 } %.loc7_17.1.tuple.init, ptr %.loc6_21.5.Some, align 4, !dbg !345
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc6_21.5.Some, i32 0, i32 0, !dbg !346
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !346
// CHECK:STDOUT:   ret void, !dbg !345
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.a4dcda0fdca2c39f(ptr %t) #0 !dbg !348 {
// CHECK:STDOUT:   call void @"_COp.90bb7c1938c3d484:core.SubobjectDestroy.Core"(ptr %t), !dbg !352
// CHECK:STDOUT:   ret void, !dbg !353
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !355 {
// CHECK:STDOUT:   ret void, !dbg !360
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.e24f2b9044402dda(ptr %t) #0 !dbg !362 {
// CHECK:STDOUT:   call void @"_COp.ece0ceb0f0392e87:core.SubobjectDestroy.Core"(ptr %t), !dbg !366
// CHECK:STDOUT:   ret void, !dbg !367
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.32da17a238977846(ptr %t) #0 !dbg !369 {
// CHECK:STDOUT:   ret void, !dbg !374
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!302}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 1, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!7, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !{null, !9}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !67 = !{null, !6}
// CHECK:STDOUT: !68 = !DISubroutineType(types: !67)
// CHECK:STDOUT: !77 = !{null, !7}
// CHECK:STDOUT: !78 = !DISubroutineType(types: !77)
// CHECK:STDOUT: !104 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !182 = !{!9, !7}
// CHECK:STDOUT: !183 = !DISubroutineType(types: !182)
// CHECK:STDOUT: !301 = !DIFile(filename: "destructure.carbon", directory: "")
// CHECK:STDOUT: !302 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !301, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !303 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Main", scope: null, file: !301, line: 11, type: !11, spFlags: DISPFlagDefinition, unit: !302, retainedNodes: !317)
// CHECK:STDOUT: !304 = !DILocalVariable(arg: 1, scope: !303, type: !9)
// CHECK:STDOUT: !309 = !DILocation(line: 13, column: 5, scope: !303)
// CHECK:STDOUT: !312 = !DILocation(line: 13, column: 29, scope: !303)
// CHECK:STDOUT: !313 = !DILocation(line: 14, column: 5, scope: !303)
// CHECK:STDOUT: !314 = !DILocation(line: 14, column: 21, scope: !303)
// CHECK:STDOUT: !316 = !DILocation(line: 17, column: 3, scope: !303)
// CHECK:STDOUT: !317 = !{!304}
// CHECK:STDOUT: !318 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !301, line: 20, type: !13, spFlags: DISPFlagDefinition, unit: !302)
// CHECK:STDOUT: !321 = !DILocation(line: 21, column: 21, scope: !318)
// CHECK:STDOUT: !325 = !DILocation(line: 22, column: 10, scope: !318)
// CHECK:STDOUT: !326 = !DILocation(line: 22, column: 3, scope: !318)
// CHECK:STDOUT: !327 = distinct !DISubprogram(name: "Op", linkageName: "_COp.294984b7f996c3ff:core.SubobjectDestroy.Core", scope: null, file: !301, line: 21, type: !15, spFlags: DISPFlagDefinition, unit: !302, retainedNodes: !330)
// CHECK:STDOUT: !328 = !DILocalVariable(arg: 1, scope: !327, type: !9)
// CHECK:STDOUT: !329 = !DILocation(line: 21, column: 21, scope: !327)
// CHECK:STDOUT: !330 = !{!328}
// CHECK:STDOUT: !331 = distinct !DISubprogram(name: "Op", linkageName: "_COp.ece0ceb0f0392e87:core.SubobjectDestroy.Core", scope: null, file: !301, line: 21, type: !15, spFlags: DISPFlagDefinition, unit: !302, retainedNodes: !334)
// CHECK:STDOUT: !332 = !DILocalVariable(arg: 1, scope: !331, type: !9)
// CHECK:STDOUT: !333 = !DILocation(line: 21, column: 21, scope: !331)
// CHECK:STDOUT: !334 = !{!332}
// CHECK:STDOUT: !335 = distinct !DISubprogram(name: "Op", linkageName: "_COp.023e708c215d3c34:core.SubobjectDestroy.Core", scope: null, file: !301, line: 21, type: !15, spFlags: DISPFlagDefinition, unit: !302, retainedNodes: !338)
// CHECK:STDOUT: !336 = !DILocalVariable(arg: 1, scope: !335, type: !9)
// CHECK:STDOUT: !337 = !DILocation(line: 21, column: 21, scope: !335)
// CHECK:STDOUT: !338 = !{!336}
// CHECK:STDOUT: !339 = distinct !DISubprogram(name: "Op", linkageName: "_COp.90bb7c1938c3d484:core.SubobjectDestroy.Core", scope: null, file: !301, line: 21, type: !15, spFlags: DISPFlagDefinition, unit: !302, retainedNodes: !342)
// CHECK:STDOUT: !340 = !DILocalVariable(arg: 1, scope: !339, type: !9)
// CHECK:STDOUT: !341 = !DILocation(line: 21, column: 21, scope: !339)
// CHECK:STDOUT: !342 = !{!340}
// CHECK:STDOUT: !343 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.Opt.Main.55456748a8a2eb70", scope: null, file: !301, line: 6, type: !183, spFlags: DISPFlagDefinition, unit: !302, retainedNodes: !347)
// CHECK:STDOUT: !344 = !DILocalVariable(arg: 1, scope: !343, type: !7)
// CHECK:STDOUT: !345 = !DILocation(line: 6, column: 1, scope: !343)
// CHECK:STDOUT: !346 = !DILocation(line: 7, column: 17, scope: !343)
// CHECK:STDOUT: !347 = !{!344}
// CHECK:STDOUT: !348 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.a4dcda0fdca2c39f", scope: null, file: !104, line: 36, type: !15, spFlags: DISPFlagDefinition, unit: !302, retainedNodes: !354)
// CHECK:STDOUT: !349 = !DILocalVariable(arg: 1, scope: !348, type: !9)
// CHECK:STDOUT: !352 = !DILocation(line: 38, column: 5, scope: !348)
// CHECK:STDOUT: !353 = !DILocation(line: 36, column: 1, scope: !348)
// CHECK:STDOUT: !354 = !{!349}
// CHECK:STDOUT: !355 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !104, line: 36, type: !78, spFlags: DISPFlagDefinition, unit: !302, retainedNodes: !361)
// CHECK:STDOUT: !356 = !DILocalVariable(arg: 1, scope: !355, type: !7)
// CHECK:STDOUT: !360 = !DILocation(line: 36, column: 1, scope: !355)
// CHECK:STDOUT: !361 = !{!356}
// CHECK:STDOUT: !362 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.e24f2b9044402dda", scope: null, file: !104, line: 36, type: !15, spFlags: DISPFlagDefinition, unit: !302, retainedNodes: !368)
// CHECK:STDOUT: !363 = !DILocalVariable(arg: 1, scope: !362, type: !9)
// CHECK:STDOUT: !366 = !DILocation(line: 38, column: 5, scope: !362)
// CHECK:STDOUT: !367 = !DILocation(line: 36, column: 1, scope: !362)
// CHECK:STDOUT: !368 = !{!363}
// CHECK:STDOUT: !369 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.32da17a238977846", scope: null, file: !104, line: 36, type: !68, spFlags: DISPFlagDefinition, unit: !302, retainedNodes: !375)
// CHECK:STDOUT: !370 = !DILocalVariable(arg: 1, scope: !369, type: !6)
// CHECK:STDOUT: !374 = !DILocation(line: 36, column: 1, scope: !369)
// CHECK:STDOUT: !375 = !{!370}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'optional.carbon'
// CHECK:STDOUT: source_filename = "optional.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Optional.val.067 = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @Optional.val.067.None.ref = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [4 x i8] zeroinitializer }>
// CHECK:STDOUT: @Optional.val.629.loc5_26.7 = internal constant <{ <{ i1, [3 x i8] }>, [4 x i8] }> zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CIsPresent.Main(ptr %o) #0 !dbg !378 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc12_16.3.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %o, i32 0, i32 0, !dbg !384
// CHECK:STDOUT:   %.loc12_16.4 = load i8, ptr %.loc12_16.3.discriminant, align 1, !dbg !384
// CHECK:STDOUT:   %.loc12_16.41 = trunc i8 %.loc12_16.4 to i1, !dbg !384
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 true, %.loc12_16.41, !dbg !384
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %match.case.then, label %match.case.else, !dbg !384
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 0, !dbg !385
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 1, !dbg !386
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !388 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc22_47.1.temp = alloca <{ <{ i1, [3 x i8] }>, [4 x i8] }>, align 4, !dbg !397
// CHECK:STDOUT:   %IsPresent.call.loc19 = call i32 @_CIsPresent.Main(ptr @Optional.val.067.None.ref), !dbg !394
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.call = icmp ne i32 %IsPresent.call.loc19, 0, !dbg !394
// CHECK:STDOUT:   br i1 %Int.as.EqWith.impl.NotEqual.call, label %if.then, label %if.else, !dbg !395
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   ret i32 1, !dbg !396
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc22_47.1.temp), !dbg !397
// CHECK:STDOUT:   call void @_CSome.Optional.Main.55456748a8a2eb70(ptr %.loc22_47.1.temp, i32 42), !dbg !397
// CHECK:STDOUT:   %IsPresent.call.loc23 = call i32 @_CIsPresent.Main(ptr %.loc22_47.1.temp), !dbg !401
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.call = sub i32 %IsPresent.call.loc23, 1, !dbg !401
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f7347060d377a67f(ptr %.loc22_47.1.temp), !dbg !397
// CHECK:STDOUT:   ret i32 %Int.as.SubWith.impl.Op.call, !dbg !402
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.294984b7f996c3ff:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !403 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !405
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !405
// CHECK:STDOUT:   ret void, !dbg !405
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.ece0ceb0f0392e87:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !407 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !409
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.023e708c215d3c34:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !411 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc22_47.1.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 1, !dbg !413
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.e24f2b9044402dda(ptr %.loc22_47.1.payload), !dbg !413
// CHECK:STDOUT:   %.loc22_47.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %self, i32 0, i32 0, !dbg !413
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc22_47.4.discriminant), !dbg !413
// CHECK:STDOUT:   ret void, !dbg !413
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.4ffca633d6b45289:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !415 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !417
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSome.Optional.Main.55456748a8a2eb70(ptr sret(<{ <{ i1, [3 x i8] }>, [4 x i8] }>) %return, i32 %_) #0 !dbg !419 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_26.1.discriminant = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 0, !dbg !421
// CHECK:STDOUT:   %.loc5_26.4.payload = getelementptr inbounds nuw <{ <{ i1, [3 x i8] }>, [4 x i8] }>, ptr %return, i32 0, i32 1, !dbg !421
// CHECK:STDOUT:   %.loc5_26.5.Some = getelementptr inbounds nuw [4 x i8], ptr %.loc5_26.4.payload, i32 0, i32 0, !dbg !421
// CHECK:STDOUT:   %.loc6_17.1.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !422
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 4 %return, ptr align 4 @Optional.val.629.loc5_26.7, i64 8, i1 false), !dbg !421
// CHECK:STDOUT:   store { i32 } %.loc6_17.1.tuple.init, ptr %.loc5_26.5.Some, align 4, !dbg !421
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %.loc5_26.5.Some, i32 0, i32 0, !dbg !422
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !422
// CHECK:STDOUT:   ret void, !dbg !421
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f7347060d377a67f(ptr %t) #0 !dbg !424 {
// CHECK:STDOUT:   call void @"_COp.4ffca633d6b45289:core.SubobjectDestroy.Core"(ptr %t), !dbg !428
// CHECK:STDOUT:   ret void, !dbg !429
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !431 {
// CHECK:STDOUT:   ret void, !dbg !436
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.e24f2b9044402dda(ptr %t) #0 !dbg !438 {
// CHECK:STDOUT:   call void @"_COp.ece0ceb0f0392e87:core.SubobjectDestroy.Core"(ptr %t), !dbg !442
// CHECK:STDOUT:   ret void, !dbg !443
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.32da17a238977846(ptr %t) #0 !dbg !445 {
// CHECK:STDOUT:   ret void, !dbg !450
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!377}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 1, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!7, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!7}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !{null, !9}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !67 = !{null, !6}
// CHECK:STDOUT: !68 = !DISubroutineType(types: !67)
// CHECK:STDOUT: !77 = !{null, !7}
// CHECK:STDOUT: !78 = !DISubroutineType(types: !77)
// CHECK:STDOUT: !104 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !182 = !{!9, !7}
// CHECK:STDOUT: !183 = !DISubroutineType(types: !182)
// CHECK:STDOUT: !376 = !DIFile(filename: "optional.carbon", directory: "")
// CHECK:STDOUT: !377 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !376, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !378 = distinct !DISubprogram(name: "IsPresent", linkageName: "_CIsPresent.Main", scope: null, file: !376, line: 10, type: !11, spFlags: DISPFlagDefinition, unit: !377, retainedNodes: !387)
// CHECK:STDOUT: !379 = !DILocalVariable(arg: 1, scope: !378, type: !9)
// CHECK:STDOUT: !384 = !DILocation(line: 12, column: 5, scope: !378)
// CHECK:STDOUT: !385 = !DILocation(line: 12, column: 21, scope: !378)
// CHECK:STDOUT: !386 = !DILocation(line: 13, column: 18, scope: !378)
// CHECK:STDOUT: !387 = !{!379}
// CHECK:STDOUT: !388 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !376, line: 17, type: !13, spFlags: DISPFlagDefinition, unit: !377)
// CHECK:STDOUT: !394 = !DILocation(line: 19, column: 7, scope: !388)
// CHECK:STDOUT: !395 = !DILocation(line: 19, column: 6, scope: !388)
// CHECK:STDOUT: !396 = !DILocation(line: 20, column: 5, scope: !388)
// CHECK:STDOUT: !397 = !DILocation(line: 22, column: 26, scope: !388)
// CHECK:STDOUT: !401 = !DILocation(line: 23, column: 10, scope: !388)
// CHECK:STDOUT: !402 = !DILocation(line: 23, column: 3, scope: !388)
// CHECK:STDOUT: !403 = distinct !DISubprogram(name: "Op", linkageName: "_COp.294984b7f996c3ff:core.SubobjectDestroy.Core", scope: null, file: !376, line: 22, type: !15, spFlags: DISPFlagDefinition, unit: !377, retainedNodes: !406)
// CHECK:STDOUT: !404 = !DILocalVariable(arg: 1, scope: !403, type: !9)
// CHECK:STDOUT: !405 = !DILocation(line: 22, column: 26, scope: !403)
// CHECK:STDOUT: !406 = !{!404}
// CHECK:STDOUT: !407 = distinct !DISubprogram(name: "Op", linkageName: "_COp.ece0ceb0f0392e87:core.SubobjectDestroy.Core", scope: null, file: !376, line: 22, type: !15, spFlags: DISPFlagDefinition, unit: !377, retainedNodes: !410)
// CHECK:STDOUT: !408 = !DILocalVariable(arg: 1, scope: !407, type: !9)
// CHECK:STDOUT: !409 = !DILocation(line: 22, column: 26, scope: !407)
// CHECK:STDOUT: !410 = !{!408}
// CHECK:STDOUT: !411 = distinct !DISubprogram(name: "Op", linkageName: "_COp.023e708c215d3c34:core.SubobjectDestroy.Core", scope: null, file: !376, line: 22, type: !15, spFlags: DISPFlagDefinition, unit: !377, retainedNodes: !414)
// CHECK:STDOUT: !412 = !DILocalVariable(arg: 1, scope: !411, type: !9)
// CHECK:STDOUT: !413 = !DILocation(line: 22, column: 26, scope: !411)
// CHECK:STDOUT: !414 = !{!412}
// CHECK:STDOUT: !415 = distinct !DISubprogram(name: "Op", linkageName: "_COp.4ffca633d6b45289:core.SubobjectDestroy.Core", scope: null, file: !376, line: 22, type: !15, spFlags: DISPFlagDefinition, unit: !377, retainedNodes: !418)
// CHECK:STDOUT: !416 = !DILocalVariable(arg: 1, scope: !415, type: !9)
// CHECK:STDOUT: !417 = !DILocation(line: 22, column: 26, scope: !415)
// CHECK:STDOUT: !418 = !{!416}
// CHECK:STDOUT: !419 = distinct !DISubprogram(name: "Some", linkageName: "_CSome.Optional.Main.55456748a8a2eb70", scope: null, file: !376, line: 5, type: !183, spFlags: DISPFlagDefinition, unit: !377, retainedNodes: !423)
// CHECK:STDOUT: !420 = !DILocalVariable(arg: 1, scope: !419, type: !7)
// CHECK:STDOUT: !421 = !DILocation(line: 5, column: 1, scope: !419)
// CHECK:STDOUT: !422 = !DILocation(line: 6, column: 17, scope: !419)
// CHECK:STDOUT: !423 = !{!420}
// CHECK:STDOUT: !424 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f7347060d377a67f", scope: null, file: !104, line: 36, type: !15, spFlags: DISPFlagDefinition, unit: !377, retainedNodes: !430)
// CHECK:STDOUT: !425 = !DILocalVariable(arg: 1, scope: !424, type: !9)
// CHECK:STDOUT: !428 = !DILocation(line: 38, column: 5, scope: !424)
// CHECK:STDOUT: !429 = !DILocation(line: 36, column: 1, scope: !424)
// CHECK:STDOUT: !430 = !{!425}
// CHECK:STDOUT: !431 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !104, line: 36, type: !78, spFlags: DISPFlagDefinition, unit: !377, retainedNodes: !437)
// CHECK:STDOUT: !432 = !DILocalVariable(arg: 1, scope: !431, type: !7)
// CHECK:STDOUT: !436 = !DILocation(line: 36, column: 1, scope: !431)
// CHECK:STDOUT: !437 = !{!432}
// CHECK:STDOUT: !438 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.e24f2b9044402dda", scope: null, file: !104, line: 36, type: !15, spFlags: DISPFlagDefinition, unit: !377, retainedNodes: !444)
// CHECK:STDOUT: !439 = !DILocalVariable(arg: 1, scope: !438, type: !9)
// CHECK:STDOUT: !442 = !DILocation(line: 38, column: 5, scope: !438)
// CHECK:STDOUT: !443 = !DILocation(line: 36, column: 1, scope: !438)
// CHECK:STDOUT: !444 = !{!439}
// CHECK:STDOUT: !445 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.32da17a238977846", scope: null, file: !104, line: 36, type: !68, spFlags: DISPFlagDefinition, unit: !377, retainedNodes: !451)
// CHECK:STDOUT: !446 = !DILocalVariable(arg: 1, scope: !445, type: !6)
// CHECK:STDOUT: !450 = !DILocation(line: 36, column: 1, scope: !445)
// CHECK:STDOUT: !451 = !{!446}
// CHECK:STDOUT:
