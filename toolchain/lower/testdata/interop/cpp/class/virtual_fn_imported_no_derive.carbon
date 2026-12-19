// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions --share-cpp-ast
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/virtual_fn_imported_no_derive.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/virtual_fn_imported_no_derive.carbon

// --- animal.h
struct Animal {
  virtual auto sound() -> int { return 1; }
};

// --- animals.carbon
library "animals";

import Cpp library "animal.h";

base class Dog {
  extend base: Cpp.Animal;
  override fn sound(unused ref self) -> i32 { return 2; }
  virtual fn Legs(unused self) -> i32 { return 3; }
}

fn MakeAnimal() -> Cpp.Animal {
  return Cpp.Animal.Animal();
}

fn LegsOf(d: Dog*) -> i32 {
  return d->Legs();
}

// --- main.carbon
library "main";

import library "animals";

fn LegsHere(d: Dog*) -> i32 {
  return d->Legs();
}

fn Run() -> i32 {
  var d: Dog = {.base = MakeAnimal()};
  LegsHere(&d);
  return LegsOf(&d);
}

// --- caller.carbon
library "caller";

import library "animals";

fn LegsThere(d: Dog*) -> i32 {
  return d->Legs();
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'animals.carbon'
// CHECK:STDOUT: source_filename = "animals.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6Animal5soundEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6AnimalC2Ev = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV6Animal = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTVN6Carbon4Main3DogE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI6Animal = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS6Animal = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTIN6Carbon4Main3DogE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTSN6Carbon4Main3DogE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV6Animal = linkonce_odr dso_local constant { [3 x ptr] } { [3 x ptr] [ptr null, ptr @_ZTI6Animal, ptr @_ZN6Animal5soundEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main3DogE = linkonce_odr dso_local constant { [4 x ptr] } { [4 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main3DogE, ptr @_ZN6Carbon4Main3Dog5soundEv, ptr @_ZNK6Carbon4Main3Dog4LegsEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTI6Animal = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS6Animal }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv117__class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS6Animal = linkonce_odr dso_local constant [8 x i8] c"6Animal\00", comdat, align 1
// CHECK:STDOUT: @_ZTIN6Carbon4Main3DogE = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTSN6Carbon4Main3DogE, ptr @_ZTI6Animal }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv120__si_class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTSN6Carbon4Main3DogE = linkonce_odr dso_local constant [19 x i8] c"N6Carbon4Main3DogE\00", comdat, align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN6Animal5soundEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !109
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_Csound.Dog.Main(ptr %self) #1 !dbg !39 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !44
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CLegs.Dog.Main(ptr %self) #1 !dbg !46 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 3, !dbg !51
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr i32 @"_Csound:thunk:Animal.Cpp:Dog.Main"(ptr %self) #2 !dbg !53 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.sound.call = call i32 @_Csound.Dog.Main(ptr %self), !dbg !56
// CHECK:STDOUT:   ret i32 %Dog.sound.call, !dbg !56
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Dog.Main"(ptr %self) #2 !dbg !58 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b00f833bec096510(ptr %self), !dbg !60
// CHECK:STDOUT:   ret void, !dbg !60
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.9c05f9db4a727c5b:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !62 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_16.1.base = getelementptr inbounds nuw { [8 x i8] }, ptr %self, i32 0, i32 0, !dbg !64
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.69e30f078627be3b(ptr %.loc5_16.1.base), !dbg !64
// CHECK:STDOUT:   ret void, !dbg !64
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.169c0904546623bc:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !66 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_16.1.base = getelementptr inbounds nuw { [8 x i8] }, ptr %self, i32 0, i32 0, !dbg !68
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.69e30f078627be3b(ptr %.loc5_16.1.base), !dbg !68
// CHECK:STDOUT:   ret void, !dbg !68
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_Csound__carbon_thunk.Dog.Main(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !70 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.sound.call = call i32 @_Csound.Dog.Main(ptr %self), !dbg !73
// CHECK:STDOUT:   store i32 %Dog.sound.call, ptr %_, align 4, !dbg !73
// CHECK:STDOUT:   ret void, !dbg !73
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CLegs__carbon_thunk.Dog.Main(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !75 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.Legs.call = call i32 @_CLegs.Dog.Main(ptr %self), !dbg !78
// CHECK:STDOUT:   store i32 %Dog.Legs.call, ptr %_, align 4, !dbg !78
// CHECK:STDOUT:   ret void, !dbg !78
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeAnimal.Main(ptr sret([8 x i8]) %return) #1 !dbg !80 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_ZN6AnimalC1Ev.carbon_thunk.(ptr %return), !dbg !83
// CHECK:STDOUT:   ret void, !dbg !84
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6AnimalC1Ev.carbon_thunk.(ptr noundef %return) #4 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !109
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !109
// CHECK:STDOUT:   call void @_ZN6AnimalC2Ev(ptr noundef nonnull align 8 dereferenceable(8) %0) #1
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CLegsOf.Main(ptr %d) #1 !dbg !85 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.Legs.call.vtable = load ptr, ptr %d, align 8, !dbg !90
// CHECK:STDOUT:   %Dog.Legs.call = getelementptr ptr, ptr %Dog.Legs.call.vtable, i32 1, !dbg !90
// CHECK:STDOUT:   %Dog.Legs.call.memptr.virtualfn = load ptr, ptr %Dog.Legs.call, align 8, !dbg !90
// CHECK:STDOUT:   %Dog.Legs.call1 = call i32 %Dog.Legs.call.memptr.virtualfn(ptr %d), !dbg !90
// CHECK:STDOUT:   ret i32 %Dog.Legs.call1, !dbg !91
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.b00f833bec096510(ptr %t) #1 !dbg !93 {
// CHECK:STDOUT:   call void @"_COp.169c0904546623bc:core.SubobjectDestroy.Core"(ptr %t), !dbg !97
// CHECK:STDOUT:   ret void, !dbg !98
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.69e30f078627be3b(ptr %t) #1 !dbg !100 {
// CHECK:STDOUT:   ret void, !dbg !105
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZN6Carbon4Main3Dog5soundEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !113
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_Csound__carbon_thunk.Dog.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main3Dog4LegsEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !113
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_CLegs__carbon_thunk.Dog.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN6AnimalC2Ev(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #5 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !109
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   store ptr getelementptr inbounds inrange(-16, 8) (i8, ptr @_ZTV6Animal, i64 16), ptr %this1, align 8, !tbaa !111
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.69e30f078627be3b, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nounwind }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { inlinehint mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!28}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3, !4, !5, !11, !12}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!10}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !3 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !4 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !5 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !6 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !7 = !{!"omnipotent char", !6, i64 0}
// CHECK:STDOUT: !8 = !{!"int", !7, i64 0}
// CHECK:STDOUT: !9 = !{!"__libc_errno", !8, i64 0}
// CHECK:STDOUT: !10 = !{!9, !8, i64 0}
// CHECK:STDOUT: !11 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !12 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !19 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !27 = !DIFile(filename: "animals.carbon", directory: "")
// CHECK:STDOUT: !28 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !27, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !29 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !30 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !31 = !{!29, !30}
// CHECK:STDOUT: !32 = !DISubroutineType(types: !31)
// CHECK:STDOUT: !33 = !{null, !30}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !35 = !{null, !30, !29}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !37 = !{!30}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !39 = distinct !DISubprogram(name: "sound", linkageName: "_Csound.Dog.Main", scope: null, file: !27, line: 7, type: !32, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !45)
// CHECK:STDOUT: !40 = !DILocalVariable(arg: 1, scope: !39, type: !30)
// CHECK:STDOUT: !44 = !DILocation(line: 7, column: 47, scope: !39)
// CHECK:STDOUT: !45 = !{!40}
// CHECK:STDOUT: !46 = distinct !DISubprogram(name: "Legs", linkageName: "_CLegs.Dog.Main", scope: null, file: !27, line: 8, type: !32, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !52)
// CHECK:STDOUT: !47 = !DILocalVariable(arg: 1, scope: !46, type: !30)
// CHECK:STDOUT: !51 = !DILocation(line: 8, column: 41, scope: !46)
// CHECK:STDOUT: !52 = !{!47}
// CHECK:STDOUT: !53 = distinct !DISubprogram(name: "sound", linkageName: "_Csound:thunk:Animal.Cpp:Dog.Main", scope: null, file: !27, line: 7, type: !32, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !57)
// CHECK:STDOUT: !54 = !DILocalVariable(arg: 1, scope: !53, type: !30)
// CHECK:STDOUT: !56 = !DILocation(line: 7, column: 3, scope: !53)
// CHECK:STDOUT: !57 = !{!54}
// CHECK:STDOUT: !58 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.Dog.Main", scope: null, file: !27, line: 5, type: !34, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !61)
// CHECK:STDOUT: !59 = !DILocalVariable(arg: 1, scope: !58, type: !30)
// CHECK:STDOUT: !60 = !DILocation(line: 5, column: 1, scope: !58)
// CHECK:STDOUT: !61 = !{!59}
// CHECK:STDOUT: !62 = distinct !DISubprogram(name: "Op", linkageName: "_COp.9c05f9db4a727c5b:core.SubobjectDestroy.Core", scope: null, file: !27, line: 5, type: !34, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !65)
// CHECK:STDOUT: !63 = !DILocalVariable(arg: 1, scope: !62, type: !30)
// CHECK:STDOUT: !64 = !DILocation(line: 5, column: 1, scope: !62)
// CHECK:STDOUT: !65 = !{!63}
// CHECK:STDOUT: !66 = distinct !DISubprogram(name: "Op", linkageName: "_COp.169c0904546623bc:core.SubobjectDestroy.Core", scope: null, file: !27, line: 5, type: !34, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !69)
// CHECK:STDOUT: !67 = !DILocalVariable(arg: 1, scope: !66, type: !30)
// CHECK:STDOUT: !68 = !DILocation(line: 5, column: 1, scope: !66)
// CHECK:STDOUT: !69 = !{!67}
// CHECK:STDOUT: !70 = distinct !DISubprogram(name: "sound__carbon_thunk", linkageName: "_Csound__carbon_thunk.Dog.Main", scope: null, file: !27, line: 7, type: !36, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !74)
// CHECK:STDOUT: !71 = !DILocalVariable(arg: 1, scope: !70, type: !30)
// CHECK:STDOUT: !72 = !DILocalVariable(arg: 2, scope: !70, type: !29)
// CHECK:STDOUT: !73 = !DILocation(line: 7, column: 3, scope: !70)
// CHECK:STDOUT: !74 = !{!71, !72}
// CHECK:STDOUT: !75 = distinct !DISubprogram(name: "Legs__carbon_thunk", linkageName: "_CLegs__carbon_thunk.Dog.Main", scope: null, file: !27, line: 8, type: !36, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !79)
// CHECK:STDOUT: !76 = !DILocalVariable(arg: 1, scope: !75, type: !30)
// CHECK:STDOUT: !77 = !DILocalVariable(arg: 2, scope: !75, type: !29)
// CHECK:STDOUT: !78 = !DILocation(line: 8, column: 3, scope: !75)
// CHECK:STDOUT: !79 = !{!76, !77}
// CHECK:STDOUT: !80 = distinct !DISubprogram(name: "MakeAnimal", linkageName: "_CMakeAnimal.Main", scope: null, file: !27, line: 11, type: !38, spFlags: DISPFlagDefinition, unit: !28)
// CHECK:STDOUT: !83 = !DILocation(line: 12, column: 10, scope: !80)
// CHECK:STDOUT: !84 = !DILocation(line: 12, column: 3, scope: !80)
// CHECK:STDOUT: !85 = distinct !DISubprogram(name: "LegsOf", linkageName: "_CLegsOf.Main", scope: null, file: !27, line: 15, type: !32, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !92)
// CHECK:STDOUT: !86 = !DILocalVariable(arg: 1, scope: !85, type: !30)
// CHECK:STDOUT: !90 = !DILocation(line: 16, column: 10, scope: !85)
// CHECK:STDOUT: !91 = !DILocation(line: 16, column: 3, scope: !85)
// CHECK:STDOUT: !92 = !{!86}
// CHECK:STDOUT: !93 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.b00f833bec096510", scope: null, file: !19, line: 32, type: !34, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !99)
// CHECK:STDOUT: !94 = !DILocalVariable(arg: 1, scope: !93, type: !30)
// CHECK:STDOUT: !97 = !DILocation(line: 34, column: 5, scope: !93)
// CHECK:STDOUT: !98 = !DILocation(line: 32, column: 1, scope: !93)
// CHECK:STDOUT: !99 = !{!94}
// CHECK:STDOUT: !100 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.69e30f078627be3b", scope: null, file: !19, line: 32, type: !34, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !106)
// CHECK:STDOUT: !101 = !DILocalVariable(arg: 1, scope: !100, type: !30)
// CHECK:STDOUT: !105 = !DILocation(line: 32, column: 1, scope: !100)
// CHECK:STDOUT: !106 = !{!101}
// CHECK:STDOUT: !107 = !{!"any pointer", !7, i64 0}
// CHECK:STDOUT: !108 = !{!"p1 _ZTS6Animal", !107, i64 0}
// CHECK:STDOUT: !109 = !{!108, !108, i64 0}
// CHECK:STDOUT: !110 = !{!"vtable pointer", !6, i64 0}
// CHECK:STDOUT: !111 = !{!110, !110, i64 0}
// CHECK:STDOUT: !112 = !{!"p1 _ZTSN6Carbon4Main3DogE", !107, i64 0}
// CHECK:STDOUT: !113 = !{!112, !112, i64 0}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'main.carbon'
// CHECK:STDOUT: source_filename = "main.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6Animal5soundEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV6Animal = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTVN6Carbon4Main3DogE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI6Animal = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS6Animal = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTIN6Carbon4Main3DogE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTSN6Carbon4Main3DogE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV6Animal = linkonce_odr dso_local constant { [3 x ptr] } { [3 x ptr] [ptr null, ptr @_ZTI6Animal, ptr @_ZN6Animal5soundEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main3DogE = linkonce_odr dso_local constant { [4 x ptr] } { [4 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main3DogE, ptr @_ZN6Carbon4Main3Dog5soundEv, ptr @_ZNK6Carbon4Main3Dog4LegsEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTI6Animal = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS6Animal }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv117__class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS6Animal = linkonce_odr dso_local constant [8 x i8] c"6Animal\00", comdat, align 1
// CHECK:STDOUT: @_ZTIN6Carbon4Main3DogE = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTSN6Carbon4Main3DogE, ptr @_ZTI6Animal }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv120__si_class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTSN6Carbon4Main3DogE = linkonce_odr dso_local constant [19 x i8] c"N6Carbon4Main3DogE\00", comdat, align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CLegsHere.Main(ptr %d) #0 !dbg !120 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.Legs.call.vtable = load ptr, ptr %d, align 8, !dbg !125
// CHECK:STDOUT:   %Dog.Legs.call = getelementptr ptr, ptr %Dog.Legs.call.vtable, i32 1, !dbg !125
// CHECK:STDOUT:   %Dog.Legs.call.memptr.virtualfn = load ptr, ptr %Dog.Legs.call, align 8, !dbg !125
// CHECK:STDOUT:   %Dog.Legs.call1 = call i32 %Dog.Legs.call.memptr.virtualfn(ptr %d), !dbg !125
// CHECK:STDOUT:   ret i32 %Dog.Legs.call1, !dbg !126
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN6Animal5soundEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #1 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !109
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CLegs.Dog.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !128 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %d.var = alloca { [8 x i8] }, align 8, !dbg !131
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %d.var), !dbg !131
// CHECK:STDOUT:   %.loc10_37.1.base = getelementptr inbounds nuw { [8 x i8] }, ptr %d.var, i32 0, i32 0, !dbg !132
// CHECK:STDOUT:   call void @_CMakeAnimal.Main(ptr %.loc10_37.1.base), !dbg !133
// CHECK:STDOUT:   %.loc10_37.7.base = getelementptr inbounds nuw { [8 x i8] }, ptr %d.var, i32 0, i32 0, !dbg !132
// CHECK:STDOUT:   %.loc10_37.8.vptr = getelementptr inbounds nuw [8 x i8], ptr %.loc10_37.7.base, i32 0, i32 0, !dbg !132
// CHECK:STDOUT:   store ptr getelementptr inbounds inrange(-16, 16) (i8, ptr @_ZTVN6Carbon4Main3DogE, i64 16), ptr %.loc10_37.8.vptr, align 8, !dbg !132
// CHECK:STDOUT:   %LegsHere.call = call i32 @_CLegsHere.Main(ptr %d.var), !dbg !137
// CHECK:STDOUT:   %LegsOf.call = call i32 @_CLegsOf.Main(ptr %d.var), !dbg !140
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b00f833bec096510(ptr %d.var), !dbg !131
// CHECK:STDOUT:   ret i32 %LegsOf.call, !dbg !141
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakeAnimal.Main(ptr sret([8 x i8]))
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @"_Csound:thunk:Animal.Cpp:Dog.Main"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Dog.Main"(ptr %self) #2 !dbg !142 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b00f833bec096510(ptr %self), !dbg !144
// CHECK:STDOUT:   ret void, !dbg !144
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.9c05f9db4a727c5b:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !146 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.base = getelementptr inbounds nuw { [8 x i8] }, ptr %self, i32 0, i32 0, !dbg !148
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.69e30f078627be3b(ptr %.1.base), !dbg !148
// CHECK:STDOUT:   ret void, !dbg !148
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.169c0904546623bc:core.SubobjectDestroy.Core"(ptr %self) #0 !dbg !150 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.base = getelementptr inbounds nuw { [8 x i8] }, ptr %self, i32 0, i32 0, !dbg !152
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.69e30f078627be3b(ptr %.1.base), !dbg !152
// CHECK:STDOUT:   ret void, !dbg !152
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_Csound__carbon_thunk.Dog.Main(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !154 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.sound.call = call i32 @_Csound.Dog.Main(ptr %self), !dbg !158
// CHECK:STDOUT:   store i32 %Dog.sound.call, ptr %_, align 4, !dbg !157
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_Csound.Dog.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CLegs__carbon_thunk.Dog.Main(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !160 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.Legs.call = call i32 @_CLegs.Dog.Main(ptr %self), !dbg !164
// CHECK:STDOUT:   store i32 %Dog.Legs.call, ptr %_, align 4, !dbg !163
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CLegsOf.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.b00f833bec096510(ptr %t) #0 !dbg !166 {
// CHECK:STDOUT:   call void @"_COp.169c0904546623bc:core.SubobjectDestroy.Core"(ptr %t), !dbg !170
// CHECK:STDOUT:   ret void, !dbg !171
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.69e30f078627be3b(ptr %t) #0 !dbg !173 {
// CHECK:STDOUT:   ret void, !dbg !178
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZN6Carbon4Main3Dog5soundEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #5 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !113
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_Csound__carbon_thunk.Dog.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main3Dog4LegsEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #5 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !113
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_CLegs__carbon_thunk.Dog.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.b00f833bec096510, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.69e30f078627be3b, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #5 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!117}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3, !4, !5, !11, !12}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!10}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !3 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !4 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !5 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !6 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !7 = !{!"omnipotent char", !6, i64 0}
// CHECK:STDOUT: !8 = !{!"int", !7, i64 0}
// CHECK:STDOUT: !9 = !{!"__libc_errno", !8, i64 0}
// CHECK:STDOUT: !10 = !{!9, !8, i64 0}
// CHECK:STDOUT: !11 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !12 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !19 = !DIFile(filename: "min_prelude/parts/destroy.carbon", directory: "")
// CHECK:STDOUT: !27 = !DIFile(filename: "animals.carbon", directory: "")
// CHECK:STDOUT: !29 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !30 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !31 = !{!29, !30}
// CHECK:STDOUT: !32 = !DISubroutineType(types: !31)
// CHECK:STDOUT: !33 = !{null, !30}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !35 = !{null, !30, !29}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !107 = !{!"any pointer", !7, i64 0}
// CHECK:STDOUT: !108 = !{!"p1 _ZTS6Animal", !107, i64 0}
// CHECK:STDOUT: !109 = !{!108, !108, i64 0}
// CHECK:STDOUT: !112 = !{!"p1 _ZTSN6Carbon4Main3DogE", !107, i64 0}
// CHECK:STDOUT: !113 = !{!112, !112, i64 0}
// CHECK:STDOUT: !116 = !DIFile(filename: "main.carbon", directory: "")
// CHECK:STDOUT: !117 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !116, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !118 = !{!29}
// CHECK:STDOUT: !119 = !DISubroutineType(types: !118)
// CHECK:STDOUT: !120 = distinct !DISubprogram(name: "LegsHere", linkageName: "_CLegsHere.Main", scope: null, file: !116, line: 5, type: !32, spFlags: DISPFlagDefinition, unit: !117, retainedNodes: !127)
// CHECK:STDOUT: !121 = !DILocalVariable(arg: 1, scope: !120, type: !30)
// CHECK:STDOUT: !125 = !DILocation(line: 6, column: 10, scope: !120)
// CHECK:STDOUT: !126 = !DILocation(line: 6, column: 3, scope: !120)
// CHECK:STDOUT: !127 = !{!121}
// CHECK:STDOUT: !128 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !116, line: 9, type: !119, spFlags: DISPFlagDefinition, unit: !117)
// CHECK:STDOUT: !131 = !DILocation(line: 10, column: 3, scope: !128)
// CHECK:STDOUT: !132 = !DILocation(line: 10, column: 16, scope: !128)
// CHECK:STDOUT: !133 = !DILocation(line: 10, column: 25, scope: !128)
// CHECK:STDOUT: !137 = !DILocation(line: 11, column: 3, scope: !128)
// CHECK:STDOUT: !140 = !DILocation(line: 12, column: 10, scope: !128)
// CHECK:STDOUT: !141 = !DILocation(line: 12, column: 3, scope: !128)
// CHECK:STDOUT: !142 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.Dog.Main", scope: null, file: !27, line: 5, type: !34, spFlags: DISPFlagDefinition, unit: !117, retainedNodes: !145)
// CHECK:STDOUT: !143 = !DILocalVariable(arg: 1, scope: !142, type: !30)
// CHECK:STDOUT: !144 = !DILocation(line: 5, column: 1, scope: !142)
// CHECK:STDOUT: !145 = !{!143}
// CHECK:STDOUT: !146 = distinct !DISubprogram(name: "Op", linkageName: "_COp.9c05f9db4a727c5b:core.SubobjectDestroy.Core", scope: null, file: !27, line: 5, type: !34, spFlags: DISPFlagDefinition, unit: !117, retainedNodes: !149)
// CHECK:STDOUT: !147 = !DILocalVariable(arg: 1, scope: !146, type: !30)
// CHECK:STDOUT: !148 = !DILocation(line: 5, column: 1, scope: !146)
// CHECK:STDOUT: !149 = !{!147}
// CHECK:STDOUT: !150 = distinct !DISubprogram(name: "Op", linkageName: "_COp.169c0904546623bc:core.SubobjectDestroy.Core", scope: null, file: !27, line: 5, type: !34, spFlags: DISPFlagDefinition, unit: !117, retainedNodes: !153)
// CHECK:STDOUT: !151 = !DILocalVariable(arg: 1, scope: !150, type: !30)
// CHECK:STDOUT: !152 = !DILocation(line: 5, column: 1, scope: !150)
// CHECK:STDOUT: !153 = !{!151}
// CHECK:STDOUT: !154 = distinct !DISubprogram(name: "sound__carbon_thunk", linkageName: "_Csound__carbon_thunk.Dog.Main", scope: null, file: !116, type: !36, spFlags: DISPFlagDefinition, unit: !117, retainedNodes: !159)
// CHECK:STDOUT: !155 = !DILocalVariable(arg: 1, scope: !154, type: !30)
// CHECK:STDOUT: !156 = !DILocalVariable(arg: 2, scope: !154, type: !29)
// CHECK:STDOUT: !157 = !DILocation(line: 0, scope: !154)
// CHECK:STDOUT: !158 = !DILocation(line: 4294967295, scope: !154)
// CHECK:STDOUT: !159 = !{!155, !156}
// CHECK:STDOUT: !160 = distinct !DISubprogram(name: "Legs__carbon_thunk", linkageName: "_CLegs__carbon_thunk.Dog.Main", scope: null, file: !116, type: !36, spFlags: DISPFlagDefinition, unit: !117, retainedNodes: !165)
// CHECK:STDOUT: !161 = !DILocalVariable(arg: 1, scope: !160, type: !30)
// CHECK:STDOUT: !162 = !DILocalVariable(arg: 2, scope: !160, type: !29)
// CHECK:STDOUT: !163 = !DILocation(line: 0, scope: !160)
// CHECK:STDOUT: !164 = !DILocation(line: 4294967295, scope: !160)
// CHECK:STDOUT: !165 = !{!161, !162}
// CHECK:STDOUT: !166 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.b00f833bec096510", scope: null, file: !19, line: 32, type: !34, spFlags: DISPFlagDefinition, unit: !117, retainedNodes: !172)
// CHECK:STDOUT: !167 = !DILocalVariable(arg: 1, scope: !166, type: !30)
// CHECK:STDOUT: !170 = !DILocation(line: 34, column: 5, scope: !166)
// CHECK:STDOUT: !171 = !DILocation(line: 32, column: 1, scope: !166)
// CHECK:STDOUT: !172 = !{!167}
// CHECK:STDOUT: !173 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.69e30f078627be3b", scope: null, file: !19, line: 32, type: !34, spFlags: DISPFlagDefinition, unit: !117, retainedNodes: !179)
// CHECK:STDOUT: !174 = !DILocalVariable(arg: 1, scope: !173, type: !30)
// CHECK:STDOUT: !178 = !DILocation(line: 32, column: 1, scope: !173)
// CHECK:STDOUT: !179 = !{!174}
// CHECK:STDOUT:
// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'caller.carbon'
// CHECK:STDOUT: source_filename = "caller.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6Animal5soundEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTV6Animal = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI6Animal = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS6Animal = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV6Animal = linkonce_odr dso_local constant { [3 x ptr] } { [3 x ptr] [ptr null, ptr @_ZTI6Animal, ptr @_ZN6Animal5soundEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTI6Animal = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS6Animal }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv117__class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS6Animal = linkonce_odr dso_local constant [8 x i8] c"6Animal\00", comdat, align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CLegsThere.Main(ptr %d) #0 !dbg !182 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.Legs.call.vtable = load ptr, ptr %d, align 8, !dbg !187
// CHECK:STDOUT:   %Dog.Legs.call = getelementptr ptr, ptr %Dog.Legs.call.vtable, i32 1, !dbg !187
// CHECK:STDOUT:   %Dog.Legs.call.memptr.virtualfn = load ptr, ptr %Dog.Legs.call, align 8, !dbg !187
// CHECK:STDOUT:   %Dog.Legs.call1 = call i32 %Dog.Legs.call.memptr.virtualfn(ptr %d), !dbg !187
// CHECK:STDOUT:   ret i32 %Dog.Legs.call1, !dbg !188
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN6Animal5soundEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #1 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !109
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CLegs.Dog.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!181}
// CHECK:STDOUT: !llvm.module.flags = !{!2, !3, !4, !5, !11, !12}
// CHECK:STDOUT: !llvm.errno.tbaa = !{!10}
// CHECK:STDOUT:
// CHECK:STDOUT: !2 = !{i32 2, !"debugger-tuning", !"gdb"}
// CHECK:STDOUT: !3 = !{i32 8, !"PIC Level", i32 2}
// CHECK:STDOUT: !4 = !{i32 7, !"PIE Level", i32 2}
// CHECK:STDOUT: !5 = !{i32 7, !"uwtable", i32 2}
// CHECK:STDOUT: !6 = !{!"Simple C++ TBAA"}
// CHECK:STDOUT: !7 = !{!"omnipotent char", !6, i64 0}
// CHECK:STDOUT: !8 = !{!"int", !7, i64 0}
// CHECK:STDOUT: !9 = !{!"__libc_errno", !8, i64 0}
// CHECK:STDOUT: !10 = !{!9, !8, i64 0}
// CHECK:STDOUT: !11 = !{i32 7, !"Dwarf Version", i32 5}
// CHECK:STDOUT: !12 = !{i32 2, !"Debug Info Version", i32 3}
// CHECK:STDOUT: !29 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !30 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !31 = !{!29, !30}
// CHECK:STDOUT: !32 = !DISubroutineType(types: !31)
// CHECK:STDOUT: !107 = !{!"any pointer", !7, i64 0}
// CHECK:STDOUT: !108 = !{!"p1 _ZTS6Animal", !107, i64 0}
// CHECK:STDOUT: !109 = !{!108, !108, i64 0}
// CHECK:STDOUT: !180 = !DIFile(filename: "caller.carbon", directory: "")
// CHECK:STDOUT: !181 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !180, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !182 = distinct !DISubprogram(name: "LegsThere", linkageName: "_CLegsThere.Main", scope: null, file: !180, line: 5, type: !32, spFlags: DISPFlagDefinition, unit: !181, retainedNodes: !189)
// CHECK:STDOUT: !183 = !DILocalVariable(arg: 1, scope: !182, type: !30)
// CHECK:STDOUT: !187 = !DILocation(line: 6, column: 10, scope: !182)
// CHECK:STDOUT: !188 = !DILocation(line: 6, column: 3, scope: !182)
// CHECK:STDOUT: !189 = !{!183}
// CHECK:STDOUT:
