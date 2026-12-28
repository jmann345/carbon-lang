// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/destroy_temporaries_holdout.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/destroy_temporaries_holdout.carbon

// --- scope_end_and_break.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  auto Ok() const -> bool;
  static auto Make() -> C;
};
''';

fn Template[template T: type](unused ref a: T, b: bool) {
  while (b) {
    let x: T = T.Make();
    if (x.Ok()) {
      break;
    }
  }
}

fn Concrete(b: bool) {
  while (b) {
    let x: Cpp.C = Cpp.C.Make();
    if (x.Ok()) {
      break;
    }
  }
}

fn F(ref c: Cpp.C, b: bool) {
  Template(ref c, b);
  Concrete(b);
}

// --- continue_path.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  auto Ok() const -> bool;
  static auto Make() -> C;
};
''';

fn Template[template T: type](unused ref a: T, b: bool) {
  while (b) {
    let x: T = T.Make();
    if (x.Ok()) {
      continue;
    }
    x.Get();
  }
}

fn Concrete(b: bool) {
  while (b) {
    let x: Cpp.C = Cpp.C.Make();
    if (x.Ok()) {
      continue;
    }
    x.Get();
  }
}

fn F(ref c: Cpp.C, b: bool) {
  Template(ref c, b);
  Concrete(b);
}

// --- nested_specific.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct C {
  C(const C&);
  ~C();
  auto Get() const -> int;
  auto Ok() const -> bool;
  static auto Make() -> C;
};
''';

fn Inner[template T: type](unused ref a: T) -> auto {
  return T.Make().Get();
}

fn Outer[template T: type](ref a: T) -> i32 {
  return Inner(ref a) + T.Make().Get();
}

fn Concrete() -> i32 {
  return Cpp.C.Make().Get() + Cpp.C.Make().Get();
}

fn F(ref c: Cpp.C) {
  Outer(ref c);
  Concrete();
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'scope_end_and_break.carbon'
// CHECK:STDOUT: source_filename = "scope_end_and_break.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.C = type { i8 }
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [74 x i8] c"carbon: C++ exception escaped into Carbon through `C::Make`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.1 = private unnamed_addr constant [72 x i8] c"carbon: C++ exception escaped into Carbon through `C::Ok`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CConcrete.Main(i1 %b) #0 !dbg !11 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   br label %while.cond
// CHECK:STDOUT:
// CHECK:STDOUT: while.cond:                                       ; preds = %entry, %if.else
// CHECK:STDOUT:   %.loc25_31.1.temp = alloca [1 x i8], align 1, !dbg !16
// CHECK:STDOUT:   %.loc26_14.1.temp = alloca i1, align 1, !dbg !19
// CHECK:STDOUT:   br i1 %b, label %while.body, label %while.done, !dbg !14
// CHECK:STDOUT:
// CHECK:STDOUT: while.body:                                       ; preds = %while.cond
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc25_31.1.temp), !dbg !16
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.loc25_31.1.temp), !dbg !16
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc26_14.1.temp), !dbg !19
// CHECK:STDOUT:   call void @_ZNK1C2OkEv.carbon_thunk._(ptr %.loc25_31.1.temp, ptr %.loc26_14.1.temp), !dbg !19
// CHECK:STDOUT:   %.loc26_14.4 = load i8, ptr %.loc26_14.1.temp, align 1, !dbg !19
// CHECK:STDOUT:   %.loc26_14.41 = trunc i8 %.loc26_14.4 to i1, !dbg !19
// CHECK:STDOUT:   br i1 %.loc26_14.41, label %if.then, label %if.else, !dbg !20
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %while.body
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0297cfb5de93c823(ptr %.loc25_31.1.temp), !dbg !16
// CHECK:STDOUT:   br label %while.done, !dbg !21
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %while.body
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0297cfb5de93c823(ptr %.loc25_31.1.temp), !dbg !16
// CHECK:STDOUT:   br label %while.cond, !dbg !22
// CHECK:STDOUT:
// CHECK:STDOUT: while.done:                                       ; preds = %if.then, %while.cond
// CHECK:STDOUT:   ret void, !dbg !23
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT:   uselistorder label %while.cond, { 1, 0 }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN1C4MakeEv.carbon_thunk.(ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !66
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !66
// CHECK:STDOUT:   invoke void @_ZN1C4MakeEv(ptr dead_on_unwind writable sret(%struct.C) align 1 %0)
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
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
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
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZNK1C2OkEv.carbon_thunk._(ptr noundef nonnull align 1 dereferenceable(1) %this, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !66
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !70
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !70
// CHECK:STDOUT:   %1 = load ptr, ptr %this.addr, align 8, !tbaa !66, !nonnull !71
// CHECK:STDOUT:   %call = invoke noundef zeroext i1 @_ZNK1C2OkEv(ptr noundef nonnull align 1 dereferenceable(1) %1)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   %storedv = zext i1 %call to i8
// CHECK:STDOUT:   store i8 %storedv, ptr %0, align 1, !tbaa !72
// CHECK:STDOUT:   br label %try.cont
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %2 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %3 = extractvalue { ptr, i32 } %2, 0
// CHECK:STDOUT:   store ptr %3, ptr %exn.slot, align 8
// CHECK:STDOUT:   %4 = extractvalue { ptr, i32 } %2, 1
// CHECK:STDOUT:   store i32 %4, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %5 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.1, i64 noundef 71) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %6 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %7 = extractvalue { ptr, i32 } %6, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %7) #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare void @_ZN1CD1Ev(ptr noundef nonnull align 1 dereferenceable(1)) unnamed_addr #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CF.Main(ptr %c, i1 %b) #0 !dbg !25 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CTemplate.Main.fc8b3e0dc71c345e(ptr %c, i1 %b), !dbg !33
// CHECK:STDOUT:   call void @_CConcrete.Main(i1 %b), !dbg !35
// CHECK:STDOUT:   ret void, !dbg !36
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.0297cfb5de93c823(ptr %t) #0 !dbg !39 {
// CHECK:STDOUT:   call void @_ZN1CD1Ev(ptr %t), !dbg !43
// CHECK:STDOUT:   ret void, !dbg !44
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CTemplate.Main.fc8b3e0dc71c345e(ptr %a, i1 %b) #0 !dbg !46 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   br label %while.cond
// CHECK:STDOUT:
// CHECK:STDOUT: while.cond:                                       ; preds = %entry, %if.else
// CHECK:STDOUT:   %.126.temp = alloca [1 x i8], align 1, !dbg !53
// CHECK:STDOUT:   %.eed.temp = alloca i1, align 1, !dbg !56
// CHECK:STDOUT:   br i1 %b, label %while.body, label %while.done, !dbg !51
// CHECK:STDOUT:
// CHECK:STDOUT: while.body:                                       ; preds = %while.cond
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.126.temp), !dbg !53
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.126.temp), !dbg !53
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.eed.temp), !dbg !56
// CHECK:STDOUT:   call void @_ZNK1C2OkEv.carbon_thunk._(ptr %.126.temp, ptr %.eed.temp), !dbg !56
// CHECK:STDOUT:   %.232 = load i8, ptr %.eed.temp, align 1, !dbg !56
// CHECK:STDOUT:   %.2321 = trunc i8 %.232 to i1, !dbg !56
// CHECK:STDOUT:   br i1 %.2321, label %if.then, label %if.else, !dbg !57
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %while.body
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0297cfb5de93c823(ptr %.126.temp), !dbg !53
// CHECK:STDOUT:   br label %while.done, !dbg !58
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %while.body
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0297cfb5de93c823(ptr %.126.temp), !dbg !53
// CHECK:STDOUT:   br label %while.cond, !dbg !59
// CHECK:STDOUT:
// CHECK:STDOUT: while.done:                                       ; preds = %if.then, %while.cond
// CHECK:STDOUT:   ret void, !dbg !60
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT:   uselistorder label %while.cond, { 1, 0 }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZN1C4MakeEv(ptr dead_on_unwind writable sret(%struct.C) align 1) #4
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @__gxx_personality_v0(...)
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @__cxa_begin_catch(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare noundef i64 @write(i32 noundef, ptr noundef, i64 noundef) #2
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @__cxa_rethrow()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noinline noreturn nounwind uwtable
// CHECK:STDOUT: define linkonce_odr hidden void @__clang_call_terminate(ptr noundef %0) #5 comdat {
// CHECK:STDOUT:   %2 = call ptr @__cxa_begin_catch(ptr %0) #0
// CHECK:STDOUT:   call void @_ZSt9terminatev() #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZSt9terminatev()
// CHECK:STDOUT:
// CHECK:STDOUT: declare noundef zeroext i1 @_ZNK1C2OkEv(ptr noundef nonnull align 1 dereferenceable(1)) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.0297cfb5de93c823, { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @__gxx_personality_v0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_begin_catch, { 1, 2, 0 }
// CHECK:STDOUT: uselistorder ptr @write, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_rethrow, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__clang_call_terminate, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #4 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { noreturn }
// CHECK:STDOUT: attributes #7 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!5}
// CHECK:STDOUT: !llvm.module.flags = !{!73, !74, !75, !76, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!79}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "scope_end_and_break.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !7 = !{null, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = !{null, !6, !6}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !11 = distinct !DISubprogram(name: "Concrete", linkageName: "_CConcrete.Main", scope: null, file: !4, line: 23, type: !8, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !24)
// CHECK:STDOUT: !12 = !DILocalVariable(arg: 1, scope: !11, type: !6)
// CHECK:STDOUT: !14 = !DILocation(line: 24, column: 9, scope: !11)
// CHECK:STDOUT: !16 = !DILocation(line: 25, column: 20, scope: !11)
// CHECK:STDOUT: !19 = !DILocation(line: 26, column: 9, scope: !11)
// CHECK:STDOUT: !20 = !DILocation(line: 26, column: 8, scope: !11)
// CHECK:STDOUT: !21 = !DILocation(line: 27, column: 7, scope: !11)
// CHECK:STDOUT: !22 = !DILocation(line: 24, column: 3, scope: !11)
// CHECK:STDOUT: !23 = !DILocation(line: 23, column: 1, scope: !11)
// CHECK:STDOUT: !24 = !{!12}
// CHECK:STDOUT: !25 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !4, line: 32, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !37)
// CHECK:STDOUT: !26 = !DILocalVariable(arg: 1, scope: !25, type: !6)
// CHECK:STDOUT: !27 = !DILocalVariable(arg: 2, scope: !25, type: !6)
// CHECK:STDOUT: !33 = !DILocation(line: 33, column: 3, scope: !25)
// CHECK:STDOUT: !35 = !DILocation(line: 34, column: 3, scope: !25)
// CHECK:STDOUT: !36 = !DILocation(line: 32, column: 1, scope: !25)
// CHECK:STDOUT: !37 = !{!26, !27}
// CHECK:STDOUT: !38 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.0297cfb5de93c823", scope: null, file: !38, line: 32, type: !8, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !45)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !6)
// CHECK:STDOUT: !43 = !DILocation(line: 34, column: 5, scope: !39)
// CHECK:STDOUT: !44 = !DILocation(line: 32, column: 1, scope: !39)
// CHECK:STDOUT: !45 = !{!40}
// CHECK:STDOUT: !46 = distinct !DISubprogram(name: "Template", linkageName: "_CTemplate.Main.fc8b3e0dc71c345e", scope: null, file: !4, line: 14, type: !10, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !61)
// CHECK:STDOUT: !47 = !DILocalVariable(arg: 1, scope: !46, type: !6)
// CHECK:STDOUT: !48 = !DILocalVariable(arg: 2, scope: !46, type: !6)
// CHECK:STDOUT: !51 = !DILocation(line: 15, column: 9, scope: !46)
// CHECK:STDOUT: !53 = !DILocation(line: 16, column: 16, scope: !46)
// CHECK:STDOUT: !56 = !DILocation(line: 17, column: 9, scope: !46)
// CHECK:STDOUT: !57 = !DILocation(line: 17, column: 8, scope: !46)
// CHECK:STDOUT: !58 = !DILocation(line: 18, column: 7, scope: !46)
// CHECK:STDOUT: !59 = !DILocation(line: 15, column: 3, scope: !46)
// CHECK:STDOUT: !60 = !DILocation(line: 14, column: 1, scope: !46)
// CHECK:STDOUT: !61 = !{!47, !48}
// CHECK:STDOUT: !62 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !63 = !{!"omnipotent char", !62, i64 0}
// CHECK:STDOUT: !64 = !{!"any pointer", !63, i64 0}
// CHECK:STDOUT: !65 = !{!"p1 _ZTS1C", !64, i64 0}
// CHECK:STDOUT: !66 = !{!65, !65, i64 0}
// CHECK:STDOUT: !68 = !{!"bool", !63, i64 0}
// CHECK:STDOUT: !69 = !{!"p1 bool", !64, i64 0}
// CHECK:STDOUT: !70 = !{!69, !69, i64 0}
// CHECK:STDOUT: !71 = !{}
// CHECK:STDOUT: !72 = !{!68, !68, i64 0}
// CHECK:STDOUT: !73 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !74 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !75 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !76 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !77 = !{!"int", !63, i64 0}
// CHECK:STDOUT: !78 = !{!"__libc_errno", !77, i64 0}
// CHECK:STDOUT: !79 = !{!78, !77, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'continue_path.carbon'
// CHECK:STDOUT: source_filename = "continue_path.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.C.4 = type { i8 }
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [74 x i8] c"carbon: C++ exception escaped into Carbon through `C::Make`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.1 = private unnamed_addr constant [72 x i8] c"carbon: C++ exception escaped into Carbon through `C::Ok`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.2 = private unnamed_addr constant [73 x i8] c"carbon: C++ exception escaped into Carbon through `C::Get`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CConcrete.Main(i1 %b) #0 !dbg !85 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   br label %while.cond
// CHECK:STDOUT:
// CHECK:STDOUT: while.cond:                                       ; preds = %entry, %if.else, %if.then
// CHECK:STDOUT:   %.loc26_31.1.temp = alloca [1 x i8], align 1, !dbg !90
// CHECK:STDOUT:   %.loc27_14.1.temp = alloca i1, align 1, !dbg !93
// CHECK:STDOUT:   br i1 %b, label %while.body, label %while.done, !dbg !88
// CHECK:STDOUT:
// CHECK:STDOUT: while.body:                                       ; preds = %while.cond
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc26_31.1.temp), !dbg !90
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.loc26_31.1.temp), !dbg !90
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc27_14.1.temp), !dbg !93
// CHECK:STDOUT:   call void @_ZNK1C2OkEv.carbon_thunk._(ptr %.loc26_31.1.temp, ptr %.loc27_14.1.temp), !dbg !93
// CHECK:STDOUT:   %.loc27_14.4 = load i8, ptr %.loc27_14.1.temp, align 1, !dbg !93
// CHECK:STDOUT:   %.loc27_14.41 = trunc i8 %.loc27_14.4 to i1, !dbg !93
// CHECK:STDOUT:   br i1 %.loc27_14.41, label %if.then, label %if.else, !dbg !94
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %while.body
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0297cfb5de93c823(ptr %.loc26_31.1.temp), !dbg !90
// CHECK:STDOUT:   br label %while.cond, !dbg !95
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %while.body
// CHECK:STDOUT:   %Get__carbon_thunk.call = call i32 @_ZNK1C3GetEv.carbon_thunk._(ptr %.loc26_31.1.temp), !dbg !96
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0297cfb5de93c823(ptr %.loc26_31.1.temp), !dbg !90
// CHECK:STDOUT:   br label %while.cond, !dbg !97
// CHECK:STDOUT:
// CHECK:STDOUT: while.done:                                       ; preds = %while.cond
// CHECK:STDOUT:   ret void, !dbg !98
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT:   uselistorder label %while.cond, { 1, 2, 0 }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN1C4MakeEv.carbon_thunk.(ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !66
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !66
// CHECK:STDOUT:   invoke void @_ZN1C4MakeEv(ptr dead_on_unwind writable sret(%struct.C.4) align 1 %0)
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
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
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
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZNK1C2OkEv.carbon_thunk._(ptr noundef nonnull align 1 dereferenceable(1) %this, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !66
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !70
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !70
// CHECK:STDOUT:   %1 = load ptr, ptr %this.addr, align 8, !tbaa !66, !nonnull !71
// CHECK:STDOUT:   %call = invoke noundef zeroext i1 @_ZNK1C2OkEv(ptr noundef nonnull align 1 dereferenceable(1) %1)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   %storedv = zext i1 %call to i8
// CHECK:STDOUT:   store i8 %storedv, ptr %0, align 1, !tbaa !72
// CHECK:STDOUT:   br label %try.cont
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %2 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %3 = extractvalue { ptr, i32 } %2, 0
// CHECK:STDOUT:   store ptr %3, ptr %exn.slot, align 8
// CHECK:STDOUT:   %4 = extractvalue { ptr, i32 } %2, 1
// CHECK:STDOUT:   store i32 %4, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %5 = call ptr @__cxa_begin_catch(ptr %exn) #0
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.1, i64 noundef 71) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %6 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %7 = extractvalue { ptr, i32 } %6, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %7) #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare void @_ZN1CD1Ev(ptr noundef nonnull align 1 dereferenceable(1)) unnamed_addr #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK1C3GetEv.carbon_thunk._(ptr noundef nonnull align 1 dereferenceable(1) %this) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !66
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !66, !nonnull !71
// CHECK:STDOUT:   %call = invoke noundef i32 @_ZNK1C3GetEv(ptr noundef nonnull align 1 dereferenceable(1) %0)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   ret i32 %call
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
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.2, i64 noundef 72) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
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
// CHECK:STDOUT: define void @_CF.Main(ptr %c, i1 %b) #0 !dbg !100 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CTemplate.Main.fc8b3e0dc71c345e(ptr %c, i1 %b), !dbg !108
// CHECK:STDOUT:   call void @_CConcrete.Main(i1 %b), !dbg !110
// CHECK:STDOUT:   ret void, !dbg !111
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.0297cfb5de93c823(ptr %t) #0 !dbg !113 {
// CHECK:STDOUT:   call void @_ZN1CD1Ev(ptr %t), !dbg !117
// CHECK:STDOUT:   ret void, !dbg !118
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CTemplate.Main.fc8b3e0dc71c345e(ptr %a, i1 %b) #0 !dbg !120 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   br label %while.cond
// CHECK:STDOUT:
// CHECK:STDOUT: while.cond:                                       ; preds = %entry, %if.else, %if.then
// CHECK:STDOUT:   %.126.temp = alloca [1 x i8], align 1, !dbg !127
// CHECK:STDOUT:   %.eed.temp = alloca i1, align 1, !dbg !130
// CHECK:STDOUT:   br i1 %b, label %while.body, label %while.done, !dbg !125
// CHECK:STDOUT:
// CHECK:STDOUT: while.body:                                       ; preds = %while.cond
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.126.temp), !dbg !127
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.126.temp), !dbg !127
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.eed.temp), !dbg !130
// CHECK:STDOUT:   call void @_ZNK1C2OkEv.carbon_thunk._(ptr %.126.temp, ptr %.eed.temp), !dbg !130
// CHECK:STDOUT:   %.232 = load i8, ptr %.eed.temp, align 1, !dbg !130
// CHECK:STDOUT:   %.2321 = trunc i8 %.232 to i1, !dbg !130
// CHECK:STDOUT:   br i1 %.2321, label %if.then, label %if.else, !dbg !131
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %while.body
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0297cfb5de93c823(ptr %.126.temp), !dbg !127
// CHECK:STDOUT:   br label %while.cond, !dbg !132
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %while.body
// CHECK:STDOUT:   %Get__carbon_thunk.call = call i32 @_ZNK1C3GetEv.carbon_thunk._(ptr %.126.temp), !dbg !133
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0297cfb5de93c823(ptr %.126.temp), !dbg !127
// CHECK:STDOUT:   br label %while.cond, !dbg !134
// CHECK:STDOUT:
// CHECK:STDOUT: while.done:                                       ; preds = %while.cond
// CHECK:STDOUT:   ret void, !dbg !135
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT:   uselistorder label %while.cond, { 1, 2, 0 }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZN1C4MakeEv(ptr dead_on_unwind writable sret(%struct.C.4) align 1) #4
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @__gxx_personality_v0(...)
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @__cxa_begin_catch(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare noundef i64 @write(i32 noundef, ptr noundef, i64 noundef) #2
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @__cxa_rethrow()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noinline noreturn nounwind uwtable
// CHECK:STDOUT: define linkonce_odr hidden void @__clang_call_terminate(ptr noundef %0) #5 comdat {
// CHECK:STDOUT:   %2 = call ptr @__cxa_begin_catch(ptr %0) #0
// CHECK:STDOUT:   call void @_ZSt9terminatev() #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZSt9terminatev()
// CHECK:STDOUT:
// CHECK:STDOUT: declare noundef zeroext i1 @_ZNK1C2OkEv(ptr noundef nonnull align 1 dereferenceable(1)) #4
// CHECK:STDOUT:
// CHECK:STDOUT: declare noundef i32 @_ZNK1C3GetEv(ptr noundef nonnull align 1 dereferenceable(1)) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.0297cfb5de93c823, { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @__gxx_personality_v0, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_begin_catch, { 2, 3, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @write, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_rethrow, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__clang_call_terminate, { 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #4 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { noreturn }
// CHECK:STDOUT: attributes #7 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!81}
// CHECK:STDOUT: !llvm.module.flags = !{!73, !74, !75, !76, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!79}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !7 = !{null, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = !{null, !6, !6}
// CHECK:STDOUT: !10 = !DISubroutineType(types: !9)
// CHECK:STDOUT: !38 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !62 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !63 = !{!"omnipotent char", !62, i64 0}
// CHECK:STDOUT: !64 = !{!"any pointer", !63, i64 0}
// CHECK:STDOUT: !65 = !{!"p1 _ZTS1C", !64, i64 0}
// CHECK:STDOUT: !66 = !{!65, !65, i64 0}
// CHECK:STDOUT: !68 = !{!"bool", !63, i64 0}
// CHECK:STDOUT: !69 = !{!"p1 bool", !64, i64 0}
// CHECK:STDOUT: !70 = !{!69, !69, i64 0}
// CHECK:STDOUT: !71 = !{}
// CHECK:STDOUT: !72 = !{!68, !68, i64 0}
// CHECK:STDOUT: !73 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !74 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !75 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !76 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !77 = !{!"int", !63, i64 0}
// CHECK:STDOUT: !78 = !{!"__libc_errno", !77, i64 0}
// CHECK:STDOUT: !79 = !{!78, !77, i64 0}
// CHECK:STDOUT: !80 = !DIFile(filename: "continue_path.carbon", directory: "")
// CHECK:STDOUT: !81 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !80, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !85 = distinct !DISubprogram(name: "Concrete", linkageName: "_CConcrete.Main", scope: null, file: !80, line: 24, type: !8, spFlags: DISPFlagDefinition, unit: !81, retainedNodes: !99)
// CHECK:STDOUT: !86 = !DILocalVariable(arg: 1, scope: !85, type: !6)
// CHECK:STDOUT: !88 = !DILocation(line: 25, column: 9, scope: !85)
// CHECK:STDOUT: !90 = !DILocation(line: 26, column: 20, scope: !85)
// CHECK:STDOUT: !93 = !DILocation(line: 27, column: 9, scope: !85)
// CHECK:STDOUT: !94 = !DILocation(line: 27, column: 8, scope: !85)
// CHECK:STDOUT: !95 = !DILocation(line: 28, column: 7, scope: !85)
// CHECK:STDOUT: !96 = !DILocation(line: 30, column: 5, scope: !85)
// CHECK:STDOUT: !97 = !DILocation(line: 25, column: 3, scope: !85)
// CHECK:STDOUT: !98 = !DILocation(line: 24, column: 1, scope: !85)
// CHECK:STDOUT: !99 = !{!86}
// CHECK:STDOUT: !100 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !80, line: 34, type: !10, spFlags: DISPFlagDefinition, unit: !81, retainedNodes: !112)
// CHECK:STDOUT: !101 = !DILocalVariable(arg: 1, scope: !100, type: !6)
// CHECK:STDOUT: !102 = !DILocalVariable(arg: 2, scope: !100, type: !6)
// CHECK:STDOUT: !108 = !DILocation(line: 35, column: 3, scope: !100)
// CHECK:STDOUT: !110 = !DILocation(line: 36, column: 3, scope: !100)
// CHECK:STDOUT: !111 = !DILocation(line: 34, column: 1, scope: !100)
// CHECK:STDOUT: !112 = !{!101, !102}
// CHECK:STDOUT: !113 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.0297cfb5de93c823", scope: null, file: !38, line: 32, type: !8, spFlags: DISPFlagDefinition, unit: !81, retainedNodes: !119)
// CHECK:STDOUT: !114 = !DILocalVariable(arg: 1, scope: !113, type: !6)
// CHECK:STDOUT: !117 = !DILocation(line: 34, column: 5, scope: !113)
// CHECK:STDOUT: !118 = !DILocation(line: 32, column: 1, scope: !113)
// CHECK:STDOUT: !119 = !{!114}
// CHECK:STDOUT: !120 = distinct !DISubprogram(name: "Template", linkageName: "_CTemplate.Main.fc8b3e0dc71c345e", scope: null, file: !80, line: 14, type: !10, spFlags: DISPFlagDefinition, unit: !81, retainedNodes: !136)
// CHECK:STDOUT: !121 = !DILocalVariable(arg: 1, scope: !120, type: !6)
// CHECK:STDOUT: !122 = !DILocalVariable(arg: 2, scope: !120, type: !6)
// CHECK:STDOUT: !125 = !DILocation(line: 15, column: 9, scope: !120)
// CHECK:STDOUT: !127 = !DILocation(line: 16, column: 16, scope: !120)
// CHECK:STDOUT: !130 = !DILocation(line: 17, column: 9, scope: !120)
// CHECK:STDOUT: !131 = !DILocation(line: 17, column: 8, scope: !120)
// CHECK:STDOUT: !132 = !DILocation(line: 18, column: 7, scope: !120)
// CHECK:STDOUT: !133 = !DILocation(line: 20, column: 5, scope: !120)
// CHECK:STDOUT: !134 = !DILocation(line: 15, column: 3, scope: !120)
// CHECK:STDOUT: !135 = !DILocation(line: 14, column: 1, scope: !120)
// CHECK:STDOUT: !136 = !{!121, !122}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'nested_specific.carbon'
// CHECK:STDOUT: source_filename = "nested_specific.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.C.8 = type { i8 }
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [74 x i8] c"carbon: C++ exception escaped into Carbon through `C::Make`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.1 = private unnamed_addr constant [73 x i8] c"carbon: C++ exception escaped into Carbon through `C::Get`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CConcrete.Main() #0 !dbg !141 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc23_21.1.temp = alloca [1 x i8], align 1, !dbg !144
// CHECK:STDOUT:   %.loc23_42.1.temp = alloca [1 x i8], align 1, !dbg !145
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc23_21.1.temp), !dbg !144
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.loc23_21.1.temp), !dbg !144
// CHECK:STDOUT:   %Get__carbon_thunk.call.loc23_27 = call i32 @_ZNK1C3GetEv.carbon_thunk._(ptr %.loc23_21.1.temp), !dbg !144
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc23_42.1.temp), !dbg !145
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.loc23_42.1.temp), !dbg !145
// CHECK:STDOUT:   %Get__carbon_thunk.call.loc23_48 = call i32 @_ZNK1C3GetEv.carbon_thunk._(ptr %.loc23_42.1.temp), !dbg !145
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %Get__carbon_thunk.call.loc23_27, %Get__carbon_thunk.call.loc23_48, !dbg !144
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0297cfb5de93c823(ptr %.loc23_42.1.temp), !dbg !145
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0297cfb5de93c823(ptr %.loc23_21.1.temp), !dbg !144
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !146
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN1C4MakeEv.carbon_thunk.(ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !66
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !66
// CHECK:STDOUT:   invoke void @_ZN1C4MakeEv(ptr dead_on_unwind writable sret(%struct.C.8) align 1 %0)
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
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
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
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK1C3GetEv.carbon_thunk._(ptr noundef nonnull align 1 dereferenceable(1) %this) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !66
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !66, !nonnull !71
// CHECK:STDOUT:   %call = invoke noundef i32 @_ZNK1C3GetEv(ptr noundef nonnull align 1 dereferenceable(1) %0)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   ret i32 %call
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
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str.1, i64 noundef 72) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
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
// CHECK:STDOUT: declare void @_ZN1CD1Ev(ptr noundef nonnull align 1 dereferenceable(1)) unnamed_addr #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CF.Main(ptr %c) #0 !dbg !147 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Outer.call = call i32 @_COuter.Main.fc8b3e0dc71c345e(ptr %c), !dbg !152
// CHECK:STDOUT:   %Concrete.call = call i32 @_CConcrete.Main(), !dbg !153
// CHECK:STDOUT:   ret void, !dbg !154
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.0297cfb5de93c823(ptr %t) #0 !dbg !156 {
// CHECK:STDOUT:   call void @_ZN1CD1Ev(ptr %t), !dbg !160
// CHECK:STDOUT:   ret void, !dbg !161
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_COuter.Main.fc8b3e0dc71c345e(ptr %a) #0 !dbg !163 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1260e6.1.temp = alloca [1 x i8], align 1, !dbg !171
// CHECK:STDOUT:   %Inner.call = call i32 @_CInner.Main.fc8b3e0dc71c345e(ptr %a), !dbg !170
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.1260e6.1.temp), !dbg !171
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.1260e6.1.temp), !dbg !171
// CHECK:STDOUT:   %Get__carbon_thunk.call.6931e2.1 = call i32 @_ZNK1C3GetEv.carbon_thunk._(ptr %.1260e6.1.temp), !dbg !171
// CHECK:STDOUT:   %Int.as.AddWith.impl.Op.call = add i32 %Inner.call, %Get__carbon_thunk.call.6931e2.1, !dbg !170
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0297cfb5de93c823(ptr %.1260e6.1.temp), !dbg !171
// CHECK:STDOUT:   ret i32 %Int.as.AddWith.impl.Op.call, !dbg !172
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CInner.Main.fc8b3e0dc71c345e(ptr %a) #0 !dbg !174 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1260e6.2.temp = alloca [1 x i8], align 1, !dbg !177
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.1260e6.2.temp), !dbg !177
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.1260e6.2.temp), !dbg !177
// CHECK:STDOUT:   %Get__carbon_thunk.call.6931e2.2 = call i32 @_ZNK1C3GetEv.carbon_thunk._(ptr %.1260e6.2.temp), !dbg !177
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.0297cfb5de93c823(ptr %.1260e6.2.temp), !dbg !177
// CHECK:STDOUT:   ret i32 %Get__carbon_thunk.call.6931e2.2, !dbg !178
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZN1C4MakeEv(ptr dead_on_unwind writable sret(%struct.C.8) align 1) #4
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @__gxx_personality_v0(...)
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @__cxa_begin_catch(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare noundef i64 @write(i32 noundef, ptr noundef, i64 noundef) #2
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @__cxa_rethrow()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noinline noreturn nounwind uwtable
// CHECK:STDOUT: define linkonce_odr hidden void @__clang_call_terminate(ptr noundef %0) #5 comdat {
// CHECK:STDOUT:   %2 = call ptr @__cxa_begin_catch(ptr %0) #0
// CHECK:STDOUT:   call void @_ZSt9terminatev() #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZSt9terminatev()
// CHECK:STDOUT:
// CHECK:STDOUT: declare noundef i32 @_ZNK1C3GetEv(ptr noundef nonnull align 1 dereferenceable(1)) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZN1C4MakeEv.carbon_thunk., { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @_ZNK1C3GetEv.carbon_thunk._, { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.0297cfb5de93c823, { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @__gxx_personality_v0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_begin_catch, { 1, 2, 0 }
// CHECK:STDOUT: uselistorder ptr @write, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__cxa_rethrow, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__clang_call_terminate, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #4 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { noreturn }
// CHECK:STDOUT: attributes #7 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!138}
// CHECK:STDOUT: !llvm.module.flags = !{!73, !74, !75, !76, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!79}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !7 = !{null, !6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !38 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !62 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !63 = !{!"omnipotent char", !62, i64 0}
// CHECK:STDOUT: !64 = !{!"any pointer", !63, i64 0}
// CHECK:STDOUT: !65 = !{!"p1 _ZTS1C", !64, i64 0}
// CHECK:STDOUT: !66 = !{!65, !65, i64 0}
// CHECK:STDOUT: !71 = !{}
// CHECK:STDOUT: !73 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !74 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !75 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !76 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !77 = !{!"int", !63, i64 0}
// CHECK:STDOUT: !78 = !{!"__libc_errno", !77, i64 0}
// CHECK:STDOUT: !79 = !{!78, !77, i64 0}
// CHECK:STDOUT: !82 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !83 = !{!82, !6}
// CHECK:STDOUT: !84 = !DISubroutineType(types: !83)
// CHECK:STDOUT: !137 = !DIFile(filename: "nested_specific.carbon", directory: "")
// CHECK:STDOUT: !138 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !137, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !139 = !{!82}
// CHECK:STDOUT: !140 = !DISubroutineType(types: !139)
// CHECK:STDOUT: !141 = distinct !DISubprogram(name: "Concrete", linkageName: "_CConcrete.Main", scope: null, file: !137, line: 22, type: !140, spFlags: DISPFlagDefinition, unit: !138)
// CHECK:STDOUT: !144 = !DILocation(line: 23, column: 10, scope: !141)
// CHECK:STDOUT: !145 = !DILocation(line: 23, column: 31, scope: !141)
// CHECK:STDOUT: !146 = !DILocation(line: 23, column: 3, scope: !141)
// CHECK:STDOUT: !147 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !137, line: 26, type: !8, spFlags: DISPFlagDefinition, unit: !138, retainedNodes: !155)
// CHECK:STDOUT: !148 = !DILocalVariable(arg: 1, scope: !147, type: !6)
// CHECK:STDOUT: !152 = !DILocation(line: 27, column: 3, scope: !147)
// CHECK:STDOUT: !153 = !DILocation(line: 28, column: 3, scope: !147)
// CHECK:STDOUT: !154 = !DILocation(line: 26, column: 1, scope: !147)
// CHECK:STDOUT: !155 = !{!148}
// CHECK:STDOUT: !156 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.0297cfb5de93c823", scope: null, file: !38, line: 32, type: !8, spFlags: DISPFlagDefinition, unit: !138, retainedNodes: !162)
// CHECK:STDOUT: !157 = !DILocalVariable(arg: 1, scope: !156, type: !6)
// CHECK:STDOUT: !160 = !DILocation(line: 34, column: 5, scope: !156)
// CHECK:STDOUT: !161 = !DILocation(line: 32, column: 1, scope: !156)
// CHECK:STDOUT: !162 = !{!157}
// CHECK:STDOUT: !163 = distinct !DISubprogram(name: "Outer", linkageName: "_COuter.Main.fc8b3e0dc71c345e", scope: null, file: !137, line: 18, type: !84, spFlags: DISPFlagDefinition, unit: !138, retainedNodes: !173)
// CHECK:STDOUT: !164 = !DILocalVariable(arg: 1, scope: !163, type: !6)
// CHECK:STDOUT: !170 = !DILocation(line: 19, column: 10, scope: !163)
// CHECK:STDOUT: !171 = !DILocation(line: 19, column: 25, scope: !163)
// CHECK:STDOUT: !172 = !DILocation(line: 19, column: 3, scope: !163)
// CHECK:STDOUT: !173 = !{!164}
// CHECK:STDOUT: !174 = distinct !DISubprogram(name: "Inner", linkageName: "_CInner.Main.fc8b3e0dc71c345e", scope: null, file: !137, line: 14, type: !84, spFlags: DISPFlagDefinition, unit: !138, retainedNodes: !179)
// CHECK:STDOUT: !175 = !DILocalVariable(arg: 1, scope: !174, type: !6)
// CHECK:STDOUT: !177 = !DILocation(line: 15, column: 10, scope: !174)
// CHECK:STDOUT: !178 = !DILocation(line: 15, column: 3, scope: !174)
// CHECK:STDOUT: !179 = !{!175}
// CHECK:STDOUT:
