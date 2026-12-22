// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/export/extend_impl_method.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/export/extend_impl_method.carbon

// --- method.carbon
library "[[@TEST_NAME]]";

import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
  fn Set(ref self: Self, v: i32);
}

class Val {
  var v: i32;
  extend impl as HasGet {
    fn Get(self: Self) -> i32 { return self.v; }
    fn Set(ref self: Self, v: i32) { self.v = v; }
  }
}

inline Cpp '''
int SetThenGet() {
  Carbon::Val v;
  v.Set(3);
  return v.Get();
}
''';

fn Run() -> i32 {
  return Cpp.SetThenGet();
}


// --- own_member_first.carbon
library "[[@TEST_NAME]]";

import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

class Val {
  var v: i32;
  fn Get(self: Self) -> i32 { return self.v; }
  extend impl as HasGet {
    fn Get(self: Self) -> i32 { return self.v; }
  }
}

inline Cpp '''
int CallGet(Carbon::Val v) { return v.Get(); }
''';

// --- class_scope_alias_same_name.carbon
library "[[@TEST_NAME]]";

import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

class Val {
  var v: i32;
  alias Get = HasGet.Get;
}
impl Val as HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}

inline Cpp '''
int CallGet(Carbon::Val v) { return v.Get(); }
''';

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'method.carbon'
// CHECK:STDOUT: source_filename = "method.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %"class.Carbon::Main::Val" = type { i32 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define dso_local noundef i32 @_Z10SetThenGetv() #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v = alloca %"class.Carbon::Main::Val", align 4
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %v) #3
// CHECK:STDOUT:   call void @_ZNR6Carbon4Main3Val3SetEi(ptr noundef nonnull align 4 dereferenceable(4) %v, i32 noundef 3)
// CHECK:STDOUT:   %call = call noundef i32 @_ZNK6Carbon4Main3Val3GetEv(ptr noundef nonnull align 4 dereferenceable(4) %v)
// CHECK:STDOUT:   call void @llvm.lifetime.end.p0(ptr %v) #3
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZNR6Carbon4Main3Val3SetEi(ptr noundef nonnull align 4 dereferenceable(4) %this, i32 noundef %0) #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   %.addr = alloca i32, align 4
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !66
// CHECK:STDOUT:   store i32 %0, ptr %.addr, align 4, !tbaa !67
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CSet__carbon_thunk.Val.Main:HasGet.Main"(ptr noundef nonnull align 4 dereferenceable(4) %this1, ptr noundef nonnull align 4 dereferenceable(4) %.addr)
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main3Val3GetEv(ptr noundef nonnull align 4 dereferenceable(4) %this) #2 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !66
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CGet__carbon_thunk.Val.Main:HasGet.Main"(ptr noundef nonnull align 4 dereferenceable(4) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.end.p0(ptr captures(none)) #1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CGet.Val.Main:HasGet.Main"(ptr %self) #3 !dbg !32 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_44.1.v = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !37
// CHECK:STDOUT:   %.loc13_44.2 = load i32, ptr %.loc13_44.1.v, align 4, !dbg !37
// CHECK:STDOUT:   ret i32 %.loc13_44.2, !dbg !38
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @"_CSet.Val.Main:HasGet.Main"(ptr %self, i32 %v) #3 !dbg !40 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14.v = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !45
// CHECK:STDOUT:   store i32 %v, ptr %.loc14.v, align 4, !dbg !45
// CHECK:STDOUT:   ret void, !dbg !47
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CSet__carbon_thunk.Val.Main:HasGet.Main"(ptr noundef nonnull align 4 dereferenceable(4) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #4 !dbg !49 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14 = load i32, ptr %_, align 4, !dbg !52
// CHECK:STDOUT:   call void @"_CSet.Val.Main:HasGet.Main"(ptr %self, i32 %.loc14), !dbg !52
// CHECK:STDOUT:   ret void, !dbg !52
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CGet__carbon_thunk.Val.Main:HasGet.Main"(ptr noundef nonnull align 4 dereferenceable(4) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #4 !dbg !54 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Val.as.HasGet.impl.Get.call = call i32 @"_CGet.Val.Main:HasGet.Main"(ptr %self), !dbg !57
// CHECK:STDOUT:   store i32 %Val.as.HasGet.impl.Get.call, ptr %_, align 4, !dbg !57
// CHECK:STDOUT:   ret void, !dbg !57
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #3 !dbg !59 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %SetThenGet.call = call i32 @_Z10SetThenGetv(), !dbg !62
// CHECK:STDOUT:   ret i32 %SetThenGet.call, !dbg !63
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #2 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #3 = { nounwind }
// CHECK:STDOUT: attributes #4 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!23}
// CHECK:STDOUT: !llvm.module.flags = !{!68, !69, !70, !71, !6, !7}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!73}
// CHECK:STDOUT:
// CHECK:STDOUT: !0 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !1 = !{!"omnipotent char", !0, i64 0}
// CHECK:STDOUT: !2 = !{!"int", !1, i64 0}
// CHECK:STDOUT: !6 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !7 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !22 = !DIFile(filename: "method.carbon", directory: "")
// CHECK:STDOUT: !23 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !22, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !24 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !25 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !26 = !{!24, !25}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = !{null, !25, !24}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !30 = !{!24}
// CHECK:STDOUT: !31 = !DISubroutineType(types: !30)
// CHECK:STDOUT: !32 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Val.Main:HasGet.Main", scope: null, file: !22, line: 13, type: !27, spFlags: DISPFlagDefinition, unit: !23, retainedNodes: !39)
// CHECK:STDOUT: !33 = !DILocalVariable(arg: 1, scope: !32, type: !25)
// CHECK:STDOUT: !37 = !DILocation(line: 13, column: 40, scope: !32)
// CHECK:STDOUT: !38 = !DILocation(line: 13, column: 33, scope: !32)
// CHECK:STDOUT: !39 = !{!33}
// CHECK:STDOUT: !40 = distinct !DISubprogram(name: "Set", linkageName: "_CSet.Val.Main:HasGet.Main", scope: null, file: !22, line: 14, type: !29, spFlags: DISPFlagDefinition, unit: !23, retainedNodes: !48)
// CHECK:STDOUT: !41 = !DILocalVariable(arg: 1, scope: !40, type: !25)
// CHECK:STDOUT: !42 = !DILocalVariable(arg: 2, scope: !40, type: !24)
// CHECK:STDOUT: !45 = !DILocation(line: 14, column: 38, scope: !40)
// CHECK:STDOUT: !47 = !DILocation(line: 14, column: 5, scope: !40)
// CHECK:STDOUT: !48 = !{!41, !42}
// CHECK:STDOUT: !49 = distinct !DISubprogram(name: "Set__carbon_thunk", linkageName: "_CSet__carbon_thunk.Val.Main:HasGet.Main", scope: null, file: !22, line: 14, type: !29, spFlags: DISPFlagDefinition, unit: !23, retainedNodes: !53)
// CHECK:STDOUT: !50 = !DILocalVariable(arg: 1, scope: !49, type: !25)
// CHECK:STDOUT: !51 = !DILocalVariable(arg: 2, scope: !49, type: !24)
// CHECK:STDOUT: !52 = !DILocation(line: 14, column: 5, scope: !49)
// CHECK:STDOUT: !53 = !{!50, !51}
// CHECK:STDOUT: !54 = distinct !DISubprogram(name: "Get__carbon_thunk", linkageName: "_CGet__carbon_thunk.Val.Main:HasGet.Main", scope: null, file: !22, line: 13, type: !29, spFlags: DISPFlagDefinition, unit: !23, retainedNodes: !58)
// CHECK:STDOUT: !55 = !DILocalVariable(arg: 1, scope: !54, type: !25)
// CHECK:STDOUT: !56 = !DILocalVariable(arg: 2, scope: !54, type: !24)
// CHECK:STDOUT: !57 = !DILocation(line: 13, column: 5, scope: !54)
// CHECK:STDOUT: !58 = !{!55, !56}
// CHECK:STDOUT: !59 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !22, line: 26, type: !31, spFlags: DISPFlagDefinition, unit: !23)
// CHECK:STDOUT: !62 = !DILocation(line: 27, column: 10, scope: !59)
// CHECK:STDOUT: !63 = !DILocation(line: 27, column: 3, scope: !59)
// CHECK:STDOUT: !64 = !{!"any pointer", !1, i64 0}
// CHECK:STDOUT: !65 = !{!"p1 _ZTSN6Carbon4Main3ValE", !64, i64 0}
// CHECK:STDOUT: !66 = !{!65, !65, i64 0}
// CHECK:STDOUT: !67 = !{!2, !2, i64 0}
// CHECK:STDOUT: !68 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !69 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !70 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !71 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !72 = !{!"__libc_errno", !2, i64 0}
// CHECK:STDOUT: !73 = !{!72, !2, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'own_member_first.carbon'
// CHECK:STDOUT: source_filename = "own_member_first.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %"class.Carbon::Main::Val.0" = type { i32 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define dso_local noundef i32 @_Z7CallGetN6Carbon4Main3ValE(i32 %v.coerce) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v = alloca %"class.Carbon::Main::Val.0", align 4
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw %"class.Carbon::Main::Val.0", ptr %v, i32 0, i32 0
// CHECK:STDOUT:   store i32 %v.coerce, ptr %coerce.dive, align 4
// CHECK:STDOUT:   %call = call noundef i32 @_ZNK6Carbon4Main3Val3GetEv(ptr noundef nonnull align 4 dereferenceable(4) %v)
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main3Val3GetEv(ptr noundef nonnull align 4 dereferenceable(4) %this) #1 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !66
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_CGet__carbon_thunk.Val.Main(ptr noundef nonnull align 4 dereferenceable(4) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CGet.Val.Main(ptr %self) #2 !dbg !76 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc11_42.1.v = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !81
// CHECK:STDOUT:   %.loc11_42.2 = load i32, ptr %.loc11_42.1.v, align 4, !dbg !81
// CHECK:STDOUT:   ret i32 %.loc11_42.2, !dbg !82
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CGet.Val.Main:HasGet.Main"(ptr %self) #2 !dbg !84 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc13_44.1.v = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !89
// CHECK:STDOUT:   %.loc13_44.2 = load i32, ptr %.loc13_44.1.v, align 4, !dbg !89
// CHECK:STDOUT:   ret i32 %.loc13_44.2, !dbg !90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CGet__carbon_thunk.Val.Main(ptr noundef nonnull align 4 dereferenceable(4) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !92 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Val.Get.call = call i32 @_CGet.Val.Main(ptr %self), !dbg !95
// CHECK:STDOUT:   store i32 %Val.Get.call, ptr %_, align 4, !dbg !95
// CHECK:STDOUT:   ret void, !dbg !95
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!75}
// CHECK:STDOUT: !llvm.module.flags = !{!68, !69, !70, !71, !6, !7}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!73}
// CHECK:STDOUT:
// CHECK:STDOUT: !0 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !1 = !{!"omnipotent char", !0, i64 0}
// CHECK:STDOUT: !2 = !{!"int", !1, i64 0}
// CHECK:STDOUT: !6 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !7 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !24 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !25 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !26 = !{!24, !25}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = !{null, !25, !24}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !64 = !{!"any pointer", !1, i64 0}
// CHECK:STDOUT: !65 = !{!"p1 _ZTSN6Carbon4Main3ValE", !64, i64 0}
// CHECK:STDOUT: !66 = !{!65, !65, i64 0}
// CHECK:STDOUT: !68 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !69 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !70 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !71 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !72 = !{!"__libc_errno", !2, i64 0}
// CHECK:STDOUT: !73 = !{!72, !2, i64 0}
// CHECK:STDOUT: !74 = !DIFile(filename: "own_member_first.carbon", directory: "")
// CHECK:STDOUT: !75 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !74, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !76 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Val.Main", scope: null, file: !74, line: 11, type: !27, spFlags: DISPFlagDefinition, unit: !75, retainedNodes: !83)
// CHECK:STDOUT: !77 = !DILocalVariable(arg: 1, scope: !76, type: !25)
// CHECK:STDOUT: !81 = !DILocation(line: 11, column: 38, scope: !76)
// CHECK:STDOUT: !82 = !DILocation(line: 11, column: 31, scope: !76)
// CHECK:STDOUT: !83 = !{!77}
// CHECK:STDOUT: !84 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Val.Main:HasGet.Main", scope: null, file: !74, line: 13, type: !27, spFlags: DISPFlagDefinition, unit: !75, retainedNodes: !91)
// CHECK:STDOUT: !85 = !DILocalVariable(arg: 1, scope: !84, type: !25)
// CHECK:STDOUT: !89 = !DILocation(line: 13, column: 40, scope: !84)
// CHECK:STDOUT: !90 = !DILocation(line: 13, column: 33, scope: !84)
// CHECK:STDOUT: !91 = !{!85}
// CHECK:STDOUT: !92 = distinct !DISubprogram(name: "Get__carbon_thunk", linkageName: "_CGet__carbon_thunk.Val.Main", scope: null, file: !74, line: 11, type: !29, spFlags: DISPFlagDefinition, unit: !75, retainedNodes: !96)
// CHECK:STDOUT: !93 = !DILocalVariable(arg: 1, scope: !92, type: !25)
// CHECK:STDOUT: !94 = !DILocalVariable(arg: 2, scope: !92, type: !24)
// CHECK:STDOUT: !95 = !DILocation(line: 11, column: 3, scope: !92)
// CHECK:STDOUT: !96 = !{!93, !94}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'class_scope_alias_same_name.carbon'
// CHECK:STDOUT: source_filename = "class_scope_alias_same_name.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: %"class.Carbon::Main::Val.1" = type { i32 }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define dso_local noundef i32 @_Z7CallGetN6Carbon4Main3ValE(i32 %v.coerce) #0 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %v = alloca %"class.Carbon::Main::Val.1", align 4
// CHECK:STDOUT:   %coerce.dive = getelementptr inbounds nuw %"class.Carbon::Main::Val.1", ptr %v, i32 0, i32 0
// CHECK:STDOUT:   store i32 %v.coerce, ptr %coerce.dive, align 4
// CHECK:STDOUT:   %call = call noundef i32 @_ZNK6Carbon4Main3Val3GetEv(ptr noundef nonnull align 4 dereferenceable(4) %v)
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main3Val3GetEv(ptr noundef nonnull align 4 dereferenceable(4) %this) #1 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !66
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CGet__carbon_thunk.Val.Main:HasGet.Main"(ptr noundef nonnull align 4 dereferenceable(4) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @"_CGet.Val.Main:HasGet.Main"(ptr %self) #2 !dbg !99 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc14_42.1.v = getelementptr inbounds nuw { i32 }, ptr %self, i32 0, i32 0, !dbg !104
// CHECK:STDOUT:   %.loc14_42.2 = load i32, ptr %.loc14_42.1.v, align 4, !dbg !104
// CHECK:STDOUT:   ret i32 %.loc14_42.2, !dbg !105
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CGet__carbon_thunk.Val.Main:HasGet.Main"(ptr noundef nonnull align 4 dereferenceable(4) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !107 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Val.as.HasGet.impl.Get.call = call i32 @"_CGet.Val.Main:HasGet.Main"(ptr %self), !dbg !110
// CHECK:STDOUT:   store i32 %Val.as.HasGet.impl.Get.call, ptr %_, align 4, !dbg !110
// CHECK:STDOUT:   ret void, !dbg !110
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!98}
// CHECK:STDOUT: !llvm.module.flags = !{!68, !69, !70, !71, !6, !7}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!73}
// CHECK:STDOUT:
// CHECK:STDOUT: !0 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !1 = !{!"omnipotent char", !0, i64 0}
// CHECK:STDOUT: !2 = !{!"int", !1, i64 0}
// CHECK:STDOUT: !6 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !7 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !24 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !25 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !26 = !{!24, !25}
// CHECK:STDOUT: !27 = !DISubroutineType(types: !26)
// CHECK:STDOUT: !28 = !{null, !25, !24}
// CHECK:STDOUT: !29 = !DISubroutineType(types: !28)
// CHECK:STDOUT: !64 = !{!"any pointer", !1, i64 0}
// CHECK:STDOUT: !65 = !{!"p1 _ZTSN6Carbon4Main3ValE", !64, i64 0}
// CHECK:STDOUT: !66 = !{!65, !65, i64 0}
// CHECK:STDOUT: !68 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !69 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !70 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !71 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !72 = !{!"__libc_errno", !2, i64 0}
// CHECK:STDOUT: !73 = !{!72, !2, i64 0}
// CHECK:STDOUT: !97 = !DIFile(filename: "class_scope_alias_same_name.carbon", directory: "")
// CHECK:STDOUT: !98 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !97, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !99 = distinct !DISubprogram(name: "Get", linkageName: "_CGet.Val.Main:HasGet.Main", scope: null, file: !97, line: 14, type: !27, spFlags: DISPFlagDefinition, unit: !98, retainedNodes: !106)
// CHECK:STDOUT: !100 = !DILocalVariable(arg: 1, scope: !99, type: !25)
// CHECK:STDOUT: !104 = !DILocation(line: 14, column: 38, scope: !99)
// CHECK:STDOUT: !105 = !DILocation(line: 14, column: 31, scope: !99)
// CHECK:STDOUT: !106 = !{!100}
// CHECK:STDOUT: !107 = distinct !DISubprogram(name: "Get__carbon_thunk", linkageName: "_CGet__carbon_thunk.Val.Main:HasGet.Main", scope: null, file: !97, line: 14, type: !29, spFlags: DISPFlagDefinition, unit: !98, retainedNodes: !111)
// CHECK:STDOUT: !108 = !DILocalVariable(arg: 1, scope: !107, type: !25)
// CHECK:STDOUT: !109 = !DILocalVariable(arg: 2, scope: !107, type: !24)
// CHECK:STDOUT: !110 = !DILocation(line: 14, column: 3, scope: !107)
// CHECK:STDOUT: !111 = !{!108, !109}
// CHECK:STDOUT:
