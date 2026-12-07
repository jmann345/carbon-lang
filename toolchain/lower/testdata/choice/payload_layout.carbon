// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/choice/payload_layout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/choice/payload_layout.carbon

// The F-007k layout arbiter (fork/w5-choice/plan.md risk R-6): the payload
// region must lower as a single `[N x i8]` byte array whose size is the MAX
// over the payload tuples — 16 bytes here: (i64, i32) is 12 bytes rounded up
// to its 8-byte alignment; (i32) is 4 — with every payload tuple accessed at
// byte offset 0. Sequential (non-overlapping) layout would produce a visibly
// larger array and a nonzero offset for one of the constructors' stores. The
// `None` constant additionally pins the payload-covering constant of a
// payload-carrying choice: a struct constant whose payload element is poison
// (the `UninitializedValue` lowering).

choice Sized {
  Small(a: i32),
  Large(a: i64, b: i32),
  None
}

let global_none: Sized = Sized.None;

fn MakeSmall(n: i32) -> Sized {
  return Sized.Small(n);
}

fn MakeLarge(a: i64, b: i32) -> Sized {
  return Sized.Large(a, b);
}

fn Classify(s: Sized) -> i32 {
  match (s) {
    case .None => { return 0; }
    default => { return 1; }
  }
  return -1;
}

fn Use(n: i32) {
  // Scope exit of a local exercises the destroy path for the payload region.
  // CHECK:STDERR:        ╭─┤ payload_layout.carbon:[[@LINE+6]]:7
  // CHECK:STDERR: ->     │   var v: Sized = MakeSmall(n);
  // CHECK:STDERR:        ·       ━━━━┳━━━
  // CHECK:STDERR:        ·           ┗━━┫ warning: binding `v` unused [UnusedBinding]
  // CHECK:STDERR:        ╰────
  // CHECK:STDERR:
  var v: Sized = MakeSmall(n);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'payload_layout.carbon'
// CHECK:STDOUT: source_filename = "payload_layout.carbon"
// CHECK:STDOUT:
// CHECK:STDOUT: @Sized.val = internal constant <{ <{ i2, [7 x i8] }>, [16 x i8] }> <{ <{ i2, [7 x i8] }> <{ i2 -2, [7 x i8] zeroinitializer }>, [16 x i8] zeroinitializer }>
// CHECK:STDOUT: @_Cglobal_none.Main = constant <{ <{ i2, [7 x i8] }>, [16 x i8] }> <{ <{ i2, [7 x i8] }> <{ i2 -2, [7 x i8] zeroinitializer }>, [16 x i8] zeroinitializer }>
// CHECK:STDOUT: @llvm.global_ctors = appending global [1 x { i32, ptr, ptr }] [{ i32, ptr, ptr } { i32 0, ptr @_C__global_init.Main, ptr null }]
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CSmall.Sized.Main(ptr sret(<{ <{ i2, [7 x i8] }>, [16 x i8] }>) %return, i32 %_) #0 !dbg !20 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc23_14.1.discriminant = getelementptr inbounds nuw <{ <{ i2, [7 x i8] }>, [16 x i8] }>, ptr %return, i32 0, i32 0, !dbg !22
// CHECK:STDOUT:   %.loc23_14.4.payload = getelementptr inbounds nuw <{ <{ i2, [7 x i8] }>, [16 x i8] }>, ptr %return, i32 0, i32 1, !dbg !22
// CHECK:STDOUT:   %.loc23_14.5.Small = getelementptr inbounds nuw [16 x i8], ptr %.loc23_14.4.payload, i32 0, i32 0, !dbg !22
// CHECK:STDOUT:   %.loc24_16.2.tuple.init = insertvalue { i32 } poison, i32 %_, 0, !dbg !23
// CHECK:STDOUT:   store { i32 } %.loc24_16.2.tuple.init, ptr %.loc23_14.5.Small, align 4, !dbg !22
// CHECK:STDOUT:   store i8 0, ptr %.loc23_14.1.discriminant, align 1, !dbg !22
// CHECK:STDOUT:   ret void, !dbg !22
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CLarge.Sized.Main(ptr sret(<{ <{ i2, [7 x i8] }>, [16 x i8] }>) %return, i64 %_, i32 %_1) #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc23_14.1.discriminant = getelementptr inbounds nuw <{ <{ i2, [7 x i8] }>, [16 x i8] }>, ptr %return, i32 0, i32 0, !dbg !28
// CHECK:STDOUT:   %.loc23_14.4.payload = getelementptr inbounds nuw <{ <{ i2, [7 x i8] }>, [16 x i8] }>, ptr %return, i32 0, i32 1, !dbg !28
// CHECK:STDOUT:   %.loc23_14.5.Large = getelementptr inbounds nuw [16 x i8], ptr %.loc23_14.4.payload, i32 0, i32 0, !dbg !28
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i64, i32 }, ptr %.loc23_14.5.Large, i32 0, i32 0, !dbg !29
// CHECK:STDOUT:   store i64 %_, ptr %tuple.elem0.tuple.elem, align 8, !dbg !29
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i64, i32 }, ptr %.loc23_14.5.Large, i32 0, i32 1, !dbg !29
// CHECK:STDOUT:   store i32 %_1, ptr %tuple.elem1.tuple.elem, align 4, !dbg !29
// CHECK:STDOUT:   store i8 1, ptr %.loc23_14.1.discriminant, align 1, !dbg !28
// CHECK:STDOUT:   ret void, !dbg !28
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeSmall.Main(ptr sret(<{ <{ i2, [7 x i8] }>, [16 x i8] }>) %return, i32 %n) #0 !dbg !31 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSmall.Sized.Main(ptr %return, i32 %n), !dbg !37
// CHECK:STDOUT:   ret void, !dbg !38
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeLarge.Main(ptr sret(<{ <{ i2, [7 x i8] }>, [16 x i8] }>) %return, i64 %a, i32 %b) #0 !dbg !40 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CLarge.Sized.Main(ptr %return, i64 %a, i32 %b), !dbg !49
// CHECK:STDOUT:   ret void, !dbg !50
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CClassify.Main(ptr %s) #0 !dbg !52 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc41_16.3.discriminant = getelementptr inbounds nuw <{ <{ i2, [7 x i8] }>, [16 x i8] }>, ptr %s, i32 0, i32 0, !dbg !58
// CHECK:STDOUT:   %.loc41_16.4 = load i8, ptr %.loc41_16.3.discriminant, align 1, !dbg !58
// CHECK:STDOUT:   %.loc41_16.41 = trunc i8 %.loc41_16.4 to i2, !dbg !58
// CHECK:STDOUT:   %UInt.as.EqWith.impl.Equal.call = icmp eq i2 -2, %.loc41_16.41, !dbg !58
// CHECK:STDOUT:   br i1 %UInt.as.EqWith.impl.Equal.call, label %match.case.then, label %match.case.else, !dbg !58
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.then:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 0, !dbg !59
// CHECK:STDOUT:
// CHECK:STDOUT: match.case.else:                                  ; preds = %entry
// CHECK:STDOUT:   ret i32 1, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CUse.Main(i32 %n) #0 !dbg !62 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v.var = alloca <{ <{ i2, [7 x i8] }>, [16 x i8] }>, align 8, !dbg !65
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %v.var), !dbg !65
// CHECK:STDOUT:   call void @_CMakeSmall.Main(ptr %v.var, i32 %n), !dbg !67
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.c80196c0db07ab7d(ptr %v.var), !dbg !65
// CHECK:STDOUT:   ret void, !dbg !69
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.294984b7f996c3ff:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !71 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !73
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem0.tuple.elem), !dbg !73
// CHECK:STDOUT:   ret void, !dbg !73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.040c21d75ab98563:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !75 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %tuple.elem1.tuple.elem = getelementptr inbounds nuw { i64, i32 }, ptr %self, i32 0, i32 1, !dbg !77
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.f127f30143696d51(ptr %tuple.elem1.tuple.elem), !dbg !77
// CHECK:STDOUT:   %tuple.elem0.tuple.elem = getelementptr inbounds nuw { i64, i32 }, ptr %self, i32 0, i32 0, !dbg !77
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %tuple.elem0.tuple.elem), !dbg !77
// CHECK:STDOUT:   ret void, !dbg !77
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.3a44231ffcc75921:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !81 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !83
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.48a15928e575ec65:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !85 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc55_3.1.payload = getelementptr inbounds nuw <{ <{ i2, [7 x i8] }>, [16 x i8] }>, ptr %self, i32 0, i32 1, !dbg !87
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b6f719ffba2ba99f(ptr %.loc55_3.1.payload), !dbg !87
// CHECK:STDOUT:   %.loc55_3.4.discriminant = getelementptr inbounds nuw <{ <{ i2, [7 x i8] }>, [16 x i8] }>, ptr %self, i32 0, i32 0, !dbg !87
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.78af36c14aa18688(ptr %.loc55_3.4.discriminant), !dbg !87
// CHECK:STDOUT:   ret void, !dbg !87
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.5bace55a89ab07d4:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !91 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !93
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.c80196c0db07ab7d(ptr %t) #0 !dbg !100 {
// CHECK:STDOUT:   call void @"_COp.5bace55a89ab07d4:core.SubobjectDestroy.Core"(ptr %t), !dbg !104
// CHECK:STDOUT:   ret void, !dbg !105
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.f127f30143696d51(ptr %t) #0 !dbg !107 {
// CHECK:STDOUT:   ret void, !dbg !112
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.7e9df21fc3951ad1(ptr %t) #0 !dbg !114 {
// CHECK:STDOUT:   ret void, !dbg !119
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.b6f719ffba2ba99f(ptr %t) #0 !dbg !121 {
// CHECK:STDOUT:   call void @"_COp.3a44231ffcc75921:core.SubobjectDestroy.Core"(ptr %t), !dbg !125
// CHECK:STDOUT:   ret void, !dbg !126
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.78af36c14aa18688(ptr %t) #0 !dbg !128 {
// CHECK:STDOUT:   ret void, !dbg !133
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define internal void @_C__global_init.Main() #0 !dbg !97 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.f127f30143696d51, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "payload_layout.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !DIBasicType(name: "int", size: 64, encoding: DW_ATE_signed)
// CHECK:STDOUT: !8 = !DIBasicType(name: "int", size: 2, encoding: DW_ATE_unsigned)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{!9, !6}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!9, !7, !6}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = !{!6, !9}
// CHECK:STDOUT: !15 = !DISubroutineType(types: !14)
// CHECK:STDOUT: !16 = !{null, !6}
// CHECK:STDOUT: !17 = !DISubroutineType(types: !16)
// CHECK:STDOUT: !18 = !{null, !9}
// CHECK:STDOUT: !19 = !DISubroutineType(types: !18)
// CHECK:STDOUT: !20 = distinct !DISubprogram(name: "Small", linkageName: "_CSmall.Sized.Main", scope: null, file: !4, line: 23, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !24)
// CHECK:STDOUT: !21 = !DILocalVariable(arg: 1, scope: !20, type: !6)
// CHECK:STDOUT: !22 = !DILocation(line: 23, column: 1, scope: !20)
// CHECK:STDOUT: !23 = !DILocation(line: 24, column: 16, scope: !20)
// CHECK:STDOUT: !24 = !{!21}
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "Large", linkageName: "_CLarge.Sized.Main", scope: null, file: !4, line: 23, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !30)
// CHECK:STDOUT: !26 = !DILocalVariable(arg: 1, scope: !25, type: !7)
// CHECK:STDOUT: !27 = !DILocalVariable(arg: 2, scope: !25, type: !6)
// CHECK:STDOUT: !28 = !DILocation(line: 23, column: 1, scope: !25)
// CHECK:STDOUT: !29 = !DILocation(line: 25, column: 24, scope: !25)
// CHECK:STDOUT: !30 = !{!26, !27}
// CHECK:STDOUT: !31 = distinct !DISubprogram(name: "MakeSmall", linkageName: "_CMakeSmall.Main", scope: null, file: !4, line: 31, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !39)
// CHECK:STDOUT: !32 = !DILocalVariable(arg: 1, scope: !31, type: !6)
// CHECK:STDOUT: !37 = !DILocation(line: 32, column: 10, scope: !31)
// CHECK:STDOUT: !38 = !DILocation(line: 32, column: 3, scope: !31)
// CHECK:STDOUT: !39 = !{!32}
// CHECK:STDOUT: !40 = distinct !DISubprogram(name: "MakeLarge", linkageName: "_CMakeLarge.Main", scope: null, file: !4, line: 35, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !51)
// CHECK:STDOUT: !41 = !DILocalVariable(arg: 1, scope: !40, type: !7)
// CHECK:STDOUT: !42 = !DILocalVariable(arg: 2, scope: !40, type: !6)
// CHECK:STDOUT: !49 = !DILocation(line: 36, column: 10, scope: !40)
// CHECK:STDOUT: !50 = !DILocation(line: 36, column: 3, scope: !40)
// CHECK:STDOUT: !51 = !{!41, !42}
// CHECK:STDOUT: !52 = distinct !DISubprogram(name: "Classify", linkageName: "_CClassify.Main", scope: null, file: !4, line: 39, type: !15, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !61)
// CHECK:STDOUT: !53 = !DILocalVariable(arg: 1, scope: !52, type: !9)
// CHECK:STDOUT: !58 = !DILocation(line: 41, column: 5, scope: !52)
// CHECK:STDOUT: !59 = !DILocation(line: 41, column: 21, scope: !52)
// CHECK:STDOUT: !60 = !DILocation(line: 42, column: 18, scope: !52)
// CHECK:STDOUT: !61 = !{!53}
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !4, line: 47, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !70)
// CHECK:STDOUT: !63 = !DILocalVariable(arg: 1, scope: !62, type: !6)
// CHECK:STDOUT: !65 = !DILocation(line: 55, column: 3, scope: !62)
// CHECK:STDOUT: !67 = !DILocation(line: 55, column: 18, scope: !62)
// CHECK:STDOUT: !69 = !DILocation(line: 47, column: 1, scope: !62)
// CHECK:STDOUT: !70 = !{!63}
// CHECK:STDOUT: !71 = distinct !DISubprogram(name: "Op", linkageName: "_COp.294984b7f996c3ff:core.SubobjectDestroy.Core", scope: null, file: !4, line: 55, type: !19, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !74)
// CHECK:STDOUT: !72 = !DILocalVariable(arg: 1, scope: !71, type: !9)
// CHECK:STDOUT: !73 = !DILocation(line: 55, column: 3, scope: !71)
// CHECK:STDOUT: !74 = !{!72}
// CHECK:STDOUT: !75 = distinct !DISubprogram(name: "Op", linkageName: "_COp.040c21d75ab98563:core.SubobjectDestroy.Core", scope: null, file: !4, line: 55, type: !19, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !80)
// CHECK:STDOUT: !76 = !DILocalVariable(arg: 1, scope: !75, type: !9)
// CHECK:STDOUT: !77 = !DILocation(line: 55, column: 3, scope: !75)
// CHECK:STDOUT: !78 = !{null, !7}
// CHECK:STDOUT: !79 = !DISubroutineType(types: !78)
// CHECK:STDOUT: !80 = !{!76}
// CHECK:STDOUT: !81 = distinct !DISubprogram(name: "Op", linkageName: "_COp.3a44231ffcc75921:core.SubobjectDestroy.Core", scope: null, file: !4, line: 55, type: !19, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !84)
// CHECK:STDOUT: !82 = !DILocalVariable(arg: 1, scope: !81, type: !9)
// CHECK:STDOUT: !83 = !DILocation(line: 55, column: 3, scope: !81)
// CHECK:STDOUT: !84 = !{!82}
// CHECK:STDOUT: !85 = distinct !DISubprogram(name: "Op", linkageName: "_COp.48a15928e575ec65:core.SubobjectDestroy.Core", scope: null, file: !4, line: 55, type: !19, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !90)
// CHECK:STDOUT: !86 = !DILocalVariable(arg: 1, scope: !85, type: !9)
// CHECK:STDOUT: !87 = !DILocation(line: 55, column: 3, scope: !85)
// CHECK:STDOUT: !88 = !{null, !8}
// CHECK:STDOUT: !89 = !DISubroutineType(types: !88)
// CHECK:STDOUT: !90 = !{!86}
// CHECK:STDOUT: !91 = distinct !DISubprogram(name: "Op", linkageName: "_COp.5bace55a89ab07d4:core.SubobjectDestroy.Core", scope: null, file: !4, line: 55, type: !19, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !94)
// CHECK:STDOUT: !92 = !DILocalVariable(arg: 1, scope: !91, type: !9)
// CHECK:STDOUT: !93 = !DILocation(line: 55, column: 3, scope: !91)
// CHECK:STDOUT: !94 = !{!92}
// CHECK:STDOUT: !95 = !{null}
// CHECK:STDOUT: !96 = !DISubroutineType(types: !95)
// CHECK:STDOUT: !97 = distinct !DISubprogram(name: "__global_init", linkageName: "_C__global_init.Main", scope: null, file: !4, type: !96, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !98 = !DILocation(line: 0, scope: !97)
// CHECK:STDOUT: !99 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !100 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.c80196c0db07ab7d", scope: null, file: !99, line: 36, type: !19, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !106)
// CHECK:STDOUT: !101 = !DILocalVariable(arg: 1, scope: !100, type: !9)
// CHECK:STDOUT: !104 = !DILocation(line: 38, column: 5, scope: !100)
// CHECK:STDOUT: !105 = !DILocation(line: 36, column: 1, scope: !100)
// CHECK:STDOUT: !106 = !{!101}
// CHECK:STDOUT: !107 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.f127f30143696d51", scope: null, file: !99, line: 36, type: !17, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !113)
// CHECK:STDOUT: !108 = !DILocalVariable(arg: 1, scope: !107, type: !6)
// CHECK:STDOUT: !112 = !DILocation(line: 36, column: 1, scope: !107)
// CHECK:STDOUT: !113 = !{!108}
// CHECK:STDOUT: !114 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.7e9df21fc3951ad1", scope: null, file: !99, line: 36, type: !79, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !120)
// CHECK:STDOUT: !115 = !DILocalVariable(arg: 1, scope: !114, type: !7)
// CHECK:STDOUT: !119 = !DILocation(line: 36, column: 1, scope: !114)
// CHECK:STDOUT: !120 = !{!115}
// CHECK:STDOUT: !121 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.b6f719ffba2ba99f", scope: null, file: !99, line: 36, type: !19, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !127)
// CHECK:STDOUT: !122 = !DILocalVariable(arg: 1, scope: !121, type: !9)
// CHECK:STDOUT: !125 = !DILocation(line: 38, column: 5, scope: !121)
// CHECK:STDOUT: !126 = !DILocation(line: 36, column: 1, scope: !121)
// CHECK:STDOUT: !127 = !{!122}
// CHECK:STDOUT: !128 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.78af36c14aa18688", scope: null, file: !99, line: 36, type: !89, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !134)
// CHECK:STDOUT: !129 = !DILocalVariable(arg: 1, scope: !128, type: !8)
// CHECK:STDOUT: !133 = !DILocation(line: 36, column: 1, scope: !128)
// CHECK:STDOUT: !134 = !{!129}
// CHECK:STDOUT:
