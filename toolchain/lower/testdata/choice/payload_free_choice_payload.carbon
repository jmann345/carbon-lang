// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/choice/payload_free_choice_payload.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/choice/payload_free_choice_payload.carbon

// A choice without payloads as the payload of a generic choice: in the specific,
// the payload is in place, and the constructor copies its parameter into it.

choice Tag { A, B }
choice Box(T: type) { Full(v: T), Nothing }

fn Wrap(t: Tag) -> Box(Tag) {
  return Box(Tag).Full(t);
}

fn Get[T: Core.Copy](b: Box(T), d: T) -> T {
  if (let .Full(v: T) = b) { return v; }
  return d;
}

fn Unwrap(b: Box(Tag)) -> Tag {
  return Get(b, Tag.A);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'payload_free_choice_payload.carbon'
// CHECK:STDOUT: source_filename = "payload_free_choice_payload.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @Tag.val.254 = internal constant { i1 } zeroinitializer
// CHECK:STDOUT: @Tag.val.8c2 = internal constant { i1 } { i1 true }
// CHECK:STDOUT: @Box.val.e80 = internal constant { i1, [1 x i8] } { i1 true, [1 x i8] zeroinitializer }
// CHECK:STDOUT: @Tag.val.254.A.ref = internal constant { i1 } zeroinitializer
// CHECK:STDOUT: @Box.val.c49.loc17_21.7 = internal constant { i1, [1 x i8] } zeroinitializer
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CWrap.Main(ptr sret({ i1, [1 x i8] }) %return, ptr %t) #0 !dbg !10 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CFull.Box.Main.97a3be8dab8229ce(ptr %return, ptr %t), !dbg !16
// CHECK:STDOUT:   ret void, !dbg !17
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUnwrap.Main(ptr sret({ i1 }) %return, ptr %b) #0 !dbg !19 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CGet.Main.d62ee2fb60e06d2d(ptr %return, ptr %b, ptr @Tag.val.254.A.ref), !dbg !25
// CHECK:STDOUT:   ret void, !dbg !28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CFull.Box.Main.97a3be8dab8229ce(ptr sret({ i1, [1 x i8] }) %return, ptr %_) #0 !dbg !30 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc17_21.1.discriminant = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !32
// CHECK:STDOUT:   %.loc17_21.4.payload = getelementptr inbounds nuw i8, ptr %return, i64 1, !dbg !32
// CHECK:STDOUT:   %.loc17_21.5.Full = getelementptr inbounds nuw i8, ptr %.loc17_21.4.payload, i64 0, !dbg !32
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 1 @Box.val.c49.loc17_21.7, i64 2, i1 false), !dbg !32
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc17_21.5.Full, i64 0, !dbg !33
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %tuple.elem0.tuple.elem, ptr align 1 %_, i64 1, i1 false), !dbg !33
// CHECK:STDOUT:   ret void, !dbg !32
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CGet.Main.d62ee2fb60e06d2d(ptr sret({ i1 }) %return, ptr %b, ptr %d) #0 !dbg !35 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc24_26.3.discriminant = getelementptr inbounds nuw i8, ptr %b, i64 0, !dbg !43
// CHECK:STDOUT:   %.loc24_26.4 = load i8, ptr %.loc24_26.3.discriminant, align 1, !dbg !43
// CHECK:STDOUT:   %.loc24_26.41 = trunc i8 %.loc24_26.4 to i1, !dbg !43
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i1 false, %.loc24_26.41, !dbg !43
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %if.then, label %if.else, !dbg !43
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   %.loc24_26.7.payload = getelementptr inbounds nuw i8, ptr %b, i64 1, !dbg !43
// CHECK:STDOUT:   %.loc24_26.8.Full = getelementptr inbounds nuw i8, ptr %.loc24_26.7.payload, i64 0, !dbg !43
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw i8, ptr %.loc24_26.8.Full, i64 0, !dbg !43
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 1 %tuple.elem0.tuple.elem, i64 1, i1 false), !dbg !45
// CHECK:STDOUT:   ret void, !dbg !46
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %return, ptr align 1 %d, i64 1, i1 false), !dbg !47
// CHECK:STDOUT:   ret void, !dbg !48
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "payload_free_choice_payload.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !7 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !8 = !{!7, !7}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = distinct !DISubprogram(name: "Wrap", linkageName: "_CWrap.Main", scope: null, file: !4, line: 19, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !18)
// CHECK:STDOUT: !11 = !DILocalVariable(arg: 1, scope: !10, type: !7)
// CHECK:STDOUT: !16 = !DILocation(line: 20, column: 10, scope: !10)
// CHECK:STDOUT: !17 = !DILocation(line: 20, column: 3, scope: !10)
// CHECK:STDOUT: !18 = !{!11}
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "Unwrap", linkageName: "_CUnwrap.Main", scope: null, file: !4, line: 28, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !29)
// CHECK:STDOUT: !20 = !DILocalVariable(arg: 1, scope: !19, type: !7)
// CHECK:STDOUT: !25 = !DILocation(line: 29, column: 10, scope: !19)
// CHECK:STDOUT: !26 = !{!7, !7, !7}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = !DILocation(line: 29, column: 3, scope: !19)
// CHECK:STDOUT: !29 = !{!20}
// CHECK:STDOUT: !30 = distinct !DISubprogram(name: "Full", linkageName: "_CFull.Box.Main.97a3be8dab8229ce", scope: null, file: !4, line: 17, type: !9, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !34)
// CHECK:STDOUT: !31 = !DILocalVariable(arg: 1, scope: !30, type: !7)
// CHECK:STDOUT: !32 = !DILocation(line: 17, column: 1, scope: !30)
// CHECK:STDOUT: !33 = !DILocation(line: 17, column: 33, scope: !30)
// CHECK:STDOUT: !34 = !{!31}
// CHECK:STDOUT: !35 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Main.d62ee2fb60e06d2d", scope: null, file: !4, line: 23, type: !27, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !49)
// CHECK:STDOUT: !36 = !DILocalVariable(arg: 1, scope: !35, type: !7)
// CHECK:STDOUT: !37 = !DILocalVariable(arg: 2, scope: !35, type: !7)
// CHECK:STDOUT: !43 = !DILocation(line: 24, column: 6, scope: !35)
// CHECK:STDOUT: !45 = !DILocation(line: 24, column: 37, scope: !35)
// CHECK:STDOUT: !46 = !DILocation(line: 24, column: 30, scope: !35)
// CHECK:STDOUT: !47 = !DILocation(line: 25, column: 10, scope: !35)
// CHECK:STDOUT: !48 = !DILocation(line: 25, column: 3, scope: !35)
// CHECK:STDOUT: !49 = !{!36, !37}
// CHECK:STDOUT:
