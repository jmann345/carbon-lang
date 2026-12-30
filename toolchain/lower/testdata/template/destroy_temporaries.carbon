// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/template/destroy_temporaries.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/template/destroy_temporaries.carbon

// --- in_return.carbon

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

fn Template[template T: type](unused ref a: T) -> i32 {
  return T.Make().Get();
}

fn Concrete() -> i32 {
  return Cpp.C.Make().Get();
}

fn F(ref c: Cpp.C) {
  Template(ref c);
  Concrete();
}

// --- let_extended.carbon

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

fn Template[template T: type](unused ref a: T, b: bool) -> bool {
  let x: T = T.Make();
  if (b) {
    return x.Ok();
  }
  return false;
}

fn Concrete(b: bool) -> bool {
  let x: Cpp.C = Cpp.C.Make();
  if (b) {
    return x.Ok();
  }
  return false;
}

fn F(ref c: Cpp.C, b: bool) {
  Template(ref c, b);
  Concrete(b);
}

// --- and_operand.carbon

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

fn Template[template T: type](unused ref a: T, b: bool) -> bool {
  return b and T.Make().Ok();
}

fn Concrete(b: bool) -> bool {
  return b and Cpp.C.Make().Ok();
}

fn F(ref c: Cpp.C, b: bool) {
  Template(ref c, b);
  Concrete(b);
}

// --- if_expr_operand.carbon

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

fn Template[template T: type](unused ref a: T, b: bool) -> i32 {
  return if b then T.Make().Get() else 0;
}

fn Concrete(b: bool) -> i32 {
  return if b then Cpp.C.Make().Get() else 0;
}

fn F(ref c: Cpp.C, b: bool) {
  Template(ref c, b);
  Concrete(b);
}

// --- loop_with_break.carbon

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

fn Template[template T: type](unused ref a: T) {
  while (T.Make().Ok()) {
    if (T.Make().Ok()) {
      break;
    }
  }
}

fn Concrete() {
  while (Cpp.C.Make().Ok()) {
    if (Cpp.C.Make().Ok()) {
      break;
    }
  }
}

fn F(ref c: Cpp.C) {
  Template(ref c);
  Concrete();
}


// --- deduced_return.carbon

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

fn Template[template T: type](unused ref a: T) -> auto {
  return T.Make().Get();
}

fn Concrete() -> auto {
  return Cpp.C.Make().Get();
}

fn F(ref c: Cpp.C) {
  Template(ref c);
  Concrete();
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'in_return.carbon'
// CHECK:STDOUT: source_filename = "in_return.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.C = type { i8 }
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [74 x i8] c"carbon: C++ exception escaped into Carbon through `C::Make`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.1 = private unnamed_addr constant [73 x i8] c"carbon: C++ exception escaped into Carbon through `C::Get`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CConcrete.Main() #0 !dbg !14 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_21.1.temp = alloca [1 x i8], align 1, !dbg !17
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc19_21.1.temp), !dbg !17
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.loc19_21.1.temp), !dbg !17
// CHECK:STDOUT:   %Get__carbon_thunk.call = call i32 @_ZNK1C3GetEv.carbon_thunk._(ptr %.loc19_21.1.temp), !dbg !17
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3e318125d40a816e(ptr %.loc19_21.1.temp), !dbg !17
// CHECK:STDOUT:   ret i32 %Get__carbon_thunk.call, !dbg !18
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN1C4MakeEv.carbon_thunk.(ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !48
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !48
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
// CHECK:STDOUT: define internal noundef i32 @_ZNK1C3GetEv.carbon_thunk._(ptr noundef nonnull align 1 dereferenceable(1) %this) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !48
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !48, !nonnull !50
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
// CHECK:STDOUT: define void @_CF.Main(ptr %c) #0 !dbg !19 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Template.call = call i32 @_CTemplate.Main.fc8b3e0dc71c345e(ptr %c), !dbg !24
// CHECK:STDOUT:   %Concrete.call = call i32 @_CConcrete.Main(), !dbg !25
// CHECK:STDOUT:   ret void, !dbg !26
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.3e318125d40a816e(ptr %t) #0 !dbg !29 {
// CHECK:STDOUT:   call void @_ZN1CD1Ev(ptr %t), !dbg !33
// CHECK:STDOUT:   ret void, !dbg !34
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CTemplate.Main.fc8b3e0dc71c345e(ptr %a) #0 !dbg !36 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.126.temp = alloca [1 x i8], align 1, !dbg !41
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.126.temp), !dbg !41
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.126.temp), !dbg !41
// CHECK:STDOUT:   %Get__carbon_thunk.call = call i32 @_ZNK1C3GetEv.carbon_thunk._(ptr %.126.temp), !dbg !41
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3e318125d40a816e(ptr %.126.temp), !dbg !41
// CHECK:STDOUT:   ret i32 %Get__carbon_thunk.call, !dbg !42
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
// CHECK:STDOUT: declare noundef i32 @_ZNK1C3GetEv(ptr noundef nonnull align 1 dereferenceable(1)) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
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
// CHECK:STDOUT: !llvm.module.flags = !{!51, !52, !53, !54, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!57}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !4 = !DIFile(filename: "in_return.carbon", directory: "")
// CHECK:STDOUT: !5 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !4, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{!6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{null, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!6, !9}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !14 = distinct !DISubprogram(name: "Concrete", linkageName: "_CConcrete.Main", scope: null, file: !4, line: 18, type: !8, spFlags: DISPFlagDefinition, unit: !5)
// CHECK:STDOUT: !17 = !DILocation(line: 19, column: 10, scope: !14)
// CHECK:STDOUT: !18 = !DILocation(line: 19, column: 3, scope: !14)
// CHECK:STDOUT: !19 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !4, line: 22, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !27)
// CHECK:STDOUT: !20 = !DILocalVariable(arg: 1, scope: !19, type: !9)
// CHECK:STDOUT: !24 = !DILocation(line: 23, column: 3, scope: !19)
// CHECK:STDOUT: !25 = !DILocation(line: 24, column: 3, scope: !19)
// CHECK:STDOUT: !26 = !DILocation(line: 22, column: 1, scope: !19)
// CHECK:STDOUT: !27 = !{!20}
// CHECK:STDOUT: !28 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !29 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.3e318125d40a816e", scope: null, file: !28, line: 32, type: !11, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !35)
// CHECK:STDOUT: !30 = !DILocalVariable(arg: 1, scope: !29, type: !9)
// CHECK:STDOUT: !33 = !DILocation(line: 34, column: 5, scope: !29)
// CHECK:STDOUT: !34 = !DILocation(line: 32, column: 1, scope: !29)
// CHECK:STDOUT: !35 = !{!30}
// CHECK:STDOUT: !36 = distinct !DISubprogram(name: "Template", linkageName: "_CTemplate.Main.fc8b3e0dc71c345e", scope: null, file: !4, line: 14, type: !13, spFlags: DISPFlagDefinition, unit: !5, retainedNodes: !43)
// CHECK:STDOUT: !37 = !DILocalVariable(arg: 1, scope: !36, type: !9)
// CHECK:STDOUT: !41 = !DILocation(line: 15, column: 10, scope: !36)
// CHECK:STDOUT: !42 = !DILocation(line: 15, column: 3, scope: !36)
// CHECK:STDOUT: !43 = !{!37}
// CHECK:STDOUT: !44 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !45 = !{!"omnipotent char", !44, i64 0}
// CHECK:STDOUT: !46 = !{!"any pointer", !45, i64 0}
// CHECK:STDOUT: !47 = !{!"p1 _ZTS1C", !46, i64 0}
// CHECK:STDOUT: !48 = !{!47, !47, i64 0}
// CHECK:STDOUT: !50 = !{}
// CHECK:STDOUT: !51 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !52 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !53 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !54 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !55 = !{!"int", !45, i64 0}
// CHECK:STDOUT: !56 = !{!"__libc_errno", !55, i64 0}
// CHECK:STDOUT: !57 = !{!56, !55, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'let_extended.carbon'
// CHECK:STDOUT: source_filename = "let_extended.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.C.4 = type { i8 }
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [74 x i8] c"carbon: C++ exception escaped into Carbon through `C::Make`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.1 = private unnamed_addr constant [72 x i8] c"carbon: C++ exception escaped into Carbon through `C::Ok`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CConcrete.Main(i1 %b) #0 !dbg !64 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc23_29.1.temp = alloca [1 x i8], align 1, !dbg !69
// CHECK:STDOUT:   %.loc25_17.1.temp = alloca i1, align 1, !dbg !74
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc23_29.1.temp), !dbg !69
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.loc23_29.1.temp), !dbg !69
// CHECK:STDOUT:   br i1 %b, label %if.then, label %if.else, !dbg !73
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc25_17.1.temp), !dbg !74
// CHECK:STDOUT:   call void @_ZNK1C2OkEv.carbon_thunk._(ptr %.loc23_29.1.temp, ptr %.loc25_17.1.temp), !dbg !74
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3e318125d40a816e(ptr %.loc23_29.1.temp), !dbg !69
// CHECK:STDOUT:   %0 = load i1, ptr %.loc25_17.1.temp, align 1, !dbg !75
// CHECK:STDOUT:   ret i1 %0, !dbg !75
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3e318125d40a816e(ptr %.loc23_29.1.temp), !dbg !69
// CHECK:STDOUT:   ret i1 false, !dbg !76
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN1C4MakeEv.carbon_thunk.(ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !48
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !48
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !48
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !118
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !118
// CHECK:STDOUT:   %1 = load ptr, ptr %this.addr, align 8, !tbaa !48, !nonnull !50
// CHECK:STDOUT:   %call = invoke noundef zeroext i1 @_ZNK1C2OkEv(ptr noundef nonnull align 1 dereferenceable(1) %1)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   %storedv = zext i1 %call to i8
// CHECK:STDOUT:   store i8 %storedv, ptr %0, align 1, !tbaa !119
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
// CHECK:STDOUT: define void @_CF.Main(ptr %c, i1 %b) #0 !dbg !78 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Template.call = call i1 @_CTemplate.Main.fc8b3e0dc71c345e(ptr %c, i1 %b), !dbg !86
// CHECK:STDOUT:   %Concrete.call = call i1 @_CConcrete.Main(i1 %b), !dbg !90
// CHECK:STDOUT:   ret void, !dbg !91
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.3e318125d40a816e(ptr %t) #0 !dbg !93 {
// CHECK:STDOUT:   call void @_ZN1CD1Ev(ptr %t), !dbg !97
// CHECK:STDOUT:   ret void, !dbg !98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CTemplate.Main.fc8b3e0dc71c345e(ptr %a, i1 %b) #0 !dbg !100 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.126.temp = alloca [1 x i8], align 1, !dbg !107
// CHECK:STDOUT:   %.eed.temp = alloca i1, align 1, !dbg !112
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.126.temp), !dbg !107
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.126.temp), !dbg !107
// CHECK:STDOUT:   br i1 %b, label %if.then, label %if.else, !dbg !111
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %entry
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.eed.temp), !dbg !112
// CHECK:STDOUT:   call void @_ZNK1C2OkEv.carbon_thunk._(ptr %.126.temp, ptr %.eed.temp), !dbg !112
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3e318125d40a816e(ptr %.126.temp), !dbg !107
// CHECK:STDOUT:   %0 = load i1, ptr %.eed.temp, align 1, !dbg !113
// CHECK:STDOUT:   ret i1 %0, !dbg !113
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %entry
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3e318125d40a816e(ptr %.126.temp), !dbg !107
// CHECK:STDOUT:   ret i1 false, !dbg !114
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
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.3e318125d40a816e, { 0, 1, 3, 2 }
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!59}
// CHECK:STDOUT: !llvm.module.flags = !{!51, !52, !53, !54, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!57}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{null, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !28 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !44 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !45 = !{!"omnipotent char", !44, i64 0}
// CHECK:STDOUT: !46 = !{!"any pointer", !45, i64 0}
// CHECK:STDOUT: !47 = !{!"p1 _ZTS1C", !46, i64 0}
// CHECK:STDOUT: !48 = !{!47, !47, i64 0}
// CHECK:STDOUT: !50 = !{}
// CHECK:STDOUT: !51 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !52 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !53 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !54 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !55 = !{!"int", !45, i64 0}
// CHECK:STDOUT: !56 = !{!"__libc_errno", !55, i64 0}
// CHECK:STDOUT: !57 = !{!56, !55, i64 0}
// CHECK:STDOUT: !58 = !DIFile(filename: "let_extended.carbon", directory: "")
// CHECK:STDOUT: !59 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !58, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !60 = !{!9, !9}
// CHECK:STDOUT: !61 = !DISubroutineType(types: !60)
// CHECK:STDOUT: !62 = !{null, !9, !9}
// CHECK:STDOUT: !63 = !DISubroutineType(types: !62)
// CHECK:STDOUT: !64 = distinct !DISubprogram(name: "Concrete", linkageName: "_CConcrete.Main", scope: null, file: !58, line: 22, type: !61, spFlags: DISPFlagDefinition, unit: !59, retainedNodes: !77)
// CHECK:STDOUT: !65 = !DILocalVariable(arg: 1, scope: !64, type: !9)
// CHECK:STDOUT: !69 = !DILocation(line: 23, column: 18, scope: !64)
// CHECK:STDOUT: !73 = !DILocation(line: 24, column: 6, scope: !64)
// CHECK:STDOUT: !74 = !DILocation(line: 25, column: 12, scope: !64)
// CHECK:STDOUT: !75 = !DILocation(line: 25, column: 5, scope: !64)
// CHECK:STDOUT: !76 = !DILocation(line: 27, column: 3, scope: !64)
// CHECK:STDOUT: !77 = !{!65}
// CHECK:STDOUT: !78 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !58, line: 30, type: !63, spFlags: DISPFlagDefinition, unit: !59, retainedNodes: !92)
// CHECK:STDOUT: !79 = !DILocalVariable(arg: 1, scope: !78, type: !9)
// CHECK:STDOUT: !80 = !DILocalVariable(arg: 2, scope: !78, type: !9)
// CHECK:STDOUT: !86 = !DILocation(line: 31, column: 3, scope: !78)
// CHECK:STDOUT: !87 = !{!9, !9, !9}
// CHECK:STDOUT: !88 = !DISubroutineType(types: !87)
// CHECK:STDOUT: !90 = !DILocation(line: 32, column: 3, scope: !78)
// CHECK:STDOUT: !91 = !DILocation(line: 30, column: 1, scope: !78)
// CHECK:STDOUT: !92 = !{!79, !80}
// CHECK:STDOUT: !93 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.3e318125d40a816e", scope: null, file: !28, line: 32, type: !11, spFlags: DISPFlagDefinition, unit: !59, retainedNodes: !99)
// CHECK:STDOUT: !94 = !DILocalVariable(arg: 1, scope: !93, type: !9)
// CHECK:STDOUT: !97 = !DILocation(line: 34, column: 5, scope: !93)
// CHECK:STDOUT: !98 = !DILocation(line: 32, column: 1, scope: !93)
// CHECK:STDOUT: !99 = !{!94}
// CHECK:STDOUT: !100 = distinct !DISubprogram(name: "Template", linkageName: "_CTemplate.Main.fc8b3e0dc71c345e", scope: null, file: !58, line: 14, type: !88, spFlags: DISPFlagDefinition, unit: !59, retainedNodes: !115)
// CHECK:STDOUT: !101 = !DILocalVariable(arg: 1, scope: !100, type: !9)
// CHECK:STDOUT: !102 = !DILocalVariable(arg: 2, scope: !100, type: !9)
// CHECK:STDOUT: !107 = !DILocation(line: 15, column: 14, scope: !100)
// CHECK:STDOUT: !111 = !DILocation(line: 16, column: 6, scope: !100)
// CHECK:STDOUT: !112 = !DILocation(line: 17, column: 12, scope: !100)
// CHECK:STDOUT: !113 = !DILocation(line: 17, column: 5, scope: !100)
// CHECK:STDOUT: !114 = !DILocation(line: 19, column: 3, scope: !100)
// CHECK:STDOUT: !115 = !{!101, !102}
// CHECK:STDOUT: !116 = !{!"bool", !45, i64 0}
// CHECK:STDOUT: !117 = !{!"p1 bool", !46, i64 0}
// CHECK:STDOUT: !118 = !{!117, !117, i64 0}
// CHECK:STDOUT: !119 = !{!116, !116, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'and_operand.carbon'
// CHECK:STDOUT: source_filename = "and_operand.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.C.8 = type { i8 }
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [74 x i8] c"carbon: C++ exception escaped into Carbon through `C::Make`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.1 = private unnamed_addr constant [72 x i8] c"carbon: C++ exception escaped into Carbon through `C::Ok`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i1 @_CConcrete.Main(i1 %b) #0 !dbg !122 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_27.1.temp = alloca i1, align 1, !dbg !128
// CHECK:STDOUT:   %.loc19_27.2.temp = alloca ptr, align 8, !dbg !128
// CHECK:STDOUT:   %.loc19_27.3.temp = alloca [1 x i8], align 1, !dbg !128
// CHECK:STDOUT:   %.loc19_32.1.temp = alloca i1, align 1, !dbg !128
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc19_27.1.temp), !dbg !128
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc19_27.2.temp), !dbg !128
// CHECK:STDOUT:   store i8 0, ptr %.loc19_27.1.temp, align 1, !dbg !128
// CHECK:STDOUT:   br i1 %b, label %and.rhs, label %and.result, !dbg !127
// CHECK:STDOUT:
// CHECK:STDOUT: and.rhs:                                          ; preds = %entry
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc19_27.3.temp), !dbg !128
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.loc19_27.3.temp), !dbg !128
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc19_32.1.temp), !dbg !128
// CHECK:STDOUT:   call void @_ZNK1C2OkEv.carbon_thunk._(ptr %.loc19_27.3.temp, ptr %.loc19_32.1.temp), !dbg !128
// CHECK:STDOUT:   %.loc19_32.4 = load i8, ptr %.loc19_32.1.temp, align 1, !dbg !128
// CHECK:STDOUT:   %.loc19_32.41 = trunc i8 %.loc19_32.4 to i1, !dbg !128
// CHECK:STDOUT:   store ptr %.loc19_27.3.temp, ptr %.loc19_27.2.temp, align 8, !dbg !128
// CHECK:STDOUT:   store i8 1, ptr %.loc19_27.1.temp, align 1, !dbg !128
// CHECK:STDOUT:   br label %and.result, !dbg !127
// CHECK:STDOUT:
// CHECK:STDOUT: and.result:                                       ; preds = %and.rhs, %entry
// CHECK:STDOUT:   %0 = phi i1 [ false, %entry ], [ %.loc19_32.41, %and.rhs ]
// CHECK:STDOUT:   %.loc19_12.2 = load i8, ptr %.loc19_27.1.temp, align 1, !dbg !127
// CHECK:STDOUT:   %.loc19_12.22 = trunc i8 %.loc19_12.2 to i1, !dbg !127
// CHECK:STDOUT:   br i1 %.loc19_12.22, label %.loc19_12.1, label %.loc19_12.23, !dbg !127
// CHECK:STDOUT:
// CHECK:STDOUT: .loc19_12.1:                                      ; preds = %and.result
// CHECK:STDOUT:   %.loc19_27.7 = load ptr, ptr %.loc19_27.2.temp, align 8, !dbg !128
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3e318125d40a816e(ptr %.loc19_27.7), !dbg !128
// CHECK:STDOUT:   br label %.loc19_12.23, !dbg !127
// CHECK:STDOUT:
// CHECK:STDOUT: .loc19_12.23:                                     ; preds = %.loc19_12.1, %and.result
// CHECK:STDOUT:   ret i1 %0, !dbg !129
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN1C4MakeEv.carbon_thunk.(ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !48
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !48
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
// CHECK:STDOUT: define internal void @_ZNK1C2OkEv.carbon_thunk._(ptr noundef nonnull align 1 dereferenceable(1) %this, ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !48
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !118
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !118
// CHECK:STDOUT:   %1 = load ptr, ptr %this.addr, align 8, !tbaa !48, !nonnull !50
// CHECK:STDOUT:   %call = invoke noundef zeroext i1 @_ZNK1C2OkEv(ptr noundef nonnull align 1 dereferenceable(1) %1)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   %storedv = zext i1 %call to i8
// CHECK:STDOUT:   store i8 %storedv, ptr %0, align 1, !tbaa !119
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
// CHECK:STDOUT: define void @_CF.Main(ptr %c, i1 %b) #0 !dbg !131 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Template.call = call i1 @_CTemplate.Main.fc8b3e0dc71c345e(ptr %c, i1 %b), !dbg !139
// CHECK:STDOUT:   %Concrete.call = call i1 @_CConcrete.Main(i1 %b), !dbg !141
// CHECK:STDOUT:   ret void, !dbg !142
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.3e318125d40a816e(ptr %t) #0 !dbg !144 {
// CHECK:STDOUT:   call void @_ZN1CD1Ev(ptr %t), !dbg !148
// CHECK:STDOUT:   ret void, !dbg !149
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i1 @_CTemplate.Main.fc8b3e0dc71c345e(ptr %a, i1 %b) #0 !dbg !151 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc15_17.1.temp = alloca i1, align 1, !dbg !159
// CHECK:STDOUT:   %.loc15_23.1.temp = alloca i1, align 1, !dbg !159
// CHECK:STDOUT:   %.loc15_24.1.temp = alloca i1, align 1, !dbg !159
// CHECK:STDOUT:   %.da7.temp = alloca ptr, align 8, !dbg !159
// CHECK:STDOUT:   %.loc15_28.1.temp = alloca i1, align 1, !dbg !159
// CHECK:STDOUT:   %.loc15_12.1.temp = alloca i1, align 1, !dbg !158
// CHECK:STDOUT:   %.126.temp = alloca [1 x i8], align 1, !dbg !159
// CHECK:STDOUT:   %.eed.temp = alloca i1, align 1, !dbg !159
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc15_17.1.temp), !dbg !159
// CHECK:STDOUT:   store i8 0, ptr %.loc15_17.1.temp, align 1, !dbg !159
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc15_23.1.temp), !dbg !159
// CHECK:STDOUT:   store i8 0, ptr %.loc15_23.1.temp, align 1, !dbg !159
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc15_24.1.temp), !dbg !159
// CHECK:STDOUT:   store i8 0, ptr %.loc15_24.1.temp, align 1, !dbg !159
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.da7.temp), !dbg !159
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc15_28.1.temp), !dbg !159
// CHECK:STDOUT:   store i8 0, ptr %.loc15_28.1.temp, align 1, !dbg !159
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc15_12.1.temp), !dbg !158
// CHECK:STDOUT:   store i8 0, ptr %.loc15_12.1.temp, align 1, !dbg !158
// CHECK:STDOUT:   br i1 %b, label %and.rhs, label %and.result, !dbg !158
// CHECK:STDOUT:
// CHECK:STDOUT: and.rhs:                                          ; preds = %entry
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.126.temp), !dbg !159
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.126.temp), !dbg !159
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.eed.temp), !dbg !159
// CHECK:STDOUT:   call void @_ZNK1C2OkEv.carbon_thunk._(ptr %.126.temp, ptr %.eed.temp), !dbg !159
// CHECK:STDOUT:   %.6c0 = load i8, ptr %.eed.temp, align 1, !dbg !159
// CHECK:STDOUT:   %.6c01 = trunc i8 %.6c0 to i1, !dbg !159
// CHECK:STDOUT:   store i8 1, ptr %.loc15_17.1.temp, align 1, !dbg !159
// CHECK:STDOUT:   store i8 1, ptr %.loc15_23.1.temp, align 1, !dbg !159
// CHECK:STDOUT:   store ptr %.126.temp, ptr %.da7.temp, align 8, !dbg !159
// CHECK:STDOUT:   store i8 1, ptr %.loc15_24.1.temp, align 1, !dbg !159
// CHECK:STDOUT:   store i8 1, ptr %.loc15_28.1.temp, align 1, !dbg !159
// CHECK:STDOUT:   store i8 1, ptr %.loc15_12.1.temp, align 1, !dbg !158
// CHECK:STDOUT:   br label %and.result, !dbg !158
// CHECK:STDOUT:
// CHECK:STDOUT: and.result:                                       ; preds = %and.rhs, %entry
// CHECK:STDOUT:   %0 = phi i1 [ false, %entry ], [ %.6c01, %and.rhs ]
// CHECK:STDOUT:   %.loc15_12.6 = load i8, ptr %.loc15_12.1.temp, align 1, !dbg !158
// CHECK:STDOUT:   %.loc15_12.62 = trunc i8 %.loc15_12.6 to i1, !dbg !158
// CHECK:STDOUT:   br i1 %.loc15_12.62, label %.loc15_12.1, label %.loc15_12.2, !dbg !158
// CHECK:STDOUT:
// CHECK:STDOUT: .loc15_12.1:                                      ; preds = %and.result
// CHECK:STDOUT:   br label %.loc15_12.2, !dbg !158
// CHECK:STDOUT:
// CHECK:STDOUT: .loc15_12.2:                                      ; preds = %.loc15_12.1, %and.result
// CHECK:STDOUT:   %.loc15_12.8 = load i8, ptr %.loc15_28.1.temp, align 1, !dbg !158
// CHECK:STDOUT:   %.loc15_12.83 = trunc i8 %.loc15_12.8 to i1, !dbg !158
// CHECK:STDOUT:   br i1 %.loc15_12.83, label %.loc15_12.3, label %.loc15_12.4, !dbg !158
// CHECK:STDOUT:
// CHECK:STDOUT: .loc15_12.3:                                      ; preds = %.loc15_12.2
// CHECK:STDOUT:   br label %.loc15_12.4, !dbg !158
// CHECK:STDOUT:
// CHECK:STDOUT: .loc15_12.4:                                      ; preds = %.loc15_12.3, %.loc15_12.2
// CHECK:STDOUT:   %.loc15_12.10 = load i8, ptr %.loc15_24.1.temp, align 1, !dbg !158
// CHECK:STDOUT:   %.loc15_12.104 = trunc i8 %.loc15_12.10 to i1, !dbg !158
// CHECK:STDOUT:   br i1 %.loc15_12.104, label %.loc15_12.5, label %.loc15_12.65, !dbg !158
// CHECK:STDOUT:
// CHECK:STDOUT: .loc15_12.5:                                      ; preds = %.loc15_12.4
// CHECK:STDOUT:   %.989 = load ptr, ptr %.da7.temp, align 8, !dbg !159
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3e318125d40a816e(ptr %.989), !dbg !159
// CHECK:STDOUT:   br label %.loc15_12.65, !dbg !158
// CHECK:STDOUT:
// CHECK:STDOUT: .loc15_12.65:                                     ; preds = %.loc15_12.5, %.loc15_12.4
// CHECK:STDOUT:   %.loc15_12.12 = load i8, ptr %.loc15_23.1.temp, align 1, !dbg !158
// CHECK:STDOUT:   %.loc15_12.126 = trunc i8 %.loc15_12.12 to i1, !dbg !158
// CHECK:STDOUT:   br i1 %.loc15_12.126, label %.loc15_12.7, label %.loc15_12.87, !dbg !158
// CHECK:STDOUT:
// CHECK:STDOUT: .loc15_12.7:                                      ; preds = %.loc15_12.65
// CHECK:STDOUT:   br label %.loc15_12.87, !dbg !158
// CHECK:STDOUT:
// CHECK:STDOUT: .loc15_12.87:                                     ; preds = %.loc15_12.7, %.loc15_12.65
// CHECK:STDOUT:   %.loc15_12.14 = load i8, ptr %.loc15_17.1.temp, align 1, !dbg !158
// CHECK:STDOUT:   %.loc15_12.148 = trunc i8 %.loc15_12.14 to i1, !dbg !158
// CHECK:STDOUT:   br i1 %.loc15_12.148, label %.loc15_12.9, label %.loc15_12.109, !dbg !158
// CHECK:STDOUT:
// CHECK:STDOUT: .loc15_12.9:                                      ; preds = %.loc15_12.87
// CHECK:STDOUT:   br label %.loc15_12.109, !dbg !158
// CHECK:STDOUT:
// CHECK:STDOUT: .loc15_12.109:                                    ; preds = %.loc15_12.9, %.loc15_12.87
// CHECK:STDOUT:   ret i1 %0, !dbg !160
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
// CHECK:STDOUT: declare noundef zeroext i1 @_ZNK1C2OkEv(ptr noundef nonnull align 1 dereferenceable(1)) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 2, 3, 4, 5, 6, 7, 11, 10, 9, 8 }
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!121}
// CHECK:STDOUT: !llvm.module.flags = !{!51, !52, !53, !54, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!57}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{null, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !28 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !44 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !45 = !{!"omnipotent char", !44, i64 0}
// CHECK:STDOUT: !46 = !{!"any pointer", !45, i64 0}
// CHECK:STDOUT: !47 = !{!"p1 _ZTS1C", !46, i64 0}
// CHECK:STDOUT: !48 = !{!47, !47, i64 0}
// CHECK:STDOUT: !50 = !{}
// CHECK:STDOUT: !51 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !52 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !53 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !54 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !55 = !{!"int", !45, i64 0}
// CHECK:STDOUT: !56 = !{!"__libc_errno", !55, i64 0}
// CHECK:STDOUT: !57 = !{!56, !55, i64 0}
// CHECK:STDOUT: !60 = !{!9, !9}
// CHECK:STDOUT: !61 = !DISubroutineType(types: !60)
// CHECK:STDOUT: !62 = !{null, !9, !9}
// CHECK:STDOUT: !63 = !DISubroutineType(types: !62)
// CHECK:STDOUT: !87 = !{!9, !9, !9}
// CHECK:STDOUT: !88 = !DISubroutineType(types: !87)
// CHECK:STDOUT: !116 = !{!"bool", !45, i64 0}
// CHECK:STDOUT: !117 = !{!"p1 bool", !46, i64 0}
// CHECK:STDOUT: !118 = !{!117, !117, i64 0}
// CHECK:STDOUT: !119 = !{!116, !116, i64 0}
// CHECK:STDOUT: !120 = !DIFile(filename: "and_operand.carbon", directory: "")
// CHECK:STDOUT: !121 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !120, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !122 = distinct !DISubprogram(name: "Concrete", linkageName: "_CConcrete.Main", scope: null, file: !120, line: 18, type: !61, spFlags: DISPFlagDefinition, unit: !121, retainedNodes: !130)
// CHECK:STDOUT: !123 = !DILocalVariable(arg: 1, scope: !122, type: !9)
// CHECK:STDOUT: !127 = !DILocation(line: 19, column: 10, scope: !122)
// CHECK:STDOUT: !128 = !DILocation(line: 19, column: 16, scope: !122)
// CHECK:STDOUT: !129 = !DILocation(line: 19, column: 3, scope: !122)
// CHECK:STDOUT: !130 = !{!123}
// CHECK:STDOUT: !131 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !120, line: 22, type: !63, spFlags: DISPFlagDefinition, unit: !121, retainedNodes: !143)
// CHECK:STDOUT: !132 = !DILocalVariable(arg: 1, scope: !131, type: !9)
// CHECK:STDOUT: !133 = !DILocalVariable(arg: 2, scope: !131, type: !9)
// CHECK:STDOUT: !139 = !DILocation(line: 23, column: 3, scope: !131)
// CHECK:STDOUT: !141 = !DILocation(line: 24, column: 3, scope: !131)
// CHECK:STDOUT: !142 = !DILocation(line: 22, column: 1, scope: !131)
// CHECK:STDOUT: !143 = !{!132, !133}
// CHECK:STDOUT: !144 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.3e318125d40a816e", scope: null, file: !28, line: 32, type: !11, spFlags: DISPFlagDefinition, unit: !121, retainedNodes: !150)
// CHECK:STDOUT: !145 = !DILocalVariable(arg: 1, scope: !144, type: !9)
// CHECK:STDOUT: !148 = !DILocation(line: 34, column: 5, scope: !144)
// CHECK:STDOUT: !149 = !DILocation(line: 32, column: 1, scope: !144)
// CHECK:STDOUT: !150 = !{!145}
// CHECK:STDOUT: !151 = distinct !DISubprogram(name: "Template", linkageName: "_CTemplate.Main.fc8b3e0dc71c345e", scope: null, file: !120, line: 14, type: !88, spFlags: DISPFlagDefinition, unit: !121, retainedNodes: !161)
// CHECK:STDOUT: !152 = !DILocalVariable(arg: 1, scope: !151, type: !9)
// CHECK:STDOUT: !153 = !DILocalVariable(arg: 2, scope: !151, type: !9)
// CHECK:STDOUT: !158 = !DILocation(line: 15, column: 10, scope: !151)
// CHECK:STDOUT: !159 = !DILocation(line: 15, column: 16, scope: !151)
// CHECK:STDOUT: !160 = !DILocation(line: 15, column: 3, scope: !151)
// CHECK:STDOUT: !161 = !{!152, !153}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'if_expr_operand.carbon'
// CHECK:STDOUT: source_filename = "if_expr_operand.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.C.12 = type { i8 }
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [74 x i8] c"carbon: C++ exception escaped into Carbon through `C::Make`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.1 = private unnamed_addr constant [73 x i8] c"carbon: C++ exception escaped into Carbon through `C::Get`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CConcrete.Main(i1 %b) #0 !dbg !164 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_31.1.temp = alloca i1, align 1, !dbg !170
// CHECK:STDOUT:   %.loc19_31.2.temp = alloca ptr, align 8, !dbg !170
// CHECK:STDOUT:   %.loc19_31.3.temp = alloca [1 x i8], align 1, !dbg !170
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc19_31.1.temp), !dbg !170
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc19_31.2.temp), !dbg !170
// CHECK:STDOUT:   store i8 0, ptr %.loc19_31.1.temp, align 1, !dbg !170
// CHECK:STDOUT:   br i1 %b, label %if.expr.then, label %if.expr.else, !dbg !171
// CHECK:STDOUT:
// CHECK:STDOUT: if.expr.then:                                     ; preds = %entry
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc19_31.3.temp), !dbg !170
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.loc19_31.3.temp), !dbg !170
// CHECK:STDOUT:   %Get__carbon_thunk.call = call i32 @_ZNK1C3GetEv.carbon_thunk._(ptr %.loc19_31.3.temp), !dbg !170
// CHECK:STDOUT:   store ptr %.loc19_31.3.temp, ptr %.loc19_31.2.temp, align 8, !dbg !170
// CHECK:STDOUT:   store i8 1, ptr %.loc19_31.1.temp, align 1, !dbg !170
// CHECK:STDOUT:   br label %if.expr.result, !dbg !171
// CHECK:STDOUT:
// CHECK:STDOUT: if.expr.else:                                     ; preds = %entry
// CHECK:STDOUT:   br label %if.expr.result, !dbg !171
// CHECK:STDOUT:
// CHECK:STDOUT: if.expr.result:                                   ; preds = %if.expr.else, %if.expr.then
// CHECK:STDOUT:   %0 = phi i32 [ %Get__carbon_thunk.call, %if.expr.then ], [ 0, %if.expr.else ]
// CHECK:STDOUT:   %.loc19_15 = load i8, ptr %.loc19_31.1.temp, align 1, !dbg !172
// CHECK:STDOUT:   %.loc19_151 = trunc i8 %.loc19_15 to i1, !dbg !172
// CHECK:STDOUT:   br i1 %.loc19_151, label %.loc19_15.1, label %.loc19_15.2, !dbg !172
// CHECK:STDOUT:
// CHECK:STDOUT: .loc19_15.1:                                      ; preds = %if.expr.result
// CHECK:STDOUT:   %.loc19_31.7 = load ptr, ptr %.loc19_31.2.temp, align 8, !dbg !170
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3e318125d40a816e(ptr %.loc19_31.7), !dbg !170
// CHECK:STDOUT:   br label %.loc19_15.2, !dbg !172
// CHECK:STDOUT:
// CHECK:STDOUT: .loc19_15.2:                                      ; preds = %.loc19_15.1, %if.expr.result
// CHECK:STDOUT:   ret i32 %0, !dbg !173
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN1C4MakeEv.carbon_thunk.(ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !48
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !48
// CHECK:STDOUT:   invoke void @_ZN1C4MakeEv(ptr dead_on_unwind writable sret(%struct.C.12) align 1 %0)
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !48
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !48, !nonnull !50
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
// CHECK:STDOUT: define void @_CF.Main(ptr %c, i1 %b) #0 !dbg !175 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Template.call = call i32 @_CTemplate.Main.fc8b3e0dc71c345e(ptr %c, i1 %b), !dbg !183
// CHECK:STDOUT:   %Concrete.call = call i32 @_CConcrete.Main(i1 %b), !dbg !187
// CHECK:STDOUT:   ret void, !dbg !188
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.3e318125d40a816e(ptr %t) #0 !dbg !190 {
// CHECK:STDOUT:   call void @_ZN1CD1Ev(ptr %t), !dbg !194
// CHECK:STDOUT:   ret void, !dbg !195
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CTemplate.Main.fc8b3e0dc71c345e(ptr %a, i1 %b) #0 !dbg !197 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc15_21.1.temp = alloca i1, align 1, !dbg !205
// CHECK:STDOUT:   %.loc15_27.1.temp = alloca i1, align 1, !dbg !205
// CHECK:STDOUT:   %.loc15_28.1.temp = alloca i1, align 1, !dbg !205
// CHECK:STDOUT:   %.da7.temp = alloca ptr, align 8, !dbg !205
// CHECK:STDOUT:   %.loc15_33.1.temp = alloca i1, align 1, !dbg !205
// CHECK:STDOUT:   %.loc15_33.3.temp = alloca i1, align 1, !dbg !205
// CHECK:STDOUT:   %.loc15_35.1.temp = alloca i1, align 1, !dbg !206
// CHECK:STDOUT:   %.126.temp = alloca [1 x i8], align 1, !dbg !205
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc15_21.1.temp), !dbg !205
// CHECK:STDOUT:   store i8 0, ptr %.loc15_21.1.temp, align 1, !dbg !205
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc15_27.1.temp), !dbg !205
// CHECK:STDOUT:   store i8 0, ptr %.loc15_27.1.temp, align 1, !dbg !205
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc15_28.1.temp), !dbg !205
// CHECK:STDOUT:   store i8 0, ptr %.loc15_28.1.temp, align 1, !dbg !205
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.da7.temp), !dbg !205
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc15_33.1.temp), !dbg !205
// CHECK:STDOUT:   store i8 0, ptr %.loc15_33.1.temp, align 1, !dbg !205
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc15_33.3.temp), !dbg !205
// CHECK:STDOUT:   store i8 0, ptr %.loc15_33.3.temp, align 1, !dbg !205
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc15_35.1.temp), !dbg !206
// CHECK:STDOUT:   store i8 0, ptr %.loc15_35.1.temp, align 1, !dbg !206
// CHECK:STDOUT:   br i1 %b, label %if.expr.then, label %if.expr.else, !dbg !206
// CHECK:STDOUT:
// CHECK:STDOUT: if.expr.then:                                     ; preds = %entry
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.126.temp), !dbg !205
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.126.temp), !dbg !205
// CHECK:STDOUT:   %Get__carbon_thunk.call = call i32 @_ZNK1C3GetEv.carbon_thunk._(ptr %.126.temp), !dbg !205
// CHECK:STDOUT:   store i8 1, ptr %.loc15_21.1.temp, align 1, !dbg !205
// CHECK:STDOUT:   store i8 1, ptr %.loc15_27.1.temp, align 1, !dbg !205
// CHECK:STDOUT:   store ptr %.126.temp, ptr %.da7.temp, align 8, !dbg !205
// CHECK:STDOUT:   store i8 1, ptr %.loc15_28.1.temp, align 1, !dbg !205
// CHECK:STDOUT:   store i8 1, ptr %.loc15_33.1.temp, align 1, !dbg !205
// CHECK:STDOUT:   store i8 1, ptr %.loc15_33.3.temp, align 1, !dbg !205
// CHECK:STDOUT:   br label %if.expr.result, !dbg !206
// CHECK:STDOUT:
// CHECK:STDOUT: if.expr.else:                                     ; preds = %entry
// CHECK:STDOUT:   store i8 1, ptr %.loc15_35.1.temp, align 1, !dbg !206
// CHECK:STDOUT:   br label %if.expr.result, !dbg !206
// CHECK:STDOUT:
// CHECK:STDOUT: if.expr.result:                                   ; preds = %if.expr.else, %if.expr.then
// CHECK:STDOUT:   %0 = phi i32 [ %Get__carbon_thunk.call, %if.expr.then ], [ 0, %if.expr.else ]
// CHECK:STDOUT:   %.loc15_35.5 = load i8, ptr %.loc15_35.1.temp, align 1, !dbg !206
// CHECK:STDOUT:   %.loc15_35.51 = trunc i8 %.loc15_35.5 to i1, !dbg !206
// CHECK:STDOUT:   br i1 %.loc15_35.51, label %.loc15_35.1, label %.loc15_35.2, !dbg !206
// CHECK:STDOUT:
// CHECK:STDOUT: .loc15_35.1:                                      ; preds = %if.expr.result
// CHECK:STDOUT:   br label %.loc15_35.2, !dbg !206
// CHECK:STDOUT:
// CHECK:STDOUT: .loc15_35.2:                                      ; preds = %.loc15_35.1, %if.expr.result
// CHECK:STDOUT:   %.loc15_15.1 = load i8, ptr %.loc15_33.3.temp, align 1, !dbg !208
// CHECK:STDOUT:   %.loc15_15.12 = trunc i8 %.loc15_15.1 to i1, !dbg !208
// CHECK:STDOUT:   br i1 %.loc15_15.12, label %.loc15_15.13, label %.loc15_15.2, !dbg !208
// CHECK:STDOUT:
// CHECK:STDOUT: .loc15_15.13:                                     ; preds = %.loc15_35.2
// CHECK:STDOUT:   br label %.loc15_15.2, !dbg !208
// CHECK:STDOUT:
// CHECK:STDOUT: .loc15_15.2:                                      ; preds = %.loc15_15.13, %.loc15_35.2
// CHECK:STDOUT:   %.loc15_15.3 = load i8, ptr %.loc15_33.1.temp, align 1, !dbg !208
// CHECK:STDOUT:   %.loc15_15.34 = trunc i8 %.loc15_15.3 to i1, !dbg !208
// CHECK:STDOUT:   br i1 %.loc15_15.34, label %.loc15_15.35, label %.loc15_15.4, !dbg !208
// CHECK:STDOUT:
// CHECK:STDOUT: .loc15_15.35:                                     ; preds = %.loc15_15.2
// CHECK:STDOUT:   br label %.loc15_15.4, !dbg !208
// CHECK:STDOUT:
// CHECK:STDOUT: .loc15_15.4:                                      ; preds = %.loc15_15.35, %.loc15_15.2
// CHECK:STDOUT:   %.loc15_15.5 = load i8, ptr %.loc15_28.1.temp, align 1, !dbg !208
// CHECK:STDOUT:   %.loc15_15.56 = trunc i8 %.loc15_15.5 to i1, !dbg !208
// CHECK:STDOUT:   br i1 %.loc15_15.56, label %.loc15_15.57, label %.loc15_15.6, !dbg !208
// CHECK:STDOUT:
// CHECK:STDOUT: .loc15_15.57:                                     ; preds = %.loc15_15.4
// CHECK:STDOUT:   %.989 = load ptr, ptr %.da7.temp, align 8, !dbg !205
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3e318125d40a816e(ptr %.989), !dbg !205
// CHECK:STDOUT:   br label %.loc15_15.6, !dbg !208
// CHECK:STDOUT:
// CHECK:STDOUT: .loc15_15.6:                                      ; preds = %.loc15_15.57, %.loc15_15.4
// CHECK:STDOUT:   %.loc15_15.7 = load i8, ptr %.loc15_27.1.temp, align 1, !dbg !208
// CHECK:STDOUT:   %.loc15_15.78 = trunc i8 %.loc15_15.7 to i1, !dbg !208
// CHECK:STDOUT:   br i1 %.loc15_15.78, label %.loc15_15.79, label %.loc15_15.8, !dbg !208
// CHECK:STDOUT:
// CHECK:STDOUT: .loc15_15.79:                                     ; preds = %.loc15_15.6
// CHECK:STDOUT:   br label %.loc15_15.8, !dbg !208
// CHECK:STDOUT:
// CHECK:STDOUT: .loc15_15.8:                                      ; preds = %.loc15_15.79, %.loc15_15.6
// CHECK:STDOUT:   %.loc15_15.9 = load i8, ptr %.loc15_21.1.temp, align 1, !dbg !208
// CHECK:STDOUT:   %.loc15_15.910 = trunc i8 %.loc15_15.9 to i1, !dbg !208
// CHECK:STDOUT:   br i1 %.loc15_15.910, label %.loc15_15.911, label %.loc15_15.10, !dbg !208
// CHECK:STDOUT:
// CHECK:STDOUT: .loc15_15.911:                                    ; preds = %.loc15_15.8
// CHECK:STDOUT:   br label %.loc15_15.10, !dbg !208
// CHECK:STDOUT:
// CHECK:STDOUT: .loc15_15.10:                                     ; preds = %.loc15_15.911, %.loc15_15.8
// CHECK:STDOUT:   ret i32 %0, !dbg !207
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZN1C4MakeEv(ptr dead_on_unwind writable sret(%struct.C.12) align 1) #4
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
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 2, 3, 4, 5, 6, 7, 10, 9, 8 }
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!163}
// CHECK:STDOUT: !llvm.module.flags = !{!51, !52, !53, !54, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!57}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{null, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!6, !9}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !28 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !44 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !45 = !{!"omnipotent char", !44, i64 0}
// CHECK:STDOUT: !46 = !{!"any pointer", !45, i64 0}
// CHECK:STDOUT: !47 = !{!"p1 _ZTS1C", !46, i64 0}
// CHECK:STDOUT: !48 = !{!47, !47, i64 0}
// CHECK:STDOUT: !50 = !{}
// CHECK:STDOUT: !51 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !52 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !53 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !54 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !55 = !{!"int", !45, i64 0}
// CHECK:STDOUT: !56 = !{!"__libc_errno", !55, i64 0}
// CHECK:STDOUT: !57 = !{!56, !55, i64 0}
// CHECK:STDOUT: !62 = !{null, !9, !9}
// CHECK:STDOUT: !63 = !DISubroutineType(types: !62)
// CHECK:STDOUT: !162 = !DIFile(filename: "if_expr_operand.carbon", directory: "")
// CHECK:STDOUT: !163 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !162, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !164 = distinct !DISubprogram(name: "Concrete", linkageName: "_CConcrete.Main", scope: null, file: !162, line: 18, type: !13, spFlags: DISPFlagDefinition, unit: !163, retainedNodes: !174)
// CHECK:STDOUT: !165 = !DILocalVariable(arg: 1, scope: !164, type: !9)
// CHECK:STDOUT: !170 = !DILocation(line: 19, column: 20, scope: !164)
// CHECK:STDOUT: !171 = !DILocation(line: 19, column: 10, scope: !164)
// CHECK:STDOUT: !172 = !DILocation(line: 19, column: 15, scope: !164)
// CHECK:STDOUT: !173 = !DILocation(line: 19, column: 3, scope: !164)
// CHECK:STDOUT: !174 = !{!165}
// CHECK:STDOUT: !175 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !162, line: 22, type: !63, spFlags: DISPFlagDefinition, unit: !163, retainedNodes: !189)
// CHECK:STDOUT: !176 = !DILocalVariable(arg: 1, scope: !175, type: !9)
// CHECK:STDOUT: !177 = !DILocalVariable(arg: 2, scope: !175, type: !9)
// CHECK:STDOUT: !183 = !DILocation(line: 23, column: 3, scope: !175)
// CHECK:STDOUT: !184 = !{!6, !9, !9}
// CHECK:STDOUT: !185 = !DISubroutineType(types: !184)
// CHECK:STDOUT: !187 = !DILocation(line: 24, column: 3, scope: !175)
// CHECK:STDOUT: !188 = !DILocation(line: 22, column: 1, scope: !175)
// CHECK:STDOUT: !189 = !{!176, !177}
// CHECK:STDOUT: !190 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.3e318125d40a816e", scope: null, file: !28, line: 32, type: !11, spFlags: DISPFlagDefinition, unit: !163, retainedNodes: !196)
// CHECK:STDOUT: !191 = !DILocalVariable(arg: 1, scope: !190, type: !9)
// CHECK:STDOUT: !194 = !DILocation(line: 34, column: 5, scope: !190)
// CHECK:STDOUT: !195 = !DILocation(line: 32, column: 1, scope: !190)
// CHECK:STDOUT: !196 = !{!191}
// CHECK:STDOUT: !197 = distinct !DISubprogram(name: "Template", linkageName: "_CTemplate.Main.fc8b3e0dc71c345e", scope: null, file: !162, line: 14, type: !185, spFlags: DISPFlagDefinition, unit: !163, retainedNodes: !209)
// CHECK:STDOUT: !198 = !DILocalVariable(arg: 1, scope: !197, type: !9)
// CHECK:STDOUT: !199 = !DILocalVariable(arg: 2, scope: !197, type: !9)
// CHECK:STDOUT: !205 = !DILocation(line: 15, column: 20, scope: !197)
// CHECK:STDOUT: !206 = !DILocation(line: 15, column: 10, scope: !197)
// CHECK:STDOUT: !207 = !DILocation(line: 15, column: 3, scope: !197)
// CHECK:STDOUT: !208 = !DILocation(line: 15, column: 15, scope: !197)
// CHECK:STDOUT: !209 = !{!198, !199}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'loop_with_break.carbon'
// CHECK:STDOUT: source_filename = "loop_with_break.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.C.16 = type { i8 }
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [74 x i8] c"carbon: C++ exception escaped into Carbon through `C::Make`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.1 = private unnamed_addr constant [72 x i8] c"carbon: C++ exception escaped into Carbon through `C::Ok`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CConcrete.Main() #0 !dbg !214 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc23_21.1.temp = alloca [1 x i8], align 1, !dbg !216
// CHECK:STDOUT:   %.loc23_26.1.temp = alloca i1, align 1, !dbg !216
// CHECK:STDOUT:   %.loc24_20.1.temp = alloca [1 x i8], align 1, !dbg !217
// CHECK:STDOUT:   %.loc24_25.1.temp = alloca i1, align 1, !dbg !217
// CHECK:STDOUT:   br label %while.cond
// CHECK:STDOUT:
// CHECK:STDOUT: while.cond:                                       ; preds = %entry, %if.else
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc23_21.1.temp), !dbg !216
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.loc23_21.1.temp), !dbg !216
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc23_26.1.temp), !dbg !216
// CHECK:STDOUT:   call void @_ZNK1C2OkEv.carbon_thunk._(ptr %.loc23_21.1.temp, ptr %.loc23_26.1.temp), !dbg !216
// CHECK:STDOUT:   %.loc23_26.4 = load i8, ptr %.loc23_26.1.temp, align 1, !dbg !216
// CHECK:STDOUT:   %.loc23_26.41 = trunc i8 %.loc23_26.4 to i1, !dbg !216
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3e318125d40a816e(ptr %.loc23_21.1.temp), !dbg !216
// CHECK:STDOUT:   br i1 %.loc23_26.41, label %while.body, label %while.done, !dbg !215
// CHECK:STDOUT:
// CHECK:STDOUT: while.body:                                       ; preds = %while.cond
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc24_20.1.temp), !dbg !217
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.loc24_20.1.temp), !dbg !217
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc24_25.1.temp), !dbg !217
// CHECK:STDOUT:   call void @_ZNK1C2OkEv.carbon_thunk._(ptr %.loc24_20.1.temp, ptr %.loc24_25.1.temp), !dbg !217
// CHECK:STDOUT:   %.loc24_25.4 = load i8, ptr %.loc24_25.1.temp, align 1, !dbg !217
// CHECK:STDOUT:   %.loc24_25.42 = trunc i8 %.loc24_25.4 to i1, !dbg !217
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3e318125d40a816e(ptr %.loc24_20.1.temp), !dbg !217
// CHECK:STDOUT:   br i1 %.loc24_25.42, label %if.then, label %if.else, !dbg !218
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %while.body
// CHECK:STDOUT:   br label %while.done, !dbg !219
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %while.body
// CHECK:STDOUT:   br label %while.cond, !dbg !220
// CHECK:STDOUT:
// CHECK:STDOUT: while.done:                                       ; preds = %if.then, %while.cond
// CHECK:STDOUT:   ret void, !dbg !221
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
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !48
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !48
// CHECK:STDOUT:   invoke void @_ZN1C4MakeEv(ptr dead_on_unwind writable sret(%struct.C.16) align 1 %0)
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !48
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !118
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !118
// CHECK:STDOUT:   %1 = load ptr, ptr %this.addr, align 8, !tbaa !48, !nonnull !50
// CHECK:STDOUT:   %call = invoke noundef zeroext i1 @_ZNK1C2OkEv(ptr noundef nonnull align 1 dereferenceable(1) %1)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   %storedv = zext i1 %call to i8
// CHECK:STDOUT:   store i8 %storedv, ptr %0, align 1, !tbaa !119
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
// CHECK:STDOUT: define void @_CF.Main(ptr %c) #0 !dbg !222 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CTemplate.Main.fc8b3e0dc71c345e(ptr %c), !dbg !227
// CHECK:STDOUT:   call void @_CConcrete.Main(), !dbg !228
// CHECK:STDOUT:   ret void, !dbg !229
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.3e318125d40a816e(ptr %t) #0 !dbg !231 {
// CHECK:STDOUT:   call void @_ZN1CD1Ev(ptr %t), !dbg !235
// CHECK:STDOUT:   ret void, !dbg !236
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CTemplate.Main.fc8b3e0dc71c345e(ptr %a) #0 !dbg !238 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1260e6.2.temp = alloca [1 x i8], align 1, !dbg !242
// CHECK:STDOUT:   %.eed0ba.2.temp = alloca i1, align 1, !dbg !242
// CHECK:STDOUT:   %.1260e6.1.temp = alloca [1 x i8], align 1, !dbg !243
// CHECK:STDOUT:   %.eed0ba.1.temp = alloca i1, align 1, !dbg !243
// CHECK:STDOUT:   br label %while.cond
// CHECK:STDOUT:
// CHECK:STDOUT: while.cond:                                       ; preds = %entry, %if.else
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.1260e6.2.temp), !dbg !242
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.1260e6.2.temp), !dbg !242
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.eed0ba.2.temp), !dbg !242
// CHECK:STDOUT:   call void @_ZNK1C2OkEv.carbon_thunk._(ptr %.1260e6.2.temp, ptr %.eed0ba.2.temp), !dbg !242
// CHECK:STDOUT:   %.6c0844.2 = load i8, ptr %.eed0ba.2.temp, align 1, !dbg !242
// CHECK:STDOUT:   %.6c0844.21 = trunc i8 %.6c0844.2 to i1, !dbg !242
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3e318125d40a816e(ptr %.1260e6.2.temp), !dbg !242
// CHECK:STDOUT:   br i1 %.6c0844.21, label %while.body, label %while.done, !dbg !241
// CHECK:STDOUT:
// CHECK:STDOUT: while.body:                                       ; preds = %while.cond
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.1260e6.1.temp), !dbg !243
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.1260e6.1.temp), !dbg !243
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.eed0ba.1.temp), !dbg !243
// CHECK:STDOUT:   call void @_ZNK1C2OkEv.carbon_thunk._(ptr %.1260e6.1.temp, ptr %.eed0ba.1.temp), !dbg !243
// CHECK:STDOUT:   %.6c0844.1 = load i8, ptr %.eed0ba.1.temp, align 1, !dbg !243
// CHECK:STDOUT:   %.6c0844.12 = trunc i8 %.6c0844.1 to i1, !dbg !243
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3e318125d40a816e(ptr %.1260e6.1.temp), !dbg !243
// CHECK:STDOUT:   br i1 %.6c0844.12, label %if.then, label %if.else, !dbg !244
// CHECK:STDOUT:
// CHECK:STDOUT: if.then:                                          ; preds = %while.body
// CHECK:STDOUT:   br label %while.done, !dbg !245
// CHECK:STDOUT:
// CHECK:STDOUT: if.else:                                          ; preds = %while.body
// CHECK:STDOUT:   br label %while.cond, !dbg !246
// CHECK:STDOUT:
// CHECK:STDOUT: while.done:                                       ; preds = %if.then, %while.cond
// CHECK:STDOUT:   ret void, !dbg !247
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT:   uselistorder label %while.cond, { 1, 0 }
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZN1C4MakeEv(ptr dead_on_unwind writable sret(%struct.C.16) align 1) #4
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
// CHECK:STDOUT: uselistorder ptr @_ZN1C4MakeEv.carbon_thunk., { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @_ZNK1C2OkEv.carbon_thunk._, { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 2, 3, 7, 6, 5, 4 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.3e318125d40a816e, { 0, 1, 3, 2 }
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!211}
// CHECK:STDOUT: !llvm.module.flags = !{!51, !52, !53, !54, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!57}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{null, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !28 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !44 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !45 = !{!"omnipotent char", !44, i64 0}
// CHECK:STDOUT: !46 = !{!"any pointer", !45, i64 0}
// CHECK:STDOUT: !47 = !{!"p1 _ZTS1C", !46, i64 0}
// CHECK:STDOUT: !48 = !{!47, !47, i64 0}
// CHECK:STDOUT: !50 = !{}
// CHECK:STDOUT: !51 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !52 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !53 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !54 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !55 = !{!"int", !45, i64 0}
// CHECK:STDOUT: !56 = !{!"__libc_errno", !55, i64 0}
// CHECK:STDOUT: !57 = !{!56, !55, i64 0}
// CHECK:STDOUT: !116 = !{!"bool", !45, i64 0}
// CHECK:STDOUT: !117 = !{!"p1 bool", !46, i64 0}
// CHECK:STDOUT: !118 = !{!117, !117, i64 0}
// CHECK:STDOUT: !119 = !{!116, !116, i64 0}
// CHECK:STDOUT: !210 = !DIFile(filename: "loop_with_break.carbon", directory: "")
// CHECK:STDOUT: !211 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !210, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !212 = !{null}
// CHECK:STDOUT: !213 = !DISubroutineType(types: !212)
// CHECK:STDOUT: !214 = distinct !DISubprogram(name: "Concrete", linkageName: "_CConcrete.Main", scope: null, file: !210, line: 22, type: !213, spFlags: DISPFlagDefinition, unit: !211)
// CHECK:STDOUT: !215 = !DILocation(line: 23, column: 9, scope: !214)
// CHECK:STDOUT: !216 = !DILocation(line: 23, column: 10, scope: !214)
// CHECK:STDOUT: !217 = !DILocation(line: 24, column: 9, scope: !214)
// CHECK:STDOUT: !218 = !DILocation(line: 24, column: 8, scope: !214)
// CHECK:STDOUT: !219 = !DILocation(line: 25, column: 7, scope: !214)
// CHECK:STDOUT: !220 = !DILocation(line: 23, column: 3, scope: !214)
// CHECK:STDOUT: !221 = !DILocation(line: 22, column: 1, scope: !214)
// CHECK:STDOUT: !222 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !210, line: 30, type: !11, spFlags: DISPFlagDefinition, unit: !211, retainedNodes: !230)
// CHECK:STDOUT: !223 = !DILocalVariable(arg: 1, scope: !222, type: !9)
// CHECK:STDOUT: !227 = !DILocation(line: 31, column: 3, scope: !222)
// CHECK:STDOUT: !228 = !DILocation(line: 32, column: 3, scope: !222)
// CHECK:STDOUT: !229 = !DILocation(line: 30, column: 1, scope: !222)
// CHECK:STDOUT: !230 = !{!223}
// CHECK:STDOUT: !231 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.3e318125d40a816e", scope: null, file: !28, line: 32, type: !11, spFlags: DISPFlagDefinition, unit: !211, retainedNodes: !237)
// CHECK:STDOUT: !232 = !DILocalVariable(arg: 1, scope: !231, type: !9)
// CHECK:STDOUT: !235 = !DILocation(line: 34, column: 5, scope: !231)
// CHECK:STDOUT: !236 = !DILocation(line: 32, column: 1, scope: !231)
// CHECK:STDOUT: !237 = !{!232}
// CHECK:STDOUT: !238 = distinct !DISubprogram(name: "Template", linkageName: "_CTemplate.Main.fc8b3e0dc71c345e", scope: null, file: !210, line: 14, type: !11, spFlags: DISPFlagDefinition, unit: !211, retainedNodes: !248)
// CHECK:STDOUT: !239 = !DILocalVariable(arg: 1, scope: !238, type: !9)
// CHECK:STDOUT: !241 = !DILocation(line: 15, column: 9, scope: !238)
// CHECK:STDOUT: !242 = !DILocation(line: 15, column: 10, scope: !238)
// CHECK:STDOUT: !243 = !DILocation(line: 16, column: 9, scope: !238)
// CHECK:STDOUT: !244 = !DILocation(line: 16, column: 8, scope: !238)
// CHECK:STDOUT: !245 = !DILocation(line: 17, column: 7, scope: !238)
// CHECK:STDOUT: !246 = !DILocation(line: 15, column: 3, scope: !238)
// CHECK:STDOUT: !247 = !DILocation(line: 14, column: 1, scope: !238)
// CHECK:STDOUT: !248 = !{!239}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'deduced_return.carbon'
// CHECK:STDOUT: source_filename = "deduced_return.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %struct.C.20 = type { i8 }
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [74 x i8] c"carbon: C++ exception escaped into Carbon through `C::Make`; terminating\0A\00", align 1
// CHECK:STDOUT: @.str.1 = private unnamed_addr constant [73 x i8] c"carbon: C++ exception escaped into Carbon through `C::Get`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CConcrete.Main() #0 !dbg !251 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc19_21.1.temp = alloca [1 x i8], align 1, !dbg !252
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc19_21.1.temp), !dbg !252
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.loc19_21.1.temp), !dbg !252
// CHECK:STDOUT:   %Get__carbon_thunk.call = call i32 @_ZNK1C3GetEv.carbon_thunk._(ptr %.loc19_21.1.temp), !dbg !252
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3e318125d40a816e(ptr %.loc19_21.1.temp), !dbg !252
// CHECK:STDOUT:   ret i32 %Get__carbon_thunk.call, !dbg !253
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN1C4MakeEv.carbon_thunk.(ptr noundef %return) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !48
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !48
// CHECK:STDOUT:   invoke void @_ZN1C4MakeEv(ptr dead_on_unwind writable sret(%struct.C.20) align 1 %0)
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !48
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !48, !nonnull !50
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
// CHECK:STDOUT: define void @_CF.Main(ptr %c) #0 !dbg !254 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Template.call = call i32 @_CTemplate.Main.fc8b3e0dc71c345e(ptr %c), !dbg !259
// CHECK:STDOUT:   %Concrete.call = call i32 @_CConcrete.Main(), !dbg !260
// CHECK:STDOUT:   ret void, !dbg !261
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.3e318125d40a816e(ptr %t) #0 !dbg !263 {
// CHECK:STDOUT:   call void @_ZN1CD1Ev(ptr %t), !dbg !267
// CHECK:STDOUT:   ret void, !dbg !268
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CTemplate.Main.fc8b3e0dc71c345e(ptr %a) #0 !dbg !270 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.126.temp = alloca [1 x i8], align 1, !dbg !273
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.126.temp), !dbg !273
// CHECK:STDOUT:   call void @_ZN1C4MakeEv.carbon_thunk.(ptr %.126.temp), !dbg !273
// CHECK:STDOUT:   %Get__carbon_thunk.call = call i32 @_ZNK1C3GetEv.carbon_thunk._(ptr %.126.temp), !dbg !273
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.3e318125d40a816e(ptr %.126.temp), !dbg !273
// CHECK:STDOUT:   ret i32 %Get__carbon_thunk.call, !dbg !274
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZN1C4MakeEv(ptr dead_on_unwind writable sret(%struct.C.20) align 1) #4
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
// CHECK:STDOUT: !llvm.dbg.cu = !{!250}
// CHECK:STDOUT: !llvm.module.flags = !{!51, !52, !53, !54, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!57}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !7 = !{!6}
// CHECK:STDOUT: !8 = !DISubroutineType(types: !7)
// CHECK:STDOUT: !9 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !10 = !{null, !9}
// CHECK:STDOUT: !11 = !DISubroutineType(types: !10)
// CHECK:STDOUT: !12 = !{!6, !9}
// CHECK:STDOUT: !13 = !DISubroutineType(types: !12)
// CHECK:STDOUT: !28 = !DIFile(filename: "{{.*}}/prelude/destroy.carbon", directory: "")
// CHECK:STDOUT: !44 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !45 = !{!"omnipotent char", !44, i64 0}
// CHECK:STDOUT: !46 = !{!"any pointer", !45, i64 0}
// CHECK:STDOUT: !47 = !{!"p1 _ZTS1C", !46, i64 0}
// CHECK:STDOUT: !48 = !{!47, !47, i64 0}
// CHECK:STDOUT: !50 = !{}
// CHECK:STDOUT: !51 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !52 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !53 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !54 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !55 = !{!"int", !45, i64 0}
// CHECK:STDOUT: !56 = !{!"__libc_errno", !55, i64 0}
// CHECK:STDOUT: !57 = !{!56, !55, i64 0}
// CHECK:STDOUT: !249 = !DIFile(filename: "deduced_return.carbon", directory: "")
// CHECK:STDOUT: !250 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !249, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !251 = distinct !DISubprogram(name: "Concrete", linkageName: "_CConcrete.Main", scope: null, file: !249, line: 18, type: !8, spFlags: DISPFlagDefinition, unit: !250)
// CHECK:STDOUT: !252 = !DILocation(line: 19, column: 10, scope: !251)
// CHECK:STDOUT: !253 = !DILocation(line: 19, column: 3, scope: !251)
// CHECK:STDOUT: !254 = distinct !DISubprogram(name: "F", linkageName: "_CF.Main", scope: null, file: !249, line: 22, type: !11, spFlags: DISPFlagDefinition, unit: !250, retainedNodes: !262)
// CHECK:STDOUT: !255 = !DILocalVariable(arg: 1, scope: !254, type: !9)
// CHECK:STDOUT: !259 = !DILocation(line: 23, column: 3, scope: !254)
// CHECK:STDOUT: !260 = !DILocation(line: 24, column: 3, scope: !254)
// CHECK:STDOUT: !261 = !DILocation(line: 22, column: 1, scope: !254)
// CHECK:STDOUT: !262 = !{!255}
// CHECK:STDOUT: !263 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.3e318125d40a816e", scope: null, file: !28, line: 32, type: !11, spFlags: DISPFlagDefinition, unit: !250, retainedNodes: !269)
// CHECK:STDOUT: !264 = !DILocalVariable(arg: 1, scope: !263, type: !9)
// CHECK:STDOUT: !267 = !DILocation(line: 34, column: 5, scope: !263)
// CHECK:STDOUT: !268 = !DILocation(line: 32, column: 1, scope: !263)
// CHECK:STDOUT: !269 = !{!264}
// CHECK:STDOUT: !270 = distinct !DISubprogram(name: "Template", linkageName: "_CTemplate.Main.fc8b3e0dc71c345e", scope: null, file: !249, line: 14, type: !13, spFlags: DISPFlagDefinition, unit: !250, retainedNodes: !275)
// CHECK:STDOUT: !271 = !DILocalVariable(arg: 1, scope: !270, type: !9)
// CHECK:STDOUT: !273 = !DILocation(line: 15, column: 10, scope: !270)
// CHECK:STDOUT: !274 = !DILocation(line: 15, column: 3, scope: !270)
// CHECK:STDOUT: !275 = !{!271}
// CHECK:STDOUT:
