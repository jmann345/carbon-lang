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
// CHECK:STDOUT:
// CHECK:STDOUT: @Pair.val.34a = internal constant <{ <{ i1, [7 x i8] }>, [16 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [16 x i8] zeroinitializer }>
// CHECK:STDOUT: @Pair.val.34a.Copy.WithSelf.Op.call = internal constant <{ <{ i1, [7 x i8] }>, [16 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [16 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CPassthrough.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [16 x i8] }>) %return, ptr %p) #0 !dbg !29 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 %p, i64 24, i1 false), !dbg !34
// CHECK:STDOUT:   ret void, !dbg !35
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeNeither.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [16 x i8] }>) %return) #0 !dbg !37 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 @Pair.val.34a.Copy.WithSelf.Op.call, i64 24, i1 false), !dbg !40
// CHECK:STDOUT:   ret void, !dbg !40
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CRoundTrip.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [16 x i8] }>) %return, ptr %p) #0 !dbg !41 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %q.var = alloca <{ <{ i1, [7 x i8] }>, [16 x i8] }>, align 8, !dbg !46
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %q.var), !dbg !46
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %q.var, ptr align 8 %p, i64 24, i1 false), !dbg !47
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %q.var, ptr align 8 @Pair.val.34a.Copy.WithSelf.Op.call, i64 24, i1 false), !dbg !49
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 %q.var, i64 24, i1 false), !dbg !50
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.2558fa1ecb5803a6(ptr %q.var), !dbg !46
// CHECK:STDOUT:   ret void, !dbg !51
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.fc15717ff86e8f89:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !53 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i64, i64 }, ptr %self, i32 0, i32 1, !dbg !55
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %tuple.elem1.tuple.elem), !dbg !55
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i64, i64 }, ptr %self, i32 0, i32 0, !dbg !55
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %tuple.elem0.tuple.elem), !dbg !55
// CHECK:STDOUT:   ret void, !dbg !55
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.d43520a913e5d1c8:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !59 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !61
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.b291a8cb0f59c3be:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !63 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_3.1.payload = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [16 x i8] }>, ptr %self, i32 0, i32 1, !dbg !65
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7ee43d81d1c6c25e(ptr %.loc19_3.1.payload), !dbg !65
// CHECK:STDOUT:   %.loc19_3.4.discriminant = getelementptr inbounds nuw <{ <{ i1, [7 x i8] }>, [16 x i8] }>, ptr %self, i32 0, i32 0, !dbg !65
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.32da17a238977846(ptr %.loc19_3.4.discriminant), !dbg !65
// CHECK:STDOUT:   ret void, !dbg !65
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.e38ef8066d1761cf:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !69 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !71
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.2558fa1ecb5803a6(ptr %t) #0 !dbg !74 {
// CHECK:STDOUT:   call void @"_COp.e38ef8066d1761cf:core.SubobjectDestroy.Core"(ptr %t), !dbg !78
// CHECK:STDOUT:   ret void, !dbg !79
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !81 {
// CHECK:STDOUT:   ret void, !dbg !86
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7ee43d81d1c6c25e(ptr %t) #0 !dbg !88 {
// CHECK:STDOUT:   call void @"_COp.d43520a913e5d1c8:core.SubobjectDestroy.Core"(ptr %t), !dbg !92
// CHECK:STDOUT:   ret void, !dbg !93
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.32da17a238977846(ptr %t) #0 !dbg !95 {
// CHECK:STDOUT:   ret void, !dbg !100
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 4, 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.7e9df21fc3951ad1, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!25}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 1, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !{!7}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !24 = !DIFile(filename: "pointer_rep.carbon", directory: "")
// CHECK:STDOUT: !25 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !24, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !26 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !27 = !{null, !7}
// CHECK:STDOUT: !28 = !DISubroutineType(types: !27)
// CHECK:STDOUT: !29 = distinct !DISubprogram(name: "Passthrough", linkageName: "_CPassthrough.Main", scope: null, file: !24, line: 10, type: !9, spFlags: DISPFlagDefinition, unit: !25, retainedNodes: !36)
// CHECK:STDOUT: !30 = !DILocalVariable(arg: 1, scope: !29, type: !7)
// CHECK:STDOUT: !34 = !DILocation(line: 10, column: 52, scope: !29)
// CHECK:STDOUT: !35 = !DILocation(line: 10, column: 45, scope: !29)
// CHECK:STDOUT: !36 = !{!30}
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "MakeNeither", linkageName: "_CMakeNeither.Main", scope: null, file: !24, line: 14, type: !11, spFlags: DISPFlagDefinition, unit: !25)
// CHECK:STDOUT: !40 = !DILocation(line: 14, column: 33, scope: !37)
// CHECK:STDOUT: !41 = distinct !DISubprogram(name: "RoundTrip", linkageName: "_CRoundTrip.Main", scope: null, file: !24, line: 18, type: !9, spFlags: DISPFlagDefinition, unit: !25, retainedNodes: !52)
// CHECK:STDOUT: !42 = !DILocalVariable(arg: 1, scope: !41, type: !7)
// CHECK:STDOUT: !46 = !DILocation(line: 19, column: 3, scope: !41)
// CHECK:STDOUT: !47 = !DILocation(line: 19, column: 22, scope: !41)
// CHECK:STDOUT: !49 = !DILocation(line: 20, column: 3, scope: !41)
// CHECK:STDOUT: !50 = !DILocation(line: 21, column: 10, scope: !41)
// CHECK:STDOUT: !51 = !DILocation(line: 21, column: 3, scope: !41)
// CHECK:STDOUT: !52 = !{!42}
// CHECK:STDOUT: !53 = distinct !DISubprogram(name: "Op", linkageName: "_COp.fc15717ff86e8f89:core.SubobjectDestroy.Core", scope: null, file: !24, line: 19, type: !28, spFlags: DISPFlagDefinition, unit: !25, retainedNodes: !58)
// CHECK:STDOUT: !54 = !DILocalVariable(arg: 1, scope: !53, type: !7)
// CHECK:STDOUT: !55 = !DILocation(line: 19, column: 3, scope: !53)
// CHECK:STDOUT: !56 = !{null, !26}
// CHECK:STDOUT: !57 = !DISubroutineType(types: !56)
// CHECK:STDOUT: !58 = !{!54}
// CHECK:STDOUT: !59 = distinct !DISubprogram(name: "Op", linkageName: "_COp.d43520a913e5d1c8:core.SubobjectDestroy.Core", scope: null, file: !24, line: 19, type: !28, spFlags: DISPFlagDefinition, unit: !25, retainedNodes: !62)
// CHECK:STDOUT: !60 = !DILocalVariable(arg: 1, scope: !59, type: !7)
// CHECK:STDOUT: !61 = !DILocation(line: 19, column: 3, scope: !59)
// CHECK:STDOUT: !62 = !{!60}
// CHECK:STDOUT: !63 = distinct !DISubprogram(name: "Op", linkageName: "_COp.b291a8cb0f59c3be:core.SubobjectDestroy.Core", scope: null, file: !24, line: 19, type: !28, spFlags: DISPFlagDefinition, unit: !25, retainedNodes: !68)
// CHECK:STDOUT: !64 = !DILocalVariable(arg: 1, scope: !63, type: !7)
// CHECK:STDOUT: !65 = !DILocation(line: 19, column: 3, scope: !63)
// CHECK:STDOUT: !66 = !{null, !6}
// CHECK:STDOUT: !67 = !DISubroutineType(types: !66)
// CHECK:STDOUT: !68 = !{!64}
// CHECK:STDOUT: !69 = distinct !DISubprogram(name: "Op", linkageName: "_COp.e38ef8066d1761cf:core.SubobjectDestroy.Core", scope: null, file: !24, line: 19, type: !28, spFlags: DISPFlagDefinition, unit: !25, retainedNodes: !72)
// CHECK:STDOUT: !70 = !DILocalVariable(arg: 1, scope: !69, type: !7)
// CHECK:STDOUT: !71 = !DILocation(line: 19, column: 3, scope: !69)
// CHECK:STDOUT: !72 = !{!70}
// CHECK:STDOUT: !73 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.2558fa1ecb5803a6", scope: null, file: !73, line: 36, type: !28, spFlags: DISPFlagDefinition, unit: !25, retainedNodes: !80)
// CHECK:STDOUT: !75 = !DILocalVariable(arg: 1, scope: !74, type: !7)
// CHECK:STDOUT: !78 = !DILocation(line: 38, column: 5, scope: !74)
// CHECK:STDOUT: !79 = !DILocation(line: 36, column: 1, scope: !74)
// CHECK:STDOUT: !80 = !{!75}
// CHECK:STDOUT: !81 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !73, line: 36, type: !57, spFlags: DISPFlagDefinition, unit: !25, retainedNodes: !87)
// CHECK:STDOUT: !82 = !DILocalVariable(arg: 1, scope: !81, type: !26)
// CHECK:STDOUT: !86 = !DILocation(line: 36, column: 1, scope: !81)
// CHECK:STDOUT: !87 = !{!82}
// CHECK:STDOUT: !88 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7ee43d81d1c6c25e", scope: null, file: !73, line: 36, type: !28, spFlags: DISPFlagDefinition, unit: !25, retainedNodes: !94)
// CHECK:STDOUT: !89 = !DILocalVariable(arg: 1, scope: !88, type: !7)
// CHECK:STDOUT: !92 = !DILocation(line: 38, column: 5, scope: !88)
// CHECK:STDOUT: !93 = !DILocation(line: 36, column: 1, scope: !88)
// CHECK:STDOUT: !94 = !{!89}
// CHECK:STDOUT: !95 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.32da17a238977846", scope: null, file: !73, line: 36, type: !67, spFlags: DISPFlagDefinition, unit: !25, retainedNodes: !101)
// CHECK:STDOUT: !96 = !DILocalVariable(arg: 1, scope: !95, type: !6)
// CHECK:STDOUT: !100 = !DILocation(line: 36, column: 1, scope: !95)
// CHECK:STDOUT: !101 = !{!96}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'mono_from_generic.carbon'
// CHECK:STDOUT: source_filename = "mono_from_generic.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Flag.val.865 = internal constant { i1 } zeroinitializer
// CHECK:STDOUT: @Flag.val.df6 = internal constant { i1 } { i1 true }
// CHECK:STDOUT: @Pair.val.34a = internal constant <{ <{ i1, [7 x i8] }>, [16 x i8] }> <{ <{ i1, [7 x i8] }> <{ i1 true, [7 x i8] zeroinitializer }>, [16 x i8] zeroinitializer }>
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CDupFlag.Main(ptr sret({ i1 }) %return, ptr %f) #0 !dbg !107 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDup.Main.cb2677857c8370ba(ptr %return, ptr %f), !dbg !113
// CHECK:STDOUT:   ret void, !dbg !114
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CDupInt.Main(i32 %n) #0 !dbg !116 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dup.call = call i32 @_CDup.Main.2fad9574e050607e(i32 %n), !dbg !122
// CHECK:STDOUT:   ret i32 %Dup.call, !dbg !123
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CDupPair.Main(ptr sret(<{ <{ i1, [7 x i8] }>, [16 x i8] }>) %return, ptr %p) #0 !dbg !125 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CDup.Main.9b585129a2d052c3(ptr %return, ptr %p), !dbg !131
// CHECK:STDOUT:   ret void, !dbg !132
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDup.Main.cb2677857c8370ba(ptr sret({ i1 }) %return, ptr %x) #0 !dbg !134 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 1 %x, i64 1, i1 false), !dbg !139
// CHECK:STDOUT:   ret void, !dbg !140
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CDup.Main.2fad9574e050607e(i32 %x) #0 !dbg !142 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 %x, !dbg !148
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CDup.Main.9b585129a2d052c3(ptr sret(<{ <{ i1, [7 x i8] }>, [16 x i8] }>) %return, ptr %x) #0 !dbg !150 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %return, ptr align 8 %x, i64 24, i1 false), !dbg !155
// CHECK:STDOUT:   ret void, !dbg !156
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!103}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !102 = !DIFile(filename: "mono_from_generic.carbon", directory: "")
// CHECK:STDOUT: !103 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !102, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !104 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !105 = !{!104, !104}
// CHECK:STDOUT: !106 = !DISubroutineType(types: !105)
// CHECK:STDOUT: !107 = distinct !DISubprogram(name: "DupFlag", linkageName: "_CDupFlag.Main", scope: null, file: !102, line: 25, type: !9, spFlags: DISPFlagDefinition, unit: !103, retainedNodes: !115)
// CHECK:STDOUT: !108 = !DILocalVariable(arg: 1, scope: !107, type: !7)
// CHECK:STDOUT: !113 = !DILocation(line: 25, column: 38, scope: !107)
// CHECK:STDOUT: !114 = !DILocation(line: 25, column: 31, scope: !107)
// CHECK:STDOUT: !115 = !{!108}
// CHECK:STDOUT: !116 = distinct !DISubprogram(name: "DupInt", linkageName: "_CDupInt.Main", scope: null, file: !102, line: 27, type: !106, spFlags: DISPFlagDefinition, unit: !103, retainedNodes: !124)
// CHECK:STDOUT: !117 = !DILocalVariable(arg: 1, scope: !116, type: !104)
// CHECK:STDOUT: !122 = !DILocation(line: 27, column: 35, scope: !116)
// CHECK:STDOUT: !123 = !DILocation(line: 27, column: 28, scope: !116)
// CHECK:STDOUT: !124 = !{!117}
// CHECK:STDOUT: !125 = distinct !DISubprogram(name: "DupPair", linkageName: "_CDupPair.Main", scope: null, file: !102, line: 29, type: !9, spFlags: DISPFlagDefinition, unit: !103, retainedNodes: !133)
// CHECK:STDOUT: !126 = !DILocalVariable(arg: 1, scope: !125, type: !7)
// CHECK:STDOUT: !131 = !DILocation(line: 29, column: 48, scope: !125)
// CHECK:STDOUT: !132 = !DILocation(line: 29, column: 41, scope: !125)
// CHECK:STDOUT: !133 = !{!126}
// CHECK:STDOUT: !134 = distinct !DISubprogram(name: "Dup", linkageName: "_CDup.Main.cb2677857c8370ba", scope: null, file: !102, line: 21, type: !9, spFlags: DISPFlagDefinition, unit: !103, retainedNodes: !141)
// CHECK:STDOUT: !135 = !DILocalVariable(arg: 1, scope: !134, type: !7)
// CHECK:STDOUT: !139 = !DILocation(line: 22, column: 10, scope: !134)
// CHECK:STDOUT: !140 = !DILocation(line: 22, column: 3, scope: !134)
// CHECK:STDOUT: !141 = !{!135}
// CHECK:STDOUT: !142 = distinct !DISubprogram(name: "Dup", linkageName: "_CDup.Main.2fad9574e050607e", scope: null, file: !102, line: 21, type: !106, spFlags: DISPFlagDefinition, unit: !103, retainedNodes: !149)
// CHECK:STDOUT: !143 = !DILocalVariable(arg: 1, scope: !142, type: !104)
// CHECK:STDOUT: !148 = !DILocation(line: 22, column: 3, scope: !142)
// CHECK:STDOUT: !149 = !{!143}
// CHECK:STDOUT: !150 = distinct !DISubprogram(name: "Dup", linkageName: "_CDup.Main.9b585129a2d052c3", scope: null, file: !102, line: 21, type: !9, spFlags: DISPFlagDefinition, unit: !103, retainedNodes: !157)
// CHECK:STDOUT: !151 = !DILocalVariable(arg: 1, scope: !150, type: !7)
// CHECK:STDOUT: !155 = !DILocation(line: 22, column: 10, scope: !150)
// CHECK:STDOUT: !156 = !DILocation(line: 22, column: 3, scope: !150)
// CHECK:STDOUT: !157 = !{!151}
// CHECK:STDOUT:
