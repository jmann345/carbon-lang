// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/choice/alternative_copy.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/choice/alternative_copy.carbon

// The synthesized choice `Core.Copy` witness's lowering, both reprs (W-075,
// fork/w075/plan.md §2/§3 P-3): a payload-free choice has a copy value/init
// repr, so its `Copy.Op` lowers by value (`PrimitiveCopy` with no return
// slot); a payload-carrying choice is pointer-rep/in-place
// (sem_ir/type_info.cpp: `ValueRepr::Pointer` -> `InitRepr::InPlace`), so
// its `Copy.Op` call carries a return slot as the trailing arg and the
// handle_call.cpp arm memcpys through `CopyValue` — a wrong arm cannot
// hide (plan §5 R-4: the by-value fallback would visibly miscompile the
// slot shape). Copies of CONSTANT alternatives fold in eval
// (`PrimitiveCopy` constant-forwards), so runtime bindings carry the
// runtime-call pins.
//
// The arm dispatches on the CONCRETE type's init repr, never on call
// arity (fix round 2026-08-18, autoupdate run 32190561198): a call built
// against a symbolic `T: Core.Copy` carries the slot arg even when the
// lowered specific's type is by-copy, so mono_from_generic.carbon pins
// both monomorphizations of one generic body.

// --- copy_rep.carbon
library "[[@TEST_NAME]]";

choice Flag {
  Off,
  On
}

// A runtime copy: by-value `PrimitiveCopy`, no slot.
fn Passthrough(f: Flag) -> Flag { return f; }

// A constant copy: folds in eval, lowered as the constant.
fn MakeOn() -> Flag { return Flag.On; }

// --- pointer_rep.carbon
library "[[@TEST_NAME]]";

choice Pair(T: type) {
  Both(x: T, y: T),
  Neither
}

// A runtime copy into the return slot: the trailing arg carries the slot,
// and the lowering is a memcpy of the object repr.
fn Passthrough(p: Pair(i64)) -> Pair(i64) { return p; }

// The W-075 minting shape: the payload-free alternative constant of a
// payload-carrying choice, returned by value through the slot.
fn MakeNeither() -> Pair(i64) { return Pair(i64).Neither; }

// var initialization from a runtime binding (slot = the var's storage), then
// re-assignment from the constant alternative.
fn RoundTrip(p: Pair(i64)) -> Pair(i64) {
  var q: Pair(i64) = p;
  q = Pair(i64).Neither;
  return q;
}

// --- mono_from_generic.carbon
library "[[@TEST_NAME]]";

choice Flag {
  Off,
  On
}

choice Pair(T: type) {
  Both(x: T, y: T),
  Neither
}

// The regression class (autoupdate run 32190561198, lower/testdata/class/
// generic.carbon's create_generic subfile): a generic body's copy call is
// built against symbolic `T: Core.Copy`, whose dependent init repr forces a
// return-slot arg — so EVERY monomorphized specific's `PrimitiveCopy` call
// has two args, and the handle_call.cpp arm must dispatch on the concrete
// init repr: by-copy specifics (Flag, i32) lower the call to the source
// VALUE (the consumer stores it), in-place specifics (Pair(i64)) memcpy
// into the slot and forward it.
fn Dup[T: Core.Copy](x: T) -> T {
  return x;
}

fn DupFlag(f: Flag) -> Flag { return Dup(f); }

fn DupInt(n: i32) -> i32 { return Dup(n); }

fn DupPair(p: Pair(i64)) -> Pair(i64) { return Dup(p); }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'copy_rep.carbon'
// CHECK:STDOUT: source_filename = "copy_rep.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Flag.val.865 = internal constant { i1 } zeroinitializer
// CHECK:STDOUT: @Flag.val.df6 = internal constant { i1 } { i1 true }
// CHECK:STDOUT: @Flag.val.df6.Copy.WithSelf.Op.call = internal constant { i1 } { i1 true }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CPassthrough.Main(ptr sret({ i1 }) %return, ptr %f) #0 !dbg !12 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 1 %f, i64 1, i1 false), !dbg !17
// CHECK:STDOUT:   ret void, !dbg !18
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeOn.Main(ptr sret({ i1 }) %return) #0 !dbg !20 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 1 @Flag.val.df6.Copy.WithSelf.Op.call, i64 1, i1 false), !dbg !23
// CHECK:STDOUT:   ret void, !dbg !23
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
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
// CHECK:STDOUT: !4 = !DIFile(filename: "copy_rep.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = distinct !DISubprogram(name: "Passthrough", linkageName: "_CPassthrough.Main", scope: null, file: !4, line: 9, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !19)
// CHECK:STDOUT: !13 = !DILocalVariable(arg: 1, scope: !12, type: !7)
// CHECK:STDOUT: !17 = !DILocation(line: 9, column: 42, scope: !12)
// CHECK:STDOUT: !18 = !DILocation(line: 9, column: 35, scope: !12)
// CHECK:STDOUT: !19 = !{!13}
// CHECK:STDOUT: !20 = distinct !DISubprogram(name: "MakeOn", linkageName: "_CMakeOn.Main", scope: null, file: !4, line: 12, type: !11, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !23 = !DILocation(line: 12, column: 23, scope: !20)
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'pointer_rep.carbon'
// CHECK:STDOUT: source_filename = "pointer_rep.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Pair.val.34a = internal constant <{ <{ i1, [7 x i8] }>, [16 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [16 x i8] zeroinitializer }>, align 8
// CHECK:STDOUT: @Pair.val.34a.Copy.WithSelf.Op.call = internal constant <{ <{ i1, [7 x i8] }>, [16 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [16 x i8] zeroinitializer }>, align 8
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CPassthrough.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [16 x i8] }>) %return, ptr %p) #0 !dbg !27 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 1 %p, i64 24, i1 false), !dbg !32
// CHECK:STDOUT:   ret void, !dbg !33
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeNeither.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [16 x i8] }>) %return) #0 !dbg !35 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 8 @Pair.val.34a.Copy.WithSelf.Op.call, i64 24, i1 false), !dbg !38
// CHECK:STDOUT:   ret void, !dbg !38
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CRoundTrip.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [16 x i8] }>) %return, ptr %p) #0 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %q.var = alloca <{ <{ i1, [7 x i8] }>, [16 x i8] }>, align 8, !dbg !44
// CHECK:STDOUT:   %.loc20_5.assign.temp = alloca <{ <{ i1, [7 x i8] }>, [16 x i8] }>, align 8, !dbg !47
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %q.var), !dbg !44
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %q.var, ptr align 1 %p, i64 24, i1 false), !dbg !45
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc20_5.assign.temp), !dbg !47
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %.loc20_5.assign.temp, ptr align 8 @Pair.val.34a.Copy.WithSelf.Op.call, i64 24, i1 false), !dbg !47
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %q.var, ptr align 8 %.loc20_5.assign.temp, i64 24, i1 false), !dbg !47
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 8 %q.var, i64 24, i1 false), !dbg !48
// CHECK:STDOUT:   ret void, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!25}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !24 = !DIFile(filename: "pointer_rep.carbon", directory: "")
// CHECK:STDOUT: !25 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !24, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !27 = distinct !DISubprogram(name: "Passthrough", linkageName: "_CPassthrough.Main", scope: null, file: !24, line: 10, type: !9, spFlags: DISPFlagDefinition, unit: !25, retainedNodes: !34)
// CHECK:STDOUT: !28 = !DILocalVariable(arg: 1, scope: !27, type: !7)
// CHECK:STDOUT: !32 = !DILocation(line: 10, column: 52, scope: !27)
// CHECK:STDOUT: !33 = !DILocation(line: 10, column: 45, scope: !27)
// CHECK:STDOUT: !34 = !{!28}
// CHECK:STDOUT: !35 = distinct !DISubprogram(name: "MakeNeither", linkageName: "_CMakeNeither.Main", scope: null, file: !24, line: 14, type: !11, spFlags: DISPFlagDefinition, unit: !25)
// CHECK:STDOUT: !38 = !DILocation(line: 14, column: 33, scope: !35)
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "RoundTrip", linkageName: "_CRoundTrip.Main", scope: null, file: !24, line: 18, type: !9, spFlags: DISPFlagDefinition, unit: !25, retainedNodes: !50)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !7)
// CHECK:STDOUT: !44 = !DILocation(line: 19, column: 3, scope: !39)
// CHECK:STDOUT: !45 = !DILocation(line: 19, column: 22, scope: !39)
// CHECK:STDOUT: !47 = !DILocation(line: 20, column: 3, scope: !39)
// CHECK:STDOUT: !48 = !DILocation(line: 21, column: 10, scope: !39)
// CHECK:STDOUT: !49 = !DILocation(line: 21, column: 3, scope: !39)
// CHECK:STDOUT: !50 = !{!40}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'mono_from_generic.carbon'
// CHECK:STDOUT: source_filename = "mono_from_generic.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Flag.val.865 = internal constant { i1 } zeroinitializer
// CHECK:STDOUT: @Flag.val.df6 = internal constant { i1 } { i1 true }
// CHECK:STDOUT: @Pair.val.34a = internal constant <{ <{ i1, [7 x i8] }>, [16 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [16 x i8] zeroinitializer }>, align 8
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CDupFlag.Main(ptr sret({ i1 }) %return, ptr %f) #0 !dbg !56 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDup.Main.6bb8ec0095f4ae1e(ptr %return, ptr %f), !dbg !62
// CHECK:STDOUT:   ret void, !dbg !63
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CDupInt.Main(i32 %n) #0 !dbg !65 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dup.call = call i32 @_CDup.Main.4c62b41e2276f61e(i32 %n), !dbg !71
// CHECK:STDOUT:   ret i32 %Dup.call, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CDupPair.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [16 x i8] }>) %return, ptr %p) #0 !dbg !74 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDup.Main.72b42b57d70e65cf(ptr %return, ptr %p), !dbg !80
// CHECK:STDOUT:   ret void, !dbg !81
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDup.Main.6bb8ec0095f4ae1e(ptr sret({ i1 }) %return, ptr %x) #0 !dbg !83 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 1 %x, i64 1, i1 false), !dbg !88
// CHECK:STDOUT:   ret void, !dbg !89
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CDup.Main.4c62b41e2276f61e(i32 %x) #0 !dbg !91 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 %x, !dbg !97
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDup.Main.72b42b57d70e65cf(ptr sret(<{ <{ i1, [7 x i8] }>, [16 x i8] }>) %return, ptr %x) #0 !dbg !99 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 1 %x, i64 24, i1 false), !dbg !104
// CHECK:STDOUT:   ret void, !dbg !105
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!52}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !51 = !DIFile(filename: "mono_from_generic.carbon", directory: "")
// CHECK:STDOUT: !52 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !51, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !53 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !54 = !{!53, !53}
// CHECK:STDOUT: !55 = !DISubroutineType(types: !54)
// CHECK:STDOUT: !56 = distinct !DISubprogram(name: "DupFlag", linkageName: "_CDupFlag.Main", scope: null, file: !51, line: 25, type: !9, spFlags: DISPFlagDefinition, unit: !52, retainedNodes: !64)
// CHECK:STDOUT: !57 = !DILocalVariable(arg: 1, scope: !56, type: !7)
// CHECK:STDOUT: !62 = !DILocation(line: 25, column: 38, scope: !56)
// CHECK:STDOUT: !63 = !DILocation(line: 25, column: 31, scope: !56)
// CHECK:STDOUT: !64 = !{!57}
// CHECK:STDOUT: !65 = distinct !DISubprogram(name: "DupInt", linkageName: "_CDupInt.Main", scope: null, file: !51, line: 27, type: !55, spFlags: DISPFlagDefinition, unit: !52, retainedNodes: !73)
// CHECK:STDOUT: !66 = !DILocalVariable(arg: 1, scope: !65, type: !53)
// CHECK:STDOUT: !71 = !DILocation(line: 27, column: 35, scope: !65)
// CHECK:STDOUT: !72 = !DILocation(line: 27, column: 28, scope: !65)
// CHECK:STDOUT: !73 = !{!66}
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "DupPair", linkageName: "_CDupPair.Main", scope: null, file: !51, line: 29, type: !9, spFlags: DISPFlagDefinition, unit: !52, retainedNodes: !82)
// CHECK:STDOUT: !75 = !DILocalVariable(arg: 1, scope: !74, type: !7)
// CHECK:STDOUT: !80 = !DILocation(line: 29, column: 48, scope: !74)
// CHECK:STDOUT: !81 = !DILocation(line: 29, column: 41, scope: !74)
// CHECK:STDOUT: !82 = !{!75}
// CHECK:STDOUT: !83 = distinct !DISubprogram(name: "Dup", linkageName: "_CDup.Main.6bb8ec0095f4ae1e", scope: null, file: !51, line: 21, type: !9, spFlags: DISPFlagDefinition, unit: !52, retainedNodes: !90)
// CHECK:STDOUT: !84 = !DILocalVariable(arg: 1, scope: !83, type: !7)
// CHECK:STDOUT: !88 = !DILocation(line: 22, column: 10, scope: !83)
// CHECK:STDOUT: !89 = !DILocation(line: 22, column: 3, scope: !83)
// CHECK:STDOUT: !90 = !{!84}
// CHECK:STDOUT: !91 = distinct !DISubprogram(name: "Dup", linkageName: "_CDup.Main.4c62b41e2276f61e", scope: null, file: !51, line: 21, type: !55, spFlags: DISPFlagDefinition, unit: !52, retainedNodes: !98)
// CHECK:STDOUT: !92 = !DILocalVariable(arg: 1, scope: !91, type: !53)
// CHECK:STDOUT: !97 = !DILocation(line: 22, column: 3, scope: !91)
// CHECK:STDOUT: !98 = !{!92}
// CHECK:STDOUT: !99 = distinct !DISubprogram(name: "Dup", linkageName: "_CDup.Main.72b42b57d70e65cf", scope: null, file: !51, line: 21, type: !9, spFlags: DISPFlagDefinition, unit: !52, retainedNodes: !106)
// CHECK:STDOUT: !100 = !DILocalVariable(arg: 1, scope: !99, type: !7)
// CHECK:STDOUT: !104 = !DILocation(line: 22, column: 10, scope: !99)
// CHECK:STDOUT: !105 = !DILocation(line: 22, column: 3, scope: !99)
// CHECK:STDOUT: !106 = !{!100}
// CHECK:STDOUT:
