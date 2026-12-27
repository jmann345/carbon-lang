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
// CHECK:STDOUT: @_ZTVN6Carbon4Main3DogE = linkonce_odr dso_local constant { [5 x ptr] } { [5 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main3DogE, ptr @_ZN6Carbon4Main3Dog5soundEv, ptr @_ZNK6Carbon4Main3Dog4LegsEv, ptr @"_CLegs.Dog.Main:carbon_entry"] }, comdat, align 8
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !94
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
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Dog.Main"(ptr %self) #2 !dbg !60 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !62
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_Csound:cpp_thunk.Dog.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !64 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.sound.call = call i32 @_Csound.Dog.Main(ptr %self), !dbg !67
// CHECK:STDOUT:   store i32 %Dog.sound.call, ptr %_, align 4, !dbg !67
// CHECK:STDOUT:   ret void, !dbg !67
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CLegs:cpp_thunk.Dog.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !69 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.Legs.call = call i32 @_CLegs.Dog.Main(ptr %self), !dbg !72
// CHECK:STDOUT:   store i32 %Dog.Legs.call, ptr %_, align 4, !dbg !72
// CHECK:STDOUT:   ret void, !dbg !72
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main3Dog4LegsEv.carbon_thunk.r(ptr noundef nonnull align 8 dereferenceable(8) %this) #4 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !96
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !96, !nonnull !99, !align !100
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !102
// CHECK:STDOUT:   %vfn = getelementptr inbounds i8, ptr %vtable, i64 8
// CHECK:STDOUT:   %1 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   %call = call noundef i32 %1(ptr noundef nonnull align 8 dereferenceable(8) %0)
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CLegs.Dog.Main:carbon_entry"(ptr %self) #1 !dbg !74 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Legs__carbon_thunk.call = call i32 @_ZNK6Carbon4Main3Dog4LegsEv.carbon_thunk.r(ptr %self), !dbg !76
// CHECK:STDOUT:   ret i32 %Legs__carbon_thunk.call, !dbg !76
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define void @_CMakeAnimal.Main(ptr sret([8 x i8]) %return) #1 !dbg !79 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   call void @_ZN6AnimalC1Ev.carbon_thunk.(ptr %return), !dbg !82
// CHECK:STDOUT:   ret void, !dbg !83
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal void @_ZN6AnimalC1Ev.carbon_thunk.(ptr noundef %return) #4 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %return.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %return, ptr %return.addr, align 8, !tbaa !94
// CHECK:STDOUT:   %0 = load ptr, ptr %return.addr, align 8, !tbaa !94
// CHECK:STDOUT:   call void @_ZN6AnimalC2Ev(ptr noundef nonnull align 8 dereferenceable(8) %0) #1
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CLegsOf.Main(ptr %d) #1 !dbg !84 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.Legs.call.vtable = load ptr, ptr %d, align 8, !dbg !89
// CHECK:STDOUT:   %Dog.Legs.call = getelementptr i8, ptr %Dog.Legs.call.vtable, i64 16, !dbg !89
// CHECK:STDOUT:   %Dog.Legs.call.memptr.virtualfn = load ptr, ptr %Dog.Legs.call, align 8, !dbg !89
// CHECK:STDOUT:   %Dog.Legs.call1 = call i32 %Dog.Legs.call.memptr.virtualfn(ptr %d), !dbg !89
// CHECK:STDOUT:   ret i32 %Dog.Legs.call1, !dbg !90
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZN6Carbon4Main3Dog5soundEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !96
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !96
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !94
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
// CHECK:STDOUT: !35 = !{null, !32}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !37 = !{null, !32, !31}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !39 = !{!32}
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
// CHECK:STDOUT: !60 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.Dog.Main", scope: null, file: !29, line: 5, type: !36, spFlags: DISPFlagDefinition, unit: !30, retainedNodes: !63)
// CHECK:STDOUT: !61 = !DILocalVariable(arg: 1, scope: !60, type: !32)
// CHECK:STDOUT: !62 = !DILocation(line: 5, column: 1, scope: !60)
// CHECK:STDOUT: !63 = !{!61}
// CHECK:STDOUT: !64 = distinct !DISubprogram(name: "sound", linkageName: "_Csound:cpp_thunk.Dog.Main", scope: null, file: !29, line: 7, type: !38, spFlags: DISPFlagDefinition, unit: !30, retainedNodes: !68)
// CHECK:STDOUT: !65 = !DILocalVariable(arg: 1, scope: !64, type: !32)
// CHECK:STDOUT: !66 = !DILocalVariable(arg: 2, scope: !64, type: !31)
// CHECK:STDOUT: !67 = !DILocation(line: 7, column: 3, scope: !64)
// CHECK:STDOUT: !68 = !{!65, !66}
// CHECK:STDOUT: !69 = distinct !DISubprogram(name: "Legs", linkageName: "_CLegs:cpp_thunk.Dog.Main", scope: null, file: !29, line: 8, type: !38, spFlags: DISPFlagDefinition, unit: !30, retainedNodes: !73)
// CHECK:STDOUT: !70 = !DILocalVariable(arg: 1, scope: !69, type: !32)
// CHECK:STDOUT: !71 = !DILocalVariable(arg: 2, scope: !69, type: !31)
// CHECK:STDOUT: !72 = !DILocation(line: 8, column: 3, scope: !69)
// CHECK:STDOUT: !73 = !{!70, !71}
// CHECK:STDOUT: !74 = distinct !DISubprogram(name: "Legs", scope: null, file: !29, line: 8, type: !34, spFlags: DISPFlagDefinition, unit: !30, retainedNodes: !78)
// CHECK:STDOUT: !75 = !DILocalVariable(arg: 1, scope: !74, type: !32)
// CHECK:STDOUT: !76 = !DILocation(line: 8, column: 3, scope: !74)
// CHECK:STDOUT: !78 = !{!75}
// CHECK:STDOUT: !79 = distinct !DISubprogram(name: "MakeAnimal", linkageName: "_CMakeAnimal.Main", scope: null, file: !29, line: 11, type: !40, spFlags: DISPFlagDefinition, unit: !30)
// CHECK:STDOUT: !82 = !DILocation(line: 12, column: 10, scope: !79)
// CHECK:STDOUT: !83 = !DILocation(line: 12, column: 3, scope: !79)
// CHECK:STDOUT: !84 = distinct !DISubprogram(name: "LegsOf", linkageName: "_CLegsOf.Main", scope: null, file: !29, line: 15, type: !34, spFlags: DISPFlagDefinition, unit: !30, retainedNodes: !91)
// CHECK:STDOUT: !85 = !DILocalVariable(arg: 1, scope: !84, type: !32)
// CHECK:STDOUT: !89 = !DILocation(line: 16, column: 10, scope: !84)
// CHECK:STDOUT: !90 = !DILocation(line: 16, column: 3, scope: !84)
// CHECK:STDOUT: !91 = !{!85}
// CHECK:STDOUT: !92 = !{!"any pointer", !7, i64 0}
// CHECK:STDOUT: !93 = !{!"p1 _ZTS6Animal", !92, i64 0}
// CHECK:STDOUT: !94 = !{!93, !93, i64 0}
// CHECK:STDOUT: !95 = !{!"p1 _ZTSN6Carbon4Main3DogE", !92, i64 0}
// CHECK:STDOUT: !96 = !{!95, !95, i64 0}
// CHECK:STDOUT: !99 = !{}
// CHECK:STDOUT: !100 = !{i64 8}
// CHECK:STDOUT: !101 = !{!"vtable pointer", !6, i64 0}
// CHECK:STDOUT: !102 = !{!101, !101, i64 0}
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
// CHECK:STDOUT: @_ZTVN6Carbon4Main3DogE = linkonce_odr dso_local constant { [5 x ptr] } { [5 x ptr] [ptr null, ptr @_ZTIN6Carbon4Main3DogE, ptr @_ZN6Carbon4Main3Dog5soundEv, ptr @_ZNK6Carbon4Main3Dog4LegsEv, ptr @"_CLegs.Dog.Main:carbon_entry"] }, comdat, align 8
// CHECK:STDOUT: @_ZTI6Animal = linkonce_odr dso_local constant { ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv117__class_type_infoE, i64 16), ptr @_ZTS6Animal }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv117__class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTS6Animal = linkonce_odr dso_local constant [8 x i8] c"6Animal\00", comdat, align 1
// CHECK:STDOUT: @_ZTIN6Carbon4Main3DogE = linkonce_odr dso_local constant { ptr, ptr, ptr } { ptr getelementptr inbounds (i8, ptr @_ZTVN10__cxxabiv120__si_class_type_infoE, i64 16), ptr @_ZTSN6Carbon4Main3DogE, ptr @_ZTI6Animal }, comdat, align 8
// CHECK:STDOUT: @_ZTVN10__cxxabiv120__si_class_type_infoE = external global [0 x ptr]
// CHECK:STDOUT: @_ZTSN6Carbon4Main3DogE = linkonce_odr dso_local constant [19 x i8] c"N6Carbon4Main3DogE\00", comdat, align 1
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @_CLegsHere.Main(ptr %d) #0 !dbg !107 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.Legs.call.vtable = load ptr, ptr %d, align 8, !dbg !112
// CHECK:STDOUT:   %Dog.Legs.call = getelementptr i8, ptr %Dog.Legs.call.vtable, i64 16, !dbg !112
// CHECK:STDOUT:   %Dog.Legs.call.memptr.virtualfn = load ptr, ptr %Dog.Legs.call, align 8, !dbg !112
// CHECK:STDOUT:   %Dog.Legs.call1 = call i32 %Dog.Legs.call.memptr.virtualfn(ptr %d), !dbg !112
// CHECK:STDOUT:   ret i32 %Dog.Legs.call1, !dbg !113
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN6Animal5soundEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #1 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !94
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CLegs.Dog.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define i32 @main() #0 !dbg !115 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %d.var = alloca { [8 x i8] }, align 8, !dbg !118
// CHECK:STDOUT:   call void @llvm.lifetime.start.p0(ptr %d.var), !dbg !118
// CHECK:STDOUT:   %.loc10_37.1.base = getelementptr inbounds nuw i8, ptr %d.var, i64 0, !dbg !119
// CHECK:STDOUT:   call void @_CMakeAnimal.Main(ptr %.loc10_37.1.base), !dbg !120
// CHECK:STDOUT:   %.loc10_37.7.base = getelementptr inbounds nuw i8, ptr %d.var, i64 0, !dbg !119
// CHECK:STDOUT:   %.loc10_37.8.vptr = getelementptr inbounds nuw i8, ptr %.loc10_37.7.base, i64 0, !dbg !119
// CHECK:STDOUT:   store ptr getelementptr inbounds inrange(-16, 24) (i8, ptr @_ZTVN6Carbon4Main3DogE, i64 16), ptr %.loc10_37.8.vptr, align 8, !dbg !119
// CHECK:STDOUT:   %LegsHere.call = call i32 @_CLegsHere.Main(ptr %d.var), !dbg !124
// CHECK:STDOUT:   %LegsOf.call = call i32 @_CLegsOf.Main(ptr %d.var), !dbg !127
// CHECK:STDOUT:   ret i32 %LegsOf.call, !dbg !128
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare void @_CMakeAnimal.Main(ptr sret([8 x i8]))
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @"_Csound:thunk:Animal.Cpp:Dog.Main"(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline nounwind
// CHECK:STDOUT: define weak_odr void @"_C__destroy_thunk:thunk.Dog.Main"(ptr %self) #2 !dbg !129 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   ret void, !dbg !131
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_Csound:cpp_thunk.Dog.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !133 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.sound.call = call i32 @_Csound.Dog.Main(ptr %self), !dbg !137
// CHECK:STDOUT:   store i32 %Dog.sound.call, ptr %_, align 4, !dbg !136
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_Csound.Dog.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr void @"_CLegs:cpp_thunk.Dog.Main"(ptr noundef nonnull align 8 dereferenceable(8) %self, ptr noundef nonnull align 4 dereferenceable(4) %_) #3 !dbg !139 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.Legs.call = call i32 @_CLegs.Dog.Main(ptr %self), !dbg !143
// CHECK:STDOUT:   store i32 %Dog.Legs.call, ptr %_, align 4, !dbg !142
// CHECK:STDOUT:   ret void
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZNK6Carbon4Main3Dog4LegsEv.carbon_thunk.r(ptr noundef nonnull align 8 dereferenceable(8) %this) #4 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !96
// CHECK:STDOUT:   %0 = load ptr, ptr %this.addr, align 8, !tbaa !96, !nonnull !99, !align !100
// CHECK:STDOUT:   %vtable = load ptr, ptr %0, align 8, !tbaa !102
// CHECK:STDOUT:   %vfn = getelementptr inbounds i8, ptr %vtable, i64 8
// CHECK:STDOUT:   %1 = load ptr, ptr %vfn, align 8
// CHECK:STDOUT:   %call = call noundef i32 %1(ptr noundef nonnull align 8 dereferenceable(8) %0)
// CHECK:STDOUT:   ret i32 %call
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nounwind
// CHECK:STDOUT: define linkonce_odr i32 @"_CLegs.Dog.Main:carbon_entry"(ptr %self) #0 !dbg !145 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Legs__carbon_thunk.call = call i32 @_ZNK6Carbon4Main3Dog4LegsEv.carbon_thunk.r(ptr %self), !dbg !147
// CHECK:STDOUT:   ret i32 %Legs__carbon_thunk.call, !dbg !147
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CLegsOf.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
// CHECK:STDOUT: declare void @llvm.lifetime.start.p0(ptr captures(none)) #5
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: alwaysinline mustprogress nounwind uwtable
// CHECK:STDOUT: define internal noundef i32 @_ZN6Carbon4Main3Dog5soundEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #4 align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %retval = alloca i32, align 4
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !96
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
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !96
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   call void @"_CLegs:cpp_thunk.Dog.Main"(ptr noundef nonnull align 8 dereferenceable(8) %this1, ptr noundef nonnull align 4 dereferenceable(4) %retval)
// CHECK:STDOUT:   %0 = load i32, ptr %retval, align 4
// CHECK:STDOUT:   ret i32 %0
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #2 = { alwaysinline nounwind }
// CHECK:STDOUT: attributes #3 = { nounwind "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #4 = { alwaysinline mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT: attributes #5 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!104}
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
// CHECK:STDOUT: !35 = !{null, !32}
// CHECK:STDOUT: !36 = !DISubroutineType(types: !35)
// CHECK:STDOUT: !37 = !{null, !32, !31}
// CHECK:STDOUT: !38 = !DISubroutineType(types: !37)
// CHECK:STDOUT: !92 = !{!"any pointer", !7, i64 0}
// CHECK:STDOUT: !93 = !{!"p1 _ZTS6Animal", !92, i64 0}
// CHECK:STDOUT: !94 = !{!93, !93, i64 0}
// CHECK:STDOUT: !95 = !{!"p1 _ZTSN6Carbon4Main3DogE", !92, i64 0}
// CHECK:STDOUT: !96 = !{!95, !95, i64 0}
// CHECK:STDOUT: !99 = !{}
// CHECK:STDOUT: !100 = !{i64 8}
// CHECK:STDOUT: !101 = !{!"vtable pointer", !6, i64 0}
// CHECK:STDOUT: !102 = !{!101, !101, i64 0}
// CHECK:STDOUT: !103 = !DIFile(filename: "main.carbon", directory: "")
// CHECK:STDOUT: !104 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !103, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !105 = !{!31}
// CHECK:STDOUT: !106 = !DISubroutineType(types: !105)
// CHECK:STDOUT: !107 = distinct !DISubprogram(name: "LegsHere", linkageName: "_CLegsHere.Main", scope: null, file: !103, line: 5, type: !34, spFlags: DISPFlagDefinition, unit: !104, retainedNodes: !114)
// CHECK:STDOUT: !108 = !DILocalVariable(arg: 1, scope: !107, type: !32)
// CHECK:STDOUT: !112 = !DILocation(line: 6, column: 10, scope: !107)
// CHECK:STDOUT: !113 = !DILocation(line: 6, column: 3, scope: !107)
// CHECK:STDOUT: !114 = !{!108}
// CHECK:STDOUT: !115 = distinct !DISubprogram(name: "Run", linkageName: "main", scope: null, file: !103, line: 9, type: !106, spFlags: DISPFlagDefinition, unit: !104)
// CHECK:STDOUT: !118 = !DILocation(line: 10, column: 3, scope: !115)
// CHECK:STDOUT: !119 = !DILocation(line: 10, column: 16, scope: !115)
// CHECK:STDOUT: !120 = !DILocation(line: 10, column: 25, scope: !115)
// CHECK:STDOUT: !124 = !DILocation(line: 11, column: 3, scope: !115)
// CHECK:STDOUT: !127 = !DILocation(line: 12, column: 10, scope: !115)
// CHECK:STDOUT: !128 = !DILocation(line: 12, column: 3, scope: !115)
// CHECK:STDOUT: !129 = distinct !DISubprogram(name: "__destroy_thunk", linkageName: "_C__destroy_thunk:thunk.Dog.Main", scope: null, file: !29, line: 5, type: !36, spFlags: DISPFlagDefinition, unit: !104, retainedNodes: !132)
// CHECK:STDOUT: !130 = !DILocalVariable(arg: 1, scope: !129, type: !32)
// CHECK:STDOUT: !131 = !DILocation(line: 5, column: 1, scope: !129)
// CHECK:STDOUT: !132 = !{!130}
// CHECK:STDOUT: !133 = distinct !DISubprogram(name: "sound", linkageName: "_Csound:cpp_thunk.Dog.Main", scope: null, file: !103, type: !38, spFlags: DISPFlagDefinition, unit: !104, retainedNodes: !138)
// CHECK:STDOUT: !134 = !DILocalVariable(arg: 1, scope: !133, type: !32)
// CHECK:STDOUT: !135 = !DILocalVariable(arg: 2, scope: !133, type: !31)
// CHECK:STDOUT: !136 = !DILocation(line: 0, scope: !133)
// CHECK:STDOUT: !137 = !DILocation(line: 4294967295, scope: !133)
// CHECK:STDOUT: !138 = !{!134, !135}
// CHECK:STDOUT: !139 = distinct !DISubprogram(name: "Legs", linkageName: "_CLegs:cpp_thunk.Dog.Main", scope: null, file: !103, type: !38, spFlags: DISPFlagDefinition, unit: !104, retainedNodes: !144)
// CHECK:STDOUT: !140 = !DILocalVariable(arg: 1, scope: !139, type: !32)
// CHECK:STDOUT: !141 = !DILocalVariable(arg: 2, scope: !139, type: !31)
// CHECK:STDOUT: !142 = !DILocation(line: 0, scope: !139)
// CHECK:STDOUT: !143 = !DILocation(line: 4294967295, scope: !139)
// CHECK:STDOUT: !144 = !{!140, !141}
// CHECK:STDOUT: !145 = distinct !DISubprogram(name: "Legs", scope: null, file: !103, type: !34, spFlags: DISPFlagDefinition, unit: !104, retainedNodes: !148)
// CHECK:STDOUT: !146 = !DILocalVariable(arg: 1, scope: !145, type: !32)
// CHECK:STDOUT: !147 = !DILocation(line: 0, scope: !145)
// CHECK:STDOUT: !148 = !{!146}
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
// CHECK:STDOUT: define i32 @_CLegsThere.Main(ptr %d) #0 !dbg !151 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %Dog.Legs.call.vtable = load ptr, ptr %d, align 8, !dbg !156
// CHECK:STDOUT:   %Dog.Legs.call = getelementptr i8, ptr %Dog.Legs.call.vtable, i64 16, !dbg !156
// CHECK:STDOUT:   %Dog.Legs.call.memptr.virtualfn = load ptr, ptr %Dog.Legs.call, align 8, !dbg !156
// CHECK:STDOUT:   %Dog.Legs.call1 = call i32 %Dog.Legs.call.memptr.virtualfn(ptr %d), !dbg !156
// CHECK:STDOUT:   ret i32 %Dog.Legs.call1, !dbg !157
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: ; Function Attrs: mustprogress nounwind uwtable
// CHECK:STDOUT: define linkonce_odr dso_local noundef i32 @_ZN6Animal5soundEv(ptr noundef nonnull align 8 dereferenceable(8) %this) unnamed_addr #1 comdat align 2 {
// CHECK:STDOUT: entry:
// CHECK:STDOUT:   %this.addr = alloca ptr, align 8
// CHECK:STDOUT:   store ptr %this, ptr %this.addr, align 8, !tbaa !94
// CHECK:STDOUT:   %this1 = load ptr, ptr %this.addr, align 8
// CHECK:STDOUT:   ret i32 1
// CHECK:STDOUT: }
// CHECK:STDOUT:
// CHECK:STDOUT: declare i32 @_CLegs.Dog.Main(ptr)
// CHECK:STDOUT:
// CHECK:STDOUT: attributes #0 = { nounwind }
// CHECK:STDOUT: attributes #1 = { mustprogress nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
// CHECK:STDOUT:
// CHECK:STDOUT: !llvm.dbg.cu = !{!150}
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
// CHECK:STDOUT: !31 = !DIBasicType(name: "int", size: 32, encoding: DW_ATE_signed)
// CHECK:STDOUT: !32 = !DIDerivedType(tag: DW_TAG_pointer_type, baseType: null, size: 64)
// CHECK:STDOUT: !33 = !{!31, !32}
// CHECK:STDOUT: !34 = !DISubroutineType(types: !33)
// CHECK:STDOUT: !92 = !{!"any pointer", !7, i64 0}
// CHECK:STDOUT: !93 = !{!"p1 _ZTS6Animal", !92, i64 0}
// CHECK:STDOUT: !94 = !{!93, !93, i64 0}
// CHECK:STDOUT: !149 = !DIFile(filename: "caller.carbon", directory: "")
// CHECK:STDOUT: !150 = distinct !DICompileUnit(language: DW_LANG_C_plus_plus, file: !149, producer: "carbon", isOptimized: false, runtimeVersion: 0, emissionKind: FullDebug)
// CHECK:STDOUT: !151 = distinct !DISubprogram(name: "LegsThere", linkageName: "_CLegsThere.Main", scope: null, file: !149, line: 5, type: !34, spFlags: DISPFlagDefinition, unit: !150, retainedNodes: !158)
// CHECK:STDOUT: !152 = !DILocalVariable(arg: 1, scope: !151, type: !32)
// CHECK:STDOUT: !156 = !DILocation(line: 6, column: 10, scope: !151)
// CHECK:STDOUT: !157 = !DILocation(line: 6, column: 3, scope: !151)
// CHECK:STDOUT: !158 = !{!152}
// CHECK:STDOUT:
