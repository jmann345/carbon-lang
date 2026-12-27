// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/imported_library.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/imported_library.carbon

// A file that uses a generic function of a library declares none of the C++
// functions and vtables that only the library uses. Clang has them in another
// C++ AST, and a file without C++ has no Clang code generator. A file with C++
// declares the variable `count`, but nothing in the file uses it.

// --- library.carbon
library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Shape {
  virtual int Sides() const { return 4; }
  virtual ~Shape() {}
};
inline int count = 0;
''';

fn SidesOf(shape: Cpp.Shape*) -> i32 { return shape->Sides(); }

fn SidesOfLocal() -> i32 {
  var shape: Cpp.Shape = Cpp.Shape.Shape();
  return SidesOf(&shape);
}

fn Count() { Cpp.count = 1; }

class Holder {
  var p: i32*;
  fn Get(ref self) -> i32 { return *self.p; }
}

// The object is a constant that has the address of a C++ variable.
fn CountOfHolder() -> i32 { return ({.p = &Cpp.count} as Holder).Get(); }

fn Same[T: Core.Copy](t: T) -> T { return t; }

// --- use_with_cpp.carbon
library "[[@TEST_NAME]]";

import Cpp;
import library "library";

fn Use(n: i32) -> i32 { return Same(n); }

// --- use_without_cpp.carbon
library "[[@TEST_NAME]]";

import library "library";

fn Use(n: i32) -> i32 { return Same(n); }

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'library.carbon'
// CHECK:STDOUT: source_filename = "library.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN5ShapeD2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZNK5Shape5SidesEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN5ShapeD0Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN5ShapeC2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV5Shape = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $count = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI5Shape = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS5Shape = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV5Shape = linkonce_odr dso_local constant { [5 x ptr] } { [5 x ptr] [ptr null, ptr @_ZTI5Shape, ptr @_ZNK5Shape5SidesEv, ptr @_ZN5ShapeD2Ev, ptr @_ZN5ShapeD0Ev] }, comdat, align 8
// CHECK:STDOUT: @count = linkonce_odr dso_local global i32 0, comdat, align 4
// CHECK:STDOUT: @Holder.val = internal constant { ptr } { ptr @count }
// CHECK:STDOUT: @Holder.val.loc26_55.1 = internal constant { ptr } { ptr @count }
// CHECK:STDOUT: @_ZTI5Shape = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS5Shape }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv117__class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS5Shape = linkonce_odr dso_local constant [7 x i8] c"5Shape\00", comdat, align 1
// CHECK:STDOUT: @.str = private unnamed_addr constant [79 x i8] c"carbon: C++ exception escaped into Carbon through `Shape::Sides`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CSidesOf.Main(ptr %shape) #0 !dbg !32 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Sides__carbon_thunk.call = call i32 @_ZNK5Shape5SidesEv.carbon_thunk._(ptr %shape), !dbg !37
// CHECK:STDOUT:   ret i32 %Sides__carbon_thunk.call, !dbg !38
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK5Shape5SidesEv.carbon_thunk._(ptr noundef nonnull align 8 dereferenceable(8) %this) #1 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !79
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !79, !nonnull !81, !align !82
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !84
// CHECK:STDOUT:   %vfn = getelementptr inbounds i8, ptr %vtable, i64 0
// CHECK:STDOUT:   %1 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   %call = invoke noundef i32 %1(ptr noundef nonnull align 8 dereferenceable(8) %0)
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   ret i32 %call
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
// CHECK:STDOUT:   %call1 = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 78) #0
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #8
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; No predecessors!
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %6 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %7 = extractvalue { ptr, i32 } %6, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %7) #9
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CSidesOfLocal.Main() #0 !dbg !40 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %shape.var = alloca [8 x i8], align 8, !dbg !43
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %shape.var), !dbg !43
// CHECK:STDOUT:   call void @_ZN5ShapeC1Ev.carbon_thunk.(ptr %shape.var), !dbg !44
// CHECK:STDOUT:   %SidesOf.call = call i32 @_CSidesOf.Main(ptr %shape.var), !dbg !48
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.07b65a1eef6275a3(ptr %shape.var), !dbg !43
// CHECK:STDOUT:   ret i32 %SidesOf.call, !dbg !49
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN5ShapeC1Ev.carbon_thunk.(ptr noundef %return) #1 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !79
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !79
// CHECK:STDOUT:   call void @_ZN5ShapeC2Ev(ptr noundef nonnull align 8 dereferenceable(8) %0) #0
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN5ShapeD2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %this) unnamed_addr #2 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !79
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCount.Main() #0 !dbg !50 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   store i32 1, ptr @count, align 4, !dbg !51
// CHECK:STDOUT:   ret void, !dbg !52
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGet.Holder.Main(ptr %self) #0 !dbg !53 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc22_41.1.p = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !58
// CHECK:STDOUT:   %.loc22_41.2 = load ptr, ptr %.loc22_41.1.p, align 8, !dbg !58
// CHECK:STDOUT:   %.loc22_36.2 = load i32, ptr %.loc22_41.2, align 4, !dbg !59
// CHECK:STDOUT:   ret i32 %.loc22_36.2, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CCountOfHolder.Main() #0 !dbg !62 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc26_53.2.temp = alloca { ptr }, align 8, !dbg !65
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc26_53.2.temp), !dbg !65
// CHECK:STDOUT:   %.loc26_53.3.p = getelementptr inbounds nuw i8, ptr %.loc26_53.2.temp, i64 0, !dbg !65
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %.loc26_53.2.temp, ptr align 8 @Holder.val.loc26_55.1, i64 8, i1 false), !dbg !65
// CHECK:STDOUT:   %Holder.Get.call = call i32 @_CGet.Holder.Main(ptr %.loc26_53.2.temp), !dbg !66
// CHECK:STDOUT:   ret i32 %Holder.Get.call, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.07b65a1eef6275a3(ptr %t) #0 !dbg !68 {
// CHECK:STDOUT:   call void @_ZN5ShapeD2Ev(ptr %t), !dbg !72
// CHECK:STDOUT:   ret void, !dbg !73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZNK5Shape5SidesEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #2 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !79
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 4
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN5ShapeD0Ev(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #2 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !79
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_ZN5ShapeD2Ev(ptr noundef nonnull align 8 dead_on_return(8) dereferenceable(8) %this1) #0
// CHECK:STDOUT:   call void @_ZdlPvm(ptr allocptr noundef %this1, i64 noundef 8) #10
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @__gxx_personality_v0(...)
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @__cxa_begin_catch(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare noundef i64 @write(i32 noundef, ptr noundef, i64 noundef) #4
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @__cxa_rethrow()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noinline noreturn nounwind uwtable
// CHECK:STDOUT: define linkonce_odr hidden void @__clang_call_terminate(ptr noundef %0) #5 comdat {
// CHECK:STDOUT:   %2 = call ptr @__cxa_begin_catch(ptr %0) #0
// CHECK:STDOUT:   call void @_ZSt9terminatev() #9
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZSt9terminatev()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN5ShapeC2Ev(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #6 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !79
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   store ptr getelementptr inbounds inrange(-16, 24) (i8, ptr @_ZTV5Shape, i64 16), ptr %this1, align 8, !tbaa !84
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nobuiltin nounwind
// CHECK:STDOUT: declare void @_ZdlPvm(ptr allocptr noundef, i64 noundef) #7
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_ZN5ShapeD2Ev, { 2, 0, 1 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { inlinehint mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #7 = { nobuiltin nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #8 = { noreturn }
// CHECK:STDOUT: attributes #9 = { noreturn nounwind }
// CHECK:STDOUT: attributes #10 = { builtin nounwind allockind("free") "alloc-family"="_Znwm" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!21}
// CHECK:STDOUT: !llvm.module.flags = !{!85, !86, !87, !88, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!91}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !12 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !20 = !DIFile(filename: "library.carbon", directory: "")
// CHECK:STDOUT: !21 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !20, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !23 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !24 = !{!22, !23}
// CHECK:STDOUT: !25 = !DISubroutineType(types: !24)
// CHECK:STDOUT: !26 = !{!22}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = !{null, !23}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !30 = !{null}
// CHECK:STDOUT: !31 = !DISubroutineType(types: !30)
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "SidesOf", linkageName: "_CSidesOf.Main", scope: null, file: !20, line: 11, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !39)
// CHECK:STDOUT: !33 = !DILocalVariable(arg: 1, scope: !32, type: !23)
// CHECK:STDOUT: !37 = !DILocation(line: 11, column: 47, scope: !32)
// CHECK:STDOUT: !38 = !DILocation(line: 11, column: 40, scope: !32)
// CHECK:STDOUT: !39 = !{!33}
// CHECK:STDOUT: !40 = distinct !DISubprogram(name: "SidesOfLocal", linkageName: "_CSidesOfLocal.Main", scope: null, file: !20, line: 13, type: !27, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !43 = !DILocation(line: 14, column: 3, scope: !40)
// CHECK:STDOUT: !44 = !DILocation(line: 14, column: 26, scope: !40)
// CHECK:STDOUT: !48 = !DILocation(line: 15, column: 10, scope: !40)
// CHECK:STDOUT: !49 = !DILocation(line: 15, column: 3, scope: !40)
// CHECK:STDOUT: !50 = distinct !DISubprogram(name: "Count", linkageName: "_CCount.Main", scope: null, file: !20, line: 18, type: !31, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !51 = !DILocation(line: 18, column: 14, scope: !50)
// CHECK:STDOUT: !52 = !DILocation(line: 18, column: 1, scope: !50)
// CHECK:STDOUT: !53 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Holder.Main", scope: null, file: !20, line: 22, type: !25, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !61)
// CHECK:STDOUT: !54 = !DILocalVariable(arg: 1, scope: !53, type: !23)
// CHECK:STDOUT: !58 = !DILocation(line: 22, column: 37, scope: !53)
// CHECK:STDOUT: !59 = !DILocation(line: 22, column: 36, scope: !53)
// CHECK:STDOUT: !60 = !DILocation(line: 22, column: 29, scope: !53)
// CHECK:STDOUT: !61 = !{!54}
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "CountOfHolder", linkageName: "_CCountOfHolder.Main", scope: null, file: !20, line: 26, type: !27, spFlags: DISPFlagDefinition, unit: !21)
// CHECK:STDOUT: !65 = !DILocation(line: 26, column: 37, scope: !62)
// CHECK:STDOUT: !66 = !DILocation(line: 26, column: 36, scope: !62)
// CHECK:STDOUT: !67 = !DILocation(line: 26, column: 29, scope: !62)
// CHECK:STDOUT: !68 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.07b65a1eef6275a3", scope: null, file: !12, line: 28, type: !29, spFlags: DISPFlagDefinition, unit: !21, retainedNodes: !74)
// CHECK:STDOUT: !69 = !DILocalVariable(arg: 1, scope: !68, type: !23)
// CHECK:STDOUT: !72 = !DILocation(line: 30, column: 5, scope: !68)
// CHECK:STDOUT: !73 = !DILocation(line: 28, column: 1, scope: !68)
// CHECK:STDOUT: !74 = !{!69}
// CHECK:STDOUT: !75 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !76 = !{!"omnipotent char", !75, i64 0}
// CHECK:STDOUT: !77 = !{!"any pointer", !76, i64 0}
// CHECK:STDOUT: !78 = !{!"p1 _ZTS5Shape", !77, i64 0}
// CHECK:STDOUT: !79 = !{!78, !78, i64 0}
// CHECK:STDOUT: !81 = !{}
// CHECK:STDOUT: !82 = !{i64 8}
// CHECK:STDOUT: !83 = !{!"vtable pointer", !75, i64 0}
// CHECK:STDOUT: !84 = !{!83, !83, i64 0}
// CHECK:STDOUT: !85 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !86 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !87 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !88 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !89 = !{!"int", !76, i64 0}
// CHECK:STDOUT: !90 = !{!"__libc_errno", !89, i64 0}
// CHECK:STDOUT: !91 = !{!90, !89, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use_with_cpp.carbon'
// CHECK:STDOUT: source_filename = "use_with_cpp.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: @count = external global i32, align 4
// CHECK:STDOUT: @const = internal constant { ptr } { ptr @count }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(i32 %n) #0 !dbg !96 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Same.call = call i32 @_CSame.Main.c1e78edb0fdb70ce(i32 %n), !dbg !102
// CHECK:STDOUT:   ret i32 %Same.call, !dbg !103
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CSame.Main.c1e78edb0fdb70ce(i32 %t) #0 !dbg !105 {
// CHECK:STDOUT:   ret i32 %t, !dbg !111
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CSidesOf.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CSidesOfLocal.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CCount.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CGet.Holder.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CCountOfHolder.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!93}
// CHECK:STDOUT: !llvm.module.flags = !{!85, !86, !87, !88, !2, !3}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!91}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "library.carbon", directory: "")
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !75 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !76 = !{!"omnipotent char", !75, i64 0}
// CHECK:STDOUT: !85 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !86 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !87 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !88 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !89 = !{!"int", !76, i64 0}
// CHECK:STDOUT: !90 = !{!"__libc_errno", !89, i64 0}
// CHECK:STDOUT: !91 = !{!90, !89, i64 0}
// CHECK:STDOUT: !92 = !DIFile(filename: "use_with_cpp.carbon", directory: "")
// CHECK:STDOUT: !93 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !92, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !94 = !{!22, !22}
// CHECK:STDOUT: !95 = !DISubroutineType(types: !94)
// CHECK:STDOUT: !96 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !92, line: 6, type: !95, spFlags: DISPFlagDefinition, unit: !93, retainedNodes: !104)
// CHECK:STDOUT: !97 = !DILocalVariable(arg: 1, scope: !96, type: !22)
// CHECK:STDOUT: !102 = !DILocation(line: 6, column: 32, scope: !96)
// CHECK:STDOUT: !103 = !DILocation(line: 6, column: 25, scope: !96)
// CHECK:STDOUT: !104 = !{!97}
// CHECK:STDOUT: !105 = distinct !DISubprogram(name: "Same", linkageName: "_CSame.Main.c1e78edb0fdb70ce", scope: null, file: !20, line: 28, type: !95, spFlags: DISPFlagDefinition, unit: !93, retainedNodes: !112)
// CHECK:STDOUT: !106 = !DILocalVariable(arg: 1, scope: !105, type: !22)
// CHECK:STDOUT: !111 = !DILocation(line: 28, column: 36, scope: !105)
// CHECK:STDOUT: !112 = !{!106}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'use_without_cpp.carbon'
// CHECK:STDOUT: source_filename = "use_without_cpp.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CUse.Main(i32 %n) #0 !dbg !115 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Same.call = call i32 @_CSame.Main.c1e78edb0fdb70ce(i32 %n), !dbg !121
// CHECK:STDOUT:   ret i32 %Same.call, !dbg !122
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @_CSame.Main.c1e78edb0fdb70ce(i32 %t) #0 !dbg !124 {
// CHECK:STDOUT:   ret i32 %t, !dbg !130
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CSidesOf.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CSidesOfLocal.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CCount.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CGet.Holder.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CCountOfHolder.Main()
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!114}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !3 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !20 = !DIFile(filename: "library.carbon", directory: "")
// CHECK:STDOUT: !22 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !94 = !{!22, !22}
// CHECK:STDOUT: !95 = !DISubroutineType(types: !94)
// CHECK:STDOUT: !113 = !DIFile(filename: "use_without_cpp.carbon", directory: "")
// CHECK:STDOUT: !114 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !113, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !115 = distinct !DISubprogram(name: "Use", linkageName: "_CUse.Main", scope: null, file: !113, line: 5, type: !95, spFlags: DISPFlagDefinition, unit: !114, retainedNodes: !123)
// CHECK:STDOUT: !116 = !DILocalVariable(arg: 1, scope: !115, type: !22)
// CHECK:STDOUT: !121 = !DILocation(line: 5, column: 32, scope: !115)
// CHECK:STDOUT: !122 = !DILocation(line: 5, column: 25, scope: !115)
// CHECK:STDOUT: !123 = !{!116}
// CHECK:STDOUT: !124 = distinct !DISubprogram(name: "Same", linkageName: "_CSame.Main.c1e78edb0fdb70ce", scope: null, file: !20, line: 28, type: !95, spFlags: DISPFlagDefinition, unit: !114, retainedNodes: !131)
// CHECK:STDOUT: !125 = !DILocalVariable(arg: 1, scope: !124, type: !22)
// CHECK:STDOUT: !130 = !DILocation(line: 28, column: 36, scope: !124)
// CHECK:STDOUT: !131 = !{!125}
// CHECK:STDOUT:
