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
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Pair.val.352 = internal constant <{ <{ i1, [3 x i8] }>, [8 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [8 x i8] zeroinitializer }>
// CHECK:STDOUT: @Pair.val.34a = internal constant <{ <{ i1, [7 x i8] }>, [16 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [16 x i8] zeroinitializer }>
// CHECK:STDOUT: @Pair.val.895.loc3_22.7 = internal constant <{ <{ i1, [3 x i8] }>, [8 x i8] }> zeroinitializer
// CHECK:STDOUT: @Pair.val.0f3.loc3_22.7 = internal constant <{ <{ i1, [7 x i8] }>, [16 x i8] }> zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CSum32.Main(ptr %p) #0 !dbg !16 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_32.3.discriminant = getelementptr inbounds nuw i8, ptr %p, i64 0, !dbg !22
// CHECK:STDOUT:   %.loc10_32.4 = load i8, ptr %.loc10_32.3.discriminant, align 1, !dbg !22
// CHECK:STDOUT:   %.loc10_32.41 = trunc i8 %.loc10_32.4 to i1, !dbg !22
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc10 = icmp eq i1 false, %.loc10_32.41, !dbg !22
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc10, label %match.case.then.loc10, label %match.case.else.loc10, !dbg !22
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc10:                            ; preds = %entry
// CHECK:STDOUT:   %.loc10_32.7.payload = getelementptr inbounds nuw i8, ptr %p, i64 4, !dbg !22
// CHECK:STDOUT:   %.loc10_32.8.Both = getelementptr inbounds nuw i8, ptr %.loc10_32.7.payload, i64 0, !dbg !22
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc10_32.8.Both, i64 0, !dbg !22
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc10_32.8.Both, i64 4, !dbg !22
// CHECK:STDOUT:   %.loc10_32.9 = load i32, ptr %tuple.elem0.tuple.elem, align 4, !dbg !22
// CHECK:STDOUT:   %.loc10_32.10 = load i32, ptr %tuple.elem1.tuple.elem, align 4, !dbg !22
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %.loc10_32.9, %.loc10_32.10, !dbg !25
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !27
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc10:                            ; preds = %entry
// CHECK:STDOUT:   %.loc11_19.3.discriminant = getelementptr inbounds nuw i8, ptr %p, i64 0, !dbg !28
// CHECK:STDOUT:   %.loc11_19.4 = load i8, ptr %.loc11_19.3.discriminant, align 1, !dbg !28
// CHECK:STDOUT:   %.loc11_19.42 = trunc i8 %.loc11_19.4 to i1, !dbg !28
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc11 = icmp eq i1 true, %.loc11_19.42, !dbg !28
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc11, label %match.case.then.loc11, label %match.case.else.loc11, !dbg !28
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc11:                            ; preds = %match.case.else.loc11, %match.case.else.loc10
// CHECK:STDOUT:   ret i32 0, !dbg !29
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc11:                            ; preds = %match.case.else.loc10
// CHECK:STDOUT:   br label %match.case.then.loc11, !dbg !30
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i64 @_CSum64.Main(ptr %p) #0 !dbg !32 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_32.3.discriminant = getelementptr inbounds nuw i8, ptr %p, i64 0, !dbg !38
// CHECK:STDOUT:   %.loc19_32.4 = load i8, ptr %.loc19_32.3.discriminant, align 1, !dbg !38
// CHECK:STDOUT:   %.loc19_32.41 = trunc i8 %.loc19_32.4 to i1, !dbg !38
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc19 = icmp eq i1 false, %.loc19_32.41, !dbg !38
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc19, label %match.case.then.loc19, label %match.case.else.loc19, !dbg !38
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc19:                            ; preds = %entry
// CHECK:STDOUT:   %.loc19_32.7.payload = getelementptr inbounds nuw i8, ptr %p, i64 8, !dbg !38
// CHECK:STDOUT:   %.loc19_32.8.Both = getelementptr inbounds nuw i8, ptr %.loc19_32.7.payload, i64 0, !dbg !38
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc19_32.8.Both, i64 0, !dbg !38
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc19_32.8.Both, i64 8, !dbg !38
// CHECK:STDOUT:   %.loc19_32.9 = load i64, ptr %tuple.elem0.tuple.elem, align 8, !dbg !38
// CHECK:STDOUT:   %.loc19_32.10 = load i64, ptr %tuple.elem1.tuple.elem, align 8, !dbg !38
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i64 %.loc19_32.9, %.loc19_32.10, !dbg !41
// CHECK:STDOUT:   ret i64 %Int.as.AddWith.impl.Op.call, !dbg !43
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc19:                            ; preds = %entry
// CHECK:STDOUT:   %.loc20_19.3.discriminant = getelementptr inbounds nuw i8, ptr %p, i64 0, !dbg !44
// CHECK:STDOUT:   %.loc20_19.4 = load i8, ptr %.loc20_19.3.discriminant, align 1, !dbg !44
// CHECK:STDOUT:   %.loc20_19.42 = trunc i8 %.loc20_19.4 to i1, !dbg !44
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc20 = icmp eq i1 true, %.loc20_19.42, !dbg !44
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc20, label %match.case.then.loc20, label %match.case.else.loc20, !dbg !44
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc20:                            ; preds = %match.case.else.loc20, %match.case.else.loc19
// CHECK:STDOUT:   ret i64 0, !dbg !45
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc20:                            ; preds = %match.case.else.loc19
// CHECK:STDOUT:   br label %match.case.then.loc20, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc27_41.1.temp = alloca <{ <{ i1, [3 x i8] }>, [8 x i8] }>, align 4, !dbg !51
// CHECK:STDOUT:   %.loc28_41.1.temp = alloca <{ <{ i1, [7 x i8] }>, [16 x i8] }>, align 8, !dbg !56
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc27_41.1.temp), !dbg !51
// CHECK:STDOUT:   call void @_CBoth.Pair.Main.55456748a8a2eb70(ptr %.loc27_41.1.temp, i32 1, i32 2), !dbg !51
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc28_41.1.temp), !dbg !56
// CHECK:STDOUT:   call void @_CBoth.Pair.Main.91c23f20d9f8e694(ptr %.loc28_41.1.temp, i64 3, i64 4), !dbg !56
// CHECK:STDOUT:   %Sum64.call = call i64 @_CSum64.Main(ptr %.loc28_41.1.temp), !dbg !62
// CHECK:STDOUT:   %Int.as.EqWith.impl.NotEqual.call = icmp ne i64 %Sum64.call, 7, !dbg !62
// CHECK:STDOUT:   br i1 %Int.as.EqWith.impl.NotEqual.call, label %if.then, label %if.else, !dbg !63
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   ret i32 1, !dbg !64
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   %Sum32.call = call i32 @_CSum32.Main(ptr %.loc27_41.1.temp), !dbg !66
// CHECK:STDOUT:   %Int.as.SubWith.impl.Op.call = sub i32 %Sum32.call, 3, !dbg !66
// CHECK:STDOUT:   ret i32 %Int.as.SubWith.impl.Op.call, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBoth.Pair.Main.55456748a8a2eb70(ptr sret(<{ <{ i1, [3 x i8] }>, [8 x i8] }>) %return, i32 %_, i32 %_1) #0 !dbg !68 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_22.1.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !71
// CHECK:STDOUT:   %.loc3_22.4.payload = getelementptr inbounds nuw i8, ptr %return, i64 4, !dbg !71
// CHECK:STDOUT:   %.loc3_22.5.Both = getelementptr inbounds nuw i8, ptr %.loc3_22.4.payload, i64 0, !dbg !71
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 4 @Pair.val.895.loc3_22.7, i64 12, i1 false), !dbg !71
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc3_22.5.Both, i64 0, !dbg !72
// CHECK:STDOUT:   store i32 %_, ptr %tuple.elem0.tuple.elem, align 4, !dbg !72
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc3_22.5.Both, i64 4, !dbg !72
// CHECK:STDOUT:   store i32 %_1, ptr %tuple.elem1.tuple.elem, align 4, !dbg !72
// CHECK:STDOUT:   ret void, !dbg !71
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CBoth.Pair.Main.91c23f20d9f8e694(ptr sret(<{ <{ i1, [7 x i8] }>, [16 x i8] }>) %return, i64 %_, i64 %_1) #0 !dbg !74 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc3_22.1.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !77
// CHECK:STDOUT:   %.loc3_22.4.payload = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !77
// CHECK:STDOUT:   %.loc3_22.5.Both = getelementptr inbounds nuw i8, ptr %.loc3_22.4.payload, i64 0, !dbg !77
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 8 @Pair.val.0f3.loc3_22.7, i64 24, i1 false), !dbg !77
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc3_22.5.Both, i64 0, !dbg !78
// CHECK:STDOUT:   store i64 %_, ptr %tuple.elem0.tuple.elem, align 8, !dbg !78
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc3_22.5.Both, i64 8, !dbg !78
// CHECK:STDOUT:   store i64 %_1, ptr %tuple.elem1.tuple.elem, align 8, !dbg !78
// CHECK:STDOUT:   ret void, !dbg !77
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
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
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!7, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!8, !9}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !{!7}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !16 = distinct !DISubprogram(name: "Sum32", linkageName: "_CSum32.Main", scope: null, file: !4, line: 8, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !31)
// CHECK:STDOUT: !17 = !DILocalVariable(arg: 1, scope: !16, type: !9)
// CHECK:STDOUT: !22 = !DILocation(line: 10, column: 5, scope: !16)
// CHECK:STDOUT: !25 = !DILocation(line: 10, column: 44, scope: !16)
// CHECK:STDOUT: !27 = !DILocation(line: 10, column: 37, scope: !16)
// CHECK:STDOUT: !28 = !DILocation(line: 11, column: 5, scope: !16)
// CHECK:STDOUT: !29 = !DILocation(line: 11, column: 24, scope: !16)
// CHECK:STDOUT: !30 = !DILocation(line: 9, column: 3, scope: !16)
// CHECK:STDOUT: !31 = !{!17}
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "Sum64", linkageName: "_CSum64.Main", scope: null, file: !4, line: 17, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !47)
// CHECK:STDOUT: !33 = !DILocalVariable(arg: 1, scope: !32, type: !9)
// CHECK:STDOUT: !38 = !DILocation(line: 19, column: 5, scope: !32)
// CHECK:STDOUT: !41 = !DILocation(line: 19, column: 44, scope: !32)
// CHECK:STDOUT: !43 = !DILocation(line: 19, column: 37, scope: !32)
// CHECK:STDOUT: !44 = !DILocation(line: 20, column: 5, scope: !32)
// CHECK:STDOUT: !45 = !DILocation(line: 20, column: 24, scope: !32)
// CHECK:STDOUT: !46 = !DILocation(line: 18, column: 3, scope: !32)
// CHECK:STDOUT: !47 = !{!33}
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !4, line: 26, type: !15, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !51 = !DILocation(line: 27, column: 22, scope: !48)
// CHECK:STDOUT: !52 = !{!9, !7, !7}
// CHECK:STDOUT: !53 = !DISubroutineType(types: !52)
// CHECK:STDOUT: !56 = !DILocation(line: 28, column: 22, scope: !48)
// CHECK:STDOUT: !57 = !{!9, !8, !8}
// CHECK:STDOUT: !58 = !DISubroutineType(types: !57)
// CHECK:STDOUT: !62 = !DILocation(line: 29, column: 7, scope: !48)
// CHECK:STDOUT: !63 = !DILocation(line: 29, column: 6, scope: !48)
// CHECK:STDOUT: !64 = !DILocation(line: 30, column: 5, scope: !48)
// CHECK:STDOUT: !66 = !DILocation(line: 32, column: 10, scope: !48)
// CHECK:STDOUT: !67 = !DILocation(line: 32, column: 3, scope: !48)
// CHECK:STDOUT: !68 = distinct !DISubprogram(name: "Both", linkageName: "_CBoth.Pair.Main.55456748a8a2eb70", scope: null, file: !4, line: 3, type: !53, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !73)
// CHECK:STDOUT: !69 = !DILocalVariable(arg: 1, scope: !68, type: !7)
// CHECK:STDOUT: !70 = !DILocalVariable(arg: 2, scope: !68, type: !7)
// CHECK:STDOUT: !71 = !DILocation(line: 3, column: 1, scope: !68)
// CHECK:STDOUT: !72 = !DILocation(line: 4, column: 19, scope: !68)
// CHECK:STDOUT: !73 = !{!69, !70}
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "Both", linkageName: "_CBoth.Pair.Main.91c23f20d9f8e694", scope: null, file: !4, line: 3, type: !58, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !79)
// CHECK:STDOUT: !75 = !DILocalVariable(arg: 1, scope: !74, type: !8)
// CHECK:STDOUT: !76 = !DILocalVariable(arg: 2, scope: !74, type: !8)
// CHECK:STDOUT: !77 = !DILocation(line: 3, column: 1, scope: !74)
// CHECK:STDOUT: !78 = !DILocation(line: 4, column: 19, scope: !74)
// CHECK:STDOUT: !79 = !{!75, !76}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'symbolic.carbon'
// CHECK:STDOUT: source_filename = "symbolic.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @P.val.37c = internal constant <{ <{ i1, [3 x i8] }>, [8 x i8] }> <{ <{ i1, [3 x i8] }> <{ i1 true, [3 x i8] zeroinitializer }>, [8 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCall.Main(ptr %p) #0 !dbg !82 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Classify.call = call i32 @_CClassify.Main.55456748a8a2eb70(ptr %p), !dbg !88
// CHECK:STDOUT:   ret i32 %Classify.call, !dbg !89
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CClassify.Main.55456748a8a2eb70(ptr %p) #0 !dbg !91 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_28.3.discriminant = getelementptr inbounds nuw i8, ptr %p, i64 0, !dbg !97
// CHECK:STDOUT:   %.loc17_28.4 = load i8, ptr %.loc17_28.3.discriminant, align 1, !dbg !97
// CHECK:STDOUT:   %.loc17_28.41 = trunc i8 %.loc17_28.4 to i1, !dbg !97
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc17 = icmp eq i1 false, %.loc17_28.41, !dbg !97
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc17, label %match.case.then.loc17, label %match.case.else.loc17, !dbg !97
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc17:                            ; preds = %entry
// CHECK:STDOUT:   %.loc17_28.7.payload = getelementptr inbounds nuw i8, ptr %p, i64 4, !dbg !97
// CHECK:STDOUT:   %.loc17_28.8.Both = getelementptr inbounds nuw i8, ptr %.loc17_28.7.payload, i64 0, !dbg !97
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc17_28.8.Both, i64 0, !dbg !97
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc17_28.8.Both, i64 4, !dbg !97
// CHECK:STDOUT:   %.loc17_28.9 = load i32, ptr %tuple.elem0.tuple.elem, align 4, !dbg !97
// CHECK:STDOUT:   %.loc17_28.10 = load i32, ptr %tuple.elem1.tuple.elem, align 4, !dbg !97
// CHECK:STDOUT:   call void @_CDiscard.Main.55456748a8a2eb70(i32 %.loc17_28.9, i32 %.loc17_28.10), !dbg !102
// CHECK:STDOUT:   ret i32 1, !dbg !105
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc17:                            ; preds = %entry
// CHECK:STDOUT:   %.loc21_19.3.discriminant = getelementptr inbounds nuw i8, ptr %p, i64 0, !dbg !106
// CHECK:STDOUT:   %.loc21_19.4 = load i8, ptr %.loc21_19.3.discriminant, align 1, !dbg !106
// CHECK:STDOUT:   %.loc21_19.42 = trunc i8 %.loc21_19.4 to i1, !dbg !106
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call.loc21 = icmp eq i1 true, %.loc21_19.42, !dbg !106
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call.loc21, label %match.case.then.loc21, label %match.case.else.loc21, !dbg !106
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then.loc21:                            ; preds = %match.case.else.loc21, %match.case.else.loc17
// CHECK:STDOUT:   ret i32 0, !dbg !107
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else.loc21:                            ; preds = %match.case.else.loc17
// CHECK:STDOUT:   br label %match.case.then.loc21, !dbg !108
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDiscard.Main.55456748a8a2eb70(i32 %_, i32 %_1) #0 !dbg !110 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !115
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!81}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!7, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !80 = !DIFile(filename: "symbolic.carbon", directory: "")
// CHECK:STDOUT: !81 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !80, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !82 = distinct !DISubprogram(name: "Call", linkageName: "_CCall.Main", scope: null, file: !80, line: 27, type: !11, spFlags: DISPFlagDefinition, unit: !81, retainedNodes: !90)
// CHECK:STDOUT: !83 = !DILocalVariable(arg: 1, scope: !82, type: !9)
// CHECK:STDOUT: !88 = !DILocation(line: 28, column: 10, scope: !82)
// CHECK:STDOUT: !89 = !DILocation(line: 28, column: 3, scope: !82)
// CHECK:STDOUT: !90 = !{!83}
// CHECK:STDOUT: !91 = distinct !DISubprogram(name: "Classify", linkageName: "_CClassify.Main.55456748a8a2eb70", scope: null, file: !80, line: 15, type: !11, spFlags: DISPFlagDefinition, unit: !81, retainedNodes: !109)
// CHECK:STDOUT: !92 = !DILocalVariable(arg: 1, scope: !91, type: !9)
// CHECK:STDOUT: !97 = !DILocation(line: 17, column: 5, scope: !91)
// CHECK:STDOUT: !102 = !DILocation(line: 18, column: 7, scope: !91)
// CHECK:STDOUT: !103 = !{null, !7, !7}
// CHECK:STDOUT: !104 = !DISubroutineType(types: !103)
// CHECK:STDOUT: !105 = !DILocation(line: 19, column: 7, scope: !91)
// CHECK:STDOUT: !106 = !DILocation(line: 21, column: 5, scope: !91)
// CHECK:STDOUT: !107 = !DILocation(line: 21, column: 24, scope: !91)
// CHECK:STDOUT: !108 = !DILocation(line: 16, column: 3, scope: !91)
// CHECK:STDOUT: !109 = !{!92}
// CHECK:STDOUT: !110 = distinct !DISubprogram(name: "Discard", linkageName: "_CDiscard.Main.55456748a8a2eb70", scope: null, file: !80, line: 13, type: !104, spFlags: DISPFlagDefinition, unit: !81, retainedNodes: !116)
// CHECK:STDOUT: !111 = !DILocalVariable(arg: 1, scope: !110, type: !7)
// CHECK:STDOUT: !112 = !DILocalVariable(arg: 2, scope: !110, type: !7)
// CHECK:STDOUT: !115 = !DILocation(line: 13, column: 1, scope: !110)
// CHECK:STDOUT: !116 = !{!111, !112}
// CHECK:STDOUT:
