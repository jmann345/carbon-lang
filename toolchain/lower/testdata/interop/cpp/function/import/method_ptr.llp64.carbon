// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
// EXTRA-ARGS: --target=x86_64-pc-windows-msvc --clang-arg=-fno-PIE
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/function/import/method_ptr.llp64.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/function/import/method_ptr.llp64.carbon

// In the Microsoft C++ ABI, a pointer to a member function has the size of a
// pointer for a class without bases, and is larger for some others.
// TODO: Give it the size that C++ gives it for these, too.

// --- method_ptr.carbon

library "[[@TEST_NAME]]";

import Cpp inline '''c++
struct Single { int F() const; };
using SinglePtr = int (Single::*)() const;
SinglePtr GetSingle();
void TakeSingle(SinglePtr);

template <typename T> struct Box { T value; T Get() const { return value; } };
using BoxPtr = int (Box<int>::*)() const;
''';

fn CopySingle() {
  var p: Cpp.SinglePtr = Cpp.GetSingle();
  Cpp.TakeSingle(p);
}

// The type of `p` is the first use of `Box<int>`.
fn FirstUseOfTemplate(var unused p: Cpp.BoxPtr) {}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'method_ptr.carbon'
// CHECK:STDOUT: source_filename = "method_ptr.carbon"
// CHECK:STDOUT: target datalayout = "e-m:w-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-pc-windows-msvc19.33.0"
// CHECK:STDOUT:
// CHECK:STDOUT: $"??_C@_0EM@GINFGKJA@carbon?3?5C?$CL?$CL?5exception?5escaped?5in@" = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $"??_C@_0EN@PBOGIOHD@carbon?3?5C?$CL?$CL?5exception?5escaped?5in@" = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @"??_C@_0EM@GINFGKJA@carbon?3?5C?$CL?$CL?5exception?5escaped?5in@" = linkonce_odr dso_local unnamed_addr constant [76 x i8] c"carbon: C++ exception escaped into Carbon through `GetSingle`; terminating\0A\00", comdat, align 16
// CHECK:STDOUT: @"??_C@_0EN@PBOGIOHD@carbon?3?5C?$CL?$CL?5exception?5escaped?5in@" = linkonce_odr dso_local unnamed_addr constant [77 x i8] c"carbon: C++ exception escaped into Carbon through `TakeSingle`; terminating\0A\00", comdat, align 16
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CCopySingle.Main() #0 !dbg !13 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %p.var = alloca ptr, align 8, !dbg !14
// CHECK:STDOUT:   %.loc16_18.2.temp = alloca ptr, align 8, !dbg !17
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %p.var), !dbg !14
// CHECK:STDOUT:   call void @"?GetSingle@@YAP8Single@@EBAHXZXZ.carbon_thunk."(ptr %p.var), !dbg !15
// CHECK:STDOUT:   %.loc16_18.1 = load ptr, ptr %p.var, align 8, !dbg !17
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %.loc16_18.2.temp), !dbg !17
// CHECK:STDOUT:   store ptr %.loc16_18.1, ptr %.loc16_18.2.temp, align 8, !dbg !17
// CHECK:STDOUT:   call void @"?TakeSingle@@YAXP8Single@@EBAHXZ@Z.carbon_thunk._"(ptr %.loc16_18.2.temp), !dbg !18
// CHECK:STDOUT:   ret void, !dbg !19
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @"?GetSingle@@YAP8Single@@EBAHXZXZ.carbon_thunk."(ptr noundef %return) #1 personality ptr @__CxxFrameHandler3 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8
// CHECK:STDOUT:   %call = invoke ptr @"?GetSingle@@YAP8Single@@EBAHXZXZ"()
// CHECK:STDOUT:           to label %invoke.cont unwind label %catch.dispatch
// CHECK:STDOUT:
// CHECK:STDOUT: catch.dispatch:                                   ; preds = %entry
// CHECK:STDOUT:   %1 = catchswitch within none [label %catch] unwind label %terminate
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %catch.dispatch
// CHECK:STDOUT:   %2 = catchpad within %1 [ptr null, i32 64, ptr null]
// CHECK:STDOUT:   %call1 = call noundef i32 @write(i32 noundef 2, ptr noundef @"??_C@_0EM@GINFGKJA@carbon?3?5C?$CL?$CL?5exception?5escaped?5in@", i64 noundef 75) #0 [ "funclet"(token %2) ]
// CHECK:STDOUT:   invoke void @_CxxThrowException(ptr null, ptr null) #5 [ "funclet"(token %2) ]
// CHECK:STDOUT:           to label %unreachable unwind label %terminate
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   store ptr %call, ptr %0, align 8
// CHECK:STDOUT:   br label %try.cont
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate:                                        ; preds = %catch, %catch.dispatch
// CHECK:STDOUT:   %3 = cleanuppad within none []
// CHECK:STDOUT:   call void @__std_terminate() #6 [ "funclet"(token %3) ]
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @"?TakeSingle@@YAXP8Single@@EBAHXZ@Z.carbon_thunk._"(ptr noundef %0) #1 personality ptr @__CxxFrameHandler3 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %0, ptr %.addr, align 8
// CHECK:STDOUT:   %1 = load ptr, ptr %.addr, align 8
// CHECK:STDOUT:   %2 = load ptr, ptr %1, align 8
// CHECK:STDOUT:   invoke void @"?TakeSingle@@YAXP8Single@@EBAHXZ@Z"(ptr %2)
// CHECK:STDOUT:           to label %invoke.cont unwind label %catch.dispatch
// CHECK:STDOUT:
// CHECK:STDOUT: catch.dispatch:                                   ; preds = %entry
// CHECK:STDOUT:   %3 = catchswitch within none [label %catch] unwind label %terminate
// CHECK:STDOUT:
// CHECK:STDOUT: catch:                                            ; preds = %catch.dispatch
// CHECK:STDOUT:   %4 = catchpad within %3 [ptr null, i32 64, ptr null]
// CHECK:STDOUT:   %call = call noundef i32 @write(i32 noundef 2, ptr noundef @"??_C@_0EN@PBOGIOHD@carbon?3?5C?$CL?$CL?5exception?5escaped?5in@", i64 noundef 76) #0 [ "funclet"(token %4) ]
// CHECK:STDOUT:   invoke void @_CxxThrowException(ptr null, ptr null) #5 [ "funclet"(token %4) ]
// CHECK:STDOUT:           to label %unreachable unwind label %terminate
// CHECK:STDOUT:
// CHECK:STDOUT: invoke.cont:                                      ; preds = %entry
// CHECK:STDOUT:   br label %try.cont
// CHECK:STDOUT:
// CHECK:STDOUT: try.cont:                                         ; preds = %invoke.cont
// CHECK:STDOUT:   ret void
// CHECK:STDOUT:
// CHECK:STDOUT: unreachable:                                      ; preds = %catch
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT:
// CHECK:STDOUT: terminate:                                        ; preds = %catch, %catch.dispatch
// CHECK:STDOUT:   %5 = cleanuppad within none []
// CHECK:STDOUT:   call void @__std_terminate() #6 [ "funclet"(token %5) ]
// CHECK:STDOUT:   unreachable
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CFirstUseOfTemplate.Main(ptr %p) #0 !dbg !20 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !24
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #2
// CHECK:STDOUT:
// CHECK:STDOUT: declare dso_local ptr @"?GetSingle@@YAP8Single@@EBAHXZXZ"() #3
// CHECK:STDOUT:
// CHECK:STDOUT: declare dso_local i32 @__CxxFrameHandler3(...)
// CHECK:STDOUT:
// CHECK:STDOUT: declare dso_local void @__std_terminate()
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: declare dso_local noundef i32 @write(i32 noundef, ptr noundef, i64 noundef) #4
// CHECK:STDOUT:
// CHECK:STDOUT: declare dso_local void @_CxxThrowException(ptr, ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare dso_local void @"?TakeSingle@@YAXP8Single@@EBAHXZ@Z"(ptr) #3
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @llvm.lifetime.start.p0, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__CxxFrameHandler3, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @__std_terminate, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @write, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CxxThrowException, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #3 = { "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { noreturn }
// CHECK:STDOUT: attributes #6 = { noreturn nounwind }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!1, !7}
// CHECK:STDOUT: !llvm.module.flags = !{!5, !26, !27, !28, !4}
// CHECK:STDOUT:
// CHECK:STDOUT: !0 = !DIFile(filename: "<carbon Cpp imports>", directory: "")
// CHECK:STDOUT: !1 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus_14, file: !0, isOptimized: true, runtimeVersion: 0, emissionKind: NoDebug, splitDebugInlining: false, nameTableKind: None)
// CHECK:STDOUT: !4 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !5 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !6 = !DIFile(filename: "method_ptr.carbon", directory: "")
// CHECK:STDOUT: !7 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !6, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !8 = !{null}
// CHECK:STDOUT: !9 = !DISubroutineType(types: !8)
// CHECK:STDOUT: !10 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !11 = !{null, !10}
// CHECK:STDOUT: !12 = !DISubroutineType(types: !11)
// CHECK:STDOUT: !13 = distinct !DISubprogram(name: "CopySingle", linkageName: "_CCopySingle.Main", scope: null, file: !6, line: 14, type: !9, spFlags: DISPFlagDefinition, unit: !7)
// CHECK:STDOUT: !14 = !DILocation(line: 15, column: 3, scope: !13)
// CHECK:STDOUT: !15 = !DILocation(line: 15, column: 26, scope: !13)
// CHECK:STDOUT: !17 = !DILocation(line: 16, column: 18, scope: !13)
// CHECK:STDOUT: !18 = !DILocation(line: 16, column: 3, scope: !13)
// CHECK:STDOUT: !19 = !DILocation(line: 14, column: 1, scope: !13)
// CHECK:STDOUT: !20 = distinct !DISubprogram(name: "FirstUseOfTemplate", linkageName: "_CFirstUseOfTemplate.Main", scope: null, file: !6, line: 20, type: !12, spFlags: DISPFlagDefinition, unit: !7, retainedNodes: !25)
// CHECK:STDOUT: !21 = !DILocalVariable(arg: 1, scope: !20, type: !10)
// CHECK:STDOUT: !24 = !DILocation(line: 20, column: 1, scope: !20)
// CHECK:STDOUT: !25 = !{!21}
// CHECK:STDOUT: !26 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !27 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !28 = !{i32 1, !"MaxTLSAlign", i32 65536}
// CHECK:STDOUT:
