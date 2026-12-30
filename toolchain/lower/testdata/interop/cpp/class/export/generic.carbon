// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/convert.carbon
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/generic.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/generic.carbon

// --- generic_class.carbon
library "[[@TEST_NAME]]";
import Cpp;

class C(T: type) {
  var t: T;
}

inline Cpp '''
class A {};
class B {};

void F() {
  Carbon::C<A> c1;
  c1.t = A();
  Carbon::C<B> c2;
  c2.t = B();
}
''';

fn Run() {
  Cpp.F();
}

// --- generic_class_method_call.carbon
library "[[@TEST_NAME]]";
import Cpp;

class A;

class C(T: type) {
  fn F(unused ref self) {}
}

inline Cpp '''
void G() {
  Carbon::C<Carbon::A> c;
  c.F();
}
''';

fn Run() {
  Cpp.G();
}

// --- generic_class_multiple_specializations.carbon
library "[[@TEST_NAME]]";
import Cpp;

class Empty {}

class A {
  var a: Empty*;
  impl as Core.Copy {
    fn Op(self) -> Self {
      return {.a = self.a};
    }
  }
}

class B {
  var a: Empty*;
  var b: Empty*;
  impl as Core.Copy {
    fn Op(self) -> Self {
      return {.a = self.a, .b = self.b};
    }
  }
}

class C(T: Core.Copy) {
  var x: T;
  fn Get(self) -> T {
    return self.x;
  }
  fn Set(ref self, x: T) {
    self.x = x;
  }
}

inline Cpp '''
void G() {
  Carbon::A a = {};
  Carbon::C<Carbon::A> ca;
  ca.Set(a);
  Carbon::A ra = ca.Get();
  (void)ra;

  Carbon::B b = {};
  Carbon::C<Carbon::B> cb;
  cb.Set(b);
  Carbon::B rb = cb.Get();
  (void)rb;
}
''';

fn Run() {
  Cpp.G();
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'generic_class.carbon'
// CHECK:STDOUT: source_filename = "generic_class.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %"class.Carbon::Main::C" = type { i8 }
// CHECK:STDOUT: %class.A = type { i8 }
// CHECK:STDOUT: %"class.Carbon::Main::C.0" = type { i8 }
// CHECK:STDOUT: %class.B = type { i8 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define dso_local void @_Z1Fv() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %c1 = alloca %"class.Carbon::Main::C", align 1
// CHECK:STDOUT:   %ref.tmp = alloca %class.A, align 1
// CHECK:STDOUT:   %c2 = alloca %"class.Carbon::Main::C.0", align 1
// CHECK:STDOUT:   %ref.tmp1 = alloca %class.B, align 1
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %c1)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ref.tmp)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %ref.tmp)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %c2)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ref.tmp1)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %ref.tmp1)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %c2)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %c1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.end.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #2 !dbg !37 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Z1Fv.carbon_thunk.(), !dbg !38
// CHECK:STDOUT:   ret i32 0, !dbg !39
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z1Fv.carbon_thunk.() #3 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Z1Fv()
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 3, 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.end.p0, { 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #2 = { nounwind }
// CHECK:STDOUT: attributes #3 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!31}
// CHECK:STDOUT: !llvm.module.flags = !{!40, !41, !42, !43, !18, !19}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!46}
// CHECK:STDOUT:
// CHECK:STDOUT: !5 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !6 = !{!"omnipotent char", !5, i64 0}
// CHECK:STDOUT: !18 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !19 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !30 = !DIFile(filename: "generic_class.carbon", directory: "")
// CHECK:STDOUT: !31 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !30, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !32 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !33 = !{!32}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !37 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !30, line: 20, type: !34, spFlags: DISPFlagDefinition, unit: !31)
// CHECK:STDOUT: !38 = !DILocation(line: 21, column: 3, scope: !37)
// CHECK:STDOUT: !39 = !DILocation(line: 20, column: 1, scope: !37)
// CHECK:STDOUT: !40 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !41 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !42 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !43 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !44 = !{!"int", !6, i64 0}
// CHECK:STDOUT: !45 = !{!"__libc_errno", !44, i64 0}
// CHECK:STDOUT: !46 = !{!45, !44, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'generic_class_method_call.carbon'
// CHECK:STDOUT: source_filename = "generic_class_method_call.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %"class.Carbon::Main::C.1" = type { i8 }
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [68 x i8] c"carbon: C++ exception escaped into Carbon through `G`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress uwtable
// CHECK:STDOUT: define dso_local void @_Z1Gv() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %c = alloca %"class.Carbon::Main::C.1", align 1
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %c)
// CHECK:STDOUT:   call void @_ZNR6Carbon4Main1CINS0_1AEE1FEv(ptr noundef nonnull align 1 dereferenceable(1) %c)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %c)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZNR6Carbon4Main1CINS0_1AEE1FEv(ptr noundef nonnull align 1 dereferenceable(1) %this) #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !65
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CF:cpp_thunk.C.Main.bd4fb75a414fe858"(ptr noundef nonnull align 1 dereferenceable(1) %this1)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.end.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CF:cpp_thunk.C.Main.bd4fb75a414fe858"(ptr noundef nonnull align 1 dereferenceable(1) %self) #3 !dbg !52 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CF.C.Main.bd4fb75a414fe858(ptr %self), !dbg !54
// CHECK:STDOUT:   ret void, !dbg !54
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #4 !dbg !56 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Z1Gv.carbon_thunk.(), !dbg !57
// CHECK:STDOUT:   ret i32 0, !dbg !58
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z1Gv.carbon_thunk.() #2 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   invoke void @_Z1Gv()
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   br label %try.cont
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %0 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %1 = extractvalue { ptr, i32 } %0, 0
// CHECK:STDOUT:   store ptr %1, ptr %exn.slot, align 8
// CHECK:STDOUT:   %2 = extractvalue { ptr, i32 } %0, 1
// CHECK:STDOUT:   store i32 %2, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %3 = call ptr @__cxa_begin_catch(ptr %exn) #4
// CHECK:STDOUT:   %call = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 67) #4
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #6
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %4 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %5 = extractvalue { ptr, i32 } %4, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %5) #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CF.C.Main.bd4fb75a414fe858(ptr %self) #4 !dbg !59 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @__gxx_personality_v0(...)
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @__cxa_begin_catch(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare noundef i64 @write(i32 noundef, ptr noundef, i64 noundef) #3
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @__cxa_rethrow()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noinline noreturn nounwind uwtable
// CHECK:STDOUT: define linkonce_odr hidden void @__clang_call_terminate(ptr noundef %0) #5 comdat {
// CHECK:STDOUT:   %2 = call ptr @__cxa_begin_catch(ptr %0) #4
// CHECK:STDOUT:   call void @_ZSt9terminatev() #7
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZSt9terminatev()
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #2 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nounwind }
// CHECK:STDOUT: attributes #5 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { noreturn }
// CHECK:STDOUT: attributes #7 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!48}
// CHECK:STDOUT: !llvm.module.flags = !{!40, !41, !42, !43, !18, !19}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!46}
// CHECK:STDOUT:
// CHECK:STDOUT: !5 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !6 = !{!"omnipotent char", !5, i64 0}
// CHECK:STDOUT: !7 = !{!"any pointer", !6, i64 0}
// CHECK:STDOUT: !18 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !19 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !32 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !33 = !{!32}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !40 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !41 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !42 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !43 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !44 = !{!"int", !6, i64 0}
// CHECK:STDOUT: !45 = !{!"__libc_errno", !44, i64 0}
// CHECK:STDOUT: !46 = !{!45, !44, i64 0}
// CHECK:STDOUT: !47 = !DIFile(filename: "generic_class_method_call.carbon", directory: "")
// CHECK:STDOUT: !48 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !47, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !49 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !50 = !{null, !49}
// CHECK:STDOUT: !51 = !DISubroutineType(types: !50)
// CHECK:STDOUT: !52 = distinct !DISubprogram(name: "F", linkageName: "_CF:cpp_thunk.C.Main.bd4fb75a414fe858", scope: null, file: !47, line: 7, type: !51, spFlags: DISPFlagDefinition, unit: !48, retainedNodes: !55)
// CHECK:STDOUT: !53 = !DILocalVariable(arg: 1, scope: !52, type: !49)
// CHECK:STDOUT: !54 = !DILocation(line: 7, column: 3, scope: !52)
// CHECK:STDOUT: !55 = !{!53}
// CHECK:STDOUT: !56 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !47, line: 17, type: !34, spFlags: DISPFlagDefinition, unit: !48)
// CHECK:STDOUT: !57 = !DILocation(line: 18, column: 3, scope: !56)
// CHECK:STDOUT: !58 = !DILocation(line: 17, column: 1, scope: !56)
// CHECK:STDOUT: !59 = distinct !DISubprogram(name: "F", linkageName: "_CF.C.Main.bd4fb75a414fe858", scope: null, file: !47, line: 7, type: !51, spFlags: DISPFlagDefinition, unit: !48, retainedNodes: !63)
// CHECK:STDOUT: !60 = !DILocalVariable(arg: 1, scope: !59, type: !49)
// CHECK:STDOUT: !62 = !DILocation(line: 7, column: 3, scope: !59)
// CHECK:STDOUT: !63 = !{!60}
// CHECK:STDOUT: !64 = !{!"p1 _ZTSN6Carbon4Main1CINS0_1AEEE", !7, i64 0}
// CHECK:STDOUT: !65 = !{!64, !64, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'generic_class_multiple_specializations.carbon'
// CHECK:STDOUT: source_filename = "generic_class_multiple_specializations.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %"class.Carbon::Main::A" = type { ptr }
// CHECK:STDOUT: %"class.Carbon::Main::C.2" = type { %"class.Carbon::Main::A" }
// CHECK:STDOUT: %"class.Carbon::Main::B" = type { ptr, ptr }
// CHECK:STDOUT: %"class.Carbon::Main::C.3" = type { %"class.Carbon::Main::B" }
// CHECK:STDOUT:
// CHECK:STDOUT: $__clang_call_terminate = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @.str = private unnamed_addr constant [68 x i8] c"carbon: C++ exception escaped into Carbon through `G`; terminating\0A\00", align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress uwtable
// CHECK:STDOUT: define dso_local void @_Z1Gv() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a = alloca %"class.Carbon::Main::A", align 8
// CHECK:STDOUT:   %ca = alloca %"class.Carbon::Main::C.2", align 8
// CHECK:STDOUT:   %agg.tmp = alloca %"class.Carbon::Main::A", align 8
// CHECK:STDOUT:   %ra = alloca %"class.Carbon::Main::A", align 8
// CHECK:STDOUT:   %b = alloca %"class.Carbon::Main::B", align 8
// CHECK:STDOUT:   %cb = alloca %"class.Carbon::Main::C.3", align 8
// CHECK:STDOUT:   %agg.tmp2 = alloca %"class.Carbon::Main::B", align 8
// CHECK:STDOUT:   %rb = alloca %"class.Carbon::Main::B", align 8
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %a)
// CHECK:STDOUT:   call void @llvm.memset.p0.i64(ptr align 8 %a, i8 0, i64 8, i1 false)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ca)
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %agg.tmp, ptr align 8 %a, i64 8, i1 false), !tbaa.struct !12
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %agg.tmp, i64 0
// CHECK:STDOUT:   %0 = load ptr, ptr %coerce.dive, align 8
// CHECK:STDOUT:   call void @_ZNR6Carbon4Main1CINS0_1AEE3SetES2_(ptr noundef nonnull align 8 dereferenceable(8) %ca, ptr %0)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %ra)
// CHECK:STDOUT:   %call = call ptr @_ZNK6Carbon4Main1CINS0_1AEE3GetEv(ptr noundef nonnull align 8 dereferenceable(8) %ca)
// CHECK:STDOUT:   %coerce.dive1 = getelementptr inbounds nuw i8, ptr %ra, i64 0
// CHECK:STDOUT:   store ptr %call, ptr %coerce.dive1, align 8
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %b)
// CHECK:STDOUT:   call void @llvm.memset.p0.i64(ptr align 8 %b, i8 0, i64 16, i1 false)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %cb)
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 8 %agg.tmp2, ptr align 8 %b, i64 16, i1 false), !tbaa.struct !15
// CHECK:STDOUT:   %1 = getelementptr inbounds nuw i8, ptr %agg.tmp2, i64 0
// CHECK:STDOUT:   %2 = load ptr, ptr %1, align 8
// CHECK:STDOUT:   %3 = getelementptr inbounds nuw i8, ptr %agg.tmp2, i64 8
// CHECK:STDOUT:   %4 = load ptr, ptr %3, align 8
// CHECK:STDOUT:   call void @_ZNR6Carbon4Main1CINS0_1BEE3SetES2_(ptr noundef nonnull align 8 dereferenceable(16) %cb, ptr %2, ptr %4)
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %rb)
// CHECK:STDOUT:   %call3 = call { ptr, ptr } @_ZNK6Carbon4Main1CINS0_1BEE3GetEv(ptr noundef nonnull align 8 dereferenceable(16) %cb)
// CHECK:STDOUT:   %5 = getelementptr inbounds nuw i8, ptr %rb, i64 0
// CHECK:STDOUT:   %6 = extractvalue { ptr, ptr } %call3, 0
// CHECK:STDOUT:   store ptr %6, ptr %5, align 8
// CHECK:STDOUT:   %7 = getelementptr inbounds nuw i8, ptr %rb, i64 8
// CHECK:STDOUT:   %8 = extractvalue { ptr, ptr } %call3, 1
// CHECK:STDOUT:   store ptr %8, ptr %7, align 8
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %rb)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %cb)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %b)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %ra)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %ca)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %a)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: write)
// CHECK:STDOUT: declare void @llvm.memset.p0.i64(ptr writeonly captures(none), i8, i64, i1 immarg) #2
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZNR6Carbon4Main1CINS0_1AEE3SetES2_(ptr noundef nonnull align 8 dereferenceable(8) %this, ptr %.coerce) #3 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %0 = alloca %"class.Carbon::Main::A", align 8
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %0, i64 0
// CHECK:STDOUT:   store ptr %.coerce, ptr %coerce.dive, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !65
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CSet:cpp_thunk.C.Main.76979a98dd94840d"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 8 dereferenceable(8) %0)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.memcpy.p0.p0.i64(ptr noalias writeonly captures(none), ptr noalias readonly captures(none), i64, i1 immarg) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal ptr @_ZNK6Carbon4Main1CINS0_1AEE3GetEv(ptr noundef nonnull align 8 dereferenceable(8) %this) #3 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %"class.Carbon::Main::A", align 8
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !65
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CGet:cpp_thunk.C.Main.76979a98dd94840d"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 8 dereferenceable(8) %retval)
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw i8, ptr %retval, i64 0
// CHECK:STDOUT:   %0 = load ptr, ptr %coerce.dive, align 8
// CHECK:STDOUT:   ret ptr %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZNR6Carbon4Main1CINS0_1BEE3SetES2_(ptr noundef nonnull align 8 dereferenceable(16) %this, ptr %.coerce0, ptr %.coerce1) #3 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %0 = alloca %"class.Carbon::Main::B", align 8
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %1 = getelementptr inbounds nuw i8, ptr %0, i64 0
// CHECK:STDOUT:   store ptr %.coerce0, ptr %1, align 8
// CHECK:STDOUT:   %2 = getelementptr inbounds nuw i8, ptr %0, i64 8
// CHECK:STDOUT:   store ptr %.coerce1, ptr %2, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !149
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CSet:cpp_thunk.C.Main.c351d8e69292e85d"(ptr noundef nonnull align 8 dereferenceable(16) %this1, ptr noundef nonnull align 8 dereferenceable(16) %0)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal { ptr, ptr } @_ZNK6Carbon4Main1CINS0_1BEE3GetEv(ptr noundef nonnull align 8 dereferenceable(16) %this) #3 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca %"class.Carbon::Main::B", align 8
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !149
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CGet:cpp_thunk.C.Main.c351d8e69292e85d"(ptr noundef nonnull align 8 dereferenceable(16) %this1, ptr noundef nonnull align 8 dereferenceable(16) %retval)
// CHECK:STDOUT:   %0 = load { ptr, ptr }, ptr %retval, align 8
// CHECK:STDOUT:   ret { ptr, ptr } %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.end.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.A.Main:Copy.Core"(ptr sret({ ptr }) %return, ptr %self) #4 !dbg !72 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc10_24.1.a = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !77
// CHECK:STDOUT:   %.loc10_24.2 = load ptr, ptr %.loc10_24.1.a, align 8, !dbg !77
// CHECK:STDOUT:   %.loc10_26.2.a = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !78
// CHECK:STDOUT:   store ptr %.loc10_24.2, ptr %.loc10_26.2.a, align 8, !dbg !78
// CHECK:STDOUT:   ret void, !dbg !79
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_COp.B.Main:Copy.Core"(ptr sret({ ptr, ptr }) %return, ptr %self) #4 !dbg !81 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc20_24.1.a = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !86
// CHECK:STDOUT:   %.loc20_24.2 = load ptr, ptr %.loc20_24.1.a, align 8, !dbg !86
// CHECK:STDOUT:   %.loc20_37.1.b = getelementptr inbounds nuw i8, ptr %self, i64 8, !dbg !87
// CHECK:STDOUT:   %.loc20_37.2 = load ptr, ptr %.loc20_37.1.b, align 8, !dbg !87
// CHECK:STDOUT:   %.loc20_39.2.a = getelementptr inbounds nuw i8, ptr %return, i64 0, !dbg !88
// CHECK:STDOUT:   store ptr %.loc20_24.2, ptr %.loc20_39.2.a, align 8, !dbg !88
// CHECK:STDOUT:   %.loc20_39.4.b = getelementptr inbounds nuw i8, ptr %return, i64 8, !dbg !88
// CHECK:STDOUT:   store ptr %.loc20_37.2, ptr %.loc20_39.4.b, align 8, !dbg !88
// CHECK:STDOUT:   ret void, !dbg !89
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CSet:cpp_thunk.C.Main.76979a98dd94840d"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 8 dereferenceable(8) %_) #5 !dbg !91 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSet.C.Main.76979a98dd94840d(ptr %self, ptr %_), !dbg !94
// CHECK:STDOUT:   ret void, !dbg !94
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CGet:cpp_thunk.C.Main.76979a98dd94840d"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 8 dereferenceable(8) %_) #5 !dbg !96 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CGet.C.Main.76979a98dd94840d(ptr %_, ptr %self), !dbg !99
// CHECK:STDOUT:   ret void, !dbg !99
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CSet:cpp_thunk.C.Main.c351d8e69292e85d"(ptr noundef nonnull align 8 dereferenceable(16) %self, ptr noundef nonnull align 8 dereferenceable(16) %_) #5 !dbg !101 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSet.C.Main.c351d8e69292e85d(ptr %self, ptr %_), !dbg !104
// CHECK:STDOUT:   ret void, !dbg !104
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CGet:cpp_thunk.C.Main.c351d8e69292e85d"(ptr noundef nonnull align 8 dereferenceable(16) %self, ptr noundef nonnull align 8 dereferenceable(16) %_) #5 !dbg !106 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CGet.C.Main.c351d8e69292e85d(ptr %_, ptr %self), !dbg !109
// CHECK:STDOUT:   ret void, !dbg !109
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #4 !dbg !111 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_Z1Gv.carbon_thunk.(), !dbg !112
// CHECK:STDOUT:   ret i32 0, !dbg !113
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_Z1Gv.carbon_thunk.() #3 personality ptr @__gxx_personality_v0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %exn.slot = alloca ptr, align 8
// CHECK:STDOUT:   %ehselector.slot = alloca i32, align 4
// CHECK:STDOUT:   invoke void @_Z1Gv()
// CHECK:STDOUT:           to label %invoke.cont unwind label %lpad
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   br label %try.cont
// CHECK:STDOUT:
// CHECK:STDOUT: lpad:                                             ; preds = %entry
// CHECK:STDOUT:   %0 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %1 = extractvalue { ptr, i32 } %0, 0
// CHECK:STDOUT:   store ptr %1, ptr %exn.slot, align 8
// CHECK:STDOUT:   %2 = extractvalue { ptr, i32 } %0, 1
// CHECK:STDOUT:   store i32 %2, ptr %ehselector.slot, align 4
// CHECK:STDOUT:   br label %catch
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %lpad
// CHECK:STDOUT:   %exn = load ptr, ptr %exn.slot, align 8
// CHECK:STDOUT:   %3 = call ptr @__cxa_begin_catch(ptr %exn) #4
// CHECK:STDOUT:   %call = call noundef i64 @write(i32 noundef 2, ptr noundef @.str, i64 noundef 67) #4
// CHECK:STDOUT:   invoke void @__cxa_rethrow() #7
// CHECK:STDOUT:           to label %unreachable unwind label %terminate.lpad
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
// CHECK:STDOUT:
// CHECK:STDOUT: terminate.lpad:                                   ; preds = %catch
// CHECK:STDOUT:   %4 = landingpad { ptr, i32 }
// CHECK:STDOUT:           catch ptr null
// CHECK:STDOUT:   %5 = extractvalue { ptr, i32 } %4, 0
// CHECK:STDOUT:   call void @__clang_call_terminate(ptr %5) #8
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSet.C.Main.76979a98dd94840d(ptr %self, ptr %x) #4 !dbg !114 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc31_12.assign.temp = alloca { ptr }, align 8, !dbg !119
// CHECK:STDOUT:   %.loc31_9.x = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !119
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc31_12.assign.temp), !dbg !119
// CHECK:STDOUT:   call void @"_COp.A.Main:Copy.Core"(ptr %.loc31_12.assign.temp, ptr %x), !dbg !120
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %.loc31_9.x, ptr align 8 %.loc31_12.assign.temp, i64 8, i1 false), !dbg !119
// CHECK:STDOUT:   ret void, !dbg !121
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CGet.C.Main.76979a98dd94840d(ptr sret({ ptr }) %return, ptr %self) #4 !dbg !123 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc28_16.1.x = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !128
// CHECK:STDOUT:   call void @"_COp.A.Main:Copy.Core"(ptr %return, ptr %.loc28_16.1.x), !dbg !128
// CHECK:STDOUT:   ret void, !dbg !129
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSet.C.Main.c351d8e69292e85d(ptr %self, ptr %x) #4 !dbg !131 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc31_12.assign.temp = alloca { ptr, ptr }, align 8, !dbg !136
// CHECK:STDOUT:   %.loc31_9.x = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !136
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc31_12.assign.temp), !dbg !136
// CHECK:STDOUT:   call void @"_COp.B.Main:Copy.Core"(ptr %.loc31_12.assign.temp, ptr %x), !dbg !137
// CHECK:STDOUT:   call void @llvm.memcpy.p0.p0.i64(ptr align 1 %.loc31_9.x, ptr align 8 %.loc31_12.assign.temp, i64 16, i1 false), !dbg !136
// CHECK:STDOUT:   ret void, !dbg !138
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CGet.C.Main.c351d8e69292e85d(ptr sret({ ptr, ptr }) %return, ptr %self) #4 !dbg !140 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc28_16.1.x = getelementptr inbounds nuw i8, ptr %self, i64 0, !dbg !145
// CHECK:STDOUT:   call void @"_COp.B.Main:Copy.Core"(ptr %return, ptr %.loc28_16.1.x), !dbg !145
// CHECK:STDOUT:   ret void, !dbg !146
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @__gxx_personality_v0(...)
// CHECK:STDOUT:
// CHECK:STDOUT: declare ptr @__cxa_begin_catch(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare noundef i64 @write(i32 noundef, ptr noundef, i64 noundef) #5
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @__cxa_rethrow()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: noinline noreturn nounwind uwtable
// CHECK:STDOUT: define linkonce_odr hidden void @__clang_call_terminate(ptr noundef %0) #6 comdat {
// CHECK:STDOUT:   %2 = call ptr @__cxa_begin_catch(ptr %0) #4
// CHECK:STDOUT:   call void @_ZSt9terminatev() #8
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_ZSt9terminatev()
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 0, 1, 7, 6, 5, 4, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @llvm.memset.p0.i64, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @llvm.memcpy.p0.p0.i64, { 0, 1, 3, 2 }
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.end.p0, { 5, 4, 3, 2, 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: write) }
// CHECK:STDOUT: attributes #3 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nounwind }
// CHECK:STDOUT: attributes #5 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #6 = { noinline noreturn nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #7 = { noreturn }
// CHECK:STDOUT: attributes #8 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!67}
// CHECK:STDOUT: !llvm.module.flags = !{!40, !41, !42, !43, !18, !19}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!46}
// CHECK:STDOUT:
// CHECK:STDOUT: !5 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !6 = !{!"omnipotent char", !5, i64 0}
// CHECK:STDOUT: !7 = !{!"any pointer", !6, i64 0}
// CHECK:STDOUT: !8 = !{!"p1 _ZTSN6Carbon4Main5EmptyE", !7, i64 0}
// CHECK:STDOUT: !11 = !{!8, !8, i64 0}
// CHECK:STDOUT: !12 = !{i64 0, i64 8, !11}
// CHECK:STDOUT: !15 = !{i64 0, i64 8, !11, i64 8, i64 8, !11}
// CHECK:STDOUT: !18 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !19 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !32 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !33 = !{!32}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !40 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !41 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !42 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !43 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !44 = !{!"int", !6, i64 0}
// CHECK:STDOUT: !45 = !{!"__libc_errno", !44, i64 0}
// CHECK:STDOUT: !46 = !{!45, !44, i64 0}
// CHECK:STDOUT: !49 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !64 = !{!"p1 _ZTSN6Carbon4Main1CINS0_1AEEE", !7, i64 0}
// CHECK:STDOUT: !65 = !{!64, !64, i64 0}
// CHECK:STDOUT: !66 = !DIFile(filename: "generic_class_multiple_specializations.carbon", directory: "")
// CHECK:STDOUT: !67 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !66, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !68 = !{!49, !49}
// CHECK:STDOUT: !69 = !DISubroutineType(types: !68)
// CHECK:STDOUT: !70 = !{null, !49, !49}
// CHECK:STDOUT: !71 = !DISubroutineType(types: !70)
// CHECK:STDOUT: !72 = distinct !DISubprogram(name: "Op", linkageName: "_COp.A.Main:Copy.Core", scope: null, file: !66, line: 9, type: !69, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !80)
// CHECK:STDOUT: !73 = !DILocalVariable(arg: 1, scope: !72, type: !49)
// CHECK:STDOUT: !77 = !DILocation(line: 10, column: 20, scope: !72)
// CHECK:STDOUT: !78 = !DILocation(line: 10, column: 14, scope: !72)
// CHECK:STDOUT: !79 = !DILocation(line: 10, column: 7, scope: !72)
// CHECK:STDOUT: !80 = !{!73}
// CHECK:STDOUT: !81 = distinct !DISubprogram(name: "Op", linkageName: "_COp.B.Main:Copy.Core", scope: null, file: !66, line: 19, type: !69, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !90)
// CHECK:STDOUT: !82 = !DILocalVariable(arg: 1, scope: !81, type: !49)
// CHECK:STDOUT: !86 = !DILocation(line: 20, column: 20, scope: !81)
// CHECK:STDOUT: !87 = !DILocation(line: 20, column: 33, scope: !81)
// CHECK:STDOUT: !88 = !DILocation(line: 20, column: 14, scope: !81)
// CHECK:STDOUT: !89 = !DILocation(line: 20, column: 7, scope: !81)
// CHECK:STDOUT: !90 = !{!82}
// CHECK:STDOUT: !91 = distinct !DISubprogram(name: "Set", linkageName: "_CSet:cpp_thunk.C.Main.76979a98dd94840d", scope: null, file: !66, line: 30, type: !71, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !95)
// CHECK:STDOUT: !92 = !DILocalVariable(arg: 1, scope: !91, type: !49)
// CHECK:STDOUT: !93 = !DILocalVariable(arg: 2, scope: !91, type: !49)
// CHECK:STDOUT: !94 = !DILocation(line: 30, column: 3, scope: !91)
// CHECK:STDOUT: !95 = !{!92, !93}
// CHECK:STDOUT: !96 = distinct !DISubprogram(name: "Get", linkageName: "_CGet:cpp_thunk.C.Main.76979a98dd94840d", scope: null, file: !66, line: 27, type: !71, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !100)
// CHECK:STDOUT: !97 = !DILocalVariable(arg: 1, scope: !96, type: !49)
// CHECK:STDOUT: !98 = !DILocalVariable(arg: 2, scope: !96, type: !49)
// CHECK:STDOUT: !99 = !DILocation(line: 27, column: 3, scope: !96)
// CHECK:STDOUT: !100 = !{!97, !98}
// CHECK:STDOUT: !101 = distinct !DISubprogram(name: "Set", linkageName: "_CSet:cpp_thunk.C.Main.c351d8e69292e85d", scope: null, file: !66, line: 30, type: !71, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !105)
// CHECK:STDOUT: !102 = !DILocalVariable(arg: 1, scope: !101, type: !49)
// CHECK:STDOUT: !103 = !DILocalVariable(arg: 2, scope: !101, type: !49)
// CHECK:STDOUT: !104 = !DILocation(line: 30, column: 3, scope: !101)
// CHECK:STDOUT: !105 = !{!102, !103}
// CHECK:STDOUT: !106 = distinct !DISubprogram(name: "Get", linkageName: "_CGet:cpp_thunk.C.Main.c351d8e69292e85d", scope: null, file: !66, line: 27, type: !71, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !110)
// CHECK:STDOUT: !107 = !DILocalVariable(arg: 1, scope: !106, type: !49)
// CHECK:STDOUT: !108 = !DILocalVariable(arg: 2, scope: !106, type: !49)
// CHECK:STDOUT: !109 = !DILocation(line: 27, column: 3, scope: !106)
// CHECK:STDOUT: !110 = !{!107, !108}
// CHECK:STDOUT: !111 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !66, line: 51, type: !34, spFlags: DISPFlagDefinition, unit: !67)
// CHECK:STDOUT: !112 = !DILocation(line: 52, column: 3, scope: !111)
// CHECK:STDOUT: !113 = !DILocation(line: 51, column: 1, scope: !111)
// CHECK:STDOUT: !114 = distinct !DISubprogram(name: "Set", linkageName: "_CSet.C.Main.76979a98dd94840d", scope: null, file: !66, line: 30, type: !71, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !122)
// CHECK:STDOUT: !115 = !DILocalVariable(arg: 1, scope: !114, type: !49)
// CHECK:STDOUT: !116 = !DILocalVariable(arg: 2, scope: !114, type: !49)
// CHECK:STDOUT: !119 = !DILocation(line: 31, column: 5, scope: !114)
// CHECK:STDOUT: !120 = !DILocation(line: 31, column: 14, scope: !114)
// CHECK:STDOUT: !121 = !DILocation(line: 30, column: 3, scope: !114)
// CHECK:STDOUT: !122 = !{!115, !116}
// CHECK:STDOUT: !123 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.C.Main.76979a98dd94840d", scope: null, file: !66, line: 27, type: !69, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !130)
// CHECK:STDOUT: !124 = !DILocalVariable(arg: 1, scope: !123, type: !49)
// CHECK:STDOUT: !128 = !DILocation(line: 28, column: 12, scope: !123)
// CHECK:STDOUT: !129 = !DILocation(line: 28, column: 5, scope: !123)
// CHECK:STDOUT: !130 = !{!124}
// CHECK:STDOUT: !131 = distinct !DISubprogram(name: "Set", linkageName: "_CSet.C.Main.c351d8e69292e85d", scope: null, file: !66, line: 30, type: !71, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !139)
// CHECK:STDOUT: !132 = !DILocalVariable(arg: 1, scope: !131, type: !49)
// CHECK:STDOUT: !133 = !DILocalVariable(arg: 2, scope: !131, type: !49)
// CHECK:STDOUT: !136 = !DILocation(line: 31, column: 5, scope: !131)
// CHECK:STDOUT: !137 = !DILocation(line: 31, column: 14, scope: !131)
// CHECK:STDOUT: !138 = !DILocation(line: 30, column: 3, scope: !131)
// CHECK:STDOUT: !139 = !{!132, !133}
// CHECK:STDOUT: !140 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.C.Main.c351d8e69292e85d", scope: null, file: !66, line: 27, type: !69, spFlags: DISPFlagDefinition, unit: !67, retainedNodes: !147)
// CHECK:STDOUT: !141 = !DILocalVariable(arg: 1, scope: !140, type: !49)
// CHECK:STDOUT: !145 = !DILocation(line: 28, column: 12, scope: !140)
// CHECK:STDOUT: !146 = !DILocation(line: 28, column: 5, scope: !140)
// CHECK:STDOUT: !147 = !{!141}
// CHECK:STDOUT: !148 = !{!"p1 _ZTSN6Carbon4Main1CINS0_1BEEE", !7, i64 0}
// CHECK:STDOUT: !149 = !{!148, !148, i64 0}
// CHECK:STDOUT:
