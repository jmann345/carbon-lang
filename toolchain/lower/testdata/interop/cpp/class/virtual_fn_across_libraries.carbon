// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/int.carbon
// EXTRA-ARGS: --clang-arg=-fno-exceptions --share-cpp-ast
//
// AUTOUPDATE
// TIP: To test this file alone, run:
// TIP:   bazel test //toolchain/testing:file_test --test_arg=--file_tests=toolchain/lower/testdata/interop/cpp/class/virtual_fn_across_libraries.carbon
// TIP: To dump output, run:
// TIP:   bazel run //toolchain/testing:file_test -- --dump_output --file_tests=toolchain/lower/testdata/interop/cpp/class/virtual_fn_across_libraries.carbon

// --- animal.h
struct Animal {
  virtual auto sound() -> int { return 1; }
};

inline auto SoundOf(Animal& a) -> int { return a.sound(); }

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

fn SoundOfDog(d: Dog*) -> i32 {
  return Cpp.SoundOf(ref *d);
}

fn LegsOf(d: Dog*) -> i32 {
  return d->Legs();
}

// --- main.carbon
library "main";

import library "animals";

class Puppy {
  extend base: Dog;
  override fn sound(unused ref self) -> i32 { return 5; }
  override fn Legs(unused self) -> i32 { return 6; }
}

fn Run() -> i32 {
  var p: Puppy = {.base = {.base = MakeAnimal()}};
  SoundOfDog(&p);
  return LegsOf(&p);
}

// CHECK:STDOUT: ; ---
// CHECK:STDOUT: ; ModuleID = 'animals.carbon'
// CHECK:STDOUT: source_filename = "animals.carbon"
// CHECK:STDOUT: target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
// CHECK:STDOUT: target triple = "x86_64-unknown-linux-gnu"
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZN6Animal5soundEv = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_Z7SoundOfR6Animal = comdat any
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !120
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
// CHECK:STDOUT:   %Dog.Legs.call.vtable = load ptr, ptr %self, align 8, !dbg !78
// CHECK:STDOUT:   %Dog.Legs.call = getelementptr ptr, ptr %Dog.Legs.call.vtable, i32 1, !dbg !78
// CHECK:STDOUT:   %Dog.Legs.call.memptr.virtualfn = load ptr, ptr %Dog.Legs.call, align 8, !dbg !78
// CHECK:STDOUT:   %Dog.Legs.call1 = call i32 %Dog.Legs.call.memptr.virtualfn(ptr %self), !dbg !78
// CHECK:STDOUT:   store i32 %Dog.Legs.call1, ptr %_, align 4, !dbg !78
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
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !120
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !120
// CHECK:STDOUT:   call void @_ZN6AnimalC2Ev(ptr noundef nonnull align 8 dereferenceable(8) %0) #1
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CSoundOfDog.Main(ptr %d) #1 !dbg !85 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_22.2.base = getelementptr inbounds nuw { [8 x i8] }, ptr %d, i32 0, i32 0, !dbg !92
// CHECK:STDOUT:   %SoundOf.call = call i32 @_Z7SoundOfR6Animal(ptr %.loc16_22.2.base), !dbg !93
// CHECK:STDOUT:   ret i32 %SoundOf.call, !dbg !94
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z7SoundOfR6Animal(ptr noundef nonnull align 8 dereferenceable(8) %a) #5 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %a, ptr %a.addr, align 8, !tbaa !120
// CHECK:STDOUT:   %0 = load ptr, ptr %a.addr, align 8, !tbaa !120, !nonnull !124, !align !125
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !122
// CHECK:STDOUT:   %vfn = getelementptr inbounds ptr, ptr %vtable, i64 0
// CHECK:STDOUT:   %1 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   %call = call noundef i32 %1(ptr noundef nonnull align 8 dereferenceable(8) %0)
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CLegsOf.Main(ptr %d) #1 !dbg !96 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.Legs.call.vtable = load ptr, ptr %d, align 8, !dbg !101
// CHECK:STDOUT:   %Dog.Legs.call = getelementptr ptr, ptr %Dog.Legs.call.vtable, i32 1, !dbg !101
// CHECK:STDOUT:   %Dog.Legs.call.memptr.virtualfn = load ptr, ptr %Dog.Legs.call, align 8, !dbg !101
// CHECK:STDOUT:   %Dog.Legs.call1 = call i32 %Dog.Legs.call.memptr.virtualfn(ptr %d), !dbg !101
// CHECK:STDOUT:   ret i32 %Dog.Legs.call1, !dbg !102
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.b00f833bec096510(ptr %t) #1 !dbg !104 {
// CHECK:STDOUT:   call void @"_COp.169c0904546623bc:core.SubobjectDestroy.Core"(ptr %t), !dbg !108
// CHECK:STDOUT:   ret void, !dbg !109
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.69e30f078627be3b(ptr %t) #1 !dbg !111 {
// CHECK:STDOUT:   ret void, !dbg !116
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZN6Carbon4Main3Dog5soundEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !127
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !127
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !120
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   store ptr getelementptr inbounds inrange(-16, 8) (i8, ptr @_ZTV6Animal, i64 16), ptr %this1, align 8, !tbaa !122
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
// CHECK:STDOUT: !85 = distinct !DISubprogram(name: "SoundOfDog", linkageName: "_CSoundOfDog.Main", scope: null, file: !27, line: 15, type: !32, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !95)
// CHECK:STDOUT: !86 = !DILocalVariable(arg: 1, scope: !85, type: !30)
// CHECK:STDOUT: !92 = !DILocation(line: 16, column: 22, scope: !85)
// CHECK:STDOUT: !93 = !DILocation(line: 16, column: 10, scope: !85)
// CHECK:STDOUT: !94 = !DILocation(line: 16, column: 3, scope: !85)
// CHECK:STDOUT: !95 = !{!86}
// CHECK:STDOUT: !96 = distinct !DISubprogram(name: "LegsOf", linkageName: "_CLegsOf.Main", scope: null, file: !27, line: 19, type: !32, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !103)
// CHECK:STDOUT: !97 = !DILocalVariable(arg: 1, scope: !96, type: !30)
// CHECK:STDOUT: !101 = !DILocation(line: 20, column: 10, scope: !96)
// CHECK:STDOUT: !102 = !DILocation(line: 20, column: 3, scope: !96)
// CHECK:STDOUT: !103 = !{!97}
// CHECK:STDOUT: !104 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.b00f833bec096510", scope: null, file: !19, line: 32, type: !34, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !110)
// CHECK:STDOUT: !105 = !DILocalVariable(arg: 1, scope: !104, type: !30)
// CHECK:STDOUT: !108 = !DILocation(line: 34, column: 5, scope: !104)
// CHECK:STDOUT: !109 = !DILocation(line: 32, column: 1, scope: !104)
// CHECK:STDOUT: !110 = !{!105}
// CHECK:STDOUT: !111 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.69e30f078627be3b", scope: null, file: !19, line: 32, type: !34, spFlags: DISPFlagDefinition, unit: !28, retainedNodes: !117)
// CHECK:STDOUT: !112 = !DILocalVariable(arg: 1, scope: !111, type: !30)
// CHECK:STDOUT: !116 = !DILocation(line: 32, column: 1, scope: !111)
// CHECK:STDOUT: !117 = !{!112}
// CHECK:STDOUT: !118 = !{!"any pointer", !7, i64 0}
// CHECK:STDOUT: !119 = !{!"p1 _ZTS6Animal", !118, i64 0}
// CHECK:STDOUT: !120 = !{!119, !119, i64 0}
// CHECK:STDOUT: !121 = !{!"vtable pointer", !6, i64 0}
// CHECK:STDOUT: !122 = !{!121, !121, i64 0}
// CHECK:STDOUT: !124 = !{}
// CHECK:STDOUT: !125 = !{i64 8}
// CHECK:STDOUT: !126 = !{!"p1 _ZTSN6Carbon4Main3DogE", !118, i64 0}
// CHECK:STDOUT: !127 = !{!126, !126, i64 0}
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
// CHECK:STDOUT: $_ZTVN6Carbon4Main5PuppyE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTI6Animal = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTS6Animal = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTIN6Carbon4Main3DogE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTSN6Carbon4Main3DogE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTIN6Carbon4Main5PuppyE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: $_ZTSN6Carbon4Main5PuppyE = comdat any
// CHECK:STDOUT:
// CHECK:STDOUT: @_ZTV6Animal = linkonce_odr dso_local constant { [3 x ptr] } { [3 x ptr] [ptr null, ptr @_ZTI6Animal, ptr @_ZN6Animal5soundEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main3DogE = linkonce_odr dso_local constant { [4 x ptr] } { [4 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main3DogE, ptr @_ZN6Carbon4Main3Dog5soundEv, ptr @_ZNK6Carbon4Main3Dog4LegsEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTVN6Carbon4Main5PuppyE = linkonce_odr dso_local constant { [4 x ptr] } { [4 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main5PuppyE, ptr @_ZN6Carbon4Main5Puppy5soundEv, ptr @_ZNK6Carbon4Main5Puppy4LegsEv] }, comdat, align 8
// CHECK:STDOUT: @_ZTI6Animal = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS6Animal }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv117__class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS6Animal = linkonce_odr dso_local constant [8 x i8] c"6Animal\00", comdat, align 1
// CHECK:STDOUT: @_ZTIN6Carbon4Main3DogE = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTSN6Carbon4Main3DogE, ptr @_ZTI6Animal }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv120__si_class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTSN6Carbon4Main3DogE = linkonce_odr dso_local constant [19 x i8] c"N6Carbon4Main3DogE\00", comdat, align 1
// CHECK:STDOUT: @_ZTIN6Carbon4Main5PuppyE = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTSN6Carbon4Main5PuppyE, ptr @_ZTIN6Carbon4Main3DogE }, comdat, align 8
// CHECK:STDOUT: @_ZTSN6Carbon4Main5PuppyE = linkonce_odr dso_local constant [21 x i8] c"N6Carbon4Main5PuppyE\00", comdat, align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN6Animal5soundEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #0 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !120
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_Csound.Puppy.Main(ptr %self) #1 !dbg !133 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 5, !dbg !138
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CLegs.Puppy.Main(ptr %self) #1 !dbg !140 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 6, !dbg !145
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CLegs.Dog.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @"_Csound:thunk:Animal.Cpp:Dog.Main"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr i32 @"_Csound:thunk:Dog.Main:Puppy.Main"(ptr %self) #2 !dbg !147 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Puppy.sound.call = call i32 @_Csound.Puppy.Main(ptr %self), !dbg !150
// CHECK:STDOUT:   ret i32 %Puppy.sound.call, !dbg !150
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr i32 @"_CLegs:thunk:Dog.Main:Puppy.Main"(ptr %self) #2 !dbg !152 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Puppy.Legs.call = call i32 @_CLegs.Puppy.Main(ptr %self), !dbg !155
// CHECK:STDOUT:   ret i32 %Puppy.Legs.call, !dbg !155
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Dog.Main"(ptr %self) #2 !dbg !157 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b00f833bec096510(ptr %self), !dbg !159
// CHECK:STDOUT:   ret void, !dbg !159
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.9c05f9db4a727c5b:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !161 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.base = getelementptr inbounds nuw { [8 x i8] }, ptr %self, i32 0, i32 0, !dbg !163
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.69e30f078627be3b(ptr %.1.base), !dbg !163
// CHECK:STDOUT:   ret void, !dbg !163
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.169c0904546623bc:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !165 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.1.base = getelementptr inbounds nuw { [8 x i8] }, ptr %self, i32 0, i32 0, !dbg !167
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.69e30f078627be3b(ptr %.1.base), !dbg !167
// CHECK:STDOUT:   ret void, !dbg !167
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_Csound__carbon_thunk.Dog.Main(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !169 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.sound.call = call i32 @_Csound.Dog.Main(ptr %self), !dbg !173
// CHECK:STDOUT:   store i32 %Dog.sound.call, ptr %_, align 4, !dbg !172
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_Csound.Dog.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CLegs__carbon_thunk.Dog.Main(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !175 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.Legs.call.vtable = load ptr, ptr %self, align 8, !dbg !179
// CHECK:STDOUT:   %Dog.Legs.call = getelementptr ptr, ptr %Dog.Legs.call.vtable, i32 1, !dbg !179
// CHECK:STDOUT:   %Dog.Legs.call.memptr.virtualfn = load ptr, ptr %Dog.Legs.call, align 8, !dbg !179
// CHECK:STDOUT:   %Dog.Legs.call1 = call i32 %Dog.Legs.call.memptr.virtualfn(ptr %self), !dbg !179
// CHECK:STDOUT:   store i32 %Dog.Legs.call1, ptr %_, align 4, !dbg !178
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Puppy.Main"(ptr %self) #2 !dbg !181 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.274c176045f649e4(ptr %self), !dbg !183
// CHECK:STDOUT:   ret void, !dbg !183
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.9527b4f7744e3499:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !185 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_13.1.base = getelementptr inbounds nuw { { [8 x i8] } }, ptr %self, i32 0, i32 0, !dbg !187
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b00f833bec096510(ptr %.loc5_13.1.base), !dbg !187
// CHECK:STDOUT:   ret void, !dbg !187
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define weak_odr void @"_COp.6c331ed4e11bf7d0:core.SubobjectDestroy.Core"(ptr %self) #1 !dbg !189 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc5_13.1.base = getelementptr inbounds nuw { { [8 x i8] } }, ptr %self, i32 0, i32 0, !dbg !191
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.b00f833bec096510(ptr %.loc5_13.1.base), !dbg !191
// CHECK:STDOUT:   ret void, !dbg !191
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_Csound__carbon_thunk.Puppy.Main(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !193 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Puppy.sound.call = call i32 @_Csound.Puppy.Main(ptr %self), !dbg !196
// CHECK:STDOUT:   store i32 %Puppy.sound.call, ptr %_, align 4, !dbg !196
// CHECK:STDOUT:   ret void, !dbg !196
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CLegs__carbon_thunk.Puppy.Main(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !198 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Puppy.Legs.call = call i32 @_CLegs.Puppy.Main(ptr %self), !dbg !201
// CHECK:STDOUT:   store i32 %Puppy.Legs.call, ptr %_, align 4, !dbg !201
// CHECK:STDOUT:   ret void, !dbg !201
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #1 !dbg !203 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %p.var = alloca { { [8 x i8] } }, align 8, !dbg !206
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %p.var), !dbg !206
// CHECK:STDOUT:   %.loc12_49.10.base = getelementptr inbounds nuw { { [8 x i8] } }, ptr %p.var, i32 0, i32 0, !dbg !208
// CHECK:STDOUT:   %.loc12_48.7.base = getelementptr inbounds nuw { [8 x i8] }, ptr %.loc12_49.10.base, i32 0, i32 0, !dbg !207
// CHECK:STDOUT:   call void @_CMakeAnimal.Main(ptr %.loc12_48.7.base), !dbg !209
// CHECK:STDOUT:   %.loc12_49.5.base = getelementptr inbounds nuw { { [8 x i8] } }, ptr %p.var, i32 0, i32 0, !dbg !208
// CHECK:STDOUT:   %.loc12_49.6.base = getelementptr inbounds nuw { [8 x i8] }, ptr %.loc12_49.5.base, i32 0, i32 0, !dbg !208
// CHECK:STDOUT:   %.loc12_49.7.vptr = getelementptr inbounds nuw [8 x i8], ptr %.loc12_49.6.base, i32 0, i32 0, !dbg !208
// CHECK:STDOUT:   store ptr getelementptr inbounds inrange(-16, 16) (i8, ptr @_ZTVN6Carbon4Main5PuppyE, i64 16), ptr %.loc12_49.7.vptr, align 8, !dbg !208
// CHECK:STDOUT:   %.loc13_14.2.base = getelementptr inbounds nuw { { [8 x i8] } }, ptr %p.var, i32 0, i32 0, !dbg !212
// CHECK:STDOUT:   %SoundOfDog.call = call i32 @_CSoundOfDog.Main(ptr %.loc13_14.2.base), !dbg !213
// CHECK:STDOUT:   %.loc14_17.2.base = getelementptr inbounds nuw { { [8 x i8] } }, ptr %p.var, i32 0, i32 0, !dbg !215
// CHECK:STDOUT:   %LegsOf.call = call i32 @_CLegsOf.Main(ptr %.loc14_17.2.base), !dbg !216
// CHECK:STDOUT:   call void @_CSelfDestruct.Core.274c176045f649e4(ptr %p.var), !dbg !206
// CHECK:STDOUT:   ret i32 %LegsOf.call, !dbg !217
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakeAnimal.Main(ptr sret([8 x i8]))
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CSoundOfDog.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CLegsOf.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.b00f833bec096510(ptr %t) #1 !dbg !218 {
// CHECK:STDOUT:   call void @"_COp.169c0904546623bc:core.SubobjectDestroy.Core"(ptr %t), !dbg !222
// CHECK:STDOUT:   ret void, !dbg !223
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.69e30f078627be3b(ptr %t) #1 !dbg !225 {
// CHECK:STDOUT:   ret void, !dbg !230
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @_CSelfDestruct.Core.274c176045f649e4(ptr %t) #1 !dbg !232 {
// CHECK:STDOUT:   call void @"_COp.6c331ed4e11bf7d0:core.SubobjectDestroy.Core"(ptr %t), !dbg !236
// CHECK:STDOUT:   ret void, !dbg !237
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #4
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZN6Carbon4Main3Dog5soundEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #5 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !127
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !127
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_CLegs__carbon_thunk.Dog.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZN6Carbon4Main5Puppy5soundEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #5 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !240
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_Csound__carbon_thunk.Puppy.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main5Puppy4LegsEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #5 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !240
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @_CLegs__carbon_thunk.Puppy.Main(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; uselistorder directives
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.b00f833bec096510, { 2, 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.69e30f078627be3b, { 1, 0 }
// CHECK:STDOUT: uselistorder ptr @_CSelfDestruct.Core.274c176045f649e4, { 1, 0 }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nounwind }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #5 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!130}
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
// CHECK:STDOUT: !118 = !{!"any pointer", !7, i64 0}
// CHECK:STDOUT: !119 = !{!"p1 _ZTS6Animal", !118, i64 0}
// CHECK:STDOUT: !120 = !{!119, !119, i64 0}
// CHECK:STDOUT: !126 = !{!"p1 _ZTSN6Carbon4Main3DogE", !118, i64 0}
// CHECK:STDOUT: !127 = !{!126, !126, i64 0}
// CHECK:STDOUT: !129 = !DIFile(filename: "main.carbon", directory: "")
// CHECK:STDOUT: !130 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !129, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !131 = !{!29}
// CHECK:STDOUT: !132 = !DISubroutineType(types: !131)
// CHECK:STDOUT: !133 = distinct !DISubprogram(name: "sound", linkageName: "_Csound.Puppy.Main", scope: null, file: !129, line: 7, type: !32, spFlags: DISPFlagDefinition, unit: !130, retainedNodes: !139)
// CHECK:STDOUT: !134 = !DILocalVariable(arg: 1, scope: !133, type: !30)
// CHECK:STDOUT: !138 = !DILocation(line: 7, column: 47, scope: !133)
// CHECK:STDOUT: !139 = !{!134}
// CHECK:STDOUT: !140 = distinct !DISubprogram(name: "Legs", linkageName: "_CLegs.Puppy.Main", scope: null, file: !129, line: 8, type: !32, spFlags: DISPFlagDefinition, unit: !130, retainedNodes: !146)
// CHECK:STDOUT: !141 = !DILocalVariable(arg: 1, scope: !140, type: !30)
// CHECK:STDOUT: !145 = !DILocation(line: 8, column: 42, scope: !140)
// CHECK:STDOUT: !146 = !{!141}
// CHECK:STDOUT: !147 = distinct !DISubprogram(name: "sound", linkageName: "_Csound:thunk:Dog.Main:Puppy.Main", scope: null, file: !129, line: 7, type: !32, spFlags: DISPFlagDefinition, unit: !130, retainedNodes: !151)
// CHECK:STDOUT: !148 = !DILocalVariable(arg: 1, scope: !147, type: !30)
// CHECK:STDOUT: !150 = !DILocation(line: 7, column: 3, scope: !147)
// CHECK:STDOUT: !151 = !{!148}
// CHECK:STDOUT: !152 = distinct !DISubprogram(name: "Legs", linkageName: "_CLegs:thunk:Dog.Main:Puppy.Main", scope: null, file: !129, line: 8, type: !32, spFlags: DISPFlagDefinition, unit: !130, retainedNodes: !156)
// CHECK:STDOUT: !153 = !DILocalVariable(arg: 1, scope: !152, type: !30)
// CHECK:STDOUT: !155 = !DILocation(line: 8, column: 3, scope: !152)
// CHECK:STDOUT: !156 = !{!153}
// CHECK:STDOUT: !157 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.Dog.Main", scope: null, file: !27, line: 5, type: !34, spFlags: DISPFlagDefinition, unit: !130, retainedNodes: !160)
// CHECK:STDOUT: !158 = !DILocalVariable(arg: 1, scope: !157, type: !30)
// CHECK:STDOUT: !159 = !DILocation(line: 5, column: 1, scope: !157)
// CHECK:STDOUT: !160 = !{!158}
// CHECK:STDOUT: !161 = distinct !DISubprogram(name: "Op", linkageName: "_COp.9c05f9db4a727c5b:core.SubobjectDestroy.Core", scope: null, file: !27, line: 5, type: !34, spFlags: DISPFlagDefinition, unit: !130, retainedNodes: !164)
// CHECK:STDOUT: !162 = !DILocalVariable(arg: 1, scope: !161, type: !30)
// CHECK:STDOUT: !163 = !DILocation(line: 5, column: 1, scope: !161)
// CHECK:STDOUT: !164 = !{!162}
// CHECK:STDOUT: !165 = distinct !DISubprogram(name: "Op", linkageName: "_COp.169c0904546623bc:core.SubobjectDestroy.Core", scope: null, file: !27, line: 5, type: !34, spFlags: DISPFlagDefinition, unit: !130, retainedNodes: !168)
// CHECK:STDOUT: !166 = !DILocalVariable(arg: 1, scope: !165, type: !30)
// CHECK:STDOUT: !167 = !DILocation(line: 5, column: 1, scope: !165)
// CHECK:STDOUT: !168 = !{!166}
// CHECK:STDOUT: !169 = distinct !DISubprogram(name: "sound__carbon_thunk", linkageName: "_Csound__carbon_thunk.Dog.Main", scope: null, file: !129, type: !36, spFlags: DISPFlagDefinition, unit: !130, retainedNodes: !174)
// CHECK:STDOUT: !170 = !DILocalVariable(arg: 1, scope: !169, type: !30)
// CHECK:STDOUT: !171 = !DILocalVariable(arg: 2, scope: !169, type: !29)
// CHECK:STDOUT: !172 = !DILocation(line: 0, scope: !169)
// CHECK:STDOUT: !173 = !DILocation(line: 4294967295, scope: !169)
// CHECK:STDOUT: !174 = !{!170, !171}
// CHECK:STDOUT: !175 = distinct !DISubprogram(name: "Legs__carbon_thunk", linkageName: "_CLegs__carbon_thunk.Dog.Main", scope: null, file: !129, type: !36, spFlags: DISPFlagDefinition, unit: !130, retainedNodes: !180)
// CHECK:STDOUT: !176 = !DILocalVariable(arg: 1, scope: !175, type: !30)
// CHECK:STDOUT: !177 = !DILocalVariable(arg: 2, scope: !175, type: !29)
// CHECK:STDOUT: !178 = !DILocation(line: 0, scope: !175)
// CHECK:STDOUT: !179 = !DILocation(line: 4294967295, scope: !175)
// CHECK:STDOUT: !180 = !{!176, !177}
// CHECK:STDOUT: !181 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.Puppy.Main", scope: null, file: !129, line: 5, type: !34, spFlags: DISPFlagDefinition, unit: !130, retainedNodes: !184)
// CHECK:STDOUT: !182 = !DILocalVariable(arg: 1, scope: !181, type: !30)
// CHECK:STDOUT: !183 = !DILocation(line: 5, column: 1, scope: !181)
// CHECK:STDOUT: !184 = !{!182}
// CHECK:STDOUT: !185 = distinct !DISubprogram(name: "Op", linkageName: "_COp.9527b4f7744e3499:core.SubobjectDestroy.Core", scope: null, file: !129, line: 5, type: !34, spFlags: DISPFlagDefinition, unit: !130, retainedNodes: !188)
// CHECK:STDOUT: !186 = !DILocalVariable(arg: 1, scope: !185, type: !30)
// CHECK:STDOUT: !187 = !DILocation(line: 5, column: 1, scope: !185)
// CHECK:STDOUT: !188 = !{!186}
// CHECK:STDOUT: !189 = distinct !DISubprogram(name: "Op", linkageName: "_COp.6c331ed4e11bf7d0:core.SubobjectDestroy.Core", scope: null, file: !129, line: 5, type: !34, spFlags: DISPFlagDefinition, unit: !130, retainedNodes: !192)
// CHECK:STDOUT: !190 = !DILocalVariable(arg: 1, scope: !189, type: !30)
// CHECK:STDOUT: !191 = !DILocation(line: 5, column: 1, scope: !189)
// CHECK:STDOUT: !192 = !{!190}
// CHECK:STDOUT: !193 = distinct !DISubprogram(name: "sound__carbon_thunk", linkageName: "_Csound__carbon_thunk.Puppy.Main", scope: null, file: !129, line: 7, type: !36, spFlags: DISPFlagDefinition, unit: !130, retainedNodes: !197)
// CHECK:STDOUT: !194 = !DILocalVariable(arg: 1, scope: !193, type: !30)
// CHECK:STDOUT: !195 = !DILocalVariable(arg: 2, scope: !193, type: !29)
// CHECK:STDOUT: !196 = !DILocation(line: 7, column: 3, scope: !193)
// CHECK:STDOUT: !197 = !{!194, !195}
// CHECK:STDOUT: !198 = distinct !DISubprogram(name: "Legs__carbon_thunk", linkageName: "_CLegs__carbon_thunk.Puppy.Main", scope: null, file: !129, line: 8, type: !36, spFlags: DISPFlagDefinition, unit: !130, retainedNodes: !202)
// CHECK:STDOUT: !199 = !DILocalVariable(arg: 1, scope: !198, type: !30)
// CHECK:STDOUT: !200 = !DILocalVariable(arg: 2, scope: !198, type: !29)
// CHECK:STDOUT: !201 = !DILocation(line: 8, column: 3, scope: !198)
// CHECK:STDOUT: !202 = !{!199, !200}
// CHECK:STDOUT: !203 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !129, line: 11, type: !132, spFlags: DISPFlagDefinition, unit: !130)
// CHECK:STDOUT: !206 = !DILocation(line: 12, column: 3, scope: !203)
// CHECK:STDOUT: !207 = !DILocation(line: 12, column: 27, scope: !203)
// CHECK:STDOUT: !208 = !DILocation(line: 12, column: 18, scope: !203)
// CHECK:STDOUT: !209 = !DILocation(line: 12, column: 36, scope: !203)
// CHECK:STDOUT: !212 = !DILocation(line: 13, column: 14, scope: !203)
// CHECK:STDOUT: !213 = !DILocation(line: 13, column: 3, scope: !203)
// CHECK:STDOUT: !215 = !DILocation(line: 14, column: 17, scope: !203)
// CHECK:STDOUT: !216 = !DILocation(line: 14, column: 10, scope: !203)
// CHECK:STDOUT: !217 = !DILocation(line: 14, column: 3, scope: !203)
// CHECK:STDOUT: !218 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.b00f833bec096510", scope: null, file: !19, line: 32, type: !34, spFlags: DISPFlagDefinition, unit: !130, retainedNodes: !224)
// CHECK:STDOUT: !219 = !DILocalVariable(arg: 1, scope: !218, type: !30)
// CHECK:STDOUT: !222 = !DILocation(line: 34, column: 5, scope: !218)
// CHECK:STDOUT: !223 = !DILocation(line: 32, column: 1, scope: !218)
// CHECK:STDOUT: !224 = !{!219}
// CHECK:STDOUT: !225 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.69e30f078627be3b", scope: null, file: !19, line: 32, type: !34, spFlags: DISPFlagDefinition, unit: !130, retainedNodes: !231)
// CHECK:STDOUT: !226 = !DILocalVariable(arg: 1, scope: !225, type: !30)
// CHECK:STDOUT: !230 = !DILocation(line: 32, column: 1, scope: !225)
// CHECK:STDOUT: !231 = !{!226}
// CHECK:STDOUT: !232 = distinct !DISubprogram(name: "SelfDestruct", linkageName: "_CSelfDestruct.Core.274c176045f649e4", scope: null, file: !19, line: 32, type: !34, spFlags: DISPFlagDefinition, unit: !130, retainedNodes: !238)
// CHECK:STDOUT: !233 = !DILocalVariable(arg: 1, scope: !232, type: !30)
// CHECK:STDOUT: !236 = !DILocation(line: 34, column: 5, scope: !232)
// CHECK:STDOUT: !237 = !DILocation(line: 32, column: 1, scope: !232)
// CHECK:STDOUT: !238 = !{!233}
// CHECK:STDOUT: !239 = !{!"p1 _ZTSN6Carbon4Main5PuppyE", !118, i64 0}
// CHECK:STDOUT: !240 = !{!239, !239, i64 0}
// CHECK:STDOUT:
