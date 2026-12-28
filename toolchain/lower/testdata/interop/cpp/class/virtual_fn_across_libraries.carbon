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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !100
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_Csound.Dog.Main(ptr %self) #1 !dbg !41 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 2, !dbg !46
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CLegs.Dog.Main(ptr %self) #1 !dbg !48 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 3, !dbg !53
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr i32 @"_Csound:thunk:Animal.Cpp:Dog.Main"(ptr %self) #2 !dbg !55 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.sound.call = call i32 @_Csound.Dog.Main(ptr %self), !dbg !58
// CHECK:STDOUT:   ret i32 %Dog.sound.call, !dbg !58
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_Csound:cpp_thunk.Dog.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !60 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.sound.call = call i32 @_Csound.Dog.Main(ptr %self), !dbg !63
// CHECK:STDOUT:   store i32 %Dog.sound.call, ptr %_, align 4, !dbg !63
// CHECK:STDOUT:   ret void, !dbg !63
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CLegs:cpp_thunk.Dog.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !65 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.Legs.call = call i32 @_CLegs.Dog.Main(ptr %self), !dbg !68
// CHECK:STDOUT:   store i32 %Dog.Legs.call, ptr %_, align 4, !dbg !68
// CHECK:STDOUT:   ret void, !dbg !68
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeAnimal.Main(ptr sret([8 x i8]) %return) #1 !dbg !70 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_ZN6AnimalC1Ev.carbon_thunk.(ptr %return), !dbg !73
// CHECK:STDOUT:   ret void, !dbg !74
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6AnimalC1Ev.carbon_thunk.(ptr noundef %return) #4 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !100
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !100
// CHECK:STDOUT:   call void @_ZN6AnimalC2Ev(ptr noundef nonnull align 8 dereferenceable(8) %0) #1
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CSoundOfDog.Main(ptr %d) #1 !dbg !75 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %.loc16_22.2.base = getelementptr inbounds nuw i8, ptr %d, i64 0, !dbg !82
// CHECK:STDOUT:   %SoundOf.call = call i32 @_Z7SoundOfR6Animal(ptr %.loc16_22.2.base), !dbg !83
// CHECK:STDOUT:   ret i32 %SoundOf.call, !dbg !84
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_Z7SoundOfR6Animal(ptr noundef nonnull align 8 dereferenceable(8) %a) #5 comdat {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %a.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %a, ptr %a.addr, align 8, !tbaa !100
// CHECK:STDOUT:   %0 = load ptr, ptr %a.addr, align 8, !tbaa !100, !nonnull !104, !align !105
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !102
// CHECK:STDOUT:   %vfn = getelementptr inbounds i8, ptr %vtable, i64 0
// CHECK:STDOUT:   %1 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   %call = call noundef i32 %1(ptr noundef nonnull align 8 dereferenceable(8) %0)
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CLegsOf.Main(ptr %d) #1 !dbg !86 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.Legs.call.vtable = load ptr, ptr %d, align 8, !dbg !91
// CHECK:STDOUT:   %Dog.Legs.call = getelementptr i8, ptr %Dog.Legs.call.vtable, i64 8, !dbg !91
// CHECK:STDOUT:   %Dog.Legs.call.memptr.virtualfn = load ptr, ptr %Dog.Legs.call, align 8, !dbg !91
// CHECK:STDOUT:   %Dog.Legs.call1 = call i32 %Dog.Legs.call.memptr.virtualfn(ptr %d), !dbg !91
// CHECK:STDOUT:   ret i32 %Dog.Legs.call1, !dbg !92
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Dog.Main"(ptr %self) #2 !dbg !94 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !96
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZN6Carbon4Main3Dog5soundEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !107
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_Csound:cpp_thunk.Dog.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main3Dog4LegsEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !107
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CLegs:cpp_thunk.Dog.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: inlinehint mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local void @_ZN6AnimalC2Ev(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #5 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !100
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   store ptr getelementptr inbounds inrange(-16, 8) (i8, ptr @_ZTV6Animal, i64 16), ptr %this1, align 8, !tbaa !102
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nounwind }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { inlinehint mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!30}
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
// CHECK:STDOUT: !29 = !DIFile(filename: "animals.carbon", directory: "")
// CHECK:STDOUT: !30 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !29, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !31 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !32 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !33 = !{!31, !32}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !35 = !{null, !32, !31}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !37 = !{!32}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !39 = !{null, !32}
// CHECK:STDOUT: !40 = !DISubroutineType(types: !39)
// CHECK:STDOUT: !41 = distinct !DISubprogram(name: "sound", linkageName: "_Csound.Dog.Main", scope: null, file: !29, line: 7, type: !34, spFlags: DISPFlagDefinition, unit: !30, retainedNodes: !47)
// CHECK:STDOUT: !42 = !DILocalVariable(arg: 1, scope: !41, type: !32)
// CHECK:STDOUT: !46 = !DILocation(line: 7, column: 47, scope: !41)
// CHECK:STDOUT: !47 = !{!42}
// CHECK:STDOUT: !48 = distinct !DISubprogram(name: "Legs", linkageName: "_CLegs.Dog.Main", scope: null, file: !29, line: 8, type: !34, spFlags: DISPFlagDefinition, unit: !30, retainedNodes: !54)
// CHECK:STDOUT: !49 = !DILocalVariable(arg: 1, scope: !48, type: !32)
// CHECK:STDOUT: !53 = !DILocation(line: 8, column: 41, scope: !48)
// CHECK:STDOUT: !54 = !{!49}
// CHECK:STDOUT: !55 = distinct !DISubprogram(name: "sound", linkageName: "_Csound:thunk:Animal.Cpp:Dog.Main", scope: null, file: !29, line: 7, type: !34, spFlags: DISPFlagDefinition, unit: !30, retainedNodes: !59)
// CHECK:STDOUT: !56 = !DILocalVariable(arg: 1, scope: !55, type: !32)
// CHECK:STDOUT: !58 = !DILocation(line: 7, column: 3, scope: !55)
// CHECK:STDOUT: !59 = !{!56}
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "sound", linkageName: "_Csound:cpp_thunk.Dog.Main", scope: null, file: !29, line: 7, type: !36, spFlags: DISPFlagDefinition, unit: !30, retainedNodes: !64)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !32)
// CHECK:STDOUT: !62 = !DILocalVariable(arg: 2, scope: !60, type: !31)
// CHECK:STDOUT: !63 = !DILocation(line: 7, column: 3, scope: !60)
// CHECK:STDOUT: !64 = !{!61, !62}
// CHECK:STDOUT: !65 = distinct !DISubprogram(name: "Legs", linkageName: "_CLegs:cpp_thunk.Dog.Main", scope: null, file: !29, line: 8, type: !36, spFlags: DISPFlagDefinition, unit: !30, retainedNodes: !69)
// CHECK:STDOUT: !66 = !DILocalVariable(arg: 1, scope: !65, type: !32)
// CHECK:STDOUT: !67 = !DILocalVariable(arg: 2, scope: !65, type: !31)
// CHECK:STDOUT: !68 = !DILocation(line: 8, column: 3, scope: !65)
// CHECK:STDOUT: !69 = !{!66, !67}
// CHECK:STDOUT: !70 = distinct !DISubprogram(name: "MakeAnimal", linkageName: "_CMakeAnimal.Main", scope: null, file: !29, line: 11, type: !38, spFlags: DISPFlagDefinition, unit: !30)
// CHECK:STDOUT: !73 = !DILocation(line: 12, column: 10, scope: !70)
// CHECK:STDOUT: !74 = !DILocation(line: 12, column: 3, scope: !70)
// CHECK:STDOUT: !75 = distinct !DISubprogram(name: "SoundOfDog", linkageName: "_CSoundOfDog.Main", scope: null, file: !29, line: 15, type: !34, spFlags: DISPFlagDefinition, unit: !30, retainedNodes: !85)
// CHECK:STDOUT: !76 = !DILocalVariable(arg: 1, scope: !75, type: !32)
// CHECK:STDOUT: !82 = !DILocation(line: 16, column: 22, scope: !75)
// CHECK:STDOUT: !83 = !DILocation(line: 16, column: 10, scope: !75)
// CHECK:STDOUT: !84 = !DILocation(line: 16, column: 3, scope: !75)
// CHECK:STDOUT: !85 = !{!76}
// CHECK:STDOUT: !86 = distinct !DISubprogram(name: "LegsOf", linkageName: "_CLegsOf.Main", scope: null, file: !29, line: 19, type: !34, spFlags: DISPFlagDefinition, unit: !30, retainedNodes: !93)
// CHECK:STDOUT: !87 = !DILocalVariable(arg: 1, scope: !86, type: !32)
// CHECK:STDOUT: !91 = !DILocation(line: 20, column: 10, scope: !86)
// CHECK:STDOUT: !92 = !DILocation(line: 20, column: 3, scope: !86)
// CHECK:STDOUT: !93 = !{!87}
// CHECK:STDOUT: !94 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.Dog.Main", scope: null, file: !29, line: 5, type: !40, spFlags: DISPFlagDefinition, unit: !30, retainedNodes: !97)
// CHECK:STDOUT: !95 = !DILocalVariable(arg: 1, scope: !94, type: !32)
// CHECK:STDOUT: !96 = !DILocation(line: 5, column: 1, scope: !94)
// CHECK:STDOUT: !97 = !{!95}
// CHECK:STDOUT: !98 = !{!"any pointer", !7, i64 0}
// CHECK:STDOUT: !99 = !{!"p1 _ZTS6Animal", !98, i64 0}
// CHECK:STDOUT: !100 = !{!99, !99, i64 0}
// CHECK:STDOUT: !101 = !{!"vtable pointer", !6, i64 0}
// CHECK:STDOUT: !102 = !{!101, !101, i64 0}
// CHECK:STDOUT: !104 = !{}
// CHECK:STDOUT: !105 = !{i64 8}
// CHECK:STDOUT: !106 = !{!"p1 _ZTSN6Carbon4Main3DogE", !98, i64 0}
// CHECK:STDOUT: !107 = !{!106, !106, i64 0}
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !100
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_Csound.Puppy.Main(ptr %self) #1 !dbg !113 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 5, !dbg !118
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CLegs.Puppy.Main(ptr %self) #1 !dbg !120 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret i32 6, !dbg !125
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CLegs.Dog.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @"_Csound:thunk:Animal.Cpp:Dog.Main"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr i32 @"_Csound:thunk:Dog.Main:Puppy.Main"(ptr %self) #2 !dbg !127 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Puppy.sound.call = call i32 @_Csound.Puppy.Main(ptr %self), !dbg !130
// CHECK:STDOUT:   ret i32 %Puppy.sound.call, !dbg !130
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr i32 @"_CLegs:thunk:Dog.Main:Puppy.Main"(ptr %self) #2 !dbg !132 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Puppy.Legs.call = call i32 @_CLegs.Puppy.Main(ptr %self), !dbg !135
// CHECK:STDOUT:   ret i32 %Puppy.Legs.call, !dbg !135
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_Csound:cpp_thunk.Dog.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !137 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.sound.call = call i32 @_Csound.Dog.Main(ptr %self), !dbg !141
// CHECK:STDOUT:   store i32 %Dog.sound.call, ptr %_, align 4, !dbg !140
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_Csound.Dog.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CLegs:cpp_thunk.Dog.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !143 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.Legs.call = call i32 @_CLegs.Dog.Main(ptr %self), !dbg !147
// CHECK:STDOUT:   store i32 %Dog.Legs.call, ptr %_, align 4, !dbg !146
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_Csound:cpp_thunk.Puppy.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !149 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Puppy.sound.call = call i32 @_Csound.Puppy.Main(ptr %self), !dbg !152
// CHECK:STDOUT:   store i32 %Puppy.sound.call, ptr %_, align 4, !dbg !152
// CHECK:STDOUT:   ret void, !dbg !152
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CLegs:cpp_thunk.Puppy.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !154 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Puppy.Legs.call = call i32 @_CLegs.Puppy.Main(ptr %self), !dbg !157
// CHECK:STDOUT:   store i32 %Puppy.Legs.call, ptr %_, align 4, !dbg !157
// CHECK:STDOUT:   ret void, !dbg !157
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #1 !dbg !159 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %p.var = alloca { { [8 x i8] } }, align 8, !dbg !162
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %p.var), !dbg !162
// CHECK:STDOUT:   %.loc12_49.10.base = getelementptr inbounds nuw i8, ptr %p.var, i64 0, !dbg !164
// CHECK:STDOUT:   %.loc12_48.7.base = getelementptr inbounds nuw i8, ptr %.loc12_49.10.base, i64 0, !dbg !163
// CHECK:STDOUT:   call void @_CMakeAnimal.Main(ptr %.loc12_48.7.base), !dbg !165
// CHECK:STDOUT:   %.loc12_49.5.base = getelementptr inbounds nuw i8, ptr %p.var, i64 0, !dbg !164
// CHECK:STDOUT:   %.loc12_49.6.base = getelementptr inbounds nuw i8, ptr %.loc12_49.5.base, i64 0, !dbg !164
// CHECK:STDOUT:   %.loc12_49.7.vptr = getelementptr inbounds nuw i8, ptr %.loc12_49.6.base, i64 0, !dbg !164
// CHECK:STDOUT:   store ptr getelementptr inbounds inrange(-16, 16) (i8, ptr @_ZTVN6Carbon4Main5PuppyE, i64 16), ptr %.loc12_49.7.vptr, align 8, !dbg !164
// CHECK:STDOUT:   %.loc13_14.2.base = getelementptr inbounds nuw i8, ptr %p.var, i64 0, !dbg !168
// CHECK:STDOUT:   %SoundOfDog.call = call i32 @_CSoundOfDog.Main(ptr %.loc13_14.2.base), !dbg !169
// CHECK:STDOUT:   %.loc14_17.2.base = getelementptr inbounds nuw i8, ptr %p.var, i64 0, !dbg !171
// CHECK:STDOUT:   %LegsOf.call = call i32 @_CLegsOf.Main(ptr %.loc14_17.2.base), !dbg !172
// CHECK:STDOUT:   ret i32 %LegsOf.call, !dbg !173
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakeAnimal.Main(ptr sret([8 x i8]))
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CSoundOfDog.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CLegsOf.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Dog.Main"(ptr %self) #2 !dbg !174 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !176
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Puppy.Main"(ptr %self) #2 !dbg !178 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !180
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !107
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_Csound:cpp_thunk.Dog.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main3Dog4LegsEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #5 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !107
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CLegs:cpp_thunk.Dog.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZN6Carbon4Main5Puppy5soundEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #5 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !183
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_Csound:cpp_thunk.Puppy.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main5Puppy4LegsEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #5 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !183
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CLegs:cpp_thunk.Puppy.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #1 = { nounwind }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT: attributes #5 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!110}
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
// CHECK:STDOUT: !29 = !DIFile(filename: "animals.carbon", directory: "")
// CHECK:STDOUT: !31 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !32 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !33 = !{!31, !32}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !35 = !{null, !32, !31}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !39 = !{null, !32}
// CHECK:STDOUT: !40 = !DISubroutineType(types: !39)
// CHECK:STDOUT: !98 = !{!"any pointer", !7, i64 0}
// CHECK:STDOUT: !99 = !{!"p1 _ZTS6Animal", !98, i64 0}
// CHECK:STDOUT: !100 = !{!99, !99, i64 0}
// CHECK:STDOUT: !106 = !{!"p1 _ZTSN6Carbon4Main3DogE", !98, i64 0}
// CHECK:STDOUT: !107 = !{!106, !106, i64 0}
// CHECK:STDOUT: !109 = !DIFile(filename: "main.carbon", directory: "")
// CHECK:STDOUT: !110 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !109, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !111 = !{!31}
// CHECK:STDOUT: !112 = !DISubroutineType(types: !111)
// CHECK:STDOUT: !113 = distinct !DISubprogram(name: "sound", linkageName: "_Csound.Puppy.Main", scope: null, file: !109, line: 7, type: !34, spFlags: DISPFlagDefinition, unit: !110, retainedNodes: !119)
// CHECK:STDOUT: !114 = !DILocalVariable(arg: 1, scope: !113, type: !32)
// CHECK:STDOUT: !118 = !DILocation(line: 7, column: 47, scope: !113)
// CHECK:STDOUT: !119 = !{!114}
// CHECK:STDOUT: !120 = distinct !DISubprogram(name: "Legs", linkageName: "_CLegs.Puppy.Main", scope: null, file: !109, line: 8, type: !34, spFlags: DISPFlagDefinition, unit: !110, retainedNodes: !126)
// CHECK:STDOUT: !121 = !DILocalVariable(arg: 1, scope: !120, type: !32)
// CHECK:STDOUT: !125 = !DILocation(line: 8, column: 42, scope: !120)
// CHECK:STDOUT: !126 = !{!121}
// CHECK:STDOUT: !127 = distinct !DISubprogram(name: "sound", linkageName: "_Csound:thunk:Dog.Main:Puppy.Main", scope: null, file: !109, line: 7, type: !34, spFlags: DISPFlagDefinition, unit: !110, retainedNodes: !131)
// CHECK:STDOUT: !128 = !DILocalVariable(arg: 1, scope: !127, type: !32)
// CHECK:STDOUT: !130 = !DILocation(line: 7, column: 3, scope: !127)
// CHECK:STDOUT: !131 = !{!128}
// CHECK:STDOUT: !132 = distinct !DISubprogram(name: "Legs", linkageName: "_CLegs:thunk:Dog.Main:Puppy.Main", scope: null, file: !109, line: 8, type: !34, spFlags: DISPFlagDefinition, unit: !110, retainedNodes: !136)
// CHECK:STDOUT: !133 = !DILocalVariable(arg: 1, scope: !132, type: !32)
// CHECK:STDOUT: !135 = !DILocation(line: 8, column: 3, scope: !132)
// CHECK:STDOUT: !136 = !{!133}
// CHECK:STDOUT: !137 = distinct !DISubprogram(name: "sound", linkageName: "_Csound:cpp_thunk.Dog.Main", scope: null, file: !109, type: !36, spFlags: DISPFlagDefinition, unit: !110, retainedNodes: !142)
// CHECK:STDOUT: !138 = !DILocalVariable(arg: 1, scope: !137, type: !32)
// CHECK:STDOUT: !139 = !DILocalVariable(arg: 2, scope: !137, type: !31)
// CHECK:STDOUT: !140 = !DILocation(line: 0, scope: !137)
// CHECK:STDOUT: !141 = !DILocation(line: 4294967295, scope: !137)
// CHECK:STDOUT: !142 = !{!138, !139}
// CHECK:STDOUT: !143 = distinct !DISubprogram(name: "Legs", linkageName: "_CLegs:cpp_thunk.Dog.Main", scope: null, file: !109, type: !36, spFlags: DISPFlagDefinition, unit: !110, retainedNodes: !148)
// CHECK:STDOUT: !144 = !DILocalVariable(arg: 1, scope: !143, type: !32)
// CHECK:STDOUT: !145 = !DILocalVariable(arg: 2, scope: !143, type: !31)
// CHECK:STDOUT: !146 = !DILocation(line: 0, scope: !143)
// CHECK:STDOUT: !147 = !DILocation(line: 4294967295, scope: !143)
// CHECK:STDOUT: !148 = !{!144, !145}
// CHECK:STDOUT: !149 = distinct !DISubprogram(name: "sound", linkageName: "_Csound:cpp_thunk.Puppy.Main", scope: null, file: !109, line: 7, type: !36, spFlags: DISPFlagDefinition, unit: !110, retainedNodes: !153)
// CHECK:STDOUT: !150 = !DILocalVariable(arg: 1, scope: !149, type: !32)
// CHECK:STDOUT: !151 = !DILocalVariable(arg: 2, scope: !149, type: !31)
// CHECK:STDOUT: !152 = !DILocation(line: 7, column: 3, scope: !149)
// CHECK:STDOUT: !153 = !{!150, !151}
// CHECK:STDOUT: !154 = distinct !DISubprogram(name: "Legs", linkageName: "_CLegs:cpp_thunk.Puppy.Main", scope: null, file: !109, line: 8, type: !36, spFlags: DISPFlagDefinition, unit: !110, retainedNodes: !158)
// CHECK:STDOUT: !155 = !DILocalVariable(arg: 1, scope: !154, type: !32)
// CHECK:STDOUT: !156 = !DILocalVariable(arg: 2, scope: !154, type: !31)
// CHECK:STDOUT: !157 = !DILocation(line: 8, column: 3, scope: !154)
// CHECK:STDOUT: !158 = !{!155, !156}
// CHECK:STDOUT: !159 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !109, line: 11, type: !112, spFlags: DISPFlagDefinition, unit: !110)
// CHECK:STDOUT: !162 = !DILocation(line: 12, column: 3, scope: !159)
// CHECK:STDOUT: !163 = !DILocation(line: 12, column: 27, scope: !159)
// CHECK:STDOUT: !164 = !DILocation(line: 12, column: 18, scope: !159)
// CHECK:STDOUT: !165 = !DILocation(line: 12, column: 36, scope: !159)
// CHECK:STDOUT: !168 = !DILocation(line: 13, column: 14, scope: !159)
// CHECK:STDOUT: !169 = !DILocation(line: 13, column: 3, scope: !159)
// CHECK:STDOUT: !171 = !DILocation(line: 14, column: 17, scope: !159)
// CHECK:STDOUT: !172 = !DILocation(line: 14, column: 10, scope: !159)
// CHECK:STDOUT: !173 = !DILocation(line: 14, column: 3, scope: !159)
// CHECK:STDOUT: !174 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.Dog.Main", scope: null, file: !29, line: 5, type: !40, spFlags: DISPFlagDefinition, unit: !110, retainedNodes: !177)
// CHECK:STDOUT: !175 = !DILocalVariable(arg: 1, scope: !174, type: !32)
// CHECK:STDOUT: !176 = !DILocation(line: 5, column: 1, scope: !174)
// CHECK:STDOUT: !177 = !{!175}
// CHECK:STDOUT: !178 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.Puppy.Main", scope: null, file: !109, line: 5, type: !40, spFlags: DISPFlagDefinition, unit: !110, retainedNodes: !181)
// CHECK:STDOUT: !179 = !DILocalVariable(arg: 1, scope: !178, type: !32)
// CHECK:STDOUT: !180 = !DILocation(line: 5, column: 1, scope: !178)
// CHECK:STDOUT: !181 = !{!179}
// CHECK:STDOUT: !182 = !{!"p1 _ZTSN6Carbon4Main5PuppyE", !98, i64 0}
// CHECK:STDOUT: !183 = !{!182, !182, i64 0}
// CHECK:STDOUT:
